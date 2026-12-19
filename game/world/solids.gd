extends RefCounted
## Things in the world you can run into, as upright circles on the ground
## (x, z, radius). The builders in props.gd and threats.gd register each solid
## thing as they place it; the demo turns the list into collision for the
## truck, the raiders and the player on foot. Marketing scenes ignore it.

static var circles: Array[Vector3] = []


static func clear() -> void:
	circles.clear()


static func add(x: float, z: float, radius: float) -> void:
	circles.append(Vector3(x, z, radius))
