extends Node2D

@onready var camera: Camera2D = $Camera2D
@onready var ui_layer: CanvasLayer = $CanvasLayer
@onready var level_container: Node2D = $Level

const PLAYER_SCENE = preload("res://Player/Player.tscn")

var current_level: Level = null
var player: CharacterBody2D = null

func _ready():
	# IMPORTANT: Check if player already exists in scene
	var existing_player = get_node_or_null("Robert")
	if existing_player:
		print("Removing existing player from scene")
		existing_player.queue_free()
	
	# Get the instanced level
	#current_level = level_container.get_child(0) as Level
	
	if current_level:
		print("Level found: ", current_level.name)
		# Wait one frame for level to be fully ready
		await get_tree().process_frame
		spawn_player()
	else:
		push_error("No level found in Level container!")

func spawn_player() -> void:
	# Get spawn position from level
	var spawn_pos = current_level.get_player_spawn_position()
	print("Spawn position from level: ", spawn_pos)
	
	# Instance player
	player = PLAYER_SCENE.instantiate()
	player.name = "Robert"  # Keep the same name
	add_child(player)
	player.global_position = spawn_pos
	
	print("Player spawned at: ", player.global_position)
	
	# Update camera target
	var phantom_cam = $PhantomCamera2D
	if phantom_cam:
		phantom_cam.follow_target = player
		print("Camera target set to player")
	
	# Set PositionHistory
	if player:
		PositionHistory.set_player(player)

func load_level(level_scene: PackedScene) -> void:
	# Remove old level
	if current_level:
		current_level.queue_free()
	
	# Remove old player
	if player:
		player.queue_free()
	
	# Load new level
	current_level = level_scene.instantiate()
	level_container.add_child(current_level)
	
	# Spawn player at new level's spawn point
	await get_tree().process_frame
	spawn_player()
