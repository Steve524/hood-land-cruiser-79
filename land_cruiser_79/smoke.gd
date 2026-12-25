extends GPUParticles3D
## Black diesel smoke from the bed stack: a tight jet that swells, browns and
## hangs over the street.


func _init() -> void:
	emitting = false
	amount = 320
	lifetime = 7.0
	randomness = 0.4
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The cloud stays behind while the truck drives on.
	visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 4.8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.disable_fog = true
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = _puff()
	mat.distance_fade_min_distance = 3.0
	mat.distance_fade_max_distance = 8.0
	quad.material = mat
	draw_pass_1 = quad

	var flow := ParticleProcessMaterial.new()
	flow.direction = Vector3(0, 1, -0.7)
	flow.spread = 13.0
	flow.initial_velocity_min = 3.2
	flow.initial_velocity_max = 5.6
	# At speed, drag the cloud along so it trails the truck.
	flow.inherit_velocity_ratio = 0.5
	flow.damping_min = 2.2
	flow.damping_max = 3.2
	flow.gravity = Vector3(0.12, -0.12, 0)
	flow.angle_min = 0.0
	flow.angle_max = 360.0
	flow.turbulence_enabled = true
	flow.turbulence_noise_strength = 1.6
	flow.turbulence_noise_scale = 2.5
	flow.turbulence_influence_min = 0.05
	flow.turbulence_influence_max = 0.16
	flow.scale_min = 0.4
	flow.scale_max = 1.4
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.07))
	swell.add_point(Vector2(0.04, 0.26))
	swell.add_point(Vector2(0.15, 0.48))
	swell.add_point(Vector2(1.0, 1.0))
	flow.scale_curve = CurveTexture.new()
	flow.scale_curve.curve = swell
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.4, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(0.02, 0.02, 0.025, 1.0), Color(0.05, 0.048, 0.045, 0.9),
		Color(0.1, 0.092, 0.085, 0.65), Color(0.2, 0.185, 0.17, 0.0)])
	flow.color_ramp = GradientTexture1D.new()
	flow.color_ramp.gradient = fade
	process_material = flow


## The driver's chase camera rides in the plume: thin the smoke in front of it.
func see_through(on: bool) -> void:
	var mode := BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA if on else BaseMaterial3D.DISTANCE_FADE_DISABLED
	var mat := (draw_pass_1 as QuadMesh).material as StandardMaterial3D
	if mat.distance_fade_mode != mode:
		mat.distance_fade_mode = mode


## A lumpy round puff at the game's chunky texture scale.
static func _puff() -> ImageTexture:
	var side := 24
	var noise := FastNoiseLite.new()
	noise.seed = 79
	noise.frequency = 0.16
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var edge := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * side / 2.0) / (side / 2.0)
			var lump := noise.get_noise_2d(x, y)
			var alpha := clampf((1.0 - edge + lump * 0.7) * 2.4, 0.0, 1.0) if edge < 1.0 else 0.0
			var shade := 1.0 + lump * 0.5
			image.set_pixel(x, y, Color(minf(shade, 1.0), minf(shade, 1.0), minf(shade, 1.0), alpha))
	return ImageTexture.create_from_image(image)
