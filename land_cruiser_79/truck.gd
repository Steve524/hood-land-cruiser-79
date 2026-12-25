extends "res://scripts/vehicles/vehicle.gd"

const Body := preload("res://mods/land_cruiser_79/body.gd")
const Locker := preload("res://mods/land_cruiser_79/locker.gd")
const Smoke := preload("res://mods/land_cruiser_79/smoke.gd")
const HINTS := &"land_cruiser_79"
const PUFF := 0.9 # Seconds of smoke from a tap.

## The stack is smoking. The driver's pose Sync sends it.
var net_smoke := false

var _puff := 0.0
var _hints_shown := false
var _smoke: Smoke


func _bind_trunk() -> void:
	super()
	# Add after the chassis pass, which removes imported physics bodies.
	var locker := Locker.new()
	locker.name = "Locker"
	locker.position = (Body.HINGE + Vector3(0, 0.2, -0.05)) * Body.SIZE
	inventory.reparent(locker)
	var handle := Interactable.new()
	handle.name = "Interactable"
	var box := BoxShape3D.new()
	box.size = Vector3(1.62, 0.65, 0.36) * Body.SIZE
	var hit := CollisionShape3D.new()
	hit.shape = box
	handle.add_child(hit)
	locker.add_child(handle)
	add_child(locker)
	inventory.changed.connect(_locker_changed)
	_smoke = Smoke.new()
	_smoke.position = Body.STACK * Body.SIZE
	add_child(_smoke)


func _locker_changed() -> void:
	if NetUtil.is_server(self):
		SaveGame.mark_dirty(self)


func to_save_state() -> Dictionary:
	var state := super()
	state["locker"] = inventory.to_save_array()
	return state


func apply_save_state(data: Variant) -> void:
	super(data)
	if data is Dictionary and data.get("locker") is Array:
		inventory.from_save_array(data["locker"])


func _exit_tree() -> void:
	super()
	_show_key(false)


## The hint box shows one source at a time: repeat the game's driving rows
## under ours, at a higher priority. Only the driven truck clears them.
func _show_key(on: bool) -> void:
	var game: Dictionary = InputHints._sources.get(&"hud", {})
	if on and not game.is_empty():
		InputHints.publish(HINTS, [["land_cruiser_smoke", "Roll coal"]] + game.rows, game.title, game.tone, 1)
		_hints_shown = true
	elif _hints_shown:
		InputHints.clear(HINTS)
		_hints_shown = false


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_node_ready():
		return
	var active := not net_wrecked and _is_local_driver() and UIManager.movement_has_focus()
	_show_key(active)
	if is_multiplayer_authority():
		_puff = PUFF if active and Input.is_action_pressed(&"land_cruiser_smoke") else _puff - delta
		net_smoke = active and _puff > 0.0
	_smoke.see_through(_is_local_driver())
	_smoke.emitting = net_smoke and net_driver != 0 and not net_wrecked
	if net_wrecked:
		return
	# The van's replicated left rear door channel drives the single gate.
	if NetUtil.is_server(self) and net_trunk_l > 0.0 and net_driver != 0:
		net_trunk_l = 0.0
	var gate := $Model/Tailgate as Node3D
	var angle := -net_trunk_l * PI / 2.0
	if not is_equal_approx(gate.rotation.x, angle):
		gate.rotation.x = move_toward(gate.rotation.x, angle, delta * 4.5)
		$CargoBay.wake()
