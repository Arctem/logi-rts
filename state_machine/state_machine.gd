class_name StateMachine
extends Node

signal changed_state(old_state, new_state)

var states: Array[Callable]
var state: Callable

func add(...s: Array):
    states.append_array(s)

func set_initial_state(s: Callable):
    self.state = s

func update(delta: float) -> void:
    if state == null and !states.is_empty():
        state = states[0]
    state.call_deferred(delta)

func change_state(s: Callable) -> void:
    if s == state:
        return
    var old = state
    state = s
    changed_state.emit(old, state)
    # print("State machine changed from ", old, " to ", state)