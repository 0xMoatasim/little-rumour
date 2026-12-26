class_name AlpineBackdrop
extends Node3D

# Continuous SurfaceTool alpine foothill terrain using meadow_rock.gdshader,
# SwissChalets anchored to exact terrain height with deep 3.6m stone foundations,
# 3-tier MultiMesh Alpine pines, and sharp faceted snow-capped mountain ridges.

const MEADOW_ROCK_SHADER: Shader = preload("res://shaders/meadow_rock.gdshader")
const CHALET_SCENE: PackedScene = preload("res://scenes/world/buildings/SwissChalet.tscn")

var _chalet_xz: Array[Vector2] = []


func _ready() -> void:
	_build_contoured_foothill_terrain()
	_build_layered_hill_bands()
	_build_faceted_alpine_peaks()
	_build_exact_height_chalets()
	_build_three_tier_pine_forest()


func _build_layered_hill_bands() -> void:
	# 3 depth layers of stylized low-poly hills with vertex-color green variation
	var layer_specs: Array = [
		{"radius": 115.0, "height": 14.0, "count": 18, "col_a": Color.html("#5C9045"), "col_b": Color.html("#487735")},
		{"radius": 152.0, "height": 23.0, "count": 22, "col_a": Color.html("#4D7E42"), "col_b": Color.html("#3A6534")},
		{"radius": 188.0, "height": 34.0, "count": 24, "col_a": Color.html("#456D4A"), "col_b": Color.html("#365640")},
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l_idx: int in range(layer_specs.size()):
		var sp: Dictionary = layer_specs[l_idx] as Dictionary
		var rad: float = float(sp["radius"])
		var h_base: float = float(sp["height"])
		var cnt: int = int(sp["count"])
		var ca: Color = sp["col_a"] as Color
		var cb: Color = sp["col_b"] as Color
		for i: int in range(cnt):
			var a0: float = (TAU * float(i)) / float(cnt) + float(l_idx) * 0.17
			var a1: float = (TAU * float(i + 1)) / float(cnt) + float(l_idx) * 0.17
			var am: float = (a0 + a1) * 0.5
			var h_peak: float = h_base * (0.82 + 0.36 * absf(sin(float(i) * 1.9 + float(l_idx))))
			var p0 := Vector3(cos(a0) * rad, -1.0, sin(a0) * rad)
			var p1 := Vector3(cos(a1) * rad, -1.0, sin(a1) * rad)
			var pk := Vector3(cos(am) * (rad + 8.0), h_peak, sin(am) * (rad + 8.0))
			var col: Color = ca.lerp(cb, fmod(float(i) * 0.37, 1.0))
			st.set_color(col * 0.88)
			st.add_vertex(p0)
			st.set_color(col)
			st.add_vertex(pk)
			st.set_color(col * 0.88)
			st.add_vertex(p1)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 0.90
	var hills := MeshInstance3D.new()
	hills.name = "LayeredLowPolyHills"
	hills.mesh = st.commit()
	hills.material_override = mat
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hills)


static func get_terrain_y(x: float, z: float) -> float:
	# Exact deterministic terrain height shared between terrain mesh, chalets & pines.
	# Remains smoothly sunken just below city cobblestone (-0.08) inside +/-60m.
	var edge_d: float = maxf(absf(x) - 60.0, absf(z) - 60.0)
	if edge_d <= 0.0:
		return -0.08

	var ramp: float = clampf(edge_d / 28.0, 0.0, 1.0)
	ramp = ramp * ramp * (3.0 - 2.0 * ramp)

	var ridge_a: float = sin(x * 0.042 + 0.4) * cos(z * 0.038 - 0.3) * 7.5
	var ridge_b: float = sin((x + z) * 0.025) * 5.2
	var knoll: float = cos(x * 0.075 - z * 0.065) * 2.4
	var base_rise: float = minf(edge_d * 0.24, 24.0)

	var h: float = -0.08 + ramp * (2.5 + base_rise + ridge_a + ridge_b + knoll)
	return maxf(-0.08, h)


func _terrain_mat(snow_height: float, rock_l: Color, rock_d: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MEADOW_ROCK_SHADER
	m.set_shader_parameter("meadow_light", Color.html("#5B8E44"))
	m.set_shader_parameter("meadow_dark", Color.html("#3C662E"))
	m.set_shader_parameter("rock_light", rock_l)
	m.set_shader_parameter("rock_dark", rock_d)
	m.set_shader_parameter("snow_color", Color.html("#D6E0EB"))
	m.set_shader_parameter("snow_start_height", snow_height)
	m.set_shader_parameter("roughness_val", 0.90)
	return m


func _build_contoured_foothill_terrain() -> void:
	# Grid spanning -210..+210 at 6.0m step, skipping interior flat square (|x|<56 and |z|<56) cleanly
	var min_c: float = -210.0
	var max_c: float = 210.0
	var step: float = 6.0
	var cols: int = roundi((max_c - min_c) / step)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ix: int in range(cols):
		var x0: float = min_c + float(ix) * step
		var x1: float = x0 + step
		for iz: int in range(cols):
			var z0: float = min_c + float(iz) * step
			var z1: float = z0 + step
			var cx: float = (x0 + x1) * 0.5
			var cz: float = (z0 + z1) * 0.5
			if absf(cx) < 55.0 and absf(cz) < 55.0:
				continue

			var p00 := Vector3(x0, get_terrain_y(x0, z0), z0)
			var p10 := Vector3(x1, get_terrain_y(x1, z0), z0)
			var p01 := Vector3(x0, get_terrain_y(x0, z1), z1)
			var p11 := Vector3(x1, get_terrain_y(x1, z1), z1)

			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)

			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)

	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "AlpineFoothillsMesh"
	terrain.mesh = st.commit()
	terrain.material_override = _terrain_mat(999.0, Color.html("#787066"), Color.html("#524B43"))
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)


func _build_faceted_alpine_peaks() -> void:
	var peak_mat := _terrain_mat(36.0, Color.html("#586D84"), Color.html("#435469"))

	var peaks: Array = [
		[Vector2(-165.0, -185.0), 62.0, 86.0, 0.2],
		[Vector2(-85.0, -195.0), 68.0, 102.0, 0.7],
		[Vector2(0.0, -205.0), 76.0, 118.0, 1.1],
		[Vector2(90.0, -192.0), 66.0, 96.0, 1.8],
		[Vector2(170.0, -178.0), 60.0, 82.0, 2.3],

		[Vector2(-195.0, -82.0), 64.0, 84.0, 0.5],
		[Vector2(-200.0, 20.0), 68.0, 88.0, 1.4],
		[Vector2(-178.0, 130.0), 62.0, 76.0, 2.0],

		[Vector2(195.0, -76.0), 64.0, 82.0, 0.9],
		[Vector2(198.0, 28.0), 66.0, 84.0, 1.7],
		[Vector2(174.0, 135.0), 60.0, 74.0, 2.5],

		[Vector2(-88.0, 196.0), 68.0, 78.0, 0.4],
		[Vector2(16.0, 202.0), 72.0, 86.0, 1.2],
		[Vector2(110.0, 190.0), 64.0, 76.0, 2.1],
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for pk: Array in peaks:
		var xz: Vector2 = pk[0]
		var r: float = float(pk[1]) * 1.18
		var h: float = float(pk[2]) * 0.64
		var phase: float = float(pk[3])
		_append_faceted_mountain(st, Vector3(xz.x, -2.0, xz.y), r, h, phase)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "AlpineMountainPeaks"
	mi.mesh = st.commit()
	mi.material_override = peak_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _append_faceted_mountain(st: SurfaceTool, center: Vector3, radius: float, height: float, phase: float) -> void:
	# Multi-ridged angular peak (base -> jagged mid-shoulder ring -> sharp summit offset)
	var segs: int = 9
	var summit := center + Vector3(cos(phase) * radius * 0.08, height, sin(phase) * radius * 0.08)

	var mid_ring: Array[Vector3] = []
	var base_ring: Array[Vector3] = []
	for i: int in range(segs):
		var a: float = float(i) * TAU / float(segs) + phase
		var ridge_jag: float = 0.78 + 0.34 * absf(sin(float(i) * 2.1 + phase))
		var bx: float = center.x + cos(a) * radius * ridge_jag
		var bz: float = center.z + sin(a) * radius * ridge_jag
		base_ring.append(Vector3(bx, center.y, bz))

		var mid_r: float = radius * 0.58 * (0.86 + 0.22 * cos(float(i) * 1.7 - phase))
		var mid_h: float = center.y + height * (0.52 + 0.10 * sin(float(i) * 2.3 + phase))
		mid_ring.append(Vector3(center.x + cos(a + 0.14) * mid_r, mid_h, center.z + sin(a + 0.14) * mid_r))

	for i: int in range(segs):
		var n: int = (i + 1) % segs
		# Lower cliff quad split into two crisp angular facets
		st.add_vertex(base_ring[i])
		st.add_vertex(mid_ring[i])
		st.add_vertex(mid_ring[n])

		st.add_vertex(base_ring[i])
		st.add_vertex(mid_ring[n])
		st.add_vertex(base_ring[n])

		# Upper snow-crowned summit facet
		st.add_vertex(mid_ring[i])
		st.add_vertex(summit)
		st.add_vertex(mid_ring[n])


func _build_exact_height_chalets() -> void:
	# Carefully sampled foothill spots around the outer green meadows; each checks exact terrain slope
	# and anchors onto get_terrain_y(x, z) with a 3.6m carved stone foundation facing the city.
	var candidate_spots: Array[Vector2] = [
		Vector2(-76.0, -76.0), Vector2(-38.0, -82.0), Vector2(30.0, -84.0), Vector2(78.0, -74.0),
		Vector2(-82.0, -24.0), Vector2(-84.0, 22.0), Vector2(-78.0, 74.0),
		Vector2(82.0, -22.0), Vector2(82.0, 28.0), Vector2(76.0, 76.0),
		Vector2(-32.0, 84.0), Vector2(32.0, 84.0),
	]

	for i: int in range(candidate_spots.size()):
		var xz: Vector2 = candidate_spots[i]
		# Sample corners around footprint to seat cleanly above lowest slope side with deep foundation
		var yc: float = get_terrain_y(xz.x, xz.y)
		var y_min: float = minf(
			minf(get_terrain_y(xz.x - 3.0, xz.y - 3.0), get_terrain_y(xz.x + 3.0, xz.y - 3.0)),
			minf(get_terrain_y(xz.x - 3.0, xz.y + 3.0), get_terrain_y(xz.x + 3.0, xz.y + 3.0))
		)
		var y_anchor: float = lerpf(yc, y_min, 0.35)

		var ch: SwissChalet = CHALET_SCENE.instantiate() as SwissChalet
		ch.chalet_scale = 0.92 + fmod(float(i * 3), 3.0) * 0.08
		ch.foundation_depth = maxf(4.2, (yc - y_min) + 2.8)
		ch.enable_collisions = false
		ch.position = Vector3(xz.x, y_anchor, xz.y)
		# Face downhill toward central city plaza (0, 0, 0)
		ch.rotation.y = atan2(-xz.x, -xz.y) + deg_to_rad(fmod(float(i * 11), 16.0) - 8.0)
		add_child(ch)
		_chalet_xz.append(xz)


func _build_three_tier_pine_forest() -> void:
	# 3-Tier stylized Alpine pine trees (brown bark trunk + 3 overlapping dark-to-mid frond tiers)
	var positions: Array[Vector3] = []
	var scales: PackedFloat32Array = PackedFloat32Array()

	var idx: int = 0
	for angle_deg: int in range(0, 360, 3):
		var a: float = deg_to_rad(float(angle_deg))
		for ring_k: int in range(2):
			if ring_k == 1 and angle_deg % 6 != 0:
				continue
			var r: float = (69.0 + fmod(float(idx * 19), 20.0)) if ring_k == 0 else (94.0 + fmod(float(idx * 23), 26.0))
			var px: float = cos(a + float(ring_k) * 0.05) * r
			var pz: float = sin(a + float(ring_k) * 0.05) * r
			idx += 1

			# Keep clear of every chalet footprint!
			var near_chalet: bool = false
			for cxz: Vector2 in _chalet_xz:
				var dx: float = px - cxz.x
				var dz: float = pz - cxz.y
				if dx * dx + dz * dz < 68.0:
					near_chalet = true
					break
			if near_chalet:
				continue

			var py: float = get_terrain_y(px, pz)
			positions.append(Vector3(px, py - 0.15, pz))
			scales.append(0.85 + fmod(float(idx * 7), 6.0) * 0.13)

	var count: int = positions.size()
	if count == 0:
		return

	var m_bark := _flat_pine_mat(Color.html("#5C3B24"))
	var m_tier1 := _flat_pine_mat(Color.html("#366837"))
	var m_tier2 := _flat_pine_mat(Color.html("#437B42"))
	var m_tier3 := _flat_pine_mat(Color.html("#528D4E"))

	var mesh_trunk := CylinderMesh.new()
	mesh_trunk.top_radius = 0.28
	mesh_trunk.bottom_radius = 0.38
	mesh_trunk.height = 1.8
	mesh_trunk.radial_segments = 6

	var mesh_t1 := CylinderMesh.new()
	mesh_t1.top_radius = 0.65
	mesh_t1.bottom_radius = 2.45
	mesh_t1.height = 2.1
	mesh_t1.radial_segments = 8

	var mesh_t2 := CylinderMesh.new()
	mesh_t2.top_radius = 0.45
	mesh_t2.bottom_radius = 1.95
	mesh_t2.height = 1.9
	mesh_t2.radial_segments = 8

	var mesh_t3 := CylinderMesh.new()
	mesh_t3.top_radius = 0.14
	mesh_t3.bottom_radius = 1.40
	mesh_t3.height = 1.7
	mesh_t3.radial_segments = 8

	var specs: Array = [
		[mesh_trunk, m_bark, 0.90],
		[mesh_t1, m_tier1, 2.30],
		[mesh_t2, m_tier2, 3.65],
		[mesh_t3, m_tier3, 4.90],
	]

	for spec: Array in specs:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.instance_count = count
		mm.mesh = spec[0] as Mesh
		var y_off: float = float(spec[2])
		for i: int in range(count):
			var p: Vector3 = positions[i]
			var s: float = scales[i]
			var yaw: float = fmod(float(i) * 1.13, TAU)
			var b := Basis(Vector3.UP, yaw).scaled(Vector3(s, s * (0.94 + fmod(float(i), 3.0) * 0.06), s))
			mm.set_instance_transform(i, Transform3D(b, p + Vector3(0.0, y_off * s, 0.0)))
			var tint: float = 0.88 + fmod(float(i * 5), 7.0) * 0.035
			mm.set_instance_color(i, Color(tint, tint * 1.02, tint * 0.96, 1.0))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		var pmat: StandardMaterial3D = (spec[1] as StandardMaterial3D).duplicate() as StandardMaterial3D
		pmat.vertex_color_use_as_albedo = true
		inst.material_override = pmat
		inst.visibility_range_end = 260.0
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)


func _flat_pine_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.90
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m
