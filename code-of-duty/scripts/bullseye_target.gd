extends StaticBody3D

var default_health

func _ready() -> void:
	$RespawnTimer.one_shot = true
	default_health = $HealthComponent.health


func _on_health_component_die() -> void:
	$AnimationPlayer.play("bullseye_target_anim/dead")
	$CollisionShape3D.disabled = true
	$RespawnTimer.start()


func _on_respawn_timer_timeout() -> void:
	$AnimationPlayer.play("bullseye_target_anim/respawn")
	$CollisionShape3D.disabled = false
	$HealthComponent.health = default_health
