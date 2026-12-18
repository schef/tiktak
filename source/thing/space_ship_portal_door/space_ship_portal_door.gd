extends Thing

signal opening_motion_changed(active: bool)

const ANIM := {
	HIDDEN = "hidden",
	OPENING = "opening",
	OPENED = "opened"
}

func _ready():
	super._ready()

func _notify_opening_motion(active: bool) -> void:
	opening_motion_changed.emit(active)

func thidden():
	description = "A stranged closed door!"
	visible = false
	animation.play(ANIM.HIDDEN)

func topening():
	description = "A stranged opening door!"
	visible = true
	animation.play(ANIM.OPENING)

func topened():
	description = "A strange opened door!"
	visible = true
	animation.play(ANIM.OPENED)
	sound.stop()
