extends Node3D

var default_health

func _ready() -> void:
	$BullseyeTarget/RespawnTimer.one_shot = true
	default_health = $BullseyeTarget/HealthComponent.health


func _on_health_component_die() -> void:
	$AnimationPlayer.play("bullseye_target_anim/dead")
	$BullseyeTarget/CollisionShape3D.disabled = true
	$BullseyeTarget/RespawnTimer.start()


func _on_respawn_timer_timeout() -> void:
	$AnimationPlayer.play("bullseye_target_anim/respawn")
	$BullseyeTarget/CollisionShape3D.disabled = false
	$BullseyeTarget/HealthComponent.health = default_health
