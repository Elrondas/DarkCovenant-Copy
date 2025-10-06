extends Node2D

class_name VerletChain

@export var max_chain_length: float = 400.0
@export var segment_length: float = 1.5  # Smaller segments for smoother curves
@export var gravity: Vector2 = Vector2(0, 500)
@export var dampening: float = 0.98  # More dampening for smoother motion
@export var constrain_iterations: int = 60  # More iterations for tighter constraints

var _follow_node: Node2D = null
var _anchor_point: Node2D = null
var _line_2d: Line2D = null

var points: PackedVector2Array
var prev_points: PackedVector2Array
var point_count: int

var is_active: bool = true
var target_length: float
var current_length: float

func init(follow_node: Node2D, anchor_point: Node2D, line_2d: Line2D):
	self._follow_node = follow_node
	self._anchor_point = anchor_point
	self._line_2d = line_2d

	if not is_instance_valid(_follow_node) or not is_instance_valid(_anchor_point) or not is_instance_valid(_line_2d):
		print("Error en Chain.init: uno o más nodos de referencia no son válidos.")
		return

	# Make Line2D ignore parent transforms so it stays in world space
	_line_2d.top_level = true
	_line_2d.global_position = Vector2.ZERO
	_line_2d.global_rotation = 0

	target_length = max_chain_length
	current_length = target_length
	
	_init_chain()

func _init_chain():
	point_count = get_pointCount(target_length)
	resize_arrays()
	init_position()

func get_pointCount(distance: float) -> int:
	return max(2, int(ceil(distance / segment_length)))

func resize_arrays():
	points.resize(point_count)
	prev_points.resize(point_count)

func init_position() -> void:
	var start_pos = _follow_node.global_position
	var end_pos = _anchor_point.global_position
	
	for i in range(point_count):
		var t = float(i) / (point_count - 1.0)
		points[i] = start_pos.lerp(end_pos, t)
		prev_points[i] = points[i]
	
	_line_2d.points = points

func set_chain_length(new_length: float):
	target_length = clamp(new_length, 0.0, max_chain_length)

func activate():
	is_active = true
	target_length = _follow_node.global_position.distance_to(_anchor_point.global_position)
	_init_chain()

func deactivate():
	is_active = false
	target_length = 0.0

func _physics_process(delta):
	if not is_active or not is_instance_valid(_follow_node) or not is_instance_valid(_anchor_point):
		return
	
	current_length = target_length

	var old_point_count = point_count
	var new_point_count = get_pointCount(current_length)

	if new_point_count != old_point_count:
		points.resize(new_point_count)
		prev_points.resize(new_point_count)
		point_count = new_point_count

	if point_count < 2:
		return

	# Step 1: Completely lock both endpoints by syncing current and previous positions
	var anchor_pos = _anchor_point.global_position
	var follow_pos = _follow_node.global_position
	
	points[point_count - 1] = anchor_pos
	prev_points[point_count - 1] = anchor_pos
	points[0] = follow_pos
	prev_points[0] = follow_pos

	# Step 2: Verlet Integration (skip first and last point - they're fixed)
	for i in range(1, point_count - 1):
		var temp = points[i]
		var velocity = (points[i] - prev_points[i]) * dampening
		points[i] += velocity + gravity * delta * delta
		prev_points[i] = temp
	
	# Re-lock both endpoints immediately after integration
	points[point_count - 1] = anchor_pos
	prev_points[point_count - 1] = anchor_pos
	points[0] = follow_pos
	prev_points[0] = follow_pos

	# Step 3: Apply distance constraints
	var actual_segment_length = current_length / (point_count - 1.0)
	
	for _iteration in range(constrain_iterations):
		# Re-pin the endpoints at the start of each constraint iteration
		points[0] = _follow_node.global_position
		points[point_count - 1] = _anchor_point.global_position
		
		# Apply constraints to all segments
		for j in range(point_count - 1):
			var p1 = points[j]
			var p2 = points[j + 1]
			var distance = p1.distance_to(p2)
			
			if distance == 0:
				continue
			
			var difference = (distance - actual_segment_length) / distance
			var translate = (p1 - p2) * 0.5 * difference
			
			# Move both points towards each other (except the fixed endpoints)
			if j > 0:  # Don't move the first point (follow node)
				points[j] -= translate
			if j < point_count - 2:  # Don't move the last point (anchor)
				points[j + 1] += translate
		
		# Re-pin after each constraint pass to eliminate any accumulated error
		points[0] = _follow_node.global_position
		points[point_count - 1] = _anchor_point.global_position
	
	# Step 3: Final position fix (ensure endpoints are absolutely locked)
	points[0] = _follow_node.global_position
	points[point_count - 1] = _anchor_point.global_position
	
	# Also update prev_points to prevent velocity buildup on fixed points
	prev_points[0] = points[0]
	prev_points[point_count - 1] = points[point_count - 1]

	# Step 5: Update visual representation in global space
	# Since Line2D is now top_level, we can use global coordinates directly
	_line_2d.points = points
