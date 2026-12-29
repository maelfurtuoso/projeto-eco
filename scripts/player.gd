extends CharacterBody2D

@onready var animated: AnimatedSprite2D = $AnimatedSprite2D

@export var speed: float = 40.0
@export var jump_velocity: float = -300.0
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export_range(0.0, 1.0) var jump_cut: float = 0.5

var coyote_timer: float = 0.0
var buffer_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if not is_on_floor(): #Se não está em contato com o chão 
		velocity += get_gravity() * delta #GRAVIDADE

	# Coyote time: ainda dá para pular logo após sair do chão
	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer -= delta

	# Jump buffer: lembra o botão apertado um pouco antes de pousar
	if Input.is_action_just_pressed("jump"):
		buffer_timer = jump_buffer_time
	else:
		buffer_timer -= delta

	if buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		buffer_timer = 0.0
		coyote_timer = 0.0

	# Altura variável: soltar o botão corta a subida
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut

	var direction := Input.get_axis("move_left", "move_right")
	velocity.x = direction * speed

	if is_on_floor():
		if direction > 0:
			animated.flip_h = false
			animated.play("walk")
		elif direction < 0:
			animated.flip_h = true
			animated.play("walk")
		else:
			animated.play("idle")
	else:
		animated.play("jump")

	move_and_slide()
