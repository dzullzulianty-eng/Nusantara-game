# Kamera isometrik ortografis: halus, berbatas, bentuk objek tidak berubah saat zoom
extends Camera3D
const S = preload("res://scripts/settings.gd")
const PITCH := 38.0
const MIN_SIZE := 18.0
const MAX_SIZE := 100.0
var target := Vector3(8, 1, 6)
var goal := Vector3(8, 1, 6)
var goal_size := 46.0

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = goal_size
	far = 400.0
	rotation_degrees = Vector3(-PITCH, 45, 0)
	current = true
	position = target + transform.basis.z * 120.0

func _process(delta: float) -> void:
	var t := 1.0 - exp(-14.0 * delta)
	target = target.lerp(goal, t)
	size = lerpf(size, goal_size, t)
	position = target + transform.basis.z * 120.0

# Makin jauh zoom, makin sempit area pusat kamera
func limit() -> float:
	var vp := get_viewport().get_visible_rect().size
	var extent := 0.3535 * goal_size * (vp.x / vp.y + 1.0 / sin(deg_to_rad(PITCH)))
	return clampf(133.0 - extent, 28.0, 84.0)

func _clamp() -> void:
	var l := limit()
	goal.x = clampf(goal.x, -l, l)
	goal.z = clampf(goal.z, -l, l)

func _ground_offset(rel: Vector2, s: float) -> Vector3:
	var u := s / get_viewport().get_visible_rect().size.y
	var fwd := Vector3(-transform.basis.z.x, 0, -transform.basis.z.z).normalized()
	return (transform.basis.x * rel.x - fwd * rel.y / sin(deg_to_rad(PITCH))) * u

func pan(rel: Vector2) -> void:
	goal -= _ground_offset(rel, goal_size) * S.data.sens
	_clamp()

# Zoom dengan titik di bawah jari tetap di tempatnya
func zoom_at(factor: float, screen_pos: Vector2) -> void:
	var from := screen_pos - get_viewport().get_visible_rect().size * 0.5
	var new_size := clampf(goal_size * factor, MIN_SIZE, MAX_SIZE)
	goal += _ground_offset(from, goal_size) - _ground_offset(from, new_size)
	goal_size = new_size
	_clamp()

func focus_on(p: Vector3) -> void:
	goal = Vector3(p.x, 1, p.z)
	_clamp()
