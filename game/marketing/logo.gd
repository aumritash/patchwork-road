extends Node2D
## The Patchwork Road logo, drawn entirely from code.
##
## Each letter of PATCHWORK is a stitched fabric patch. Patches before the torn
## letter are Sunbleach (warm colours, black ink, halftone shading); patches
## after it are Frostwood (cool colours, blue pencil, hatching). The torn letter
## (the H) is split down the middle by a pink Seam with cross-stitches: the
## game's hook, in the logo. ROAD sits underneath on a strip of asphalt.
##
## Set `font` (and optionally `road_font`, `layout`) before adding it to the
## tree. Drawing is in design units around the origin; scale the node to size
## it, and use bounds() to place it.

const INK := Color("140c10")
const FROST_INK := Color("223b78")
const SEAM_PINK := Color("ec3f86")
const THREAD_WARM := Color("fff1d2")
const THREAD_COOL := Color("f2f7ff")
const LETTER_WARM := Color("fff6e2")
const LETTER_COOL := Color("ffffff")
const ASPHALT := Color("2a2326")
const ROAD_LINE := Color("f4c531")
const WARM := [Color("d9622b"), Color("e0a832"), Color("c4473a"), Color("2f8f8a")]
const COOL := [Color("6f93c9"), Color("9db7dd"), Color("4f6fae"), Color("86a9d6")]
const TORN_WARM := Color("e07a2e")
const TORN_COOL := Color("86a9d6")

const TILE := Vector2(200.0, 236.0)
const OUTLINE := 12.0
const SHADOW := Vector2(12.0, 16.0)

var font: Font
var road_font: Font
## "wide": PATCHWORK on one row. "stacked": PATCH over WORK, for tall formats.
var layout := "wide"
var word := "PATCHWORK"
## Index of the letter the Seam tears in two; letters before it are warm.
var torn := 4
var road := "ROAD"
var letter_size := 172
var road_size := 112
var seed_value := 11

var _patches: Array[Dictionary] = []
var _plate: Dictionary = {}


func _ready() -> void:
	_layout()
	queue_redraw()


## The drawn extents in local design units, shadow included.
func bounds() -> Rect2:
	if _patches.is_empty():
		_layout()
	var r := Rect2()
	var first := true
	var polys: Array[PackedVector2Array] = []
	for p in _patches:
		polys.append(p["poly"])
	if not _plate.is_empty():
		polys.append(_plate["poly"])
	for poly in polys:
		for v in poly:
			for o in [Vector2(-OUTLINE, -OUTLINE), SHADOW + Vector2(OUTLINE, OUTLINE)]:
				var q: Vector2 = v + o
				if first:
					r = Rect2(q, Vector2.ZERO)
					first = false
				else:
					r = r.expand(q)
	return r


func _layout() -> void:
	_patches.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rows: Array[String] = [word]
	if layout == "stacked":
		rows = [word.substr(0, torn + 1), word.substr(torn + 1)]
	var step := TILE.x * 0.97
	var row_h := TILE.y * 1.02
	var index := 0
	for r in rows.size():
		var row: String = rows[r]
		var y := (r - (rows.size() - 1) * 0.5) * row_h
		for i in row.length():
			var c := Vector2((i - (row.length() - 1) * 0.5) * step, y)
			c += Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-9.0, 9.0))
			var rot := rng.randf_range(-0.055, 0.055)
			var xf := Transform2D(rot, c)
			var poly := PackedVector2Array()
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var jitter := Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(-7.0, 7.0))
				poly.append(xf * (corner * TILE * 0.5 + jitter))
			var kind := "warm" if index < torn else ("torn" if index == torn else "cool")
			var col: Color
			if kind == "warm":
				col = WARM[index % WARM.size()]
			elif kind == "cool":
				col = COOL[(index - torn - 1) % COOL.size()]
			else:
				col = TORN_WARM
			_patches.append({"poly": poly, "xf": xf, "kind": kind, "col": col, "letter": row[i], "seed": rng.randi()})
			index += 1
	_plate = {}
	if road != "":
		# The road plate sits under the last row, overlapping it a little.
		var last_y := (rows.size() - 1) * 0.5 * row_h
		var w := minf(rows[rows.size() - 1].length(), 9.0) * step * 0.62 + 120.0
		if layout == "wide":
			w = word.length() * step * 0.5
		var h := road_size * 1.32
		var c := Vector2(0.0, last_y + TILE.y * 0.5 + h * 0.5 - 26.0)
		var xf := Transform2D(-0.018, c)
		var poly := PackedVector2Array()
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			poly.append(xf * (corner * Vector2(w, h) * 0.5))
		_plate = {"poly": poly, "xf": xf, "size": Vector2(w, h)}


func _draw() -> void:
	if font == null:
		return
	if _patches.is_empty():
		_layout()
	# One ink silhouette under everything: a drop shadow, then the outline.
	for p in _patches:
		_fill_offset(p["poly"], OUTLINE, INK, SHADOW)
	if not _plate.is_empty():
		_fill_offset(_plate["poly"], OUTLINE, INK, SHADOW)
	for p in _patches:
		_fill_offset(p["poly"], OUTLINE, INK, Vector2.ZERO)
	if not _plate.is_empty():
		_fill_offset(_plate["poly"], OUTLINE, INK, Vector2.ZERO)
	for p in _patches:
		_draw_patch(p)
	if not _plate.is_empty():
		_draw_plate()


func _fill_offset(poly: PackedVector2Array, grow: float, col: Color, shift: Vector2) -> void:
	for g in Geometry2D.offset_polygon(poly, grow, Geometry2D.JOIN_MITER):
		var moved := PackedVector2Array()
		for v in g:
			moved.append(v + shift)
		draw_colored_polygon(moved, col)


func _draw_patch(p: Dictionary) -> void:
	var poly: PackedVector2Array = p["poly"]
	var xf: Transform2D = p["xf"]
	var kind: String = p["kind"]
	var col: Color = p["col"]
	draw_colored_polygon(poly, col)
	var tear := PackedVector2Array()
	if kind == "torn":
		tear = _draw_torn(p)
	else:
		_shade(poly, xf, col, kind == "warm")
	_stitch(poly, THREAD_WARM if kind != "cool" else THREAD_COOL)
	# The tear goes under the letter so the H stays readable at small sizes;
	# its stitches show above and below it.
	if kind == "torn":
		_draw_tear(tear, poly)
	_letter(p)


## The torn patch: warm on the left, cool on the right. Returns the tear line.
func _draw_torn(p: Dictionary) -> PackedVector2Array:
	var poly: PackedVector2Array = p["poly"]
	var xf: Transform2D = p["xf"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p["seed"])
	var tear := PackedVector2Array()
	var n := 9
	for i in n + 1:
		var y := -TILE.y * 0.62 + TILE.y * 1.24 * i / n
		var x := rng.randf_range(-7.0, 7.0) + y * 0.04
		tear.append(xf * Vector2(x, y))
	var left := PackedVector2Array(tear)
	left.append(xf * Vector2(-TILE.x, TILE.y))
	left.append(xf * Vector2(-TILE.x, -TILE.y))
	var right_poly := PackedVector2Array(tear)
	right_poly.append(xf * Vector2(TILE.x, TILE.y))
	right_poly.append(xf * Vector2(TILE.x, -TILE.y))
	for part in Geometry2D.intersect_polygons(poly, left):
		draw_colored_polygon(part, TORN_WARM)
		_shade(part, xf, TORN_WARM, true)
	for part in Geometry2D.intersect_polygons(poly, right_poly):
		draw_colored_polygon(part, TORN_COOL)
		_shade(part, xf, TORN_COOL, false)
	return tear


## The jagged pink tear and the Seam's cross-stitches holding it together.
func _draw_tear(tear: PackedVector2Array, poly: PackedVector2Array) -> void:
	for seg in Geometry2D.intersect_polyline_with_polygon(tear, poly):
		draw_polyline(seg, INK, 13.0, true)
		draw_polyline(seg, SEAM_PINK, 7.0, true)
	# Cross-stitches across the tear.
	for i in [0, 1, 7, 8]:
		var a: Vector2 = tear[i]
		var b: Vector2 = tear[i + 1]
		var m := (a + b) * 0.5
		var along := (b - a).normalized()
		var across := Vector2(-along.y, along.x)
		for s: float in [-1.0, 1.0]:
			var d := (along * s + across) * 11.0
			draw_line(m - d, m + d, INK, 9.0, true)
			draw_line(m - d, m + d, SEAM_PINK, 5.0, true)


## Shadow on the lower right of a patch: halftone dots in Sunbleach, blue
## pencil hatching in Frostwood, like the in-game ink styles.
func _shade(poly: PackedVector2Array, xf: Transform2D, col: Color, warm: bool) -> void:
	var shade_local := PackedVector2Array([
		Vector2(-TILE.x, TILE.y * 0.62), Vector2(TILE.x, -TILE.y * 0.05),
		Vector2(TILE.x, TILE.y), Vector2(-TILE.x, TILE.y)])
	var shade := PackedVector2Array()
	for v in shade_local:
		shade.append(xf * v)
	var regions := Geometry2D.intersect_polygons(poly, shade)
	var edge_a := xf * shade_local[0]
	var edge_b := xf * shade_local[1]
	var normal := (edge_b - edge_a).orthogonal().normalized()
	if normal.dot(xf * Vector2(0, TILE.y) - edge_a) < 0.0:
		normal = -normal
	var dark := col.darkened(0.42)
	for region in regions:
		var box := _rect_of(region)
		if warm:
			var sp := 15.0
			var rot := Transform2D(PI / 4.0, Vector2.ZERO)
			var steps := int(box.size.length() / sp) + 2
			var mid := box.get_center()
			for i in range(-steps, steps + 1):
				for j in range(-steps, steps + 1):
					var q: Vector2 = mid + rot * Vector2(i * sp, j * sp)
					if not Geometry2D.is_point_in_polygon(q, region):
						continue
					var depth := clampf(normal.dot(q - edge_a) / (TILE.y * 0.45), 0.0, 1.0)
					var r := lerpf(1.6, 6.4, depth)
					draw_circle(q, r, dark, true, -1.0, true)
		else:
			var sp := 13.0
			var dir := Vector2(1, -1).normalized()
			var perp := Vector2(1, 1).normalized()
			var span := box.size.length()
			var mid := box.get_center()
			var count := int(span / sp) + 2
			for i in range(-count, count + 1):
				var o: Vector2 = mid + perp * (i * sp)
				var line := PackedVector2Array([o - dir * span, o + dir * span])
				for seg in Geometry2D.intersect_polyline_with_polygon(line, region):
					draw_polyline(seg, Color(FROST_INK, 0.7), 3.2, true)


func _rect_of(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	return r


## A dashed running stitch just inside the patch edge.
func _stitch(poly: PackedVector2Array, thread: Color) -> void:
	for inner in Geometry2D.offset_polygon(poly, -15.0, Geometry2D.JOIN_MITER):
		var n: int = inner.size()
		for i in n:
			var a: Vector2 = inner[i]
			var b: Vector2 = inner[(i + 1) % n]
			var length := a.distance_to(b)
			var dirv := (b - a) / length
			var t := 6.0
			while t < length - 6.0:
				var e := minf(t + 15.0, length - 6.0)
				draw_line(a + dirv * t, a + dirv * e, thread, 5.0, true)
				t += 25.0


func _letter(p: Dictionary) -> void:
	var xf: Transform2D = p["xf"]
	var kind: String = p["kind"]
	var text: String = p["letter"]
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size)
	# Centre the capital on the patch: cap height is about 0.7 of the ascent.
	var base := Vector2(-size.x * 0.5, font.get_ascent(letter_size) * 0.36)
	var outline_col := FROST_INK if kind == "cool" else INK
	var fill := LETTER_COOL if kind == "cool" else LETTER_WARM
	draw_set_transform_matrix(xf)
	draw_string_outline(font, base + Vector2(7, 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, 22, outline_col)
	draw_string(font, base + Vector2(7, 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, outline_col)
	draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, 22, outline_col)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, fill)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## ROAD on a strip of asphalt with edge lines and a dashed yellow centre line.
func _draw_plate() -> void:
	var poly: PackedVector2Array = _plate["poly"]
	var xf: Transform2D = _plate["xf"]
	var size: Vector2 = _plate["size"]
	var f := road_font if road_font != null else font
	draw_colored_polygon(poly, ASPHALT)
	draw_set_transform_matrix(xf)
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	for s in [-1.0, 1.0]:
		draw_line(Vector2(-hw + 14, s * (hh - 13)), Vector2(hw - 14, s * (hh - 13)), Color(THREAD_WARM, 0.9), 5.0, true)
	var spacing := road_size * 0.12
	var widths: Array[float] = []
	var total := 0.0
	for ch in road:
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, road_size).x
		widths.append(w)
		total += w
	total += spacing * (road.length() - 1)
	# Dashed centre line either side of the word.
	var gap := 34.0
	for s in [-1.0, 1.0]:
		var x0 := total * 0.5 + gap
		var x := x0
		while x < hw - 26.0:
			var x1 := minf(x + 34.0, hw - 26.0)
			draw_line(Vector2(s * x, 0), Vector2(s * x1, 0), ROAD_LINE, 9.0, true)
			x += 56.0
	var pen := -total * 0.5
	var y := f.get_ascent(road_size) * 0.36
	for i in road.length():
		var ch := road[i]
		draw_string_outline(f, Vector2(pen, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, road_size, 14, INK)
		draw_string(f, Vector2(pen, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, road_size, ROAD_LINE)
		pen += widths[i] + spacing
	draw_set_transform_matrix(Transform2D.IDENTITY)
