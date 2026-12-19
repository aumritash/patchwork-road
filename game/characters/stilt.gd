extends Node3D
## The stride is driven by the night encounter. Keep both segments in model
## space so taller Stilts can share the same assets.
const UPPER := 3.18
const LOWER := 4.1
const THIGH := preload("res://assets/models/stilt_thigh.glb")
const SHIN := preload("res://assets/models/stilt_shin.glb")
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []

func _init() -> void:
	add_child(preload("res://assets/models/stilt.glb").instantiate())
	for i in 2:
		thighs.append(THIGH.instantiate())
		shins.append(SHIN.instantiate())
		add_child(thighs[i])
		add_child(shins[i])
		plant(i,Vector3(-.74 if i == 0 else .74,0,-.28))

func plant(i: int, foot: Vector3) -> void:
	var side := -1.0 if i == 0 else 1.0
	var hip := Vector3(side*.26,7.,0)
	var line := foot-hip
	var span := clampf(line.length(),LOWER-UPPER+.01,UPPER+LOWER-.01)
	var axis := line.normalized()
	var bend := Vector3(side*.32,0,1).slide(axis).normalized()
	var projection := (UPPER*UPPER - LOWER*LOWER + span*span)/(2.*span)
	var knee := hip+axis*projection+bend*sqrt(maxf(0,UPPER*UPPER-projection*projection))
	thighs[i].transform = Transform3D(Basis(Quaternion(Vector3.DOWN,(knee-hip).normalized())),hip)
	shins[i].transform = Transform3D(Basis(Quaternion(Vector3.DOWN,(hip+axis*span-knee).normalized())),knee)
