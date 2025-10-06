@tool
extends Node

@export var node_var : Node:
	set(value):
		node_var = value;
		update_configuration_warnings()

func _get_configuration_warnings():
	if node_var == null:
		return ["Node Var must not be empty"];
	else:
		return[];
