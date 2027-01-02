class_name HealthComponent
extends Node

signal health_changed(current: float, maximum: float)
signal mana_changed(current: float, maximum: float)
signal shield_changed(current: float)
signal damaged(data: DamageData, applied: float)
signal died(data: DamageData)

var max_health: float = 100.0
var current_health: float = 100.0
var max_mana: float = 0.0
var current_mana: float = 0.0
var hp_regen: float = 0.0
var mana_regen: float = 0.0
var shield: float = 0.0
var shield_time_remaining: float = 0.0
var invulnerability_remaining: float = 0.0
var regen_enabled: bool = false
var is_dead: bool = false
var last_damage: DamageData = null
var _signal_timer: float = 0.0


func configure(
	new_max_health: float,
	new_max_mana: float,
	new_hp_regen: float,
	new_mana_regen: float,
	enable_regen: bool = true,
	fill_resources: bool = true,
) -> void:
	max_health = maxf(1.0, new_max_health)
	max_mana = maxf(0.0, new_max_mana)
	hp_regen = maxf(0.0, new_hp_regen)
	mana_regen = maxf(0.0, new_mana_regen)
	regen_enabled = enable_regen
	if fill_resources:
		current_health = max_health
		current_mana = max_mana
	current_health = clampf(current_health, 0.0, max_health)
	current_mana = clampf(current_mana, 0.0, max_mana)
	is_dead = current_health <= 0.0
	_emit_all()


func update_limits(new_max_health: float, new_max_mana: float, new_hp_regen: float, new_mana_regen: float) -> void:
	var health_delta := maxf(0.0, new_max_health - max_health)
	var mana_delta := maxf(0.0, new_max_mana - max_mana)
	max_health = maxf(1.0, new_max_health)
	max_mana = maxf(0.0, new_max_mana)
	hp_regen = maxf(0.0, new_hp_regen)
	mana_regen = maxf(0.0, new_mana_regen)
	if not is_dead:
		current_health = clampf(current_health + health_delta, 0.0, max_health)
		current_mana = clampf(current_mana + mana_delta, 0.0, max_mana)
	_emit_all()


func take_damage(data: DamageData) -> float:
	if is_dead or invulnerability_remaining > 0.0 or data == null:
		return 0.0
	var remaining := maxf(0.0, data.amount)
	var absorbed := minf(shield, remaining)
	if absorbed > 0.0:
		shield -= absorbed
		remaining -= absorbed
		if shield <= 0.0:
			shield = 0.0
			shield_time_remaining = 0.0
		shield_changed.emit(shield)
	var applied := minf(current_health, remaining)
	current_health = maxf(0.0, current_health - remaining)
	last_damage = data
	damaged.emit(data, applied)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		is_dead = true
		died.emit(data)
	return applied


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := current_health
	current_health = minf(max_health, current_health + amount)
	var healed := current_health - before
	if healed > 0.0:
		health_changed.emit(current_health, max_health)
	return healed


func add_shield(amount: float, duration: float = 0.0) -> void:
	if is_dead or amount <= 0.0:
		return
	shield += amount
	shield_time_remaining = maxf(shield_time_remaining, duration)
	shield_changed.emit(shield)


func restore_mana(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := current_mana
	current_mana = minf(max_mana, current_mana + amount)
	var restored := current_mana - before
	if restored > 0.0:
		mana_changed.emit(current_mana, max_mana)
	return restored


func consume_mana(amount: float) -> bool:
	if is_dead or amount <= 0.0:
		return true
	if current_mana + 0.001 < amount:
		return false
	current_mana = maxf(0.0, current_mana - amount)
	mana_changed.emit(current_mana, max_mana)
	return true


func revive_full() -> void:
	is_dead = false
	current_health = max_health
	current_mana = max_mana
	shield = 0.0
	shield_time_remaining = 0.0
	invulnerability_remaining = 0.0
	_emit_all()


func set_invulnerable(duration: float) -> void:
	invulnerability_remaining = maxf(invulnerability_remaining, duration)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if invulnerability_remaining > 0.0:
		invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	if shield_time_remaining > 0.0:
		shield_time_remaining = maxf(0.0, shield_time_remaining - delta)
		if shield_time_remaining <= 0.0 and shield > 0.0:
			shield = 0.0
			shield_changed.emit(shield)
	if not regen_enabled:
		return
	var changed := false
	if current_health < max_health and hp_regen > 0.0:
		current_health = minf(max_health, current_health + hp_regen * delta)
		changed = true
	if current_mana < max_mana and mana_regen > 0.0:
		current_mana = minf(max_mana, current_mana + mana_regen * delta)
		changed = true
	if changed:
		_signal_timer += delta
		if _signal_timer >= 0.2:
			_signal_timer = 0.0
			health_changed.emit(current_health, max_health)
			mana_changed.emit(current_mana, max_mana)


func _emit_all() -> void:
	health_changed.emit(current_health, max_health)
	mana_changed.emit(current_mana, max_mana)
	shield_changed.emit(shield)
