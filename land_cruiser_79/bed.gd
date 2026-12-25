extends "res://scripts/vehicles/vehicle_cargo.gd"


func setup(vehicle: Vehicle) -> void:
	_vehicle = vehicle
	face_check = _face_open_now
	add_cabin_wall(transform.affine_inverse() * vehicle._exit_body_box())


# The open top always takes throws. The rear wall follows the tailgate.
func _face_open_now(face: int) -> bool:
	return face == Face.TOP or (face == Face.BACK and _vehicle.net_trunk_l > 0.5)
