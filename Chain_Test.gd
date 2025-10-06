extends Line2D
var Start = Vector2.ZERO
var End = Vector2.ZERO
#@export var textures : Texture2D:
	#set(value):
		#texture = value
		#queue_redraw()

func _draw() -> void:
	draw_texture(texture,Start-End)


func process(delta):
	points = [End,Start]


func setLine(start:Vector2,end:Vector2):
	Start = start
	End = end
