class_name BulletShooter
extends Node2D

signal reloaded
signal bullet_fired(new_bullet)

@export var cooldown: float = 10.
@export var bullet: PackedScene = null
@export var starts_reloaded: bool = false
@export_range(0, 180, 0.1, "radians_as_degrees") var aim_variance: float = 0
@onready var ready_to_fire: bool = starts_reloaded

@export var debug: bool = false:
    get:
        return debug or self.get_parent().debug

### TODO:
# * Add ability to ray check for allies between you and the enemy.
# * Add min/max ranges.
# * Move targeting logic in here.


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    if not ready_to_fire:
        $CooldownTimer.start(cooldown)

func _physics_process(delta: float) -> void:
    pass

func shoot_at(aim_point: Vector2) -> void:
    var direction = Vector2.UP.angle_to(aim_point - self.global_position)
    shoot_at_direction(direction)


func shoot_at_direction(direction: float) -> void:
    if not ready_to_fire:
        return

    direction = direction + deg_to_rad(randf_range(-aim_variance, aim_variance))
    var fired_bullet: Bullet = bullet.instantiate()
    fired_bullet.shooter = self.get_parent()
    fired_bullet.position = self.global_position
    fired_bullet.rotation = direction
    self.get_parent().add_sibling(fired_bullet)
    if debug:
        print("{0} Fired bullet: {1}".format([ self.get_parent().name, fired_bullet]))
    self.bullet_fired.emit(fired_bullet)
    ready_to_fire = false
    $CooldownTimer.start(cooldown)

func _on_cooldown_timer_timeout() -> void:
    ready_to_fire = true
    reloaded.emit()
