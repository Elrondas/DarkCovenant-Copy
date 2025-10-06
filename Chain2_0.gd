extends Node2D


@export var ropeLength : float = 20
@export var constrain : float = 5.5	# distance between points
@export var gravity : Vector2 = Vector2(0,10)
@export var dampening : float = 1
@export var startPin : bool = true
@export var endPin : bool = true

@onready var line2D: = $Line2D

@onready var pos: PackedVector2Array
@onready var posPrev: PackedVector2Array
var pointCount: int
var velocity : Vector2
#func _ready()->void:
	#pointCount = get_pointCount(ropeLength)
	#resize_arrays()
	#init_position()

func get_pointCount(distance: float)->int:
	return int(ceil(distance / constrain))

func resize_arrays():
	pos.resize(pointCount)
	posPrev.resize(pointCount)

func init_position()->void:
	for i in range(pointCount):
		pos[i] = position + Vector2(constrain *i, 0)
		posPrev[i] = position + Vector2(constrain *i, 0)
	position = to_local(Vector2.ZERO)


func active(delta) -> void:
	#update_points(delta)
	#update_constrain()
	return

func _process(delta)->void:
	#pointCount = get_pointCount(ropeLength)
	#update_last_point(delta)
	update_points(delta)
	#update_constrain()
	
	update_constrain()	#Repeat to get tighter rope
	#update_constrain()
	#update_constrain()
	#update_constrain()
	#update_constrain()
	#update_constrain()
	#update_constrain()
	#update_constrain()
	#update_constrain()
	
	# Send positions to Line2D for drawing
	line2D.points = pos

func set_start(p:Vector2)->void:
	pos[0] = to_local(p)
	posPrev[0] = to_local(p)

func set_last(p:Vector2)->void:
	pos[pointCount-1] = p
	posPrev[pointCount-1] = p

func update_points(delta)->void:
	for i in range (pointCount):
		# not first and last || first if not pinned || last if not pinned
			if (i!=0 && i!=pointCount-1) || (i==0 && !startPin) || (i==pointCount-1 && !endPin):
				velocity = (pos[i]-posPrev[i]) * dampening
				posPrev[i] = pos[i]
				pos[i] += velocity + (gravity * delta)


func update_last_point(delta):
	var i = pointCount-1
	velocity = (pos[i]-posPrev[i]) * dampening
	posPrev[i] = pos[i]
	pos[i] += velocity + (gravity * delta)


func update_constrain()->void:
	for i in range(pointCount):
		if i == pointCount-1:
			return
		var distance = pos[i].distance_to(pos[i+1])
		var difference = constrain - distance
		var percent = difference / distance
		var vec2 = pos[i+1] - pos[i]
		
		# if first point
		if i == 0:
			if startPin:
				pos[i+1] += vec2 * percent
			else:
				pos[i] -= vec2 * (percent/2)
				pos[i+1] += vec2 * (percent/2)
		# if last point, skip because no more points after it
		elif i == pointCount-1:
			pass
		# all the rest
		else:
			if i+1 == pointCount-1 && endPin:
				pos[i] -= vec2 * percent
			else:
				pos[i] -= vec2 * (percent/2)
				pos[i+1] += vec2 * (percent/2)
