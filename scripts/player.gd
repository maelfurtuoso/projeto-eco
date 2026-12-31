extends CharacterBody2D

enum PlayerState {
	idle,
	walk,
	jump,
	duck,
	fall,
	slide,
	hurt
}

@onready var animated: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var hitbox_collision: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var reload_timer: Timer = $ReloadTimer

@export var speed: float = 80.0
@export var acceleration: float = 400.0
@export var deceleration: float = 400.0
@export var slide_deceleration: float = 30.0
@export var jump_velocity: float = -300.0
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export_range(0.0, 1.0) var jump_cut: float = 0.5

var coyote_timer: float = 0.0
var buffer_timer: float = 0.0

var status: PlayerState
var direction = 0
var jump_count = 0
@export var max_jump_count = 2

func _ready() -> void: #assim que o jogo rodar
	go_to_idle_state()

func _physics_process(delta: float) -> void:
	
	if not is_on_floor(): #Se não está em contato com o chão 
		velocity += get_gravity() * delta #GRAVIDADE
	
	match status:
		PlayerState.idle:
			idle_state(delta)
		PlayerState.walk:
			walk_state(delta)
		PlayerState.jump:
			jump_state(delta)
		PlayerState.fall:
			fall_state(delta)
		PlayerState.duck:
			duck_state(delta)
		PlayerState.slide:
			slide_state(delta)
		PlayerState.hurt:
			hurt_state(delta)
	
	move_and_slide()
	
	
#preparam o player/status
func go_to_idle_state(): 
	status = PlayerState.idle
	animated.play("idle")
	
func go_to_walk_state():
	status = PlayerState.walk
	animated.play("walk")
	
func go_to_jump_state():
	status = PlayerState.jump
	animated.play("jump")
	velocity.y = jump_velocity
	#jump(delta)
	jump_count += 1
	
func go_to_fall_state():
	status = PlayerState.fall
	animated.play("fall")

func go_to_duck_state():
	status = PlayerState.duck
	animated.play("duck")
	set_small_collider()

func exit_from_duck_state():
	set_large_collider()

func go_to_slide_state():
	status = PlayerState.slide
	animated.play("slide")
	set_small_collider()

func exit_from_slide_state():
	set_large_collider()

func go_to_hurt_state():
	if status == PlayerState.hurt:
		return
	status = PlayerState.hurt
	animated.play("hurt")
	velocity.x = 0
	#hitbox.process_mode = Node.PROCESS_MODE_DISABLED
	reload_timer.start()

#rodam infinitamente
func idle_state(delta: float):
	move(delta)
	if velocity.x != 0:
		go_to_walk_state()
		return
	if Input.is_action_just_pressed("jump"): #se apertou no momento
		go_to_jump_state()
		return
	if Input.is_action_pressed("duck"): #se está apertado 
		go_to_duck_state()
		return
	
func walk_state(delta: float):
	move(delta)
	if velocity.x == 0:
		go_to_idle_state()
		return
	if Input.is_action_just_pressed("jump"):
		go_to_jump_state()
		return 
	if !is_on_floor():
		jump_count += 1
		go_to_fall_state()
		return
	if Input.is_action_just_pressed("duck"):
		go_to_slide_state()
		return
	
func jump_state(delta: float):
	move(delta)
	if can_jump():
		go_to_jump_state()
		return
	if velocity.y > 0:
		go_to_fall_state()
		return

func fall_state(delta: float):
	move(delta)
	
	if can_jump():
		go_to_jump_state()
		return
	
	if is_on_floor():
		jump_count = 0
		if velocity.x == 0:
			go_to_idle_state()
		else:
			go_to_walk_state()
		return

func duck_state(_delta: float):
	#move(delta)
	#if velocity.x != 0:
	#	go_to_slide_state()
	#	return
	upadate_direction()
	if Input.is_action_just_released("duck"):
		exit_from_duck_state()
		go_to_idle_state()
		return

func slide_state(delta: float):
	velocity.x = move_toward(velocity.x, 0, slide_deceleration * delta) #Desaceleração
	if Input.is_action_just_released("duck"):
		exit_from_slide_state()
		go_to_walk_state()
		return
	if velocity.x == 0:
		exit_from_slide_state()
		go_to_duck_state()
		return

func hurt_state(_delta: float):
	pass

func upadate_direction():
	direction = Input.get_axis("move_left", "move_right")
	
	if direction < 0:
		animated.flip_h = true
	elif direction > 0:
		animated.flip_h = false

func move(delta: float):
	upadate_direction()
	if direction:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta) #Aceleração
	else:
		velocity.x = move_toward(velocity.x, 0, deceleration * delta) #Desaceleração

func can_jump() -> bool:
	return Input.is_action_just_pressed("jump") && jump_count < max_jump_count

func set_small_collider():
	collision.shape.radius = 5
	collision.shape.height = 10
	collision.position.y = 3
	
	hitbox_collision.shape.size.y = 10
	hitbox_collision.position.y = 3
	
func set_large_collider():
	collision.shape.radius = 6
	collision.shape.height = 16
	collision.position.y = 0
	
	hitbox_collision.shape.size.y = 15
	hitbox_collision.position.y = 0.5

func jump(delta: float) -> void:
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

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("Enemies"):
		hit_enemy(area)
	elif area.is_in_group("LethalArea"):
		hit_letal_area()

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("LethalArea"):
		hit_letal_area()

func hit_enemy(area: Area2D):
	if velocity.y > 0:
		#inimigo morre
		area.get_parent().take_damage()
		go_to_jump_state()
	else:
		#player morre
		go_to_hurt_state()

func hit_letal_area():
	go_to_hurt_state()

func _on_reload_timer_timeout() -> void:
	get_tree().reload_current_scene()
