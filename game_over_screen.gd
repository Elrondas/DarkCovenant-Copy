extends Control

@export var animPlayer : AnimationPlayer;
#signal

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	visible=false;
	SignalBus.connect("PLAYER_DEATH",on_player_death)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func resume():
	animPlayer.play_backwards("GameOverFade")
	get_tree().paused=false;
	visible=false

func pause():
	animPlayer.play("GameOverFade")
	get_tree().paused=true
	visible=true
	

func testPause():
	if Input.is_action_just_pressed("pause") and get_tree().paused == false:
		pause();
	elif Input.is_action_just_pressed("pause") and get_tree().paused == true:
		resume();


func _on_retry_pressed() -> void:
	get_tree().paused = false;
	get_tree().reload_current_scene();
	


func _on_quit_pressed() -> void:
	get_tree().quit()

func on_player_death():
	pause();
