@icon("res://supplies.png")
class_name SupplyDepot
extends StaticBody2D

@export var faction: Faction
@export var capacity = 100
@export var food = 20
@export var ammo = 20

const SUPPLY_RATE = 100

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
    pass

func _physics_process(delta: float) -> void:
    var supply_recipients = $"Supply Radius".get_overlapping_bodies()
    for recipient in supply_recipients:
        if recipient is Dude && recipient.faction == self.faction:
            recipient.hunger -= delta * SUPPLY_RATE
            recipient.heal(self)
