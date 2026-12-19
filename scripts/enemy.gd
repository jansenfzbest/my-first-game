extends CharacterBody2D

signal defeated(score_value: int)

@export var move_speed: float = 120.0
@export var target_path: NodePath = ^"../Player"
@export var score_value: int = 10

var target: Node2D
var _is_defeated: bool = false

@onready var _visual: Node2D = $Visual


func _ready() -> void:
	target = get_node_or_null(target_path) as Node2D


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target):
		velocity = Vector2.ZERO
		return

	var offset := target.global_position - global_position
	if offset.length_squared() <= 0.000001:
		velocity = Vector2.ZERO
		return

	velocity = offset.normalized() * move_speed
	_visual.rotation = velocity.angle()
	move_and_slide()


func defeat() -> void:
	if _is_defeated:
		return

	_is_defeated = true
	defeated.emit(score_value)
	queue_free()
