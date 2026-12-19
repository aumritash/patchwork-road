extends RefCounted
## A spatial hash of the world's solid circles (game/world/solids.gd), so the
## truck and the raiders only test what's near them.

const CELL := 16.0

var _cells := {}


func _init(circles: Array[Vector3]) -> void:
	for c in circles:
		add(c)


func add(c: Vector3) -> void:
	var r := c.z
	var x0 := int(floor((c.x - r) / CELL))
	var x1 := int(floor((c.x + r) / CELL))
	var z0 := int(floor((c.y - r) / CELL))
	var z1 := int(floor((c.y + r) / CELL))
	for i in range(x0, x1 + 1):
		for j in range(z0, z1 + 1):
			var key := Vector2i(i, j)
			if not _cells.has(key):
				_cells[key] = []
			(_cells[key] as Array).append(c)


## Circles (x, z, radius) that overlap a circle at (x, z) with radius `r`.
func query(x: float, z: float, r: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var x0 := int(floor((x - r) / CELL))
	var x1 := int(floor((x + r) / CELL))
	var z0 := int(floor((z - r) / CELL))
	var z1 := int(floor((z + r) / CELL))
	for i in range(x0, x1 + 1):
		for j in range(z0, z1 + 1):
			var cell: Array = _cells.get(Vector2i(i, j), [])
			for c: Vector3 in cell:
				var reach := r + c.z
				if Vector2(c.x - x, c.y - z).length_squared() < reach * reach and not out.has(c):
					out.append(c)
	return out
