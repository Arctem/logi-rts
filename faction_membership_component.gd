class_name FactionMembershipComponent
extends Node

signal changed_faction(old_faction, new_faction)

@export var faction: Faction:
    set(v):
        changed_faction.emit(faction, v)
        faction = v

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
    pass
