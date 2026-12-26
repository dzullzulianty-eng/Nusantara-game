extends RefCounted
const HALF := 112
const LAKE := Vector2(-26, 20)
const VILLAGE := Vector2(26, 8)
# x, tinggi air, z
const RIVER := [Vector3(-30,6,-30), Vector3(-20,3.6,-20), Vector3(-16,2.6,-4), Vector3(-2,1.9,6), Vector3(0,1.2,24), Vector3(10,0.6,40), Vector3(16,0.15,56), Vector3(20,0.03,74)]
# x, z, tinggi, radius
const PEAKS := [Vector4(-38,-38,19,15), Vector4(-14,-48,13,12), Vector4(-50,-10,12,12), Vector4(36,-28,7,13), Vector4(8,-34,5,11), Vector4(-42,8,4,10)]

var noise := FastNoiseLite.new()
var path: Array[Vector3] = []

func _init() -> void:
	noise.seed = 1400
	noise.frequency = 0.035
	var last := RIVER.size() - 1
	for i in last:
		for s in 6:
			path.append(RIVER[i].cubic_interpolate(RIVER[i+1], RIVER[maxi(i-1,0)], RIVER[mini(i+2,last)], s / 6.0))
	path.append(RIVER[last])

# hasil: (jarak ke sungai, tinggi air)
func river_info(p: Vector2) -> Vector2:
	var best := Vector2(1e9, 0)
	for i in path.size() - 1:
		var a := Vector2(path[i].x, path[i].z)
		var ab := Vector2(path[i+1].x, path[i+1].z) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best.x:
			best = Vector2(d, lerpf(path[i].y, path[i+1].y, t))
	return best

func height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var n := noise.get_noise_2d(x, z)
	var h := 1.8 + n * 1.8
	for k in PEAKS:
		var d2: float = p.distance_squared_to(Vector2(k.x, k.y)) / (k.w * k.w)
		h += k.z * exp(-d2 * 1.6) * (1.0 + noise.get_noise_2d(x * 3, z * 3) * 0.4)
	h = lerpf(1.7 + n * 0.25, h, smoothstep(13.0, 23.0, p.distance_to(VILLAGE)))
	var dl := p.distance_to(LAKE)
	if dl < 9.0:
		h = 1.0 - 1.8 * (1.0 - pow(dl / 9.0, 2))
	elif dl < 15.0:
		h = lerpf(1.35, h, smoothstep(9.0, 15.0, dl))
	var r := river_info(p)
	if r.x < 2.6:
		h = r.y - 0.15 - 0.9 * (1.0 - pow(r.x / 2.6, 2))
	elif r.x < 9.0:
		h = lerpf(r.y + 0.35, h, smoothstep(2.6, 9.0, r.x))
	var edge := p.length() / 98.0 + noise.get_noise_2d(x * 0.8 + 99.0, z * 0.8) * 0.22
	return lerpf(-4.0, h, smoothstep(1.08, 0.84, edge))
