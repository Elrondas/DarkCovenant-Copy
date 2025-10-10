extends Node

var current_camera_zone : int = 0;

@export var level_camera : PhantomCamera2D;
@export var boss_camera : PhantomCamera2D;
@export var underground_camera : PhantomCamera2D



func update_current_zone(body,zoneA,zoneB):
	if body.is_in_group("player"):
		
		match current_camera_zone:
			
			zoneA:
				current_camera_zone = zoneB
			
			zoneB:
				current_camera_zone = zoneA
	update_camera()


func update_camera() -> void:
	var cameras = [level_camera, boss_camera, underground_camera]
	
	for camera in cameras :
		if camera != null:
			camera.priority = 0
	
	match current_camera_zone:
		0:
			level_camera.priority = 1
		1:
			boss_camera.priority = 1
	pass

func _on_area_2d_body_entered(body):
	update_current_zone(body,0,1)
