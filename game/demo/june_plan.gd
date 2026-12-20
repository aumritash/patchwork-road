extends Control
## Keep the whole drawing legible before moving closer to the radio desk.
const PAPER := preload("res://assets/models/june_plan.png")
var paper := TextureRect.new()
var zoom := 1.:
	set(value):
		zoom = value
		_layout()


func _layout() -> void:
	var sheet := PAPER.get_size()
	var fit := minf(size.x/sheet.x,size.y/sheet.y)
	var drawn := sheet*fit
	var centre := (size-drawn)*.5
	# Pin the top right corner as the camera moves in on the inscription.
	paper.size = drawn*zoom
	paper.position = centre+Vector2(drawn.x*(1.-zoom),0.)


func unfold(reduced: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var shade := ColorRect.new()
	shade.color = Color("0b161c")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.texture = PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	resized.connect(_layout)
	_layout()
	modulate.a = 0.
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(self,"modulate:a",1.,.35)
	if not reduced:
		t.tween_property(paper,"position:y",paper.position.y,.72).from(size.y)
		t.tween_property(paper,"rotation",0.,.72).from(.08)
	await t.finished


func focus_radio(reduced: bool) -> void:
	if reduced:
		zoom = 1.5
		await get_tree().create_timer(.5,false).timeout
	else:
		await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self,"zoom",1.65,1.8).finished


func lower(reduced: bool) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(self,"modulate:a",0.,.5)
	if not reduced: t.tween_property(paper,"position:y",size.y,.67)
	await t.finished
