extends Node

const Body := preload("res://mods/land_cruiser_79/body.gd")
const Truck := preload("res://mods/land_cruiser_79/truck.gd")
const Bed := preload("res://mods/land_cruiser_79/bed.gd")
const SCENE := "res://mods/land_cruiser_79/vehicles/land_cruiser_79.tscn"
const TITLE := "Land Cruiser 79"


func _mod_init(hood, mod: Dictionary) -> void:
	if not InputMap.has_action(&"land_cruiser_smoke"):
		InputMap.add_action(&"land_cruiser_smoke")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_H
		InputMap.action_add_event(&"land_cruiser_smoke", key)

	# Keep the game's vehicle controller, inventory and network synchronizers.
	var truck = load("res://scenes/vehicles/base_van.tscn").instantiate()
	# Replacing a script resets its exported values. Retain the van tuning.
	var tuning := {}
	for prop in truck.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.usage & PROPERTY_USAGE_STORAGE:
			tuning[prop.name] = truck.get(prop.name)
	truck.set_script(Truck)
	for field in tuning:
		truck.set(field, tuning[field])
	truck.name = "LandCruiser79"
	# Our own copy: the van's is shared by every van.
	var sync = truck.get_node("Sync")
	sync.replication_config = sync.replication_config.duplicate()
	sync.replication_config.add_property(^".:net_smoke")
	sync.replication_config.property_set_replication_mode(^".:net_smoke",
		SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	truck.display_name = TITLE
	truck.paint_path = ""
	truck.trunk_slots = 12
	truck.max_speed = 20.5
	truck.max_occupants = 2
	truck.all_wheel_drive = true
	# Over the middle of this wheelbase. The van's sits far enough back to roll it.
	truck.center_of_mass_at = Vector3(0, 0.1, (Body.FRONT_AXLE + Body.REAR_AXLE) / 2.0 * Body.SIZE)
	truck.cabin_offset = Vector3(0, 1.1, 0.2) * Body.SIZE
	truck.cabin_size = Vector3(2, 1.5, 1.7) * Body.SIZE
	truck.seat_offset = Vector3(0.4, 0.86, -0.05) * Body.SIZE

	truck.get_node("Model").free()
	var model: Node3D = Body.new().build()
	model.name = "Model"
	truck.add_child(model)
	# The controller adopts Col_Chassis shapes and Wheel_* meshes on spawn.
	for i in Body.HULL.size():
		_hull(model, "Col_Chassis%d" % i, Body.HULL[i])
	model.owner = truck
	for part in model.find_children("*", "", true, false):
		part.owner = truck

	var cargo = truck.get_node("CargoBay")
	cargo.set_script(Bed)
	cargo.position = Body.BED.get_center() * Body.SIZE
	cargo.size = Body.BED.size * Body.SIZE
	cargo.open_faces = Bed.Face.TOP | Bed.Face.BACK
	cargo.entry_margin = 0.65
	truck.get_node("SpotLight3D4").position = Body.LAMP_AT * Vector3(-1, 1, 1) * Body.SIZE
	truck.get_node("SpotLight3D5").position = Body.LAMP_AT * Body.SIZE

	var packed := PackedScene.new()
	var result := packed.pack(truck)
	truck.free()
	if result != OK:
		hood.log_error("Could not pack Land Cruiser scene", mod.id)
		return
	hood.replace_resource(SCENE, packed, mod.id)
	hood.vehicles.add_to_dealer({
		"id": &"land_cruiser_79", "scene": SCENE, "name": TITLE, "price": 5200,
		"glyph": &"truck", "picture": hood.assets.texture("preview.png", mod.dir),
		"blurb": "Single cab in Sandy Taupe. Two seats, a long open bed and 12 slots. Hold H to roll coal.",
	}, mod.id)


func _hull(model: Node3D, label: String, box: AABB) -> void:
	var shape := BoxShape3D.new()
	shape.size = box.size * Body.SIZE
	var collider := CollisionShape3D.new()
	collider.name = label
	collider.shape = shape
	collider.position = box.get_center() * Body.SIZE
	model.add_child(collider)
