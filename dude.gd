class_name Dude
extends RigidBody2D

@export var debug = false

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
            squad.unregister_member(self )
        squad = value
        squad.register_member(self )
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
    state_machine.add(state_follow, state_fortify, state_injured, state_dead)
    state_machine.set_initial_state(state_follow)

    
func _draw():
    if debug:
        draw_line(Vector2.ZERO, self.to_local($PathfindComponent.target), Color.BLUE)

func _physics_process(delta: float) -> void:
    if debug:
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
    attempt_to_shoot_at(closest_enemy())

    var fort = $CanFortifyComponent.get_nearest_empty_fortification_position()
    if fort:
        $PathfindComponent.target = fort.global_position
    else:
        $PathfindComponent.target = squad.global_position
    $PathfindComponent.follow_path()
    if !squad.assigned_station or !$ShortRange.overlaps_area(squad.assigned_station):
        state_machine.change_state(state_follow)

func state_injured(_delta: float) -> void:
    $DesiredVelocityComponent.desired_velocity = Vector2.ZERO
    $InjuryShroud.show()

func state_dead(_delta: float) -> void:
    self.queue_free()

func attempt_to_shoot_at(target: Dude) -> void:
    if target == null:
        return

    if $BulletShooter.ready_to_fire:
        $BulletShooter.shoot_at(target.global_position)

func is_at_target() -> bool:
    return (self.position - self.target).length() < TARGET_DISTANCE
    
func enemies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func(body): return is_valid_target(body) and body.faction != self.faction))
    return out

func closest_enemy() -> Dude:
    var enemies: Array[Dude] = enemies_within_range()
    return enemies.reduce(func(a, b): return a if a.position.distance_to(self.position) < b.position.distance_to(self.position) else b)

func allies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func(body): return is_valid_target(body) and body.faction == self.faction))
    return out

# filter out dead people and probably other things?
func is_valid_target(target: Node) -> bool:
    return target is Dude


func _on_health_component_hurt(source: Variant) -> void:
    state_machine.change_state(state_injured)


func _on_health_component_died(source: Variant) -> void:
    state_machine.change_state(state_dead)
