extends CharacterBody2D

@export var move_speed: float = 120.0
@export var target_path: NodePath = ^"../Player"

var target: Node2D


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
	move_and_slide()
