extends RefCounted
## Where Sunbleach ends and Frostwood begins, for code that places things.
## Mirrors seam_wobble() in game/shaders/seam.gdshaderinc. The shader adds a
## ragged edge of up to RAGGED metres either side; props keep clear of it.
## hook_scene.gd pushes Z and STYLE_EDGE to the shader globals.

# Keep the short marketing route separate from the driveable demo.
const Z := -170.0
const EXTRA_ROAD := 720.0
static var extra := 0.0


static func boundary() -> float:
	return Z - extra

## Softness of the art-style edge drawn by the shaders, in metres.
const STYLE_EDGE := 2.0
## Distance over which the ground shape blends from dunes to hills.
const GEO_WIDTH := 26.0
## Furthest the shader's torn edge strays from z_at().
const RAGGED := 6.0


static func wobble(x: float) -> float:
	return sin(x * 0.037 + 1.7) * 7.0 + sin(x * 0.071 + 0.4) * 4.0 + sin(x * 0.11) * 2.5


static func z_at(x: float) -> float:
	return boundary() + wobble(x)


## Metres past the Seam: negative in Sunbleach, positive in Frostwood.
static func d(x: float, z: float) -> float:
	return z_at(x) - z


## Ground-shape blend: 0.0 in Sunbleach, 1.0 in Frostwood.
static func t(x: float, z: float) -> float:
	return smoothstep(-GEO_WIDTH * 0.5, GEO_WIDTH * 0.5, d(x, z))
