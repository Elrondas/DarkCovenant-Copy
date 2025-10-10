extends Node

class_name StateMachine

var currentAnim : String = "";
@export var character : CharacterBody2D;
@export var animPlayer : AnimationPlayer;
@export var currentState : State;

var previousState: State = null
var statesList : Array[State];


func _ready():
	animPlayer.connect("animation_finished", _on_animation_finished)
	
	for child in get_children():
		if child is State:
			child.character = character
			child.animPlayer = animPlayer
			statesList.append(child)
			child.connect("interrupt_state", on_state_interrupt_state)

func _physics_process(delta):
	if currentState:
		currentState.state_physics_process(delta)
		
		if currentState.nextState != null:
			changeState(currentState.nextState)

func _process(delta):
	if currentState:
		currentState.state_process(delta)

func _input(event):
	if currentState:
		currentState.state_input(event)

func changeState(newState: State):
	if currentState:
		currentState.on_exit()
		previousState = currentState
	
	if newState:
		currentState = newState
		currentState.nextState = null
		currentState.on_enter()

func _on_animation_finished(animName):
	if currentState:
		currentState.on_animation_player_animation_finish(animName)

func on_state_interrupt_state(newState: State):
	changeState(newState)
