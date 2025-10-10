extends Node2D

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var area: StaticBody2D = $Area2D
@onready var collision_shape_2d: CollisionShape2D = $Area2D/CollisionShape2D




func activate():
	animated_sprite_2d.play("Open")
	collision_shape_2d.disabled=true
	
