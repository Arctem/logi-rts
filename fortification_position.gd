class_name FortificationPosition
extends Area2D

var faction: Faction:
    get:
        return get_parent().faction

func is_occupied() -> bool:
    return self.get_overlapping_bodies().any(func(b): return is_instance_of(b, Dude))

func is_occupied_by(...test_list) -> bool:
    return self.get_overlapping_bodies().any(func(b): return is_instance_of(b, Dude) and b in test_list)

func is_occupied_by_other(...ignore_list) -> bool:
    return self.get_overlapping_bodies().any(func(b): return is_instance_of(b, Dude) and not b in ignore_list)
