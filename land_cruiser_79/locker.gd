extends "res://scripts/props/storage_container.gd"

@onready var truck := get_parent() as Vehicle


func _ready() -> void:
	# A vehicle attachment, never a separate placed prop or loot source.
	collision_layer = 0
	collision_mask = 0
	storage_label = "Land Cruiser tailgate"
	interactable.display_name = storage_label
	interactable.prompt_provider = _prompt
	interactable.usable_check = _can_use
	interactable.interact_priority = 3
	interactable.punch_on_interact = false
	interactable.interacted.connect(_toggle)


func _prompt(_player: Node) -> String:
	return "Close tailgate" if truck.net_trunk_l > 0.5 else "Open tailgate"


func _in_reach(player: Player) -> bool:
	return truck.net_trunk_l > 0.5 and _can_use(player)


func _can_use(player: Player) -> bool:
	return player != null and not player.is_in_vehicle() and truck.is_unlocked() \
		and not truck.is_wrecked() and truck.net_driver == 0 and truck._planar_speed() < 0.5 \
		and player.global_position.distance_to(global_position) <= 3.4


func _toggle(player: Player) -> void:
	truck.net_trunk_l = 1.0 - truck.net_trunk_l
	if truck.net_trunk_l > 0.5:
		if player.is_local:
			_open_ui_local()
		else:
			_open_ui.rpc_id(player.peer_id)
