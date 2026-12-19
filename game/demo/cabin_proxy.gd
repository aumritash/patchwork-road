extends RefCounted
## Walking around inside a moving truck, without the physics fighting you.
##
## The player never really stands in the moving truck. A still copy of her
## collision (floor, walls, furniture, the roof deck) sits far below the world
## at ORIGIN, and the player walks around in that copy. The camera then puts
## what the player sees back into the real, moving truck:
##   camera = body.global_transform * (player position - ORIGIN)
## So walking feels solid whatever she's doing, and when co-op comes each
## player is simulated in her frame the same way (plan §8.2, rule 4).

const RigBuilder := preload("res://game/vehicle/rig_builder.gd")

const ORIGIN := Vector3(0.0, -1000.0, 0.0)
const ROOF := RigBuilder.ROOF_V + 0.08

## Solid boxes in the rig's frame: [u0, u1, v0, v1, x0, x1] (u forward, v up,
## x right; see rig_builder.gd). The cab is reached only by taking the wheel.
const BOXES := [
	# Floor, rear wall, side walls, the wall between cab and cabin, the cab.
	[-6.95, 4.7, 1.0, 1.4, -1.4, 1.4],
	[-6.95, -6.8, 1.4, 4.0, -1.4, 1.4],
	[-6.95, 2.5, 1.4, 4.0, -1.4, -1.24],
	[-6.95, 2.5, 1.4, 4.0, 1.24, 1.4],
	[2.42, 4.7, 1.4, 3.6, -1.4, 1.4],
	# Ceiling, with the roof hatch left open, so it's also the roof deck.
	[-6.95, -1.0, 3.98, ROOF, -1.4, 1.4],
	[-0.4, 2.5, 3.98, ROOF, -1.4, 1.4],
	[-1.0, -0.4, 3.98, ROOF, -1.4, -1.05],
	[-1.0, -0.4, 3.98, ROOF, -0.45, 1.4],
	# Roof railing, high enough that nobody falls off at speed.
	[-6.95, 2.5, ROOF, ROOF + 1.25, -1.6, -1.3],
	[-6.95, 2.5, ROOF, ROOF + 1.25, 1.3, 1.6],
	[2.35, 2.6, ROOF, ROOF + 1.25, -1.6, 1.6],
	[-7.0, -6.75, ROOF, ROOF + 1.25, -1.6, 1.6],
	# Turret base.
	[-3.8, -2.7, ROOF, ROOF + 1.22, -0.55, 0.55],
	# Rear lounge benches and reserved equipment rails, with a clear central aisle.
	[-6.67,-4.87,1.4,2.36,-1.24,-.64],
	[-6.67,-4.87,1.4,2.36,.64,1.24],
	# Furniture: radio desk, workbench, map table, galley, bunks, crates, cans, ladder.
	[1.95, 2.42, 1.4, 3.05, -1.24, -0.42],
	[1.7, 2.42, 1.4, 2.34, 0.42, 1.24],
	[-0.7, 0.62, 1.4, 2.2, 0.32, 1.24],
	[-2.72, -0.8, 1.4, 2.34, -1.24, -0.7],
	[-4.8, -2.75, 1.4, 3.95, 0.42, 1.24],
	[-4.8, -4.2, 1.4, 2.25, -1.24, -0.55],
	[-4.1, -3.32, 1.4, 1.9, -1.24, -1.0],
	[-0.43, -0.33, 1.4, 3.98, -0.97, -0.53],
]


static func build() -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = "CabinProxy"
	sb.position = ORIGIN
	for b in BOXES:
		var u0: float = b[0]
		var u1: float = b[1]
		var v0: float = b[2]
		var v1: float = b[3]
		var x0: float = b[4]
		var x1: float = b[5]
		var box := BoxShape3D.new()
		box.size = Vector3(x1 - x0, v1 - v0, u1 - u0)
		var cs := CollisionShape3D.new()
		cs.shape = box
		cs.position = Vector3((x0 + x1) * 0.5, (v0 + v1) * 0.5, -(u0 + u1) * 0.5)
		sb.add_child(cs)
	return sb


## A point in the rig's frame (u, v, x) as a position in the proxy.
static func at(u: float, v: float, x: float) -> Vector3:
	return ORIGIN + Vector3(x, v, -u)
