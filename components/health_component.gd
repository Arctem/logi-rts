class_name HealthComponent
extends Node

signal healed(source)
signal hurt(source)
signal died(source)


@export_enum("HEALTHY", "INJURED", "DEAD") var state: int = HealthState.HEALTHY

enum HealthState {HEALTHY = 0, INJURED = 1, DEAD = 2}

@export var invulnerable: bool = false

@export var debug: bool = false:
    get:
        return debug or get_parent().debug

func _ready() -> void:
    pass

func process_damage(bullet: Bullet) -> void:
    if state == HealthState.HEALTHY:
        state = HealthState.INJURED
        hurt.emit(bullet)
    elif state == HealthState.INJURED:
        state = HealthState.DEAD
        died.emit(bullet)
    elif state == HealthState.DEAD:
        pass
    else:
        print("State is ", state)