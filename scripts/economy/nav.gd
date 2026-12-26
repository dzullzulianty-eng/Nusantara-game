extends RefCounted
var grid := AStarGrid2D.new()
var base := {}
var count := {}

func setup(map, terrain) -> void:
	grid.region = Rect2i(-112, -112, 224, 224)
	grid.offset = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-112, 112):
		for z in range(-112, 112):
			var p := Vector2(x + 0.5, z + 0.5)
			var h: float = terrain.get_height(p.x, p.y)
			if h < 0.35 or p.distance_to(map.LAKE) < 9.5 or map.river_info(p).x < 2.8 or absf(terrain.get_height(p.x + 1, p.y) - h) > 1.0 or absf(terrain.get_height(p.x, p.y + 1) - h) > 1.0:
				base[Vector2i(x, z)] = true
				grid.set_point_solid(Vector2i(x, z))

func cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori(p.x), -112, 111), clampi(floori(p.z), -112, 111))

func block(c: Vector2i, n: int) -> void:
	if grid.region.has_point(c):
		count[c] = count.get(c, 0) + n
		grid.set_point_solid(c, base.has(c) or count[c] > 0)

func solid(p: Vector2) -> bool:
	return grid.is_point_solid(Vector2i(floori(p.x), floori(p.y)))

# petak bebas terdekat dari p
func spot(p: Vector3) -> Vector2i:
	var c := cell(p)
	for r in 8:
		var best := c
		var bd := 1e9
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var q := c + Vector2i(x, z)
				var d := Vector2(q.x + 0.5, q.y + 0.5).distance_to(Vector2(p.x, p.z))
				if d < bd and grid.region.has_point(q) and not grid.is_point_solid(q):
					best = q
					bd = d
		if bd < 1e9:
			return best
	return c

func path(from: Vector3, to: Vector2i) -> PackedVector2Array:
	return grid.get_point_path(spot(from), to)
