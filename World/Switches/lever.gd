extends Node2D
@onready var lever: Node2D = $"."
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var area_2d: Area2D = $Area2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@export var state = 0
@export var mechanism : Node2D
@export var used : bool = false
@onready var interactable: Area2D = $Interactable

signal interact

func _ready() -> void:
	interactable.interact = _on_interact

func _process(delta: float) -> void:
	pass


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "pull" and mechanism != null:
		mechanism.activate()

#func activate():
		SignalBus.LEVER_DIRECTION.emit(sprite_2d.flip_h)
		#if state == 0:
			#state = 1
			#used = true
			#animation_player.play("pull")
		#else:
			#null

func _on_interact():
	if state == 0:
		state = 1
		SignalBus.INTERACT.emit(lever.global_position)
		interactable.isInteractable = false
		animation_player.play("pull")
	else:
		null
	#print("interactuaste")
