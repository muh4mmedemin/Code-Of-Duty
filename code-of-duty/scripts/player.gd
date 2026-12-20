extends CharacterBody3D

@onready var player: CharacterBody3D = $"."
@onready var camera: Camera3D = $Head/RecoilPivot/Camera3D
@onready var player_head: Node3D = $Head
@onready var player_coll: CollisionShape3D = $CollisionShape3D
@onready var player_coll_mesh: MeshInstance3D = $CollisionShape3D/MeshInstance3D
@onready var crouch_checker_shape = ShapeCast3D.new()
@onready var aim_ray = $Head/RecoilPivot/Camera3D/AimRay
@onready var interact_ray = $Head/RecoilPivot/Camera3D/InteractRay
@onready var arms = $Head/RecoilPivot/Camera3D/WeaponHolder/Arms
@onready var weapon_holder = $Head/RecoilPivot/Camera3D/WeaponHolder
@onready var recoil_pivot = $Head/RecoilPivot
@onready var hud = $Hud
@onready var ammo_container = $Hud/AmmoContainer


@onready var player_current_weapon: Node3D = null
@onready var player_current_weapon_scene: PackedScene = null

enum State {WALK, RUN, CROUCH, JUMP, IDLE}
var player_status = State.WALK

const PLAYER_NORMAL_HEIGHT = 1.9
const PLAYER_CROUCH_HEIGHT = 1.0
const WALK_SPEED = 5.0
const CROUCH_SPEED = 2.5
const RUN_SPEED = 7.0

var player_speed = WALK_SPEED

const JUMP_VELOCITY = 4.5
@export var Sensivity: float = 0.1

@export_category("WEAPON SWAY SETTINGS")
@export var horizontal_width = 0.05
@export var vertical_width = 0.05
@export var running_sway_rate: float = 6.0
@export var walking_sway_rate: float = 3.0
@export var idle_sway_rate: float = 0.1
@export var crouch_sway_rate: float = 0.4
var sway_current = 0.0
var weapon_sway_rate = 0.0
var weapon_sway_phase = 0.0

var fire_sway_mult = 1.0

var recoil_pivot_return_amount = 2.0
var recoil_pivot_recoil_target_x = 0.0
var recoil_pivot_recoil_target_y = 0.0
var recoil_pivot_recoil_current_x = 0.0
var	recoil_pivot_recoil_current_y = 0.0

@export_category("RECOIL SETTINGS")
@export var recoil_max: float = 3.0
var current_recoil: Vector3 = Vector3(0.0, 0.0, 0.0)

var sway_amount = 0.0 #Cos ve Sin Dalga boylarını belirleyecek çarpan
var arms_default_pos
var weapon_default_holder_pos

@export_category("CAM SWAY RATE SETTINGS")
@export var running_fov: float = 85.0
@export var cam_run_sway_mult: float = 0.08
@export var cam_run_sway_counter_mult: float = 7.0
@export var cam_walk_sway_mult: float = 0.04
@export var cam_walk_sway_counter_mult: float = 5.0
@export var cam_idle_sway_mult: float = 0.02
@export var cam_idle_sway_counter_mult: float = 0.6

@onready var cam_def_pos = camera.position
var default_fov = 75.0
var target_fov = default_fov
var cam_sway_counter = 0.0
var cam_sway_rates = Vector2.ZERO


func _ready() -> void:
	
	ammo_container.visible = false
	arms_default_pos = arms.position
	weapon_default_holder_pos = weapon_holder.position
	
	#$Head/Camera3D/WeaponHolder/Arms/Ak47.position = Vector3(0.3, -0.3, -0.6)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player_coll.position.y = PLAYER_NORMAL_HEIGHT / 2.0
	
	player_head.position = Vector3(0.0, PLAYER_NORMAL_HEIGHT - 0.5, 0.0)
	var sphere = SphereShape3D.new()
	sphere.radius = 0.40
	
	crouch_checker_shape.shape = sphere
	crouch_checker_shape.position.y = PLAYER_NORMAL_HEIGHT - sphere.radius
	crouch_checker_shape.target_position = Vector3.ZERO
	crouch_checker_shape.add_exception(self)
	add_child(crouch_checker_shape)

func _physics_process(delta: float) -> void:
	# Add the gravity.
	#print(weapon_sway_phase)
	#print(player_status)
	
	if not is_on_floor():
		velocity += get_gravity() * delta
	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * player_speed
		velocity.z = direction.z * player_speed
	else:
		velocity.x = move_toward(velocity.x, 0, player_speed)
		velocity.z = move_toward(velocity.z, 0, player_speed)

	
	move_and_slide()
	handle_player_movement_state(delta)
	if Input.is_action_just_pressed("pause_menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player_has_weapon():
		if Input.is_action_just_pressed("weapon_fire_mode_change"):
			player_current_weapon.change_fire_mode()
		var fire_mode: bool
		if player_current_weapon.w_auto_mode:
			fire_mode = Input.is_action_pressed("weapon_fire")
		else:
			fire_mode = Input.is_action_just_pressed("weapon_fire")
		if fire_mode:
			var weapon_can_fired = player_current_weapon.fire()
			if weapon_can_fired:
				gun_recoil()
				print("ATEŞ EDİLDİ")
				add_camera_recoil()
		weapon_sway(delta)
		make_sway_recoil(delta)
	return_cam_recoil(delta)
	#MAKEING CAM SWAY
	handle_player_fov(delta)
	make_cam_sway(delta)
	#MAKEING CAM SWAY
		
	if Input.is_action_just_pressed("take_item") and !player_has_weapon() and interact_ray.is_colliding():
		if take_item():
			ammo_container.visible = true
			connect_signal_current_weapon()
			player_current_weapon.update_hud_ammo_info()
	if Input.is_action_just_pressed("weapon_reload") and player_has_weapon():
		player_current_weapon.reload()
	if Input.is_action_just_pressed("drop_item") and player_has_weapon():
		player_current_weapon.hud_update_ammo.disconnect(hud._update_ammo_hud)
		ammo_container.visible = false
		drop_item()
func _input(event):
	if event is InputEventMouseMotion:
		handle_camera_look(event)
		
# Bu fonksiyon oyuncunun kamerasını mouse ile yönlendirmesine yarıyor.
func handle_camera_look(event):
	var camera_rotation_deg
	camera_rotation_deg = camera.rotation_degrees.x - (event.relative.y * Sensivity)
	if camera_rotation_deg <= 80 and camera_rotation_deg >= -80:
		camera.rotation_degrees.x = camera_rotation_deg
	player.rotation_degrees.y -= event.relative.x * Sensivity

#region GUN_SWAY_FUNCS

func return_cam_recoil(delta):
	var return_value
	if player_current_weapon != null:
		return_value = player_current_weapon.player_camera_recoil_return
	else:
		return_value = recoil_pivot_return_amount
	
	recoil_pivot_recoil_target_x = lerp(recoil_pivot_recoil_target_x, 0.0, 1.0 - exp(-return_value * delta))
	recoil_pivot_recoil_target_y = lerp(recoil_pivot_recoil_target_y, 0.0, 1.0 - exp(-return_value * delta))
	recoil_pivot_recoil_current_x = lerp(recoil_pivot_recoil_current_x, recoil_pivot_recoil_target_x,  1.0 - exp(-36.0 * delta))
	recoil_pivot_recoil_current_y = lerp(recoil_pivot_recoil_current_y, recoil_pivot_recoil_target_y, 1.0 - exp(-10.0 * delta))
	recoil_pivot.rotation.x = recoil_pivot_recoil_current_x
	recoil_pivot.rotation.y = recoil_pivot_recoil_current_y

func add_camera_recoil():
	var recoil_rate_y = player_current_weapon.player_camera_recoil_y
	var recoil_rate_x = player_current_weapon.player_camera_recoil_x
	
	var recoil_per_x = recoil_rate_x
	var recoil_per_y = randf_range(recoil_rate_y, -recoil_rate_y)

	recoil_pivot_recoil_target_x += recoil_per_x
	recoil_pivot_recoil_target_y += recoil_per_y

func gun_recoil():
	var recoil_z = player_current_weapon.w_recoil_z
	var recoil_x = player_current_weapon.w_recoil_x

	current_recoil.z = min(current_recoil.z + recoil_z, 0.1)
	current_recoil.x = randf_range(-recoil_x, recoil_x)
	fire_sway_mult = 0.2

func set_weapon_sway_rate():
	match player_status:
		State.RUN:
			weapon_sway_rate = running_sway_rate
			sway_amount = 1.5
		State.WALK:
			weapon_sway_rate = walking_sway_rate
			sway_amount = 0.3
		State.IDLE:
			weapon_sway_rate = idle_sway_rate
			sway_amount = 0.3
		State.JUMP:
			weapon_sway_rate = 0.0
			sway_amount = 0.0
		State.CROUCH:
			weapon_sway_rate = crouch_sway_rate
			sway_amount = 0.5

func make_cam_sway(delta):
	var target_sway_rate = Vector2(0.0, 0.0)
	match player_status:
		State.RUN:
			target_sway_rate = Vector2(cam_run_sway_mult, cam_run_sway_mult)
			cam_sway_counter += delta * cam_run_sway_counter_mult
		State.WALK:
			target_sway_rate = Vector2(cam_walk_sway_mult, cam_walk_sway_mult)
			cam_sway_counter += delta * cam_walk_sway_counter_mult
		State.IDLE:
			target_sway_rate = Vector2(cam_idle_sway_mult, cam_idle_sway_mult)
			cam_sway_counter += delta * cam_idle_sway_counter_mult
		_:
			target_sway_rate = Vector2(0.0, 0.0)
			
	cam_sway_rates = cam_sway_rates.move_toward(target_sway_rate, delta * 0.2)
	camera.position.x = cam_def_pos.x + sin(cam_sway_counter) * cam_sway_rates.x
	camera.position.y = cam_def_pos.y + sin(cam_sway_counter * 2.0) * cam_sway_rates.y
	if cam_sway_counter >= TAU:
		cam_sway_counter -= TAU
	
func weapon_sway(delta) -> void:
	set_weapon_sway_rate()
	fire_sway_mult = move_toward(fire_sway_mult, 1.0, 1.5 * delta)
	weapon_sway_phase = fmod(weapon_sway_phase + delta * weapon_sway_rate, TAU)
	var swayed_pos = Vector3(
		sin(weapon_sway_phase) * horizontal_width,
		sin(weapon_sway_phase * 2.0) * vertical_width,
		0.0
	)
	swayed_pos *= sway_amount * fire_sway_mult
	sway_current = swayed_pos 
func make_sway_recoil(delta):
	var recoil_return = player_current_weapon.w_recoil_return
	#SWAY
	weapon_holder.position = weapon_holder.position.lerp(weapon_default_holder_pos + sway_current, 1.0 - exp(-10.0 * delta))
	#SWAY
	#RECOIL
	current_recoil = current_recoil.lerp(Vector3.ZERO, 1.0 - exp(-recoil_return * delta))
	arms.position = arms_default_pos + current_recoil
	#RECOIL
#endregion

#region PLAYER_MOVEMENT_STATE

func handle_player_movement_state(delta):
	var was_player_status = player_status
	if crouch_checker_shape.is_colliding() == true:
		return
	if State.CROUCH == player_status and PLAYER_CROUCH_HEIGHT != player_coll.shape.height:
		handle_player_height(PLAYER_CROUCH_HEIGHT, delta)
	elif State.CROUCH != player_status and PLAYER_NORMAL_HEIGHT != player_coll.shape.height:
		handle_player_height(PLAYER_NORMAL_HEIGHT, delta)
	
	if !is_on_floor():
		player_status = State.JUMP
	elif Input.is_action_pressed("player_crouch") and player_status != State.RUN:
		if player_status != State.CROUCH:
			handle_player_height(PLAYER_CROUCH_HEIGHT, delta)
			handle_player_speed(State.CROUCH)
			handle_target_fov_state(State.CROUCH)
			player_status = State.CROUCH
	elif velocity == Vector3.ZERO:
		player_status = State.IDLE
	elif Input.is_action_pressed("player_sprint") and player_status != State.CROUCH:
		if player_status != State.RUN:
			player_status = State.RUN
			handle_player_speed(State.RUN)
			handle_target_fov_state(State.RUN)
	elif player_status != State.WALK:
		player_status = State.WALK
		handle_player_speed(State.WALK)
		handle_target_fov_state(State.WALK)

	if was_player_status == player_status:
		return
	elif was_player_status == State.CROUCH:
		handle_player_height(PLAYER_NORMAL_HEIGHT, delta)

func handle_player_height(new_height, delta):
	player_coll_mesh.mesh.height = lerp(player_coll_mesh.mesh.height, new_height, 10.0 * delta)
	player_coll.shape.height = lerp(player_coll.shape.height, new_height, 10.0 * delta)
	player_coll.position.y = lerp(player_coll.position.y, new_height / 2.0, 10.0 * delta)
	player_head.position.y = lerp(player_head.position.y, new_height - 0.5, 10.0 * delta)
	

func handle_player_speed(player_state):
	if State.CROUCH == player_state:
		player_speed = CROUCH_SPEED
	elif State.RUN == player_state:
		player_speed = RUN_SPEED
	elif State.WALK == player_state:
		player_speed = WALK_SPEED
		
func handle_target_fov_state(player_state):
	if player_state == State.RUN:
		target_fov = running_fov
	elif player_status == State.WALK:
		target_fov = default_fov

func handle_player_fov(delta):
	camera.fov = lerp(camera.fov, target_fov, delta * 5.0)
#endregion

#region PLAYER_FIRE_AND_TAKE_KEYS
#yerden silah/item almaya yarıyor

func player_has_weapon() -> bool:
	return is_instance_valid(player_current_weapon)

func drop_item():
	var scene = preload("res://scenes/weapon_pickup.tscn")
	var ins = scene.instantiate()
	ins.weapon_pick_model = player_current_weapon.data.weapon_pickup_model
	ins.weapon_model = player_current_weapon_scene
	player_current_weapon.hud_update_ammo.disconnect(hud._update_ammo_hud)
	var rg_body = ins.get_child(0)
	get_tree().current_scene.add_child(ins)
	ins.global_position = camera.global_position
	ins.total_ammo = player_current_weapon.w_total_ammo
	ins.magazine_ammo = player_current_weapon.w_magazine_ammo
	ins.auto_mode = player_current_weapon.w_auto_mode
	rg_body.gravity_scale = 2.0
	rg_body.apply_central_impulse(3.0 * -camera.global_transform.basis.z)
	rg_body.global_rotation_degrees.y = camera.global_rotation_degrees.y + 90.0
	self.add_collision_exception_with(rg_body)
	player_current_weapon.queue_free()
	player_current_weapon = null
	player_current_weapon_scene = null

func take_item() -> bool:
	var target = interact_ray.get_collider()
	var parent = target.get_parent()
	if parent.is_in_group("pickup"):
		print(parent.weapon_model)
		var weapon = parent.weapon_model
		var weapon_scene = weapon.instantiate()
		arms.add_child(weapon_scene)
		player_current_weapon_scene = weapon
		player_current_weapon = weapon_scene
		player_current_weapon.aim_ray = aim_ray
		reload_picked_gun_ammo(parent)
		player_current_weapon.w_auto_mode = parent.auto_mode
		parent.queue_free()
		return true
	else:
		print("grupta değilmi")
		return false

# Silahı alırken bırakılan silahın mermisini alıyor,
# -1 ise silah ilk defa ele alınıyor demek o yüzden normal ful geliyor
func reload_picked_gun_ammo(weapon_picked: Node3D) -> void:
	var w_picked_total_ammo = weapon_picked.total_ammo
	var w_picked_inmagazine_ammo = weapon_picked.magazine_ammo
	if w_picked_inmagazine_ammo == -1 or w_picked_total_ammo == -1:
		player_current_weapon.w_total_ammo =  player_current_weapon.data.total_ammo
		player_current_weapon.w_magazine_ammo = player_current_weapon.data.magazine_size
	else:
		player_current_weapon.w_total_ammo = weapon_picked.total_ammo
		player_current_weapon.w_magazine_ammo = weapon_picked.magazine_ammo
#endregion

#region SIGNAL CONNECT SETTINGS
func connect_signal_current_weapon():
	if player_current_weapon.hud_update_ammo != null:
		player_current_weapon.hud_update_ammo.connect(hud._update_ammo_hud)
