class_name SphereTable
extends Thing

const ANIM := {
	HIDDEN = "hidden",
	LIFTING = "lifting",
	LOOP = "loop",
	MATERIALIZING = "materializing",
	TABLE = "table",
}

const TABLE_WITH_GLASSES = preload("res://source/thing/sphere_table/table_glasses.png")
const EMPTY_TABLE = preload("res://source/thing/sphere_table/table_empty.png")

func _ready():
	super._ready()

func thidden():
	visible = false
	$Sprite2D.show()
	$TableSprite.hide()
	$GlassesSprite.hide()
	animation.play(ANIM.HIDDEN)

func tlifting():
	description = "Sphere show yourself"
	visible = true
	animation.play(ANIM.LIFTING)
	sound.play()

func tloop():
	description = "Sphere"
	visible = true
	animation.play(ANIM.LOOP)
	sound.stop()

func materialize_glasses() -> void:
	description = "Glasses appearing"
	$Sprite2D.hide()
	$TableSprite.texture = EMPTY_TABLE
	$TableSprite.frame = 0
	$TableSprite.show()
	$GlassesSprite.show()
	animation.play(ANIM.MATERIALIZING)

func show_glasses() -> void:
	description = "Glasses"
	$GlassesSprite.hide()
	$TableSprite.texture = TABLE_WITH_GLASSES
	animation.play(ANIM.TABLE)

func collect_glasses() -> void:
	description = "Empty table"
	$TableSprite.texture = EMPTY_TABLE
