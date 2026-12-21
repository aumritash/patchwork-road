extends RefCounted
## Ground height for things that drive and walk: the terrain, with the road's
## flat surface on top where the road is.

const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Route := preload("res://game/world/route.gd")


# Each stamp is (x,z,radius,depth). Buckets keep wheel sampling local.
static var cuts := {}
static var history:Array[Vector4] = []

static func reset() -> void:
	cuts.clear()
	history.clear()

static func stamp(mark:Vector4) -> void:
	history.append(mark)
	for x in range(floori((mark.x-mark.z)/8.),floori((mark.x+mark.z)/8.)+1):
		for z in range(floori((mark.y-mark.z)/8.),floori((mark.y+mark.z)/8.)+1):
			var key := Vector2i(x,z)
			if not cuts.has(key): cuts[key] = []
			cuts[key].append(mark)

static func offset(x:float,z:float) -> float:
	return sample_cuts(cuts,x,z)

static func sample_cuts(stamps:Dictionary,x:float,z:float) -> float:
	if stamps.is_empty(): return 0.
	var d := 0.
	for mark:Vector4 in stamps.get(Vector2i(floori(x/8.),floori(z/8.)),[]):
		var r := Vector2(x-mark.x,z-mark.y).length()/mark.z
		if r>=1.: continue
		r *= 1.+.083*sin(x*5.1+z*2.1)+.042*cos(z*8.4-x*2.3)
		var bowl := smoothstep(.04,.79,r)-1.
		var lip := .19*smoothstep(.57,.78,r)*(1.-smoothstep(.78,1.,r))
		d += mark.w*(bowl+lip)
	return clampf(d,-1.25,.34)

static func height(x: float, z: float) -> float:
	var h := TerrainBuilder.height(x, z)
	if Route.on_spur(x,z) or absf(x - Route.x_at(z)) < TerrainBuilder.ROAD_HALF_WIDTH + 0.3:
		h = maxf(h, TerrainBuilder.ROAD_Y)
	return h+offset(x,z)


static func on_road(x: float, z: float) -> bool:
	return Route.on_spur(x,z) or absf(x - Route.x_at(z)) < TerrainBuilder.ROAD_HALF_WIDTH + 0.6
