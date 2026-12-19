extends Node3D

var default_health

func _ready() -> void:
	$BullseyeHostageTarget/RespawnTimer.one_shot = true
	default_health = $BullseyeHostageTarget/HealthComponent.health


func _on_health_component_die() -> void:
	$AnimationPlayer.play("bullseye_target_anim/dead")
	$BullseyeHostageTarget/CollisionShape3D.disabled = true
	$BullseyeHostageTarget/RespawnTimer.start()


func _on_respawn_timer_timeout() -> void:
	$AnimationPlayer.play("bullseye_target_anim/respawn")
	$BullseyeHostageTarget/CollisionShape3D.disabled = false
	$BullseyeHostageTarget/HealthComponent.health = default_health
