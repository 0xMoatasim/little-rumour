class_name ShaderPrewarm
extends Node

# Lightweight multi-shader & material pre-warmer plus distant prop culling.
# Draws tiny micro-quads for 2 frames right after level load so WebGL compiles
# shaders upfront instead of hitching on the first letter drop, gust, or bubble,
# then queues itself free with zero orphan node leaks.

var _frames_left: int = 2
var _rig: Node3D = null
var _pending_shaders: Array[String] = []
var _quad: QuadMesh = null


static func run(host: Node) -> void:
	if host == null or not is_instance_valid(host):
		return
	if DisplayServer.get_name() == "headless":
		return
	if host.get_node_or_null("ShaderPrewarm") != null:
		return
	var pw := ShaderPrewarm.new()
	pw.name = "ShaderPrewarm"
	host.add_child(pw)


func _ready() -> void:
	_rig = Node3D.new()
	_rig.name = "PrewarmQuads"
	_rig.position = Vector3(0.0, -30.0, 0.0)
	add_child(_rig)

	_quad = QuadMesh.new()
	_quad.size = Vector2(0.02, 0.02)

	_pending_shaders = [
		"res://shaders/comic_bubble_billboard.gdshader",
		"res://shaders/wind_ribbon.gdshader",
		"res://shaders/shush_warning_ring.gdshader",
		"res://shaders/drop_reticle.gdshader",
		"res://shaders/sunbeam_hotspot.gdshader",
		"res://shaders/stylized_surface.gdshader",
		"res://shaders/toon_outline.gdshader",
	]
	# Stagger first batch immediately (max 2 shaders per frame to avoid WebGL compile hitches)
	_spawn_shader_batch(2)


func _spawn_shader_batch(max_count: int) -> void:
	var n: int = 0
	while n < max_count and not _pending_shaders.is_empty():
		var sp: String = _pending_shaders.pop_back()
		if ResourceLoader.exists(sp):
			var sh: Shader = ResourceLoader.load(sp) as Shader
			if sh != null and _rig != null and is_instance_valid(_rig):
				var mi := MeshInstance3D.new()
				mi.mesh = _quad
				mi.extra_cull_margin = 4096.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var sm := ShaderMaterial.new()
				sm.shader = sh
				mi.material_override = sm
				_rig.add_child(mi)
		n += 1


func _process(_delta: float) -> void:
	if not _pending_shaders.is_empty():
		_spawn_shader_batch(2)
		return
	_frames_left -= 1
	if _frames_left <= 0:
		if _rig != null and is_instance_valid(_rig):
			_rig.queue_free()
		queue_free()


static func apply_distance_culling(root: Node, max_dist: float = 115.0) -> void:
	if root == null or not is_instance_valid(root):
		return
	var tokens: PackedStringArray = [
		"lamp", "bench", "flower", "bunting", "lantern", "shrub", "bush",
		"planter", "stool", "table", "petal", "butterfly", "mote", "cone",
		"postbox", "bollard", "pot", "baguette", "crate", "rope"
	]
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var low: String = mi.name.to_lower()
			var hit: bool = false
			for tok: String in tokens:
				if low.contains(tok):
					hit = true
					break
			if hit and mi.visibility_range_end <= 0.0:
				mi.visibility_range_end = max_dist
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		for ch: Node in cur.get_children():
			stack.append(ch)
