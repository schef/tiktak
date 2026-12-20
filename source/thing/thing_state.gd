extends Node

var first_level = {
	"door_opened": false,
}

var glasses_owned := false
var glasses_worn := false
var play_arrival := false

func reset() -> void:
	play_arrival = false
	first_level["door_opened"] = false
	glasses_owned = false
	glasses_worn = false
