class_name DesiredVelocityComponent
extends Node

@export var max_speed: float = 100
@export var acceleration_power: float = 0.3
@export var stopping_power: float = 0.5
var desired_velocity: Vector2
var desired_direction:
    set(v):
        desired_velocity = Vector2.from_angle(v) * max_speed
@onready var parent: RigidBody2D = get_parent()

# Should be called from _integrate_forces().
func update_velocity(state):
    if desired_velocity != null:
        state.linear_velocity = desired_velocity * acceleration_power + state.linear_velocity * (1 - acceleration_power)
    else:
        state.linear_velocity = state.linear_velocity * stopping_power
