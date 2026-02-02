class_name Bullet
extends Area2D

@export var velocity = 500
@export var penetrations: int = 0 # number of enemies it will penetrate
@export var shooter: Dude
var faction: Faction:
    get:
        if self.shooter:
            return self.shooter.faction
        else:
            return null
var active: bool = false # cannot hit enemies until activated

func _init(creator: Dude = null, pos = null, rot: float = 0.0):
    if creator != null:
        shooter = creator
    if pos == null && creator != null:
        pos = creator.position
    if pos != null:
        global_position = pos
    if rot != 0.0:
        rotation = rot
    

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
    self.position += Vector2.UP.rotated(self.rotation) * velocity * delta
    if !active && ! self.get_overlapping_bodies().any(func(body): return body is Dude && body.faction == self.faction):
        active = true

func _on_lifetime_timer_timeout() -> void:
    self.queue_free()


func _on_body_entered(body: Node2D) -> void:
    if self.active:
        if body is Dude:
            var dude: Dude = body
            self.queue_free()


func _on_area_entered(area: Area2D) -> void:
    if self.active:
        if area is HurtBox:
            var hurt: HurtBox = area
            hurt.handle_bullet_collision(self )
