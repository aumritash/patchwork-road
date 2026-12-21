extends CanvasLayer
## Camp saves contain durable decisions only. Continue always starts in the driver's seat.
const SAVE := "user://route-nine-v1.dat"
const PAPER := Color("ffe5ae")
const GOLD := Color("f9ad49")
const INK := Color("10292c")
const FIELDS := {
	"marge":["fuel","charge","hull","lights_on"],
	"run":["scrap","recovered","distance","relay_taken","taken","beacon_lit","wren_tuned"],
	"roadside":["assignment","wren_watch"],
	"stop":["entered","warned","fuel_taken","seen"],
	"ways":["found","smoke","mines","warned","sighting","lettering"],
	"director":["spare","fault","stilt_stage","_flags"],
	"engine_life":["scars","heat","leak","hot"],
	"gun":["improved"]}
var game
var inspection := false
var journal := false
var fabrication := false
var slot_index := 0
var title := false
var panel := Control.new()
var stack := VBoxContainer.new()
var focus_button: Button
var slot := {}
var message := ""
var file := SAVE
var active := false
var previous_mouse := Input.MOUSE_MODE_CAPTURED
var allow_save := false
var stencil_input: LineEdit
var bindings := false
var listening := -1
const KEY_FILE := "user://field-controls.cfg"

func setup(scene,show_title: bool) -> void:
	game = scene
	layer = 108
	_load_keys()
	process_mode = PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	allow_save = DisplayServer.get_name()!="headless" and not args.has("--camp-preview")
	for arg in args:
		if arg.begins_with("--start=") or arg.begins_with("--bot="): allow_save = false
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.custom_minimum_size = Vector2(1920,1080)
	center.add_child(panel)
	panel.draw.connect(_paint)
	panel.add_child(stack)
	stack.position = Vector2(140,112)
	stack.size.x = 820
	stack.add_theme_constant_override("separation",8)
	hide()
	if show_title:
		slot = read_slot()
		open(true)

func _paint() -> void:
	panel.draw_rect(Rect2(-5000,-5000,12000,12000),INK)
	panel.draw_rect(Rect2(977,88,829,905),Color("bc5537"))
	panel.draw_circle(Vector2(1480,392),185,GOLD)
	for j in 3:
		var ridge := PackedVector2Array([Vector2(977,993)])
		for i in 52:
			var x := i/51.
			var y := 492.+j*114.+74.*sin(x*5.+j)+31.*cos(x*11.+j)+15.*sin(x*19.4)
			ridge.append(Vector2(977+829*x,y))
		ridge.append(Vector2(1806,993))
		panel.draw_colored_polygon(ridge,[Color("8c4034"),Color("482e30"),Color("192e31")][j])
	for i in 2:
		var edge := PackedVector2Array()
		for j in 65:
			var t := j/64.
			edge.append(Vector2(1355+sin(t*5.)*109+(i*2-1)*t*t*178,633+360*t))
		panel.draw_polyline(edge,PAPER,4.,true)
	for i in 5:
		var x := 1634.+i*35
		var y := 605.+i*16
		panel.draw_line(Vector2(x,y),Vector2(x,y+168),INK,8.)
		panel.draw_line(Vector2(x-16,y+14),Vector2(x+16,y+14),INK,6.)
	# Rear silhouette, roof rack, spare tyre and paired brake lights.
	panel.draw_set_transform(Vector2(54,0))
	var rust := Color("bc5537")
	var black := Color("101e21")
	for x in [1201,1292]:
		panel.draw_rect(Rect2(x,873,23,44),black)
	panel.draw_rect(Rect2(1196,788,124,109),black)
	panel.draw_rect(Rect2(1200,795,116,87),rust)
	panel.draw_rect(Rect2(1200,797,116,7),GOLD)
	panel.draw_rect(Rect2(1208,811,47,30),INK)
	panel.draw_rect(Rect2(1261,811,47,30),INK)
	panel.draw_rect(Rect2(1212,763,43,24),black)
	panel.draw_rect(Rect2(1261,771,38,15),black)
	panel.draw_rect(Rect2(1190,781,136,7),black)
	panel.draw_line(Vector2(1210,788),Vector2(1192,712),black,4.)
	for x in [1203,1299]:
		panel.draw_rect(Rect2(x,858,14,15),PAPER)
	panel.draw_circle(Vector2(1258,861),31,black)
	panel.draw_circle(Vector2(1258,861),16,Color("674038"))
	panel.draw_circle(Vector2(1258,861),7,GOLD)
	panel.draw_set_transform(Vector2.ZERO)
	panel.draw_line(Vector2(140,87),Vector2(856,87),GOLD,5.)

func _label(words: String,size: int,colour: Color,slab := false) -> void:
	var line := Label.new()
	line.text = words
	line.add_theme_font_size_override("font_size",size)
	line.add_theme_color_override("font_color",colour)
	if slab: line.add_theme_font_override("font",game.hud.SLAB_FONT)
	stack.add_child(line)

func _button(words: String,action: Callable,enabled := true) -> void:
	var b := Button.new()
	b.text = "   "+words
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(692,58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",27)
	for state in ["normal","hover","focus","pressed","disabled"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("234449") if state=="normal" else INK if state=="disabled" else Color("98452e")
		skin.border_width_left = 6
		skin.border_color = GOLD if enabled else Color("526664")
		b.add_theme_stylebox_override(state,skin)
	b.add_theme_color_override("font_color",PAPER)
	b.pressed.connect(action)
	stack.add_child(b)
	if enabled and (not focus_button or words=="Back to Marge" or (title and slot.is_empty() and action==_new_game)): focus_button = b

func open(start := false) -> void:
	title = start
	active = true
	previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	game.hud.speech.stream_paused = true
	show()
	_refresh()

func _refresh() -> void:
	for child in stack.get_children():
		stack.remove_child(child)
		child.queue_free()
	focus_button = null
	var ways = game.ways
	_label("R O U T E    0 9      /      S U N B L E A C H" if title else "M A R G E      /      R O U T E    0 9",22,GOLD)
	if inspection:
		_label("Walkaround",58,PAPER,true)
		_label("Hull %d%%     /     Fuel %d     /     Battery %d"%[game.marge.hull,game.marge.fuel,game.marge.charge],28,GOLD)
		for part in game.marge.broken:
			_label("FIX    "+game.roadside.PARTS[part][1]+"    /    Hold position by the marker",21,PAPER)
		if game.marge.broken.is_empty(): _label("All seven service points clear",24,PAPER)
		_label("Coolant leak   /   Check the front grille" if game.engine_life.leak>0. else "No coolant leaks",24,PAPER)
		_label("Cab fabric and side stripes",28,GOLD)
		for i in 3:
			_button(game.yard.TRIMS[i]+("   /   Fitted" if game.director.facts.get("trim",0)==i else ""),_dress.bind(i))
		_button("Fit hull patch   /   1 scrap for 12 hull",_patch,game.run.scrap>0 and game.marge.hull<100.)
		_button("Return outside",close)
	elif journal:
		_label("Road notes",57,PAPER,true)
		for i in game.memories.SITES.size():
			var site: Array = game.memories.SITES[i]
			var metres: float = game.marge.position.z-game.memories.roots[i].position.z
			var entry: String = game.director.facts.get("aside%d"%i,"")
			var nameplate: String = site[2] if entry or i<4 else "Unmarked signal"
			_label("%s     /     %s    ·    %d m %s"%[nameplate,"Right" if site[1]>0 else "Left",roundi(absf(metres)),"ahead" if metres>0 else "behind"],26,GOLD)
			_label(entry if entry else "No entry yet",21,PAPER)
			var line := stack.get_child(-1) as Label
			line.custom_minimum_size.x = 700
			line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_button("Back to field kit",_journal)
	elif fabrication:
		_label("Workshop",58,PAPER,true)
		_label("%d scrap on hand"%game.run.scrap,26,GOLD)
		for i in game.yard.NAMES.size():
			var suffix: String = "Fitted" if i in game.yard.fitted else "Invite Wren first" if i==3 and game.director.facts.wren!="stay" else "%d scrap"%game.yard.COST[i]
			_button(game.yard.NAMES[i]+"   /   "+suffix,_build_part.bind(i),game.yard.allowed(i))
			_label(game.yard.BENEFITS[i],20,PAPER)
		_button("Back to field kit",_workshop)
	elif bindings:
		_label("Controls",64,PAPER,true)
		for i in 3:
			_button(["Smoke","Axle mine","Roof shove"][i]+"     /     "+("Press a letter" if i==listening else OS.get_keycode_string(ways.keys[i])),_listen.bind(i))
		_button("Restore defaults",_reset_keys)
		_button("Back",_bindings)
		_label(message if message else "Choose an unused letter. Esc cancels.",22,GOLD)
	elif title:
		_label("Patchwork\nRoad",99,PAPER,true)
		_label("The fortieth summer",32,PAPER)
		if not slot.is_empty():
			_button("Continue    /    %.1f km from home"%((game.START_Z-slot.z)/1000.),_continue)
		_button("Camp file %d of 3   /   Change file"%(slot_index+1),_cycle_file)
		_button("New journey   /   June’s garage",_new_game)
		_button("Start in the cab",_cab)
		_button("Combat keys",_bindings)
		_button("Quit",get_tree().quit)
		_label("Field kit    I or Back       Camp    K or D-pad down      Photo    F8",23,GOLD)
		_label(game.hud.speech.credit(),21,PAPER)
	else:
		_label("Field kit",66,PAPER,true)
		_label("%d scrap      /      %d smoke      /      %d mines"%[game.run.scrap,ways.smoke,ways.mines],31,GOLD)
		for i in ways.STOPS.size():
			var row: Array = ways.STOPS[i]
			var gap: float = game.marge.position.z-ways.markers[i]
			var detail: String = ways.found.get("mile%d"%i,("%d m ahead"%roundi(gap) if gap>0 else "Passed") + ("   R" if row[1]>0 else "   L"))
			_label(row[2]+"     /     "+detail,23,PAPER)
		_button("Road notes   /   Optional stops",_journal)
		_button("Pack smoke   ·   1 scrap      [%s] Deploy"%("Up" if game.hud.pad else OS.get_keycode_string(ways.keys[0])),craft.bind(false),game.run.scrap>=1)
		_button("Build axle mine   ·   2 scrap      [%s] Drop"%("Right" if game.hud.pad else OS.get_keycode_string(ways.keys[1])),craft.bind(true),game.run.scrap>=2)
		if game.marge.camping: _button("Workshop   /   Build truck parts",_workshop)
		if game.marge.camping: _button("Paint side rails    /    "+ways.lettering,_paint_name)
		if allow_save: _button("Save camp   /   File %d"%(slot_index+1),_write,can_save())
		_button("Combat keys",_bindings)
		_button("Back to Marge",close)
		_label(message if message else "K   Camp     /     F8   Photo     /     F9   Take photo" if allow_save else "Preview drive   /   Saving disabled",22,GOLD)
		var temp := roundi(55.+game.engine_life.heat*58.)
		var status := "Leaking   /   Service the front hatch" if game.engine_life.leak>0. else "Cooling system intact"
		_label("Coolant   %d°C    /    "%temp+status,22,PAPER)
	if focus_button: focus_button.grab_focus()

func _dress(index:int) -> void:
	game.director.facts["trim"] = index
	game.yard._restyle()
	_refresh()

func _patch() -> void:
	if not game.marge.camping or game.run.scrap<=0 or game.marge.hull>=100.: return
	game.run.scrap -= 1
	game.marge.hull = minf(100.,game.marge.hull+12.)
	game.marge.hull_changed.emit(game.marge.hull)
	game.sound.cue("bolt")
	_refresh()

func close() -> void:
	inspection = false
	active = false
	hide()
	message = ""
	get_tree().paused = false
	game.hud.speech.stream_paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if title else previous_mouse

func _input(event: InputEvent) -> void:
	var key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_I
	if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_BACK and event.pressed and (active or not game.hud.talking()): key = true
	if active:
		if is_instance_valid(stencil_input):
			if event.is_action_pressed("pause"):
				get_viewport().set_input_as_handled()
				stencil_input = null
				_refresh()
			return
		if listening>=0 and event is InputEventKey and event.pressed:
			get_viewport().set_input_as_handled()
			_accept_key(event.physical_keycode)
			return
		if event.is_action_pressed("pause") or key or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if journal: _journal()
			elif fabrication: _workshop()
			elif bindings: _bindings()
			elif not title: close()
	elif key and not get_tree().paused and not game.player.frozen and not game.hud.asking() and game.director.beat not in ["intro","end"] and not game.hud.dispatch.visible:
		get_viewport().set_input_as_handled()
		open()

func craft(mine: bool) -> void:
	var cost := 2 if mine else 1
	if game.run.scrap<cost: return
	game.run.scrap -= cost
	if mine: game.ways.mines += 1
	else: game.ways.smoke += 1
	message = "Mine packed." if mine else "Smoke packed."
	if active: _refresh()

func can_save() -> bool:
	var d = game.director
	return allow_save and not game.memories.below and game.marge.camping and not game.player.frozen and not game.hud.talking() and not game.hud.asking() and not d._failing and not d._flags.has("talking") and d.beat in ["route","pre_chase","wally_done","frostwood","to_end"] and d.stilt_stage in ["approach","done"] and not d.awaiting_horn and not game.stop.ringing

func read_slot() -> Dictionary:
	if not FileAccess.file_exists(file): return {}
	var f := FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()>1048576: return {}
	var data = f.get_var(false)
	if not data is Dictionary or data.get("version")!=1: return {}
	for key in ["sled","facts","upgrades","paint","broken","z","beat","archive","tapes","objective"]:
		if not data.has(key): return {}
	if not data.has("engine_life"): data.engine_life = {"scars":[],"heat":.18,"leak":0.,"hot":false}
	for group in FIELDS:
		if not data.get(group) is Dictionary: return {}
		for key in FIELDS[group]:
			if not data[group].has(key): return {}
	return data

func _write() -> void:
	if not can_save(): return
	var d = game.director
	var data := {"fitted":game.yard.fitted,"sled":game.run.cache.transform,"version":1,"z":game.marge.position.z,"facts":d.facts,"beat":d.beat,"archive":game.hud.archive,"tapes":game.hud.tapes,"objective":game.hud.objective_text,"paint":game.roadside.panels.albedo_color,"upgrades":game.run.upgrades,"broken":game.marge.broken.keys()}
	data["bays"] = game.impacts.buildings.lost
	data["dents"] = game.impacts.truck_skin.history
	data["cuts"] = preload("res://game/demo/ground.gd").history
	for group in FIELDS:
		data[group] = {}
		for key in FIELDS[group]: data[group][key] = game.get(group).get(key)
	var f := FileAccess.open(file+".tmp",FileAccess.WRITE)
	var ok := false
	if f:
		f.store_var(data)
		f.flush()
		ok = f.get_error()==OK
		f.close()
	if ok: ok = DirAccess.rename_absolute(file+".tmp",file)==OK
	message = "Camp saved. Continue from the road next time." if ok else "Save failed. Check available disk space."
	if active: _refresh()

func _cycle_file() -> void:
	slot_index = (slot_index+1)%3
	file = SAVE if slot_index==0 else "user://route-nine-v1-%d.dat"%(slot_index+1)
	slot = read_slot()
	_refresh()

func _journal() -> void:
	journal = not journal
	_refresh()

func _workshop() -> void:
	fabrication = not fabrication
	_refresh()

func _build_part(i:int) -> void:
	game.yard.fit(i)
	message = "Fitted "+game.yard.NAMES[i]+". Save camp to keep it."
	_refresh()

func _new_game() -> void:
	close()
	game.home.begin(game)

func _cab() -> void:
	close()
	game.director._intro()

func _continue() -> void:
	if slot.is_empty(): return
	var d = game.director
	var m = game.marge
	d.cold_start = false
	m.place_on_road(slot.z)
	d.facts.merge(slot.facts,true)
	d.beat = "pre_chase" if slot.beat=="wally_done" else slot.beat
	d.checkpoint_z = slot.z
	for group in FIELDS:
		for key in FIELDS[group]: game.get(group).set(key,slot[group][key])
	game.run.cache.transform = slot.sled
	game.run.stop_z = game.run.cache.position.z
	for it in game.player.interactables:
		if it.id=="sled": it.pos = game.run.cache.to_global(Vector3(-.64,.72,0))
	game.run.scrap += 3*slot.upgrades.size()
	for id in slot.upgrades: game.run.fit(id)
	game.impacts.buildings.restore_damage(slot.get("bays",[]))
	for mark in slot.get("dents",[]): game.impacts.truck_skin.apply(mark,true)
	for cut:Vector4 in slot.get("cuts",[]): game.impacts.soil.dig(Vector3(cut.x,0,cut.y),cut.z,cut.w)
	for id in slot.broken: game.roadside.break_part(id,true)
	game.yard.fitted.assign(slot.get("fitted",[]))
	game.yard.restore()
	game.story_props.restore()
	game.engine_life.restore()
	if d.facts.has("coffee"): game.crew.mugs.show()
	game.ways.stencil(game.ways.lettering)
	game.pickers.lookout = game.roadside.assignment=="watch"
	if game.stop.fuel_taken:
		game.stop.model.can.hide()
		d._remove("fuel_can")
	if d.facts.has("phone"): d._remove("payphone")
	if game.run.taken and not game.run.beacon_lit: game.run.cache.get_child(1).hide()
	game.roadside.panels.albedo_color = slot.paint
	game.hud.archive.assign(slot.archive)
	game.hud.tapes.assign(slot.tapes)
	game.hud.objective(slot.objective)
	game.keepsakes.can.visible = d.facts.wally!="blend"
	game.keepsakes.rosa.visible = d.facts.wally=="rosa"
	if d.facts.wren=="":
		game.player.interactables.append(d.BUNK)
	else:
		d._wren.visible = d.facts.wren=="town"
		d._wren.guarded = false
		d._wren_radio.visible = not d._wren.visible
		d.curtain.scale.z = .12
		game.hud.wren_known = true
	m.set_lights(m.lights_on)
	m.hull_changed.emit(m.hull)
	game.player.sit()
	game._show_crew()
	game.hud.fade(0.,.4)
	close()

func _bindings() -> void:
	bindings = not bindings
	listening = -1
	message = ""
	_refresh()

func _listen(index: int) -> void:
	listening = index
	message = ""
	_refresh()

func _allowed(code: int) -> bool:
	return code>=KEY_A and code<=KEY_Z and not OS.get_keycode_string(code) in "WASDEFCMVKHI"

func _accept_key(code: int) -> void:
	if code==KEY_ESCAPE:
		listening = -1
		message = ""
	elif not _allowed(code) or (code in game.ways.keys and code!=game.ways.keys[listening]):
		message = "That key is reserved. Choose another letter."
	else:
		game.ways.keys[listening] = code
		listening = -1
		_save_keys()
	_refresh()

func _reset_keys() -> void:
	listening = -1
	game.ways.keys = [KEY_G,KEY_X,KEY_Q]
	_save_keys()
	_refresh()

func _save_keys() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("kit","keys",game.ways.keys)
	message = "Keys saved" if cfg.save(KEY_FILE)==OK else "Keys changed for this journey only"

func _load_keys() -> void:
	if DisplayServer.get_name()=="headless": return
	var cfg := ConfigFile.new()
	if cfg.load(KEY_FILE)!=OK: return
	var codes = cfg.get_value("kit","keys",[])
	if not codes is Array or codes.size()!=3: return
	for code in codes:
		if not code is int or not _allowed(code) or codes.count(code)!=1: return
	game.ways.keys.assign(codes)

func _paint_name() -> void:
	for child in stack.get_children():
		stack.remove_child(child)
		child.queue_free()
	_label("Sign painting",56,PAPER,true)
	_label("Lettering on both side rails   /   16 characters",24,GOLD)
	stencil_input = LineEdit.new()
	stencil_input.max_length = 16
	stencil_input.text = game.ways.lettering
	stencil_input.add_theme_font_size_override("font_size",34)
	stack.add_child(stencil_input)
	stencil_input.text_submitted.connect(_apply_name)
	_button("Paint",func(): _apply_name(stencil_input.text))
	_label("Esc   /   Cancel",22,PAPER)
	stencil_input.grab_focus()
	stencil_input.select_all()

func _apply_name(words: String) -> void:
	game.ways.stencil(words)
	stencil_input = null
	message = "Rails painted. Save camp to keep the lettering."
	_refresh()
