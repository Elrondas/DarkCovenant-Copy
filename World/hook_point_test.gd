extends Node2D
class_name HookPointNode

@onready var detection_area: Area2D = $DetectionArea
@onready var sprite: Sprite2D = $Sprite2D
@onready var chain_anchor: Marker2D = $ChainAnchor
@onready var anim_player: AnimationPlayer = $AnimationPlayer if has_node("AnimationPlayer") else null

var is_hooked: bool = false:
	set(value):
		is_hooked = value
		_update_visuals()

var selected: bool = false:
	set(value):
		selected = value
		_update_visuals()

func _ready() -> void:
	# CRITICAL: Make chain anchor independent of parent transforms
	if chain_anchor:
		# Store the intended global position
		var anchor_global_pos = chain_anchor.global_position
		# Make it top-level (ignores parent transforms)
		chain_anchor.top_level = false
		# Restore the global position
		chain_anchor.global_position = anchor_global_pos
	
	# Ensure detection area has reference back to this node
	if detection_area:
		detection_area.set_meta("hook_point_root", self)

func get_chain_anchor_position() -> Vector2:
	"""Returns the global position where chain should attach"""
	if chain_anchor:
		return chain_anchor.global_position
	else:
		return global_position

func _update_visuals() -> void:
	"""Update sprite/animation based on state"""
	if not anim_player:
		return
	
	if is_hooked:
		anim_player.play("hooked")
	elif selected:
		anim_player.play("selected")
	else:
		anim_player.play("idle")
