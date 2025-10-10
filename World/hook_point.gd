extends Area2D

var hooked: bool = false:
	set(value):
		hooked = value
		var root = get_parent()
		if root and "is_hooked" in root:
			root.is_hooked = value

var selected: bool = false:
	set(value):
		selected = value
		var root = get_parent()
		if root and "selected" in root:
			root.selected = value

func get_hook_point_root() -> HookPointNode:
	return get_parent() as HookPointNode
