extends Sprite2D

#@onready var animation_player: AnimationPlayer = $AnimationPlayer
#
#var hooked : bool = false;
#
#func _process(delta: float) -> void:
	#if hooked:
		#animation_player.play("Hooked")
	#else:
		#animation_player.play("idle")
