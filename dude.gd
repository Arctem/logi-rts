class_name Dude
extends RigidBody2D

signal bullet_fired(new_bullet)

@export var debug = false
@export var ammunition_type: PackedScene

var speed = 100
var hunger_threshold = 100
var hunger = 0

var battleline_offset: float
var chosen_enemy: Dude
var PREFERRED_RANGE_MIN = 300
var PREFERRED_RANGE_MAX = 350

const BATTLE_LINE_DISTANCE = 15
const TARGET_DISTANCE = 25
const DESIRED_SQUAD_PROXIMITY = 75
const AIM_VARIANCE = deg_to_rad(20)

@export var squad: Squad:
    set(value):
        if squad != null:
            squad.unregister_member(self)
        squad = value
        squad.register_member(self)
        print("Connected to squad: ", squad)
var faction: Faction:
    get:
        return self.squad.faction


var state_machine: StateMachine

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    $Sprite2D.texture = faction.unit_texture
    $InjuryShroud.hide()
    state_machine = StateMachine.new()
    state_machine.add(state_follow, state_fortify)
    state_machine.set_initial_state(state_follow)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
    pass
    
func _draw():
    if debug:
        draw_line(Vector2.ZERO, self.to_local($PathfindComponent.target), Color.BLUE)

func _physics_process(delta: float) -> void:
    queue_redraw()
    state_machine.update(delta)


func _integrate_forces(state):
    $DesiredVelocityComponent.update_velocity(state)

func state_follow(_delta: float) -> void:
    $PathfindComponent.target = squad.position
    $PathfindComponent.follow_path()
    if squad.assigned_station and $ShortRange.overlaps_area(squad.assigned_station):
        state_machine.change_state(state_fortify)

func state_fortify(_delta: float) -> void:
    var fort = $CanFortifyComponent.get_nearest_empty_fortification_position()
    if fort:
        $PathfindComponent.target = fort.global_position
    else:
        $PathfindComponent.target = squad.global_position
    $PathfindComponent.follow_path()
    if !squad.assigned_station or !$ShortRange.overlaps_area(squad.assigned_station):
        state_machine.change_state(state_follow)


func shoot_at(aim_point: Vector2, variance_radians: float) -> void:
    var direction = Vector2.UP.angle_to(aim_point - self.position) + randf_range(-variance_radians, variance_radians)
    #var bullet = Bullet.new(self, self.position, direction)
    var bullet: Bullet = ammunition_type.instantiate()
    bullet.parent = self
    bullet.position = self.position
    bullet.rotation = direction
    self.add_sibling(bullet)
    #add_child(bullet)
    if debug:
        print("{0} Fired bullet: {1}".format([self.name, bullet]))
    self.bullet_fired.emit(bullet)

func is_at_target() -> bool:
    return (self.position - self.target).length() < TARGET_DISTANCE
    
func enemies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func(body): return body is Dude and body.faction != self.faction and body.is_combat_ready()))
    return out

func closest_enemy() -> Dude:
    var enemies: Array[Dude] = enemies_within_range()
    return enemies.reduce(func(a, b): return a if a.position.distance_to(self.position) < b.position.distance_to(self.position) else b)

func allies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func(body): return body is Dude and body.faction == self.faction and body.is_combat_ready()))
    return out


var shoot_ready: bool = false
func _on_shoot_ready_timer_timeout() -> void:
    shoot_ready = true

func _on_bullet_fired(new_bullet: Variant) -> void:
    $ShootReadyTimer.start()
    self.shoot_ready = false
