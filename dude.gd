class_name Dude
extends RigidBody2D

signal bullet_fired(new_bullet)

@export var debug = false
@export var ammunition_type: PackedScene

var speed = 100
var hunger_threshold = 100
var hunger = 0

var wander_distance = 50
var wander_variance = 25
var squad_fuzziness = 100
var target: Vector2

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
            squad.target_changed.disconnect(_on_squad_target_changed)
            squad.enemy_spotted.disconnect(_on_squad_enemy_spotted)
            squad.unregister_member(self)
        squad = value
        squad.target_changed.connect(_on_squad_target_changed)
        squad.enemy_spotted.connect(_on_squad_enemy_spotted)
        squad.register_member(self)
        print("Connected to squad: ", squad)
var faction: Faction:
    get:
        return self.squad.faction

var desired_velocity = Vector2(0, 0)

enum Behavior {
    IDLE,
    RESUPPLY,
    FOLLOW_SQUAD,
    ON_BATTLE_LINE,
    CLOSE_COMBAT,
    INJURED,
    HEALING
}
var behavior: Behavior = Behavior.IDLE:
    set(value):
        if debug && value != behavior:
            print("{2}: Changing behavior from {0} to {1}".format([behavior, value, self.name]))
        behavior = value

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    hunger = randf_range(20, 90)
    $ThinkReminder.wait_time = $ThinkReminder.wait_time * randf_range(0.9, 1.2)
    $ThinkReminder.start()
    $Sprite2D.texture = faction.unit_texture
    $InjuryShroud.hide()
    think()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
    $InjuryShroud.visible = self.behavior in [Behavior.INJURED, Behavior.HEALING]
    
func _draw():
    if debug:
        draw_line(Vector2.ZERO, self.to_local(self.target), Color.BLUE)

func _physics_process(delta: float) -> void:
    queue_redraw()
    hunger += delta # hunger increases by 1 per second
    if hunger < 0:
        hunger = 0

func think():
    self.behavior = choose_behavior()
    
    match self.behavior:
        Behavior.IDLE:
            self.target = self.position
        Behavior.FOLLOW_SQUAD:
            var squad_distance = self.position.distance_to(self.squad.position)
            if squad_distance > squad_fuzziness:
                if target.distance_to(self.squad.position) > squad_fuzziness:
                    self.target = self.squad.position + (Vector2.UP * randf() * DESIRED_SQUAD_PROXIMITY).rotated(PI * 2 * randf())
            else:
                self.battleline_offset = self.squad.get_closest_offset_on_battle_line(self.position)
                if is_at_target() || self.squad.is_on_battle_line(self):
                    #print("{2} Changing target from {0} to {1}".format([self.target, self.squad.get_battle_line_position(self.battleline_offset), self.name])) 
                    self.target = self.squad.get_battle_line_position(self.battleline_offset)
                    if debug:
                        print("{0} Position {1} gave offset {2} with target {3}".format([self.name, self.position, self.battleline_offset, self.target]))
        Behavior.ON_BATTLE_LINE:
            if self.squad.is_on_battle_line(self):
                if self.position.distance_to(self.target) > TARGET_DISTANCE:
                    self.target = self.position
            else:
                self.target = self.squad.get_battle_line_position(self.battleline_offset)
            
            self.chosen_enemy = closest_enemy()
            if self.shoot_ready && self.chosen_enemy:
                shoot_at(self.chosen_enemy.position, AIM_VARIANCE)
        Behavior.RESUPPLY:
            self.target = self.squad.depot.position
        Behavior.CLOSE_COMBAT:
            self.chosen_enemy = closest_enemy()
            
            var enemy_distance = self.chosen_enemy.position.distance_to(self.position)
            var enemy_normal = self.position.direction_to(self.chosen_enemy.position)
            if enemy_distance < PREFERRED_RANGE_MIN:
                self.target = self.position - enemy_normal * 30
            elif enemy_distance > PREFERRED_RANGE_MAX:
                self.target = self.position + enemy_normal * 30
            
            # bravery/cowardice (and encouragement to disengage)
            self.target += enemy_normal * 2 * (allies_within_range().size() - enemies_within_range().size())
            
            # We also want to dodge a bit.
            self.target += Vector2.UP.rotated(randf() * 2 * PI) * randf() * 10

            if self.shoot_ready:
                shoot_at(self.chosen_enemy.position, AIM_VARIANCE)
        Behavior.INJURED:
            self.target = self.position
        Behavior.HEALING:
            self.target = self.squad.depot.position

    if !self.is_at_target() || self.behavior == Behavior.CLOSE_COMBAT:
        desired_velocity = (target - self.position).normalized() * current_speed()
    else:
        desired_velocity = null

func current_speed() -> float:
    match self.behavior:
        Behavior.HEALING:
            return 0.2 * speed
        _:
            return speed

func choose_behavior() -> Behavior:
    var closest = closest_enemy()
    match self.behavior:
        Behavior.IDLE:
            if is_hungry():
                return Behavior.RESUPPLY
            if closest && self.position.distance_to(closest.position) < 150:
                return Behavior.CLOSE_COMBAT
            if self.squad:
                return Behavior.FOLLOW_SQUAD
        Behavior.FOLLOW_SQUAD:
            if is_hungry():
                return Behavior.RESUPPLY
            if closest && self.position.distance_to(closest.position) < 150:
                return Behavior.CLOSE_COMBAT
            if self.squad.is_on_battle_line(self) && self.is_at_target():
                return Behavior.ON_BATTLE_LINE
            if is_at_target() && (self.squad.position - self.position).length() < DESIRED_SQUAD_PROXIMITY:
                return Behavior.IDLE
        Behavior.RESUPPLY:
            if self.hunger <= 0:
                self.hunger = 0
                return Behavior.FOLLOW_SQUAD
        Behavior.ON_BATTLE_LINE:
            if closest && self.position.distance_to(closest.position) < 150:
                return Behavior.CLOSE_COMBAT
            if enemies_within_range().size() > allies_within_range().size():
                return Behavior.CLOSE_COMBAT
            if is_hungry():
                return Behavior.RESUPPLY
            if !self.squad.is_on_battle_line(self) && self.squad.distance_to_battle_line(self.position) > DESIRED_SQUAD_PROXIMITY:
                return Behavior.FOLLOW_SQUAD
        Behavior.CLOSE_COMBAT:
            if !enemies_within_range():
                return Behavior.ON_BATTLE_LINE
            # We count as having one fewer ally for each 100 further away the squad is.
            if enemies_within_range().size() > (allies_within_range().size() - self.position.distance_to(self.squad.position) / 100):
                return Behavior.FOLLOW_SQUAD
        Behavior.INJURED:
            pass
        Behavior.HEALING:
            pass
    return self.behavior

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

const VELOCITY_EASING = 0.5
func _integrate_forces(state):
    if desired_velocity != null:
        state.linear_velocity = desired_velocity * VELOCITY_EASING + state.linear_velocity * (1 - VELOCITY_EASING)
    else:
        state.linear_velocity = state.linear_velocity * .9

func hurt(damager) -> void:
    if self.behavior == Behavior.INJURED:
        $HealingTimer.wait_time += 1
    else:
        $HealingTimer.start()
        self.behavior = Behavior.INJURED

func heal(healer) -> void:
    if self.behavior == Behavior.HEALING:
        self.behavior = Behavior.IDLE

func is_at_target() -> bool:
    return (self.position - self.target).length() < TARGET_DISTANCE

func is_hungry() -> bool:
    return self.hunger >= hunger_threshold
    
func is_combat_ready() -> bool:
    return self.behavior not in [Behavior.INJURED, Behavior.HEALING]

func enemies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func (body): return body is Dude and body.faction != self.faction and body.is_combat_ready()))
    return out

func closest_enemy() -> Dude:
    var enemies: Array[Dude] = enemies_within_range()
    return enemies.reduce(func (a, b): return a if a.position.distance_to(self.position) < b.position.distance_to(self.position) else b)

func allies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func (body): return body is Dude and body.faction == self.faction and body.is_combat_ready()))
    return out

func _on_body_entered(body: Node2D) -> void:
    print("Entered by body:", body)

func _on_squad_target_changed(new_value: Vector2) -> void:
    pass

func _on_squad_enemy_spotted() -> void:
    match self.behavior:
        Behavior.IDLE:
            self.behavior = Behavior.FOLLOW_SQUAD
        Behavior.FOLLOW_SQUAD:
            pass

func _on_think_reminder_timeout() -> void:
    think()

var shoot_ready: bool = false
func _on_shoot_ready_timer_timeout() -> void:
    shoot_ready = true

func _on_bullet_fired(new_bullet: Variant) -> void:
    $ShootReadyTimer.start()
    self.shoot_ready = false

func _on_healing_timer_timeout() -> void:
    if self.behavior == Behavior.INJURED:
        self.behavior = Behavior.HEALING
