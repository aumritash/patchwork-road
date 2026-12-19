extends RefCounted
## Ground height for things that drive and walk: the terrain, with the road's
## flat surface on top where the road is.

const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Route := preload("res://game/world/route.gd")


static func height(x: float, z: float) -> float:
	var h := TerrainBuilder.height(x, z)
	if Route.on_spur(x,z) or absf(x - Route.x_at(z)) < TerrainBuilder.ROAD_HALF_WIDTH + 0.3:
		h = maxf(h, TerrainBuilder.ROAD_Y)
	return h


static func on_road(x: float, z: float) -> bool:
	return Route.on_spur(x,z) or absf(x - Route.x_at(z)) < TerrainBuilder.ROAD_HALF_WIDTH + 0.6
