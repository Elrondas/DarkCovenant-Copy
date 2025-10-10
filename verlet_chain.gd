extends Line2D
class_name VerletChain

# Physics settings
@export var constrain: float = 5.5
@export var gravity: Vector2 = Vector2(0, 400)
@export var dampening: float = 0.98
@export var startPin: bool = true
@export var endPin: bool = true
@export var rigid_start_segments: int = 3

# Visual settings - Start Sprite
@export_group("Start Sprite (Hand/Chain Start)")
@export var start_sprite_texture: Texture2D
@export var start_sprite_offset: Vector2 = Vector2(0, 0)
@export var start_sprite_scale: Vector2 = Vector2(1, 1)
@export var rotate_start_sprite: bool = false

# Visual settings - End Sprite
@export_group("End Sprite (Harpoon/Hook)")
@export var end_sprite_texture: Texture2D
@export var end_sprite_offset: Vector2 = Vector2(0, 0)
@export var end_sprite_scale: Vector2 = Vector2(1, 1)
@export var rotate_end_sprite: bool = false

# NEW: End marker rotation options
@export_group("End Marker Rotation")
enum EndRotationMode {
	NO_ROTATION,           # Stays upright
	FOLLOW_CHAIN,          # Points along chain direction
	FOLLOW_CHARACTER       # Rotates with character rotation
}
@export var end_rotation_mode: EndRotationMode = EndRotationMode.NO_ROTATION

var pos: PackedVector2Array
var posPrev: PackedVector2Array
var pointCount: int = 0

var anchor_start: Node2D = null
var anchor_end: Node2D = null
var active: bool = false

# Internal markers and sprites
var start_marker: Marker2D = null
var start_sprite: Sprite2D = null
var end_marker: Marker2D = null
var end_sprite: Sprite2D = null

# Reference to character for rotation
var character: Node2D = null

func _ready() -> void:
	top_level = false
	position = Vector2.ZERO
	
	texture_mode = Line2D.LINE_TEXTURE_TILE
	width = 2.0
	default_color = Color.WHITE
	antialiased = true
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	joint_mode = Line2D.LINE_JOINT_ROUND
	z_index = 10
	
	# Get character reference (chain's parent)
	character = get_parent()
	
	# Create start marker
	start_marker = Marker2D.new()
	start_marker.name = "ChainStartMarker"
	add_child(start_marker)
	
	# Create start sprite
	if start_sprite_texture:
		start_sprite = Sprite2D.new()
		start_sprite.name = "StartSprite"
		start_sprite.texture = start_sprite_texture
		start_sprite.offset = start_sprite_offset
		start_sprite.scale = start_sprite_scale
		start_marker.add_child(start_sprite)
		print("Start sprite added to chain")
	
	# Create end marker
	end_marker = Marker2D.new()
	end_marker.name = "ChainEndMarker"
	add_child(end_marker)
	
	# Create end sprite
	if end_sprite_texture:
		end_sprite = Sprite2D.new()
		end_sprite.name = "EndSprite"
		end_sprite.texture = end_sprite_texture
		end_sprite.offset = end_sprite_offset
		end_sprite.scale = end_sprite_scale
		end_marker.add_child(end_sprite)
		print("End sprite added to chain")
	
	print("VerletChain ready with start and end markers")

func setup(start: Node2D, end: Node2D) -> void:
	anchor_start = start
	anchor_end = end
	
	if not anchor_start or not anchor_end:
		push_error("Invalid anchors!")
		return
	
	var distance = anchor_start.global_position.distance_to(anchor_end.global_position)
	pointCount = get_pointCount(distance)
	
	if pointCount < rigid_start_segments + 2:
		rigid_start_segments = max(1, pointCount - 2)
	
	pos.resize(pointCount)
	posPrev.resize(pointCount)
	
	init_position()
	
	# Position markers
	if start_marker:
		start_marker.position = to_local(anchor_start.global_position)
	
	if end_marker:
		end_marker.position = to_local(anchor_end.global_position)
	
	points = pos
	
	active = true
	print("Chain setup: %d points" % pointCount)

func get_pointCount(distance: float) -> int:
	return max(3, int(ceil(distance / constrain)))

func init_position() -> void:
	if not anchor_start or not anchor_end:
		return
	
	var start_local = to_local(anchor_start.global_position)
	var end_local = to_local(anchor_end.global_position)
	
	for i in range(pointCount):
		var t = float(i) / float(pointCount - 1)
		var point = start_local.lerp(end_local, t)
		pos[i] = point
		posPrev[i] = point

func _physics_process(delta: float) -> void:
	if not active:
		return
	
	if not is_instance_valid(anchor_start) or not is_instance_valid(anchor_end):
		return
	
	update_rigid_segments()
	update_points(delta)
	update_constrain()
	update_constrain()
	
	# Pin end AFTER constraints
	update_end_anchor()
	
	# Update markers
	if start_marker and pointCount > 0:
		start_marker.position = pos[0]
		
		if start_sprite and rotate_start_sprite and pointCount >= 2:
			var direction = pos[1] - pos[0]
			start_sprite.rotation = direction.angle()
	
	if end_marker and pointCount > 0:
		end_marker.position = pos[pointCount - 1]
		update_end_marker_rotation()
	
	points = pos

func update_end_marker_rotation() -> void:
	"""Update end marker rotation based on selected mode"""
	if not end_marker:
		return
	
	match end_rotation_mode:
		EndRotationMode.NO_ROTATION:
			# Keep upright (no rotation)
			end_marker.rotation = 0.0
		
		EndRotationMode.FOLLOW_CHAIN:
			# Rotate based on chain direction
			if pointCount >= 2:
				var direction = pos[pointCount - 1] - pos[pointCount - 2]
				end_marker.rotation = direction.angle()
		
		EndRotationMode.FOLLOW_CHARACTER:
			# Rotate to match character's rotation
			if is_instance_valid(character):
				end_marker.rotation = character.rotation
	
	# Apply sprite rotation if enabled (independent of marker rotation)
	if end_sprite and rotate_end_sprite and pointCount >= 2:
		var direction = pos[pointCount - 1] - pos[pointCount - 2]
		end_sprite.rotation = direction.angle() - end_marker.rotation  # Relative to marker

func update_rigid_segments() -> void:
	if pointCount < 2:
		return
	
	var start_local = to_local(anchor_start.global_position)
	var end_local = to_local(anchor_end.global_position)
	
	var direction = (end_local - start_local).normalized()
	
	for i in range(min(rigid_start_segments, pointCount)):
		var segment_pos = start_local + direction * (constrain * i)
		pos[i] = segment_pos
		posPrev[i] = segment_pos

func update_end_anchor() -> void:
	if endPin and pointCount > 0:
		var end_local = to_local(anchor_end.global_position)
		pos[pointCount - 1] = end_local
		posPrev[pointCount - 1] = end_local

func update_points(delta: float) -> void:
	for i in range(rigid_start_segments, pointCount - 1):
		var velocity = (pos[i] - posPrev[i]) * dampening
		
		# Extra damping near end
		if i >= pointCount - 3:
			velocity *= 0.85
		
		posPrev[i] = pos[i]
		pos[i] += velocity + (gravity * delta)

func update_constrain() -> void:
	for i in range(rigid_start_segments - 1, pointCount - 1):
		var distance = pos[i].distance_to(pos[i + 1])
		
		if distance < 0.01:
			continue
		
		var difference = constrain - distance
		var percent = difference / distance
		var vec2 = pos[i + 1] - pos[i]
		
		if i == rigid_start_segments - 1:
			pos[i + 1] += vec2 * percent
		elif i == pointCount - 2:
			pos[i] -= vec2 * percent
		else:
			pos[i] -= vec2 * (percent / 2)
			pos[i + 1] += vec2 * (percent / 2)

func update_chain_length(new_length: float) -> void:
	if not is_instance_valid(anchor_start) or not is_instance_valid(anchor_end):
		return
	
	var new_point_count = get_pointCount(new_length)
	
	if new_point_count != pointCount:
		pointCount = new_point_count
		
		if rigid_start_segments >= pointCount - 1:
			rigid_start_segments = max(1, pointCount - 2)
		
		pos.resize(pointCount)
		posPrev.resize(pointCount)
		init_position()

func get_start_marker() -> Marker2D:
	return start_marker

func get_end_marker() -> Marker2D:
	return end_marker

func get_start_sprite() -> Sprite2D:
	return start_sprite

func get_end_sprite() -> Sprite2D:
	return end_sprite

func deactivate() -> void:
	active = false
	clear_points()
