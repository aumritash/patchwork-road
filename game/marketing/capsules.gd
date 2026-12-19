extends RefCounted
## Steam store and library images, rendered from the hook scene with the logo
## on top: `tools/render.sh capsules` writes them to out/capsules/.
##
## Sizes follow Steamworks as of 2026; recheck them before uploading. Store
## capsules may show only artwork and the logo: no review quotes, awards,
## prices or sale text.
##
## Each entry: the output `size`; `scale`, how much larger it is rendered
## before being scaled down for clean edges; the camera, given like the hook
## scene's SHOTS (`z`, `cam` and `look` in the rig's frame, vertical `fov`);
## optional `stilts`, extra Stilts staged for the shot as [road z, side
## (+1 = right of the road), distance from the road, size]; optional `pines`,
## extra pines as [x, z in the rig's frame, size]; and `logo`
## ("wide", "stacked" or "") placed by `logo_at` = [centre x, centre y,
## max width, max height] as fractions of the image.

const Logo := preload("res://game/marketing/logo.gd")
const LOGO_FONT := preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
const ROAD_FONT := preload("res://assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf")

## The key art: from just inside Frostwood, looking back at Old Marge as she
## comes through the Seam. Her cab is already in Frostwood's blue pencil, her
## cabin still in Sunbleach ink; the Pickers and the giant's ribcage are behind
## her in the desert, and the snow and the Seam's stitches are in front.
const _KEY := {"z": -172.0, "cam": Vector3(-6.2, 1.0, -13.0), "look": Vector3(2.4, 3.6, 1.0),
		"pines": [[10.5, -3.0, 1.25], [14.5, -1.0, 1.6], [12.0, -7.5, 1.05]]}

const CAPSULES := [
	{"name": "header_capsule", "size": Vector2i(920, 430), "scale": 2, "fov": 40.0,
			"logo": "wide", "logo_at": [0.36, 0.2, 0.66, 0.32]},
	{"name": "main_capsule", "size": Vector2i(1232, 706), "scale": 2, "fov": 44.0,
			"logo": "wide", "logo_at": [0.38, 0.17, 0.66, 0.27]},
	{"name": "small_capsule", "size": Vector2i(462, 174), "scale": 3, "fov": 40.0,
			"logo": "wide", "logo_at": [0.5, 0.5, 0.94, 0.86]},
	# Tall formats: the same moment, closer and head-on.
	{"name": "vertical_capsule", "size": Vector2i(748, 896), "scale": 2, "fov": 46.0,
			"cam": Vector3(-4.0, 1.2, -15.0), "look": Vector3(0.4, 3.6, 0.0),
			"logo": "stacked", "logo_at": [0.5, 0.19, 0.88, 0.32]},
	{"name": "library_capsule", "size": Vector2i(600, 900), "scale": 2, "fov": 46.0,
			"cam": Vector3(-4.0, 1.2, -15.0), "look": Vector3(0.4, 3.6, 0.0),
			"logo": "stacked", "logo_at": [0.5, 0.18, 0.9, 0.28]},
	# The library hero carries no logo: Steam lays the library logo over it.
	# She sits on the left; set the logo to upper centre in Steamworks, over
	# the line where the sky turns from Frostwood to Sunbleach.
	{"name": "library_hero", "size": Vector2i(3840, 1240), "scale": 1, "fov": 30.0,
			"cam": Vector3(-12.0, 1.4, -24.0), "look": Vector3(-6.0, 4.2, 1.0), "logo": ""},
]

## Steam slots that take the same image as another capsule.
const COPIES := {"library_header": "header_capsule"}

## The library logo's bounds on Steam: 1280 wide and/or 720 tall.
const LIBRARY_LOGO := Vector2i(1280, 720)


## A capsule entry with the shared key-art camera filled in where missing.
static func entry(c: Dictionary) -> Dictionary:
	var e := _KEY.duplicate()
	e.merge(c, true)
	return e


static func make_logo(layout: String) -> Logo:
	var logo := Logo.new()
	logo.font = LOGO_FONT
	logo.road_font = ROAD_FONT
	logo.layout = layout
	return logo


## Scales and moves the logo to fit `at` inside an image of `image_size`.
static func place_logo(logo: Logo, image_size: Vector2, at: Array) -> void:
	var b := logo.bounds()
	var sc := minf(image_size.x * float(at[2]) / b.size.x, image_size.y * float(at[3]) / b.size.y)
	logo.scale = Vector2(sc, sc)
	logo.position = Vector2(image_size.x * float(at[0]), image_size.y * float(at[1])) - b.get_center() * sc
