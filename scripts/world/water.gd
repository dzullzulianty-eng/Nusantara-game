extends Node3D

var ground: ImageTexture
var ripples := NoiseTexture2D.new()

func _add(mesh: Mesh, tint: Color, speed: Vector2, pos := Vector3.ZERO) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("ground", ground)
	m.set_shader_parameter("ripples", ripples)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("speed", speed)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func build(map, terrain) -> void:
	var img := Image.create_from_data(227, 227, false, Image.FORMAT_RF, terrain.heights.to_byte_array())
	img.convert(Image.FORMAT_RH)
	ground = ImageTexture.create_from_image(img)
	ripples.seamless = true
	ripples.width = 256
	ripples.height = 256
	ripples.as_normal_map = true
	ripples.bump_strength = 6.0
	ripples.noise = FastNoiseLite.new()
	ripples.noise.frequency = 0.03
	var sea := PlaneMesh.new()
	sea.size = Vector2(600, 600)
	_add(sea, Color(0.015,0.10,0.15), Vector2(0.4,0.6))
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(600, 600)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.80,0.70,0.47).darkened(0.55)
	floor_mat.roughness = 1.0
	var bed := MeshInstance3D.new()
	bed.mesh = floor_mesh
	bed.material_override = floor_mat
	bed.position.y = -4.05
	add_child(bed)
	var lake := PlaneMesh.new()
	lake.size = Vector2(19, 19)
	_add(lake, Color(0.03,0.12,0.11), Vector2(0.2,0.15), Vector3(map.LAKE.x, 1.0, map.LAKE.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.0
	var path: Array[Vector3] = []
	for q in map.path:
		if map.height(q.x, q.z) < -1.5:
			break
		path.append(q)
	for i in path.size():
		var t := path[mini(i+1, path.size()-1)] - path[maxi(i-1, 0)]
		var side := Vector3(-t.z, 0, t.x).normalized() * 2.6 * clampf(i / 8.0, 0.15, 1.0)
		if i > 0:
			length += path[i].distance_to(path[i-1])
		for s in [1.0, -1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(2.6 - s * 2.6, length))
			st.add_vertex(path[i] + side * s)
	for i in path.size() - 1:
		var a := i * 2
		for k in [a, a+1, a+2, a+1, a+3, a+2]:
			st.add_index(k)
	_add(st.commit(), Color(0.05,0.15,0.12), Vector2(0.8, 2.0))
