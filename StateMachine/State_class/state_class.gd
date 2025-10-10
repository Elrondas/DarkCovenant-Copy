class_name State
extends Node

signal interrupt_state(next_state)

# === CANCELLATION SYSTEM ===
# Controls what can interrupt this state
@export_group("State Cancellation")
@export var can_cancel_to_parry: bool = true
@export var can_cancel_to_dodge: bool = true
@export var can_cancel_to_attack: bool = true
@export var can_cancel_to_jump: bool = true
@export var can_cancel_to_special: bool = true

# === STATE PROPERTIES ===
# Defines state behavior
@export_group("State Properties")
@export var is_grounded_state: bool = true      # Requires ground?
@export var can_move: bool = true               # Can move during state?
@export var can_turn: bool = true               # Can change direction?
@export var maintain_momentum: bool = false     # Keep velocity on enter?
@export var locks_direction: bool = false       # Prevent turning?
@export var gravity_scale: float = 1.0          # Gravity multiplier
@export var friction_scale: float = 1.0         # Friction multiplier

# === AI/ENEMY SPECIFIC ===
# Only used by enemy states
@export_group("AI Properties")
@export var ai_priority: int = 0                # Higher = AI prefers this
@export var requires_target: bool = false       # Needs target to activate?
@export var attack_range: float = 0.0           # Range for attack states
@export var cooldown_time: float = 0.0          # Cooldown after state
@export var aggro_range: float = 0.0            # Detection range

# === DEBUG ===
@export_group("Debug")
@export var debug_print_enter: bool = false     # Print when entering state
@export var debug_print_exit: bool = false      # Print when exiting state

# === CORE REFERENCES ===
var character: CharacterBody2D
var nextState: State
var animPlayer: AnimationPlayer

# === CACHED REFERENCES ===
# Cached for performance (set automatically)
var _is_player: bool = false
var _is_enemy: bool = false
var _sprite: Node2D = null
var _cached: bool = false

# === VIRTUAL METHODS (Override in child states) ===

func on_enter() -> void:
	"""Called when entering this state"""
	if debug_print_enter:
		print("[%s] Entering state: %s" % [character.name, name])
	
	_cache_references()
	_apply_state_properties()

func on_exit() -> void:
	"""Called when exiting this state"""
	if debug_print_exit:
		print("[%s] Exiting state: %s" % [character.name, name])

func state_process(delta: float) -> void:
	"""Called every frame - override for frame-based logic"""
	pass

func state_physics_process(delta: float) -> void:
	"""Called every physics frame - override for physics logic"""
	pass

func state_input(event: InputEvent) -> void:
	"""Called on input events (player only) - override for input handling"""
	pass

func on_animation_player_animation_finish(anim_name: String) -> void:
	"""Called when animation finishes - override for animation transitions"""
	pass

func on_hitbox_entered(body: Node2D) -> void:
	"""Called when hitbox collides - override for hit detection"""
	pass

# === TYPE CHECKING METHODS ===

func is_player_state() -> bool:
	"""Check if this state belongs to a player"""
	_cache_references()
	return _is_player

func is_enemy_state() -> bool:
	"""Check if this state belongs to an enemy"""
	_cache_references()
	return _is_enemy

func is_ai_controlled() -> bool:
	"""Check if character is AI controlled"""
	return is_enemy_state()

# === PLAYER HELPER METHODS ===

func get_input_direction() -> float:
	"""Get horizontal input (-1, 0, 1) - player only"""
	if not is_player_state():
		return 0.0
	return Input.get_axis("left", "right")

func get_input_vector() -> Vector2:
	"""Get 2D input vector - player only"""
	if not is_player_state():
		return Vector2.ZERO
	return Input.get_vector("left", "right", "up", "down")

func is_jump_pressed() -> bool:
	"""Check if jump button pressed - player only"""
	if not is_player_state():
		return false
	return Input.is_action_just_pressed("jump")

func is_attack_pressed() -> bool:
	"""Check if attack button pressed - player only"""
	if not is_player_state():
		return false
	return Input.is_action_just_pressed("attack")

func is_jump_held() -> bool:
	"""Check if jump button held - player only"""
	if not is_player_state():
		return false
	return Input.is_action_pressed("jump")

func consume_jump_buffer() -> bool:
	"""Consume jump buffer if available - player only"""
	if not is_player_state():
		return false
	
	if character.has_method("consume_jump_buffer"):
		return character.consume_jump_buffer()
	
	if "jump_buffer" in character and character.jump_buffer:
		character.jump_buffer = false
		return true
	
	return false

func get_facing_direction() -> int:
	"""Get character facing direction (1 = right, -1 = left)"""
	if _sprite:
		return 1 if _sprite.scale.x > 0 else -1
	
	if "facingDir" in character:
		return character.facingDir
	
	return 1

# === ENEMY HELPER METHODS ===

func get_player() -> CharacterBody2D:
	"""Get reference to player - enemy only"""
	if not is_enemy_state():
		return null
	
	var players = get_tree().get_nodes_in_group("player")
	return players[0] if not players.is_empty() else null

func get_distance_to_player() -> float:
	"""Get distance to player - enemy only"""
	var player = get_player()
	if not player:
		return INF
	
	return character.global_position.distance_to(player.global_position)

func is_player_in_range(range: float) -> bool:
	"""Check if player is within range - enemy only"""
	return get_distance_to_player() <= range

func get_direction_to_player() -> int:
	"""Get direction to player (1 = right, -1 = left) - enemy only"""
	var player = get_player()
	if not player:
		return 0
	
	return 1 if player.global_position.x > character.global_position.x else -1

func can_see_player() -> bool:
	"""Check if player is visible (line of sight) - enemy only"""
	var player = get_player()
	if not player:
		return false
	
	# Simple raycast check
	var space_state = character.get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(
		character.global_position,
		player.global_position
	)
	query.exclude = [character]
	
	var result = space_state.intersect_ray(query)
	
	if result.is_empty():
		return true
	
	# Check if we hit the player
	return result.collider == player

func move_toward_player(speed: float) -> void:
	"""Move toward player - enemy only"""
	if not is_enemy_state():
		return
	
	var direction = get_direction_to_player()
	if direction != 0:
		character.velocity.x = direction * speed

func move_away_from_player(speed: float) -> void:
	"""Move away from player - enemy only"""
	if not is_enemy_state():
		return
	
	var direction = -get_direction_to_player()
	if direction != 0:
		character.velocity.x = direction * speed

# === UNIVERSAL HELPER METHODS ===

func apply_gravity(delta: float, custom_gravity: float = 0.0) -> void:
	"""Apply gravity to character"""
	var gravity_value = custom_gravity if custom_gravity != 0.0 else get_gravity()
	character.velocity.y += gravity_value * gravity_scale * delta

func get_gravity() -> float:
	"""Get character's gravity value"""
	if character.has_method("gravity"):
		return character.gravity()
	
	if "gravity" in character:
		return character.gravity
	
	return ProjectSettings.get_setting("physics/2d/default_gravity")

func apply_friction(delta: float, friction: float = 0.0) -> void:
	"""Apply friction to horizontal movement"""
	if friction == 0.0 and "friction" in character:
		friction = character.friction
	
	if friction == 0.0:
		friction = 5000.0  # Default friction
	
	var friction_force = friction * friction_scale * delta
	
	if abs(character.velocity.x) > friction_force:
		character.velocity.x -= sign(character.velocity.x) * friction_force
	else:
		character.velocity.x = 0.0

func apply_movement(delta: float, speed: float, acceleration: float = 0.0) -> void:
	"""Apply horizontal movement with acceleration"""
	var input_dir = get_input_direction() if is_player_state() else 0.0
	
	if acceleration == 0.0 and "accel" in character:
		acceleration = character.accel
	
	if acceleration == 0.0:
		acceleration = 3.0  # Default acceleration
	
	if input_dir != 0:
		character.velocity.x = move_toward(
			character.velocity.x,
			input_dir * speed,
			acceleration * delta
		)
	else:
		apply_friction(delta)

func face_direction(direction: int) -> void:
	"""Make character face a direction (1 = right, -1 = left)"""
	if not can_turn or locks_direction:
		return
	
	if _sprite and direction != 0:
		_sprite.scale.x = abs(_sprite.scale.x) * direction
	
	if "facingDir" in character:
		character.facingDir = direction

func update_facing_from_velocity() -> void:
	"""Update facing direction based on velocity"""
	if not can_turn or locks_direction:
		return
	
	if abs(character.velocity.x) > 10.0:  # Dead zone
		face_direction(sign(character.velocity.x))

func can_be_interrupted() -> bool:
	"""Check if this state can be interrupted by any cancel"""
	return can_cancel_to_parry or can_cancel_to_dodge or can_cancel_to_attack or can_cancel_to_jump

func is_on_cooldown() -> bool:
	"""Check if state is on cooldown - enemy only"""
	if not is_enemy_state() or cooldown_time <= 0.0:
		return false
	
	# Check if character has cooldown tracker
	if character.has_method("is_state_on_cooldown"):
		return character.is_state_on_cooldown(name)
	
	return false

# === INTERNAL METHODS ===

func _cache_references() -> void:
	"""Cache commonly used references for performance"""
	if _cached:
		return
	
	if character:
		_is_player = character.is_in_group("player")
		_is_enemy = character.is_in_group("enemy")
		
		# Try to find sprite
		if character.has_node("NewSprites"):
			_sprite = character.get_node("NewSprites")
		elif character.has_node("Sprite2D"):
			_sprite = character.get_node("Sprite2D")
		elif character.has_node("AnimatedSprite2D"):
			_sprite = character.get_node("AnimatedSprite2D")
	
	_cached = true

func _apply_state_properties() -> void:
	"""Apply state properties to character"""
	if not character:
		return
	
	# Apply movement restrictions
	if "canMove" in character:
		character.canMove = can_move
	
	if "maintainDirection" in character:
		character.maintainDirection = locks_direction
	
	# Reset velocity if not maintaining momentum
	if not maintain_momentum:
		if not is_grounded_state and character.is_on_floor():
			character.velocity.y = 0.0

# === ANIMATION HELPERS ===

func play_animation(anim_name: String, custom_speed: float = 1.0) -> void:
	"""Play animation with optional speed"""
	if animPlayer:
		animPlayer.play(anim_name, -1, custom_speed)

func is_animation_playing(anim_name: String) -> bool:
	"""Check if specific animation is playing"""
	if not animPlayer:
		return false
	return animPlayer.current_animation == anim_name

func get_animation_progress() -> float:
	"""Get current animation progress (0.0 to 1.0)"""
	if not animPlayer or not animPlayer.current_animation:
		return 0.0
	
	var current_pos = animPlayer.current_animation_position
	var length = animPlayer.current_animation_length
	
	return current_pos / length if length > 0 else 0.0

# === DEBUG HELPERS ===

func debug_print(message: String) -> void:
	"""Print debug message with state name"""
	print("[%s - %s] %s" % [character.name if character else "Unknown", name, message])

func debug_draw_range(range: float, color: Color = Color.RED) -> void:
	"""Draw debug circle showing range (editor only)"""
	if not Engine.is_editor_hint():
		return
	
	# This would need a custom draw function in the character
	if character.has_method("debug_draw_circle"):
		character.debug_draw_circle(character.global_position, range, color)

func stop_audio()->void:
	pass
