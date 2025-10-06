extends Control

@export var animPlayer : AnimationPlayer;

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animPlayer.play("RESET")
	visible=false
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	testPause()

func resume():
	animPlayer.play_backwards("MenuFade")
	get_tree().paused=false;
	visible=false

func pause():
	animPlayer.play("MenuFade")
	get_tree().paused=true
	visible=true
	

func testPause():
	if Input.is_action_just_pressed("pause") and get_tree().paused == false:
		pause();
	elif Input.is_action_just_pressed("pause") and get_tree().paused == true:
		resume();


func _on_resume_pressed() -> void:
	resume()
	


func _on_restart_pressed() -> void:
	get_tree().paused=false;
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().quit()
