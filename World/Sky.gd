extends ParallaxLayer
var offset_x = 0;
@onready var robert = $"../../../../Robert"

func _physics_process(delta):
	set_motion_offset(Vector2(offset_x,0));
	offset_x -= 0.1;
	
	#if robert.global_position.y < 123:
		#set_motion_scale(Vector2(0,0));
	#else:
		#set_motion_scale(Vector2(0,1));
