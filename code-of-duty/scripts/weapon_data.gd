class_name WeaponData
extends Resource

@export var weapon_name: String = ""
@export var damage: int = 25
@export var fire_rate: float = 0.2
@export var magazine_size: int = 30
@export var total_ammo: int = 180
@export var reload_time: float = 2.0
@export var weapon_pickup_model: PackedScene = null
@export var auto_mod: bool = false

@export var max_spread: float = 4.0
@export var spread_per_shot: float = 0.4
@export var spread_recovery: float = 2.0


@export_category("RECOIL SETTINGS")
@export var recoil_x: float = 0.03 #Dalganın hızını belirliyor
@export var recoil_z: float = 0.09 #Dalganın hızını belirliyor
@export var recoil_return: float = 12.0

@export_category("PLAYER CAMERA RECOIL SETTINGS")
@export var recoil_player_cam_per_s_x: float = 0.04 #Rotation değişkenidir, kamerayı yukarı sarsar
@export var recoil_player_cam_per_s_y: float = 0.03 #Rotation değişkenidir, camerayı sağa sola sarsa
@export var recoil_player_cam_return_amount: float = 1.6
