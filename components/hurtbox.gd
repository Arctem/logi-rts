class_name HurtBox
extends Area2D

@export var health_component: HealthComponent

func _ready() -> void:
    pass # Replace with function body.


func _physics_process(delta: float) -> void:
    pass

func handle_bullet_collision(bullet: Bullet) -> void:
    if health_component:
        health_component.process_damage(bullet)
    # self.get_parent().queue_free()