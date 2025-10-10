extends Node2D

@export var player_node_path: NodePath
@export var follow_delay: int = 10
@export var follow_duration: float = 1.0
@export var flutter_radius: float = 50.0
@export var flutter_duration: float = 1.5
@export var distance_to_follow: float = 150.0


@onready var fairy_sprite = $Sprite2D
@onready var animation_player = $AnimationPlayer # Asegúrate de que este sea el nombre correcto
#@onready var fairy_particles = $GPUParticles2D

var player: CharacterBody2D
var current_tween: Tween = null
var is_following = false
var is_fluttering = false
var last_position: Vector2

var fairy_particles: GPUParticles2D
var fairy_material: ShaderMaterial
var fairy_shader: Shader

# Parámetros para controlar la velocidad de animación
var max_speed_animation_scale: float = 1.5
var min_speed_animation_scale: float = 0.5
var max_movement_speed: float = 200.0 # Ajusta este valor según la velocidad máxima del hada

func _ready():
	if player_node_path:
		player = get_node(player_node_path)
	else:
		return
	
	last_position = global_position
	
	setup_fairy_shader()
	setup_fairy_particles()
	
	start_flutter()


func _physics_process(delta: float) -> void:
	pass


func _process(delta):
	if not player:
		return

	var distance_to_player = global_position.distance_to(player.global_position)

	if distance_to_player > distance_to_follow:
		if not is_following:
			start_follow()
	else:
		if not is_fluttering:
			start_flutter()
	
	

	#Lógica para cambiar la dirección del sprite
	var current_movement_direction = global_position.x - last_position.x
	if is_following:
		if current_movement_direction > 0:
			fairy_sprite.flip_h = false
		elif current_movement_direction < 0:
			fairy_sprite.flip_h = true
	elif is_fluttering:
		if randf() > 0.3:
			if global_position.x > last_position.x:
				fairy_sprite.flip_h = false
			elif global_position.x < last_position.x:
				fairy_sprite.flip_h = true
	
	#Calcular velocidad y ajustar la escala de la animación
	var current_velocity = (global_position - last_position).length() / delta
	var mapped_speed = remap(current_velocity, 0.0, max_movement_speed, min_speed_animation_scale, max_speed_animation_scale)
	
	if fairy_particles:
		if current_velocity < 90: # Umbral para la velocidad mínima
			fairy_particles.emitting = false
		else:
			fairy_particles.emitting = true
	last_position = global_position
	
	animation_player.speed_scale = mapped_speed
	
	last_position = global_position

func start_follow():
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	
	is_following = true
	is_fluttering = false
	
	#set_glow(true)
	#animation_player.play("idle") # Reproduce la animación de inactividad
	follow_tween_step()

func follow_tween_step():
	if not is_following:
		return

	var target_position: Vector2
	if PositionHistory.position_history.size() <= follow_delay:
		target_position = player.global_position
	else:
		var follow_index = follow_delay
		target_position = PositionHistory.position_history[follow_index]
	
	current_tween = create_tween()
	current_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	current_tween.tween_property(self, "global_position", target_position, follow_duration)

	await current_tween.finished
	follow_tween_step()

func start_flutter():
	if current_tween and current_tween.is_valid():
		current_tween.kill()

	is_following = false
	is_fluttering = true
	
	#set_glow(false)
	#animation_player.play("flutter") # Reproduce la animación de revoloteo
	flutter_tween_step()

func flutter_tween_step():
	if not is_fluttering:
		return

	var random_offset = Vector2.from_angle(randf() * TAU) * flutter_radius
	var target_position = player.global_position + random_offset
	
	current_tween = create_tween()
	current_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	current_tween.tween_property(self, "global_position", target_position, flutter_duration)

	await current_tween.finished
	flutter_tween_step()

func remap(value: float, low1: float, high1: float, low2: float, high2: float) -> float:
	return low2 + (value - low1) * (high2 - low2) / (high1 - low1)

func setup_fairy_particles():
	fairy_particles = GPUParticles2D.new()
	add_child(fairy_particles)
	
	#Partículas que duran un tiempo muy corto
	fairy_particles.lifetime = 0.5
	fairy_particles.amount = 10 #Aumentar la cantidad para compensar el poco tiempo de vida
	fairy_particles.emitting = true
	
	var particle_material = ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	particle_material.emission_sphere_radius = 5.0
	particle_material.gravity = Vector3(0, 30, 0)
	
	var scale_curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.0))
	particle_material.scale_curve = scale_curve
	
	var color_ramp = Gradient.new()
	#Primer punto: dorado brillante
	color_ramp.add_point(0.0, Color.GOLD) 
	#Último punto: dorado transparente
	color_ramp.add_point(1.0, Color(Color.GOLD.r, Color.GOLD.g, Color.GOLD.b, 0))
	particle_material.color_ramp = color_ramp
	
	#Efecto de Brillo (Glow)
	#Para que las partículas brillen, el color del material debe ser más brillante
	#que 1.0 en HDR. Esto se consigue sumando un valor adicional en el color.
	#Aquí usamos un valor alto en los componentes RGB para que el HDR lo detecte.
	var brighter_gold = Color.GOLD * 2.0 # El "2.0" hará que brille más intensamente
	particle_material.color = brighter_gold
	
	fairy_particles.process_material = particle_material

func setup_fairy_shader():
	#Crear el shader y su código
	fairy_shader = Shader.new()
	var shader_code = """
shader_type canvas_item;

uniform float glow_intensity : hint_range(0.0, 5.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 original_color = texture(TEXTURE, UV);
	vec4 final_color = original_color;
	final_color.rgb += glow_color.rgb * original_color.a * glow_intensity;
	COLOR = final_color;
}
"""
	fairy_shader.code = shader_code
	
	#2. Crear el material y asignarle el shader
	fairy_material = ShaderMaterial.new()
	fairy_material.shader = fairy_shader
	
	#3. Asignar el material al sprite
	fairy_sprite.material = fairy_material

func set_glow(enabled: bool):
	if fairy_material:
		if enabled:
			fairy_material.set_shader_parameter("glow_intensity", 1.0)
		else:
			fairy_material.set_shader_parameter("glow_intensity", 0.0)
