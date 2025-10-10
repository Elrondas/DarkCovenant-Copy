extends StateMachine
class_name PlayerStateMachine

# Double tap tracking
var doubleTapTimer: Timer
var last_input_direction: int = 0
var double_tap_threshold: float = 0.3

# Input command tracking (hadouken motion, etc.)
var command_timer: Timer
var command_sequence: Array[String] = []
@export var command_window: float = 0.8  # Time window for command inputs (adjustable in inspector)
@export var quarter_circle_delay: float = 0.15  # Delay before quarter circle triggers (to allow hadouken to complete)

var pending_quarter_circle: bool = false
var quarter_circle_timer: Timer

# Command definitions
var command_moves = {
	"hadouken": ["down", "front", "attack"],  # Parry command
	"quarter_circle": ["down", "front"],
	# Add more commands here in the future
}

# Parry state reference (set in inspector or find automatically)
@export var parry_state: State

func _ready():
	super._ready()  # Call parent _ready()
	
	# Setup double tap timer
	doubleTapTimer = Timer.new()
	add_child(doubleTapTimer)
	doubleTapTimer.one_shot = true
	doubleTapTimer.wait_time = double_tap_threshold
	doubleTapTimer.timeout.connect(on_double_tap_timeout)
	
	# Setup command timer
	command_timer = Timer.new()
	add_child(command_timer)
	command_timer.one_shot = true
	command_timer.wait_time = command_window
	command_timer.timeout.connect(on_command_timeout)
	
	# Setup quarter circle delay timer
	quarter_circle_timer = Timer.new()
	add_child(quarter_circle_timer)
	quarter_circle_timer.one_shot = true
	quarter_circle_timer.wait_time = quarter_circle_delay
	quarter_circle_timer.timeout.connect(on_quarter_circle_delay_timeout)
	
	# Find parry state if not assigned
	if not parry_state:
		parry_state = find_state_by_name("Parry")
		if parry_state:
			print("✓ Found ParryState: ", parry_state.name)
		else:
			push_warning("ParryState not found in state machine!")
	
	print("PlayerStateMachine ready with command detection")

func _physics_process(delta):
	# FIRST: Check for special command inputs (highest priority)
	check_special_commands()
	
	# THEN: Run normal state machine logic
	super._physics_process(delta)

func _input(event):
	if not event is InputEventJoypadButton and not event is InputEventKey:
		super._input(event)
		return
	
	if not event.is_pressed():
		super._input(event)
		return
	
	# Track directional inputs for double tap
	if event.is_action_pressed("left"):
		handle_direction_input(-1)
	elif event.is_action_pressed("right"):
		handle_direction_input(1)
	
	# Track inputs for command detection
	if event.is_action_pressed("attack"):
		add_input_to_sequence("attack")
	elif event.is_action_pressed("down"):
		add_input_to_sequence("down")
	elif event.is_action_pressed("left") or event.is_action_pressed("right"):
		add_input_to_sequence("front")
	elif event.is_action_pressed("up"):
		add_input_to_sequence("up")
	
	# Pass to current state
	super._input(event)

func check_special_commands():
	"""Check if any special command has been completed"""
	# IMPORTANT: Check longer commands FIRST to prevent shorter commands from triggering early
	
	# Check for parry command (3 inputs: down, front, attack)
	if is_command_active("hadouken"):
		print("\n=== HADOUKEN COMMAND DETECTED ===")
		pending_quarter_circle = false  # Cancel any pending quarter circle
		quarter_circle_timer.stop()
		attempt_parry()
		clear_command_sequence()
		return  # Exit early to prevent other commands from triggering
	
	# Check for quarter circle (2 inputs: down, front)
	# Use delayed triggering to give hadouken a chance to complete
	if is_command_active("quarter_circle") and not pending_quarter_circle:
		print("\n=== QUARTER CIRCLE DETECTED (waiting for potential hadouken) ===")
		pending_quarter_circle = true
		quarter_circle_timer.start()
		return
	
	# Add more command checks here in the future (longest to shortest)

func attempt_parry():
	"""Try to activate parry state"""
	print("Attempting parry...")
	print("Current state: ", currentState.name if currentState else "null")
	
	if not currentState:
		print("✗ No current state!")
		return
	
	var can_cancel = can_cancel_to_parry()
	print("Can cancel to parry: ", can_cancel)
	
	if not can_cancel:
		print("✗ Cannot parry from current state: ", currentState.name)
		return
	
	if not parry_state:
		push_warning("✗ Parry state not found!")
		return
	
	print("✓ Parry activated! Cancelling from: ", currentState.name)
	changeState(parry_state)

func can_cancel_to_parry() -> bool:
	"""Check if current state allows parry cancelling"""
	if not currentState:
		print("  No current state")
		return false
	
	# Check if state has cancel property
	if "can_cancel_to_parry" in currentState:
		var can_cancel = currentState.can_cancel_to_parry
		print("  State has can_cancel_to_parry: ", can_cancel)
		return can_cancel
	
	# Default: allow parry from states that don't define the property
	print("  State doesn't have can_cancel_to_parry property, allowing by default")
	return true

func add_input_to_sequence(input_name: String):
	"""Add input to command sequence"""
	command_sequence.append(input_name)
	command_timer.start()  # Reset timer
	
	print("Command sequence: ", command_sequence)

func is_command_active(command_name: String) -> bool:
	"""Check if a command sequence matches"""
	if command_name not in command_moves:
		return false
	
	var required_sequence = command_moves[command_name]
	var seq_len = required_sequence.size()
	
	# Check if we have enough inputs
	if command_sequence.size() < seq_len:
		return false
	
	# Check last N inputs match the required sequence
	var recent_inputs = command_sequence.slice(-seq_len)
	
	print("Checking command '", command_name, "': ", recent_inputs, " vs ", required_sequence)
	
	return recent_inputs == required_sequence

func clear_command_sequence():
	"""Clear the command sequence"""
	print("Clearing command sequence")
	command_sequence.clear()
	command_timer.stop()

func on_command_timeout():
	"""Command window expired, clear sequence"""
	print("Command timeout - clearing sequence")
	command_sequence.clear()
	pending_quarter_circle = false
	quarter_circle_timer.stop()

func on_quarter_circle_delay_timeout():
	"""Quarter circle delay finished, trigger it now if still pending"""
	if pending_quarter_circle:
		print("\n=== QUARTER CIRCLE TRIGGERED (after delay) ===")
		if character and "quarter_circle" in character:
			character.quarter_circle = true
		pending_quarter_circle = false
		clear_command_sequence()

func on_double_tap_timeout():
	"""Double tap window expired"""
	last_input_direction = 0

func handle_direction_input(current_direction: int):
	"""Handle double tap detection for dashing"""
	if current_direction == last_input_direction and doubleTapTimer.time_left > 0:
		# Double tap detected!
		last_input_direction = 0
		doubleTapTimer.stop()
		if character and "doubleTap" in character:
			character.doubleTap = true
	else:
		# First tap
		last_input_direction = current_direction
		doubleTapTimer.start()

func find_state_by_name(state_name: String) -> State:
	"""Find a state by name"""
	for state in statesList:
		if state.name == state_name:
			return state
	return null
