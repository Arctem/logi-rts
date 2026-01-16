class_name Squad
extends Node2D

signal target_changed(new_value)
# signal enemy_spotted

@export var faction: Faction:
    set(v):
        faction = v
        $FactionMembershipComponent.faction = v
@export var depot: SupplyDepot
@export var assigned_station: Node2D:
    set(v):
        assigned_station = v
        $StationableComponent.assigned_station = v
        print("Assigned to {0} with my {1} assigned to {2}".format([assigned_station, $StationableComponent, $StationableComponent.assigned_station]))

var members: Array[Dude]

var battle_line_width = 100
var battle_line_depth = 20

@onready var battle_line = $BattleLine/BattleLinePath/PathFollow2D

func _ready() -> void:
    pass

func _physics_process(delta: float) -> void:
    pass

func _on_target_change_timer_timeout() -> void:
    if assigned_station && assigned_station.position != self.position:
        self.position = assigned_station.position
        target_changed.emit(position)

func get_battle_line_position(offset: float) -> Vector2:
    battle_line.progress = offset
    return battle_line.global_position

func is_on_battle_line(node: Node2D) -> bool:
    return $BattleLine.overlaps_body(node)

func distance_to_battle_line(point: Vector2) -> float:
    return (self.get_closest_point_on_battle_line(point) - point).length()

func get_closest_point_on_battle_line(point: Vector2) -> Vector2:
    var local_point = self.to_local(point)
    var closest_point = self.to_global($BattleLine/BattleLinePath.curve.get_closest_point(point))
    return closest_point

func get_closest_offset_on_battle_line(point: Vector2) -> float:
    var local_point = self.to_local(point)
    var closest_offset = $BattleLine/BattleLinePath.curve.get_closest_offset(local_point)
    var equivalent_point = get_battle_line_position(closest_offset)
    return closest_offset

func register_member(applicant: Dude) -> bool:
    if applicant in self.members:
        return true
    else:
        self.members.append(applicant)
        return true

func unregister_member(miscreant: Dude) -> bool:
    var index = self.members.find(miscreant)
    if index == -1:
        return false
    self.members.remove_at(index)
    return true
