extends Node2D

class_name ChainRaycast

@onready var _line_2d: Line2D = $Line2D # Obtenemos el nodo hijo

var _follow_node: Node2D = null
var _anchor_point: Node2D = null

var is_active: bool = false

func init(follow_node: Node2D, anchor_point: Node2D):
	self._follow_node = follow_node
	self._anchor_point = anchor_point

	if not is_instance_valid(_follow_node) or not is_instance_valid(_anchor_point):
		print("Error en ChainRaycast.init: uno o más nodos de referencia no son válidos.")
		return

func activate():
	is_active = true

func deactivate():
	is_active = false
	if is_instance_valid(_line_2d):
		_line_2d.clear_points()

func _process(delta):
	if is_active and is_instance_valid(_line_2d) and is_instance_valid(_follow_node) and is_instance_valid(_anchor_point):
		# Como la cadena es el padre de la línea, las posiciones
		# globales ya se manejan correctamente por el sistema de coordenadas.
		var local_points = PackedVector2Array()
		local_points.append(to_local(_follow_node.global_position))
		local_points.append(to_local(_anchor_point.global_position))
		_line_2d.points = local_points
	else:
		if is_instance_valid(_line_2d):
			_line_2d.clear_points()
