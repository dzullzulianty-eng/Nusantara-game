extends Node3D
const CHUNK := 56
const W := 227
var heights := PackedFloat32Array()

func _h(i: int, j: int) -> float:
	return heights[(j + 1) * W + i + 1]

var decks: Array = [] # jembatan: [Rect2, tinggi]

func get_height(x: float, z: float) -> float:
	for d in decks:
		if d[0].has_point(Vector2(x, z)):
			return maxf(d[1], _ground(x, z))
	return _ground(x, z)

func _ground(x: float, z: float) -> float:
	var fx := clampf(x + 112.0, 0.0, 223.99)
	var fz := clampf(z + 112.0, 0.0, 223.99)
	var i := int(fx)
	var j := int(fz)
	return lerpf(lerpf(_h(i,j), _h(i+1,j), fx-i), lerpf(_h(i,j+1), _h(i+1,j+1), fx-i), fz-j)

func _color(map, x: float, z: float, h: float, ny: float) -> Color:
	var n: float = map.noise.get_noise_2d(x * 2.7, z * 2.7)
	var c := Color(0.19,0.28,0.11).lerp(Color(0.43,0.43,0.20), clampf(n * 1.6 + 0.5, 0.0, 1.0))
	var soil := Color(0.52,0.46,0.36)
	var dv: float = Vector2(x, z).distance_to(map.VILLAGE) + n * 7.0
	c = c.lerp(soil, 1.0 - smoothstep(12.0, 18.0, dv))
	c = c.lerp(soil.darkened(0.25), 1.0 - smoothstep(2.8, 4.8, map.river_info(Vector2(x, z)).x + n * 2.0))
	c = c.lerp(Color(0.40,0.37,0.32), maxf(smoothstep(0.14, 0.32, 1.0 - ny), smoothstep(11.0, 15.0, h)))
	c = c.lerp(Color(0.70,0.63,0.47), 1.0 - smoothstep(0.45, 1.0, h + n * 0.4))
	return c.darkened(clampf(-h * 0.2, 0.0, 0.6))

func build(map) -> void:
	heights.resize(W * W)
	for j in W:
		for i in W:
			heights[j * W + i] = map.height(i - 113.0, j - 113.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/terrain.gdshader")
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	tex.noise = FastNoiseLite.new()
	tex.noise.frequency = 0.04
	mat.set_shader_parameter("detail", tex)
	var bump := tex.duplicate()
	bump.as_normal_map = true
	bump.bump_strength = 8.0
	mat.set_shader_parameter("bumps", bump)
	for cz in 4:
		for cx in 4:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in CHUNK + 1:
				for i in CHUNK + 1:
					var gi: int = cx * CHUNK + i
					var gj: int = cz * CHUNK + j
					var h := _h(gi, gj)
					var nrm := Vector3(_h(gi-1,gj) - _h(gi+1,gj), 2.0, _h(gi,gj-1) - _h(gi,gj+1)).normalized()
					st.set_normal(nrm)
					st.set_color(_color(map, gi - 112.0, gj - 112.0, h, nrm.y))
					st.add_vertex(Vector3(gi - 112.0, h, gj - 112.0))
			for j in CHUNK:
				for i in CHUNK:
					var a := j * (CHUNK + 1) + i
					var c := a + CHUNK + 1
					for k in [a, a+1, c, a+1, c+1, c]:
						st.add_index(k)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)
