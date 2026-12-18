extends RefCounted
## The road through the hook scene. It runs toward -Z and gently snakes in X.

const START_Z := 600.0
const END_Z := -1250.0


static func x_at(z: float) -> float:
	return 16.0 * sin(z * 0.0065 + 0.6) + 5.0 * sin(z * 0.017 + 2.0)


static func point(z: float) -> Vector3:
	return Vector3(x_at(z), 0.0, z)


## Unit vector pointing the way traffic drives (toward -Z).
static func forward(z: float) -> Vector3:
	return (point(z - 1.0) - point(z + 1.0)).normalized()


## Unit vector to the driver's right.
static func right(z: float) -> Vector3:
	var f := forward(z)
	return Vector3(-f.z, 0.0, f.x)
