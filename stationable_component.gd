class_name StationableComponent
extends Node

signal changed_station(old_station, new_station)

@export var assigned_station: Node2D:
    set(v):
        changed_station.emit(assigned_station, v)
        assigned_station = v


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
    pass

func unassign() -> void:
    self.assigned_station = null