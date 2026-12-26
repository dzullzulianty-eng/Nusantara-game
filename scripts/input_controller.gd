# Gestur sentuh: ketuk, geser 1 jari, cubit 2 jari (mouse: drag dan scroll)
extends Node
signal tapped(pos: Vector2)
const SLOP := 16.0
var camera
var hud
var touches := {}
var start := Vector2.ZERO
var start_ms := 0
var tap_ok := false

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if hud.blocks(e.position):
				return
			touches[e.index] = e.position
			tap_ok = touches.size() == 1
			start = e.position
			start_ms = Time.get_ticks_msec()
		elif touches.erase(e.index):
			if tap_ok and not e.canceled and Time.get_ticks_msec() - start_ms < 500:
				tapped.emit(e.position)
			tap_ok = false
	elif e is InputEventScreenDrag and touches.has(e.index):
		var old: Vector2 = touches[e.index]
		touches[e.index] = e.position
		if tap_ok:
			if e.position.distance_to(start) < SLOP:
				return
			tap_ok = false
		if touches.size() == 1:
			camera.pan(e.position - old)
		elif touches.size() == 2:
			for k in touches:
				if k != e.index:
					var other: Vector2 = touches[k]
					var before := old.distance_to(other)
					var after: float = e.position.distance_to(other)
					if before > 10.0 and after > 10.0:
						camera.zoom_at(before / after, (old + other) * 0.5)
					camera.pan((e.position - old) * 0.5)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom_at(0.9, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom_at(1.1, e.position)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touches.clear()
