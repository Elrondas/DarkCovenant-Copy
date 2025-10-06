extends Sprite2D

func interpolate(length, duration = 1):
	var tween_offset = get_tree().create_tween()
	var tween_rect_h = get_tree().create_tween()
	
	tween_offset.tween_property(self,"offset",to_local(Vector2(0,length/2.0)),duration)
	tween_rect_h.tween_property(self,"region_rect",Rect2(0,0,16,length),duration)

func reverse_interpolate():
	interpolate(0,0.75)
