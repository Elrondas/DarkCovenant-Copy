extends Node2D

@export var ropeLength: float = 20
@export var constrain: float = 5.5  # distance between points
@export var gravity: Vector2 = Vector2(0, 980)  # Match game gravity
@export var dampening: float = 0.98  # Slight damping for stability
@export var startPin: bool = true
@export var endPin: bool = true
@export var iterations: int = 3  # Constraint solve iterations

@onready var line2D = $Line2D

var pos: PackedVector2Array
var posPrev: PackedVector2Array
var pointCount: int

var start_point: Node2D  # Reference to HookStart
var end_point: Node2D    # Reference to hook point
var is_active: bool = false

func init(start: Node2D, end: Node2D, line: Line2D) -> void:
	start_point = start
	end_point = end
	line2D = line
	
	# Calculate rope length and point count
	var distance = start.global_position.distance_to(end.global_position)
	ropeLength = distance
	pointCount = get_pointCount(ropeLength)
	
	# Setup arrays
	resize_arrays()
	init_position()
	
	is_active = true

func activate() -> void:
	is_active = true

func deactivate() -> void:
	is_active = false

func get_pointCount(distance: float) -> int:
	return max(2, int(ceil(distance / constrain)))  # Minimum 2 points

func resize_arrays() -> void:
	pos.resize(pointCount)
	posPrev.resize(pointCount)

func init_position() -> void:
	# Initialize chain from start to end in a straight line
	var start_pos = start_point.global_position
	var end_pos = end_point.global_position
	
	for i in range(pointCount):
		var t = float(i) / float(pointCount - 1)
		var point_pos = start_pos.lerp(end_pos, t)
		pos[i] = point_pos
		posPrev[i] = point_pos

func set_chain_length(new_length: float) -> void:
	if new_length != ropeLength:
		ropeLength = new_length
		var new_point_count = get_pointCount(ropeLength)
		
		if new_point_count != pointCount:
			pointCount = new_point_count
			resize_arrays()
			init_position()

# CRITICAL: Use _physics_process for smooth physics
func _physics_process(delta: float) -> void:
	if not is_active:
		return
	
	# Update pinned points to follow their anchors
	update_pinned_points()
	
	# Simulate physics
	update_points(delta)
	
	# Solve constraints multiple times for stability
	for i in range(iterations):
		update_constrain()
	
	# Update visual representation
	update_line2d()

func update_pinned_points() -> void:
	if startPin and start_point:
		pos[0] = start_point.global_position
		posPrev[0] = start_point.global_position
	
	if endPin and end_point:
		pos[pointCount - 1] = end_point.global_position
		posPrev[pointCount - 1] = end_point.global_position

func update_points(delta: float) -> void:
	for i in range(pointCount):
		# Skip pinned points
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
		
		if abs(difference) < 0.01:  # Skip if close enough
			continue
		
		var percent = difference / distance
		var offset = (pos[i + 1] - pos[i]) * percent
		
		# First point
		if i == 0:
			if startPin:
				pos[i + 1] += offset
			else:
				pos[i] -= offset * 0.5
				pos[i + 1] += offset * 0.5
		# Last point
		elif i == pointCount - 2:
			if endPin:
				pos[i] -= offset
			else:
				pos[i] -= offset * 0.5
				pos[i + 1] += offset * 0.5
		# Middle points
		else:
			pos[i] -= offset * 0.5
			pos[i + 1] += offset * 0.5

func update_line2d() -> void:
	if line2D:
		# Convert global positions to local for Line2D
		var local_points = PackedVector2Array()
		local_points.resize(pointCount)
		
		for i in range(pointCount):
			local_points[i] = to_local(pos[i])
		
		line2D.points = local_points

func get_chain_points() -> PackedVector2Array:
	return pos
