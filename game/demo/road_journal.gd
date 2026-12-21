extends Control
## The paper log lives above the end fade. The map and notes are drawn from this run.
const Title := preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
const Slab := preload("res://assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf")
const Ink := Color("302324")
const Rust := Color("a43723")
const Paper := Color("edd8a6")
const Teal := Color("275451")
var game
var notes: Array[String]


func setup(scene, entries: Array[String]) -> void:
	game = scene
	notes = entries
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func label_at(x: float,y: float,words: String,pt: int,c := Ink,font: Font = Slab) -> void:
	draw_string(font,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)


func _draw() -> void:
	var offset := (size-Vector2(1920,1080))*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("111e24"))
	draw_set_transform(offset)
	for i in 26:
		var a := PI*i/13.
		draw_line(Vector2(454,603),Vector2(454,603)+Vector2.from_angle(a)*1300.,Color("203039"),3.)
	draw_rect(Rect2(110,88,1700,930),Color("070f16"))
	draw_rect(Rect2(96,71,1700,930),Color("6c4333"))
	draw_rect(Rect2(117,90,792,889),Paper)
	draw_rect(Rect2(921,90,854,889),Color("f4e4bb"))
	for i in 24:
		var y := 135+i*34
		draw_line(Vector2(128,y),Vector2(888,y),Color("77411a20"))
		draw_line(Vector2(946,y),Vector2(1757,y),Color("77411a20"))
		draw_line(Vector2(894,y),Vector2(937,y-3),Ink,5.)
	for i in 19:
		draw_line(Vector2(141+i*40,112),Vector2(141+i*40,950),Color("77411a20"))
	label_at(176,165,"ROUTE NINE    /    DRIVER'S COPY",24,Rust)
	label_at(170,245,"THE KETTLE RUN",62,Ink,Title)
	var road := PackedVector2Array([Vector2(231,837),Vector2(312,762),Vector2(326,685),Vector2(436,618),Vector2(425,548),Vector2(568,482),Vector2(544,403),Vector2(653,323)])
	for i in 9:
		var base := Vector2(190+i*37,426+31*sin(i*2.1))
		draw_colored_polygon(PackedVector2Array([base,base+Vector2(28,-49-i%3*17),base+Vector2(57,0)]),Color("98aba0"))
		draw_polyline(PackedVector2Array([base,base+Vector2(28,-49-i%3*17),base+Vector2(57,0)]),Teal,3.)
	for i in 16:
		var pt := Vector2(182+i*38,570-i*6+8*sin(i))
		draw_line(pt,pt+Vector2(29,-6),Color("bf5860"),8.)
	draw_polyline(road,Ink,14.,true)
	draw_polyline(road,Color("d4984a"),6.,true)
	for data in [[0,"SAL'S YARD"],[1,"LAST STOP"],[2,"WALLY"],[3,"THE RIBS"],[5,"THE SEAM"],[7,"FROSTWOOD"]]:
		var at := road[data[0]]
		draw_circle(at,14.,Ink)
		draw_circle(at,8.,Rust if data[0]==7 else Paper)
		label_at(at.x+25,at.y+(-18 if data[0]==5 else 8),data[1],21)
	label_at(177,935,"SUMMER 40    /    %d m travelled" % int(game.run.distance),25,Teal)
	label_at(175,292,"LAST SIGNAL     /     SUMMER 41",23,Rust)
	label_at(982,165,"MARGE    /    TRIP LOG",27,Teal)
	var y := 232
	for note in notes:
		label_at(984,y,note,22)
		y+=mini(43,360/maxi(1,notes.size()-1))
	draw_rect(Rect2(976,619,741,209),Ink)
	label_at(1002,666,"JUNE’S DRAWING     /     THREE YEARS AGO",22,Color("efa569"))
	label_at(1000,732,"“FOR WREN”",42,Paper,Title)
	label_at(1004,770,"Wren first met June four months ago.",23,Color("a6dccc"))
	label_at(1004,802,"How did June know her name three years ago?",23,Paper)
	label_at(984,899,"[A]  Drive again         [B]  Quit" if game.hud.pad else "[R]  Drive again         [Q]  Quit",29,Rust)
	var credit: String = game.hud.speech.credit()
	label_at(984,945,"PATCHWORK ROAD     /     END OF DEMO" if credit.is_empty() else "PATCHWORK ROAD  /  END OF DEMO  /  "+credit,19,Ink)
