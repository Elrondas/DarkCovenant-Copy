extends Node2D
class_name Level


@onready var player_spawn_point: Marker2D = $PlayerSpawnPoint

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	AudioManager.create_audio(self,SoundEffect.SOUND_EFFECT_TYPE.LEVEL_1_MUSIC)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func get_player_spawn_position() -> Vector2:
	if player_spawn_point:
		return player_spawn_point.global_position
	else:
		return Vector2(36, 243)
