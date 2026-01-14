class_name Squad
extends Node2D

signal target_changed(new_value)
signal enemy_spotted

@export var faction: Faction
@export var depot: SupplyDepot
var members: Array[Dude]

var battle_line_width = 100
var battle_line_depth = 20

@onready var battle_line = $BattleLine/BattleLinePath/PathFollow2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    pass

# Called every physics frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
    var detected_entities = $DetectionArea.get_overlapping_bodies()
    var enemy_locations: Array[Vector2] = []
    for entity in detected_entities:
        if entity is Dude && entity.faction != self.faction:
            enemy_locations.append(entity.position)
    if enemy_locations.is_empty():
        self.rotation = self.faction.default_direction.angle()
    else:
        var avg_position = enemy_locations.reduce(func (a, b): return a + b, Vector2.ZERO)
        avg_position /= enemy_locations.size()
        var candidate_angle = self.position.angle_to_point(avg_position)
        if abs(candidate_angle - self.rotation) > deg_to_rad(15):
            look_at(avg_position)

func _on_target_change_timer_timeout() -> void:
    #position = Vector2(randf_range(300, 900), randf_range(100, 550))
    var strength_difference = allies_within_range().size() - enemies_within_range().size()
    #var new_pos = position + self.faction.default_direction * 10 * strength_difference
    var new_pos = position + Vector2.RIGHT.rotated(self.rotation) * 10 * strength_difference
    print("Strength {0} resulted in moving from {1} to {2}".format([strength_difference, position, new_pos]))
    self.position = new_pos
    target_changed.emit(position)

func enemies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func (body): return body is Dude and body.faction != self.faction and body.is_combat_ready()))
    return out

func allies_within_range() -> Array[Dude]:
    var out: Array[Dude]
    out.assign($DetectionArea.get_overlapping_bodies().filter(func (body): return body is Dude and body.faction == self.faction and body.is_combat_ready()))
    return out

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


func _on_detection_area_body_entered(body: Node2D) -> void:
    if body is Dude:
        if body.faction != self.faction:
            enemy_spotted.emit()


func _on_battle_line_body_entered(body: Node2D) -> void:
    return
    if body is Dude:
        if body.faction == self.faction:
            if $TargetChangeTimer.is_stopped():
                var line_contents = $BattleLine.get_overlapping_bodies()
                var squad_count = line_contents.filter(func (x): return x is Dude && x.faction == self.faction && x.is_combat_ready()   ).size()
                if squad_count > self.members.filter(func (d): return d.is_combat_ready()).size() * 0.75:
                    print("Starting timer because {0} of {1} members are present.".format([squad_count, self.members.filter(func (d): return d.is_combat_ready()).size()]))
                    $TargetChangeTimer.start()
