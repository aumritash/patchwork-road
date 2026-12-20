extends RefCounted
## The road through the hook scene. It runs toward -Z and gently snakes in X.

const ROAD_HALF_WIDTH := 5.8
# Track just inside the right lane centre to leave space for debris.
const DRIVING_OFFSET := ROAD_HALF_WIDTH * .41
const SPUR_HALF_WIDTH := 4.15
# The demo travels toward decreasing Z. Keep the station and yard 555 m apart.
const LAST_STOP_Z := 2475.
const FREIGHT_END_Z := LAST_STOP_Z - 1280.
const START_Z := 600.0
const END_Z := -1250.0


static func x_at(z: float) -> float:
	return 16.0 * sin(z * 0.0065 + 0.6) + 5.0 * sin(z * 0.017 + 2.0)


static func spur_x(z: float) -> float:
	var t := clampf((z-530.)/150.,0.,1.)
	return x_at(z)+17.*pow(sin(PI*t),2.)


static func on_spur(x: float, z: float, width := SPUR_HALF_WIDTH) -> bool:
	return z >= 530. and z <= 680. and absf(x-spur_x(z)) < width


static func point(z: float) -> Vector3:
	return Vector3(x_at(z), 0.0, z)


## Unit vector pointing the way traffic drives (toward -Z).
static func forward(z: float) -> Vector3:
	return (point(z - 1.0) - point(z + 1.0)).normalized()


## Unit vector to the driver's right.
static func right(z: float) -> Vector3:
	var f := forward(z)
	return Vector3(-f.z, 0.0, f.x)
