extends Node2D

@onready var timer: Timer = $Timer
@onready var marker_2d: Marker2D = $Marker2D
@export var enemyScene : PackedScene;
@onready var area_2d: Area2D = $Marker2D/Area2D

@export var distanceSensitive : bool

var spawnPoints = []

var active : bool = false;

func _ready() -> void:
	for i in get_children():
		if i is Marker2D:
			spawnPoints.append(i)
			

func _process(delta: float) -> void:
	#if distanceSensitive:
	pass


func _on_timer_timeout() -> void:
	if active or !distanceSensitive:
		var enemy = enemyScene.instantiate()
		enemy.global_position = spawnPoints.pick_random().global_position;
		get_tree().get_root().add_child(enemy)




func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		active = true;


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		active = false;
