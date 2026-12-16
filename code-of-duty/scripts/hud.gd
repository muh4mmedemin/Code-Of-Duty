extends Control

@onready var ammo_label = $AmmoContainer/Label

func _ready():
	pass
	


func _update_ammo_hud(magazine_ammo, total_ammo):
	var magazine_ammo_str = str(magazine_ammo)
	var total_ammo_str = str(total_ammo)
	var complate_string = magazine_ammo_str + "/" + total_ammo_str
	ammo_label.text = complate_string
