class_name CanFortifyComponent
extends Area2D

@export var same_faction_only: bool = true
var faction: Faction:
    get:
        return get_parent().faction

func get_nearest_empty_fortification_position() -> FortificationPosition:
    var candidates = self.get_overlapping_areas().filter(
        func(b):
            return is_instance_of(b, FortificationPosition) and !b.is_occupied_by_other(get_parent()) and \
                (!same_faction_only or faction == b.faction)
    )
    if candidates.is_empty():
        return null
    return candidates.reduce(func(a, b): return a if global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position) else b)
