# bangunan sebagai sasaran serang (antarmuka sama dengan prajurit)
extends Node3D
const F = preload("res://scripts/factions.gd")
var a
var type := "bangunan"
var team := 0
var hp := 1
var max_hp := 1
var radius := 1.5
var item := {}
var cargo: Array = []
var on_destroy := Callable()
var reach := 0.0
var dmg := 0
var cool := 0.0

func p2() -> Vector2:
	return Vector2(position.x, position.z)
func ship() -> bool:
	return false
func tick(d: float) -> void:
	cool -= d
	if reach <= 0.0 or cool > 0.0:
		return
	cool = 1.5
	for u in a.list:
		if u.team != team and u.type != "bangunan" and u.hp > 0 and u.visible and p2().distance_to(u.p2()) <= reach:
			a.shoot(self, u, dmg + 4 * F.age[team])
			return
func shift(_v: Vector2) -> bool:
	return false
func hurt(dmg: int, _from) -> void:
	if hp <= 0:
		return
	hp -= maxi(1, dmg - 6 - F.wall(team))
	if hp <= 0:
		a.die(self)
