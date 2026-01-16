class_name PathfindComponent
extends Node2D

@export var desired_velocity_component: DesiredVelocityComponent
var target: Vector2:
    set(v):
        target = v
        $NavigationAgent2D.target_position = v

@onready var parent: Node2D = get_parent()

func _ready():
    $NavigationAgent2D.max_speed = desired_velocity_component.max_speed

func follow_path() -> void:
    if $NavigationAgent2D.is_navigation_finished():
        desired_velocity_component.desired_velocity = Vector2.ZERO
        return
    var next_waypoint = $NavigationAgent2D.get_next_path_position()
    desired_velocity_component.desired_direction = parent.position.angle_to_point(next_waypoint)
