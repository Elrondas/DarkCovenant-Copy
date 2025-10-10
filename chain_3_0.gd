extends Node2D

@export var ropeLength: float = 20
@export var constrain: float = 5.5
@export var gravity: Vector2 = Vector2(0, 980)
@export var dampening: float = 0.97  # ← Slightly more damping for smoothness
@export var startPin: bool = true
@export var endPin: bool = true
@export var iterations: int = 6  # ← Balanced iterations

@onready var line2D = $Line2D

var pos: PackedVector2Array
var posPrev: PackedVector2Array
var pointCount: int

var start_point: Node2D
var end_point: Node2D
var is_active: bool = false

func init(start: Node2D, end: Node2D, line: Line2D) -> void:
	start_point = start
	end_point = end
	line2D = line
	
	var distance = start.global_position.distance_to(end.global_position)
	ropeLength = distance
	pointCount = get_pointCount(ropeLength)
	
	resize_arrays()
	init_position()
	
	is_active = true

func activate() -> void:
	is_active = true

func deactivate() -> void:
	is_active = false

func get_pointCount(distance: float) -> int:
	return max(2, int(ceil(distance / constrain)))

func resize_arrays() -> void:
	pos.resize(pointCount)
	posPrev.resize(pointCount)

func init_position() -> void:
	var start_pos = start_point.global_position
	var end_pos = end_point.global_position
	
	for i in range(pointCount):
		var t = float(i) / float(pointCount - 1)
		var point_pos = start_pos.lerp(end_pos, t)
		pos[i] = point_pos
		posPrev[i] = point_pos

func set_chain_length(new_length: float) -> void:
	if abs(new_length - ropeLength) > 1.0:
		ropeLength = new_length
		var new_point_count = get_pointCount(ropeLength)
		
		if new_point_count != pointCount:
			pointCount = new_point_count
			resize_arrays()
			init_position()

# This is called manually by the hook state AFTER character moves
func manual_physics_update(delta: float) -> void:
	if not is_active:
		return
	
	# Lock anchor points to their exact positions
	lock_anchor_points()
	
	# Simulate physics for middle points
	update_points(delta)
	
	# Solve constraints multiple times
	for i in range(iterations):
		update_constrain()
		# Re-lock anchors after each constraint pass
		lock_anchor_points()
	
	# Update visual
	update_line2d()

# Keep this for backward compatibility but make it call manual_physics_update
func _physics_process(delta: float) -> void:
	# This will be disabled by the hook state, but keeping it here
	# in case chain is used elsewhere
	manual_physics_update(delta)

func lock_anchor_points() -> void:
	"""Lock both anchor points to prevent ANY movement"""
	if startPin and is_instance_valid(start_point):
		var start_pos = start_point.global_position
		pos[0] = start_pos
		posPrev[0] = start_pos
	
	if endPin and is_instance_valid(end_point):
		var end_pos = end_point.global_position
		var last_idx = pointCount - 1
		pos[last_idx] = end_pos
		posPrev[last_idx] = end_pos

func update_points(delta: float) -> void:
	for i in range(pointCount):
		# Skip anchor points completely
		if (i == 0 and startPin) or (i == pointCount - 1 and endPin):
			continue
		
		# Verlet integration
		var velocity = (pos[i] - posPrev[i]) * dampening
		posPrev[i] = pos[i]
		pos[i] += velocity + (gravity * delta * delta)

func update_constrain() -> void:
	for i in range(pointCount - 1):
		var distance = pos[i].distance_to(pos[i + 1])
		var difference = constrain - distance
		
		if abs(difference) < 0.01:
			continue
		
		var percent = difference / distance
		var offset = (pos[i + 1] - pos[i]) * percent
		
		# First segment
		if i == 0:
			if startPin:
				# First point locked, move only second point
				pos[i + 1] += offset
			else:
				pos[i] -= offset * 0.5
				pos[i + 1] += offset * 0.5
		# Last segment
		elif i == pointCount - 2:
			if endPin:
				# Last point locked, move only second-to-last
				pos[i] -= offset
			else:
				pos[i] -= offset * 0.5
				pos[i + 1] += offset * 0.5
		# Middle segments
		else:
			pos[i] -= offset * 0.5
			pos[i + 1] += offset * 0.5

func update_line2d() -> void:
	if line2D:
		var local_points = PackedVector2Array()
		local_points.resize(pointCount)
		
		for i in range(pointCount):
			local_points[i] = to_local(pos[i])
		
		line2D.points = local_points

func get_chain_points() -> PackedVector2Array:
	return pos
