class_name FortificationPositionComponent
extends Node2D

@export var fortification_positions: int = 2
var position_instance = preload("res://fortification_position.tscn")
@onready var path: PathFollow2D = $Path2D/PathFollow2D

var faction: Faction:
    get:
        return get_parent().faction

# These should all be FortificationPositions but the type system can't enforce it.
@onready var positions: Array = self.get_children().filter(func(c): return is_instance_of(c, FortificationPosition))
# var assigned_dudes: Array[Dude]

func _ready() -> void:
    for i in range(fortification_positions):
        path.progress_ratio = i as float / (fortification_positions - 1)
        var pos = position_instance.instantiate()
        add_child(pos)
        pos.position = path.position
        positions.append(pos)
        print("{0} created child #{1} at {2}".format([self.name, i, path.position]))
