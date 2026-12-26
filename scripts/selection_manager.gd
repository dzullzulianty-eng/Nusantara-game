# Pemilihan objek; select_in_rect disiapkan untuk banyak unit di tahap berikutnya
extends Node3D
signal selection_changed(items: Array)
var camera
var terrain
var map
var selectables: Array = []  # {name, pos, height, radius}
var selected: Array = []
var command := Callable()

func _process(_d: float) -> void:
	if selected.any(func(it): return it.get("gone", false)):
		select(selected.filter(func(it): return not it.get("gone", false)))
	for i in selected.size():
		rings.get_child(i).position = selected[i].pos + Vector3.UP * 0.2
var rings := Node3D.new()
var marker: MeshInstance3D

func _ready() -> void:
	add_child(rings)
	marker = _ring(Color(1.0, 0.95, 0.75))
	marker.visible = false
	add_child(marker)

func _ring(color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.82
	mesh.outer_radius = 1.0
	mesh.rings = 32
	mesh.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.render_priority = 10
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func select(items: Array) -> void:
	selected = items
	for c in rings.get_children():
		rings.remove_child(c)
		c.queue_free()
	for it in items:
		var r := _ring(Color(1.0, 0.76, 0.2))
		r.position = it.pos + Vector3.UP * 0.2
		r.scale = Vector3.ONE * it.radius * 1.4
		rings.add_child(r)
	selection_changed.emit(selected)

func select_in_rect(rect: Rect2) -> void:
	select(selectables.filter(func(it): return not it.get("hidden", false) and rect.has_point(camera.unproject_position(it.pos + Vector3.UP * it.height * 0.5))))

func ground_point(screen: Vector2) -> Vector3:
	var from: Vector3 = camera.project_ray_origin(screen)
	var dir: Vector3 = camera.project_ray_normal(screen)
	var t := 0.0
	while t < 350.0:
		var p := from + dir * t
		var h := 0.0
		if absf(p.x) < 112.0 and absf(p.z) < 112.0:
			h = maxf(terrain.get_height(p.x, p.z), 0.0)
			if Vector2(p.x, p.z).distance_to(map.LAKE) < 9.0:
				h = maxf(h, 1.0)
		if p.y <= h:
			return Vector3(p.x, h, p.z)
		t += 0.5
	return from + dir * 120.0

func tap(screen: Vector2) -> void:
	var from: Vector3 = camera.project_ray_origin(screen)
	var dir: Vector3 = camera.project_ray_normal(screen)
	var ground := ground_point(screen)
	var best := {}
	var best_t := (ground - from).dot(dir) + 1.5
	for it in selectables:
		if it.get("hidden", false):
			continue
		var c := Geometry3D.get_closest_points_between_segments(from, from + dir * 350.0, it.pos, it.pos + Vector3.UP * it.height)
		var t := (c[0] - from).dot(dir)
		if c[0].distance_to(c[1]) < it.radius and t < best_t:
			best = it
			best_t = t
	if command.is_valid() and command.call(selected, best, ground):
		_show_marker(ground)
	elif best.is_empty():
		select([])
		_show_marker(ground)
		camera.focus_on(ground)
	else:
		marker.visible = false
		select([best])

func _show_marker(p: Vector3) -> void:
	marker.position = p + Vector3.UP * 0.2
	marker.scale = Vector3.ONE * 2.0
	marker.visible = true
	var tw := marker.create_tween()
	tw.tween_property(marker, "scale", Vector3.ONE * 0.8, 0.35)
	tw.tween_interval(0.8)
	tw.tween_callback(marker.hide)
