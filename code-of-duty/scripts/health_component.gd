class_name HealthComponent
extends Node3D

@export var health: int = 100
signal die

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func is_dead():
	if health <= 0:
		die.emit()
	
func take_damage(damage: int) -> void:
	health -= damage
	is_dead()
