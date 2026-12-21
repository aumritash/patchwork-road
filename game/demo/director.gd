extends Node
## The demo's story, beat by beat, keyed to where Marge is on the road.
## It follows Act I of docs/lore/story.md, cut down to one drive:
##   1. Route Nine. June's first Echo on the radio (SB-1).
##   2. Wally Pruitt's ice-cream van, broken down: the first stranger (road.md).
##   3. Port Nowhere on the left, and June's second Echo (SB-2).
##   4. The Pickers. Dot steers so you can get on June's harpoon gun.
##   5. The Kettle crossing: the Pickers brake at the pink. Third Echo (SB-3).
##   6. Frostwood at nightfall. Lights on; the Stilts come if they're off.
##   7. A thump in the bunks: Wren, the stowaway.
##   8. The sign at the edge of the woods, and the end card.
##
## All of the dialogue is a DRAFT for the owners to edit and approve (plan §8.7).
## June's Echoes are quoted from the lore bible.

const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const RigBuilder := preload("res://game/vehicle/rig_builder.gd")
const Props := preload("res://game/demo/demo_props.gd")
const MargeScript := preload("res://game/demo/marge.gd")
const PlayerScript := preload("res://game/demo/player.gd")
const HudScript := preload("res://game/demo/hud.gd")
const PickerScript := preload("res://game/demo/pickers.gd")
const NightScript := preload("res://game/demo/night.gd")
const Proxy := preload("res://game/demo/cabin_proxy.gd")

const WALLY_Z := 470.0
const ECHO2_Z := 402.0
const CHASE_Z := 20.0
const CHASE_CRUISE := 12.0
const RECALL_DISTANCE := 192.
const STOWAWAY_Z := -443.0-Seam.EXTRA_ROAD
const SIGN_Z := -660.0-Seam.EXTRA_ROAD
const END_Z := -672.0-Seam.EXTRA_ROAD

const SB1 := [
	"Fortieth summer. Hey, Kid. If Marge is running, I'm gone, and you've got about a hundred questions.",
	"Good. Hold onto them. Go see the Ribs.",
	"Biscuit gets the passenger seat. Don't argue with him; I never won.",
]
const SB2 := [
	"Ninth summer. Lou says the water came with the ship. She's right.",
	"The ship and the whale came on the same water, all of it at once.",
	"Somebody chose how much water to send. Doesn't anybody ever wonder who?",
]
const SB3 := [
	"Fortieth summer. If you're on the Kettle, stay on the pink and don't look at the Horn Tree, Dot.",
	"Kid, look after her. She'll say she doesn't need it.",
	"And the girl who hangs round the garage? She's not from where she says. Neither am I.",
]

var marge: MargeScript
var player: PlayerScript
var hud: HudScript
var pickers: PickerScript
var night: NightScript
var world: Node3D

var beat := "intro"
var cold_start := true
var ignition := ""

var quiet_left := 0.0
var stilt_delay := 0.
var stilt_stage := "approach"
var _lights_were_on := false
var facts := {"wally": "passed", "wrecked": 0, "wren": "", "hits": 0, "struck": 0, "repair":"none", "spring":"stock"}
var checkpoint_z := 700.0
var fault := false
var surge := 0.0
var spare := true
const BUNK := {"id":"bunk", "frame":"rig", "pos":Vector3(.38,2.48,3.62), "radius":.65,
	"prompt":"Pull back the curtain", "reach":2.1, "modes":["RIG"]}
var curtain := Node3D.new()
var _van: Node3D
var _wren: Node3D
var _wren_radio: Node3D
var _flags := {}
var _bark_cool := 0.0
var interference := 0.0
var _seat_nag := 0.0
var _failing := false


func setup(w: Node3D, van: Node3D) -> void:
	world = w
	_van = van
	world.add_child(_van)
	world.add_child(Props.frostwood_sign(SIGN_Z))
	_wren = Props.wren()
	_wren.visible = false
	marge.body.add_child(_wren)
	curtain.position = Vector3(.38,2.48,4.48)
	marge.body.add_child(curtain)
	for i in 16:
		var fold := MeshInstance3D.new()
		fold.mesh = BoxMesh.new()
		fold.mesh.size = Vector3(.035,1.04,.116)
		fold.position = Vector3(.026*(i%2),0,-.054-.106*i)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("853942") if i%2 else Color("af4d46")
		fold.material_override = mat
		curtain.add_child(fold)
	_wren_radio = Props.wren_at_radio(RigBuilder.FLOOR_V)
	_wren_radio.visible = false
	marge.body.add_child(_wren_radio)
	player.interacted.connect(_on_interact)
	marge.hull_changed.connect(_on_hull)
	pickers.chatter.connect(func(who: String, line: String):
		if beat=="chase" and not hud.talking() and not _failing:
			hud.say(who,line))
	pickers.captain_fled.connect(func():
		facts.rook = "fled"
		world.run.scrap += 1
		world.run.recovered += 1
		if beat=="chase" and marge.position.z>Seam.boundary()+RECALL_DISTANCE: world.stop.say("rook_109"))
	pickers.alert.connect(func(text: String): hud.hint(text,2.4,"raid" if text.begins_with("Boarder!") or text.begins_with("Tow cable!") else ""))
	pickers.rammed.connect(_on_rammed)
	pickers.wrecked.connect(_on_wrecked)
	night.struck.connect(_on_struck)
	night.stilt_moving.connect(_on_stilt_moving)
	checkpoint_z = marge.position.z
	if OS.get_cmdline_user_args().has("--camp-preview"):
		beat = "pre_chase"
		_flags.echo1 = true
		_flags.echo2 = true
		_flags.rustle = true
		player.interactables.append(BUNK)
		hud.objective("Explore camp   /   Take the rear exit")
		hud.fade(0.,.5)
		return
	if marge.position.z < CHASE_Z:
		# Started further down the road (testing): skip what's behind us.
		_flags["echo1"] = true
		_flags["echo2"] = true
		facts["wally"] = "passed"
		beat = "pre_chase"
		player.interactables.append(BUNK)
		if marge.position.z < Seam.boundary():
			beat = "frostwood"
			_flags["crossed"] = true
		return
	if not world.show_title: _intro()


func _intro() -> void:
	if cold_start:
		player.frozen = true
		marge.driver = "none"
		marge.hands.hide()
		player.conversation_frame = marge.body
		player.blend = 1.
		var eye := Vector3(.16,3.22,-3.31)
		player.closeup = Transform3D(Basis.looking_at(Vector3(-.74,2.41,-3.56)-eye),eye)
	if OS.get_cmdline_user_args().has("--dot-audition"):
		await _audition()
	hud.black()
	hud.fade(0.0, 2.5)
	hud.card("PATCHWORK ROAD", ("Route Nine, Sunbleach. The fortieth summer.\n"+hud.speech.credit()).strip_edges())
	await get_tree().create_timer(3.5, false).timeout
	hud.card("", "")
	if cold_start:
		ignition = "tape"
		hud.objective("June left you a tape")
		await player.frame_speaker(marge.body,Vector3(.119,2.678,-4.194),Vector3(.105,2.31,-4.27))
	else:
		_begin_road()


func _audition() -> void:
	# The private audio test takes place before ignition, away from story queues.
	var cast := preload("res://assets/voices/cast.gd")
	await get_tree().process_frame
	hud.fade(0.,.4)
	var eye := Vector3(-.34,2.83,-3.68)
	player.closeup = Transform3D(Basis.looking_at(Vector3(.55,2.63,-3.32)-eye),eye)
	for id in ["dot_01","dot_07","dot_77"]:
		var line: String = cast.TAKES.find_key(id)
		hud.speech.reference_only = true
		hud.objective("Dot    /    Original    /    "+id)
		hud.say("DOT",line)
		await hud.lines_done
		hud.speech.reference_only = false
		if hud.speech.audition(id):
			hud.objective("Dot    /    Audition    /    "+id)
			hud.say("DOT",line)
			await hud.lines_done
	hud.objective("")
	hud.fade(1.,.35)
	await get_tree().create_timer(.45,false).timeout


func turn_key() -> void:
	if ignition == "tape":
		ignition = "key"
		world.sound.cue("tape")
		hud.objective("Take the wheel")
		_echo(SB1)
		player.release_view()
	elif ignition == "key":
		ignition = ""
		world.sound.cue("start")
		world.driver_life.reach("key",.75)
		player.frozen = false
		player.sit()
		world._show_crew()
		_begin_road()
		world._controls_hint()


func _begin_road() -> void:
	if not cold_start: _echo(SB1)
	if not cold_start: hud.say("DOT", "June left that tape under your seat. She made me promise to leave it there.")
	hud.objective("Follow Route Nine to the Last Stop" if marge.position.z>Route.LAST_STOP_Z else "Drive Route Nine to the Ribs")
	beat = "route"
	player.interactables.append(BUNK)


func _echo(lines: Array) -> void:
	for l: String in lines:
		hud.say("JUNE", l, 2.4 + l.length() * 0.06)


func _process(delta: float) -> void:
	if not _van: return
	var eye: Vector3 = world.camera.global_position
	var speaker := hud.current_who if hud.talking() else ""
	var listening: bool = speaker=="WREN" or world.crew.pet_time>0.
	world.dot_node.attention = move_toward(world.dot_node.attention,float(listening),delta*3.)
	world.dot_node.listening_to = (_wren_radio if _wren_radio.visible else _wren).global_position+Vector3.UP*.7 if speaker=="WREN" else world.biscuit.global_position
	world.dot_node.affection = 1. if world.crew.pet_time>0. or facts.has("meal") else 0.
	var mouth := hud.mouth_open()
	world.dot_node.passenger = marge.driver != "dot"
	world.dot_node.busy = world.crew.mugs.visible and not world.crew.galley.boiling
	world.dot_node.look_out = beat in ["route","pre_chase","frostwood","to_end"]
	world.dot_node.alarm = beat == "chase" or beat == "crossing" or (night.night>.4 and not marge.lights_on)
	world.dot_node.perform(delta,speaker=="DOT",eye,mouth)
	world.dot_node.ride(delta,marge.seat_offset,marge.steer)
	var seller := _van.get_node("Wally") as Node3D
	if seller.global_position.distance_squared_to(eye) < 1600:
		seller.attention = 1. if player.frozen and _flags.has("wally_talk") else 0.
		seller.listening_to = eye
		seller.perform(delta,speaker=="WALLY",eye,mouth)
	for guest in [_wren,_wren_radio]:
		if guest.visible:
			guest.attention = move_toward(guest.attention,float(speaker=="DOT"),delta*3.)
			guest.listening_to = world.dot_node.head.global_position
			guest.affection = float(facts.wren=="stay")
			guest.look_out = facts.wren=="stay" and beat!="end"
			guest.receiving = hud.talking() and hud.current_who in ["JUNE","TRANSMISSION"]
			guest.perform(delta,speaker=="WREN",eye,mouth)
			guest.ride(delta,marge.seat_offset,marge.steer)


func _physics_process(delta: float) -> void:
	if marge == null:
		return
	if _failing or beat == "end" or _flags.has("early_talk"):
		return
	if marge.lights_on and not _lights_were_on:
		hud.clear_hint("lights")
		hud.cancel_dark_warning()
	_lights_were_on = marge.lights_on
	if fault:
		surge = fposmod(surge - delta, 2.6)
		marge.brownout = night.lesson_left<=0. and surge < 0.42
		for lamp in marge.headlights:
			lamp.visible = marge.lights_on and not marge.brownout
	_bark_cool -= delta
	quiet_left = maxf(0.,quiet_left-delta)
	stilt_delay = maxf(0.,stilt_delay-delta)
	var z := marge.position.z
	match beat:
		"route":
			if cold_start and z<2100. and z>1640. and not _flags.has("rustle") and facts.wren=="" and not hud.talking() and not player.frozen and not marge.camping:
				_flags.rustle = true
				world.sound.cue("knock")
				hud.hint("A knock behind the bunk curtain. Hand Dot the wheel to investigate.",6.)
			if z < WALLY_Z + 160.0:
				beat = "wally_near"
				hud.finish_sentence()
				hud.say("DOT", "Pink van on the shoulder. We can stop and see if he needs a hand.", 4.5)
				hud.objective("Stop for the van or drive on")
		"wally_near":
			var d := marge.position.distance_to(_van.global_position)
			if d >= 32.0 and player.mode != PlayerScript.Mode.WORLD and _flags.has("wally_stop") and not _flags.has("wally_talk"):
				_flags.erase("wally_stop")
				_remove("wally")
				hud.objective("Stop for the van or drive on")
			var on_foot := player.mode == PlayerScript.Mode.WORLD
			var walked_to_van := on_foot and player.global_position.distance_to(_van.global_position) < 12.0
			if (d < 32.0 or walked_to_van) and absf(marge.speed) < 0.6 and not _flags.has("wally_stop"):
				_flags["wally_stop"] = true
				hud.objective("Meet the driver under the striped awning" if on_foot else "Meet the driver   /   Follow EXIT to the back door")
				world.sound.cue("air")
				if player.mode == PlayerScript.Mode.RIG:
					hud.hint("",0.0)
				player.interactables.append({"id": "wally", "frame": "world", "pos": (_van.get_node("Wally") as Node3D).global_position + Vector3.UP*1.34, "radius":.65, "prompt": "Talk to the driver", "reach": 3.0, "modes": ["WORLD"]})
			if z < WALLY_Z - 45.0 and not _flags.has("wally_talk"):
				hud.say("DOT", "All right. Keep going.")
				_remove("wally")
				_to_pre_chase()
		"wally_done":
			if player.mode != PlayerScript.Mode.WORLD:
				_to_pre_chase()
		"pre_chase":
			if quiet_left<=2.5 and not _flags.has("wren_talk") and not _flags.has("rustle") and player.mode == PlayerScript.Mode.SEAT:
				_flags["rustle"] = true
				world.sound.cue("knock")
				hud.hint("A scrape behind the bunk curtain. Biscuit pricks up his ears.", 5.0)
			if quiet_left<=0. and z < ECHO2_Z and not _flags.has("echo2"):
				_flags["echo2"] = true
				hud.hint("Radio signal   ·   Tapes saved in the pause menu", 4.0)
				_echo(SB2)

			if z < CHASE_Z and (not hud.talking() or hud.current_who!="JUNE" or z < CHASE_Z-55.):
				_start_chase()
		"chase":
			_chase(delta)
		"frostwood":
			_frostwood()
		"to_end":
			_frostwood()
			if _flags.has("talking"):
				# Dot pulls up short of the sign rather than end mid-conversation.
				if marge.driver == "dot" and z < END_Z + 25.0:
					marge.autopilot_speed = 0.0
			elif z < END_Z:
				_ending()


func _to_pre_chase() -> void:
	beat = "pre_chase"
	quiet_left = 4.5
	hud.objective("Drive on to the Ribs")
	hud.saved.clear()


func _start_chase() -> void:
	beat = "chase"
	_remove("bunk")
	checkpoint_z = marge.position.z + 30.0
	pickers.lead_wave(72.)
	facts.rook = "pursuit"
	_flags.erase("rook_intro")
	_flags.erase("rook_tape")
	_flags.erase("rook_order")
	_flags.erase("rook_warning")
	hud.interrupt()
	if player.mode == PlayerScript.Mode.SEAT:
		hud.warn("Pickers! Give me the wheel. Take the ladder!")
		hud.hint("[E] Let Dot steer   ·   Yellow ladder to the roof",6.0)
	elif facts["wally"] != "passed":
		hud.warn("Pickers! Coming up fast behind us!")
	else:
		hud.warn("Pickers! Floor it!")
	hud.objective("Climb to the harpoon or outrun the Pickers")
	if world.ways.smoke+world.ways.mines>0:
		var keys: Array = world.ways.keys
		hud.objective("D-pad up   Smoke    /    Right   Mine    /    X   Leave wheel" if hud.pad else "[%s] Smoke    [%s] Mine    /    [E] Hand over the wheel"%[OS.get_keycode_string(keys[0]),OS.get_keycode_string(keys[1])])


func _chase(delta: float) -> void:
	var z := marge.position.z
	var remaining := z-Seam.boundary()
	if remaining<RECALL_DISTANCE and not _flags.has("rook_warning"):
		_flags.rook_warning = true
		# Let his order carry over the engines before the pink line cuts the radio.
		pickers.radio_cool = 12.
		pickers.recall()
		hud.say("ROOK", "That's enough! Everybody back! I'm not losing anyone else to that line.")
	elif not hud.talking() and remaining>RECALL_DISTANCE+44.:
		if not _flags.has("rook_intro"):
			_flags.rook_intro = true
			world.stop.say("rook_101")
			world.stop.say("dot_102")
		elif z< -162. and not _flags.has("rook_tape"):
			_flags.rook_tape = true
			if facts.get("phone")=="answered": world.stop.say("rook_106")
			world.stop.say("rook_103")
		elif z< -412. and not _flags.has("rook_order"):
			_flags.rook_order = true
			world.stop.say("rook_104")
			pickers.attack_kind = 1
			pickers._ram_timer = 2.7
	interference = smoothstep(-58.,0.,Seam.d(marge.position.x,z))
	if interference > 0.:
		var blink := sin(z*1.1)>.69 and not player.reduce_shake
		for lamp in marge.headlights:
			lamp.visible = not blink
		if not _flags.has("static"):
			_flags["static"] = true
			world.sound.cue("static")
	if z < Seam.boundary() + 105 and not _flags.has("look"):
		_flags["look"] = true
		hud.hint("The Kettle ahead   ·   Look across the pink", 5.0)
	if player.mode == PlayerScript.Mode.SEAT:
		_seat_nag += delta
		if _seat_nag > 7.0 and not _flags.has("look"):
			_seat_nag = -12.0
			hud.hint("Get up [E] and Dot steers. The ladder to the roof is in the middle of the cabin.", 6.0)
	if player.mode != PlayerScript.Mode.TURRET and _flags.has("on_gun"):
		_flags.erase("on_gun")
		hud.objective("Climb to the harpoon or outrun the Pickers")
	if player.mode == PlayerScript.Mode.TURRET and not _flags.has("on_gun"):
		_flags["on_gun"] = true
		hud.objective("Keep the Pickers off her")
		hud.hint(("RT  Fire    X  Leave" if hud.pad else "Click  Fire    E  Leave")+"    /    Hit tyres to stop a ram", 6.0)
	if marge.driver == "dot" and not _flags.has("steering"):
		_flags["steering"] = true
		hud.reaction("DOT", "I'm not driving. I'm steering.")
		marge.autopilot_speed = CHASE_CRUISE
	if Seam.d(marge.position.x, z) >= 0.0:
		beat = "crossing"
		_crossing()
		return
	if _flags.has("rook_warning"):
		# No new attacks if the player slows down to watch the retreat.
		pickers._ram_timer = maxf(pickers._ram_timer,1.)
		return
	if pickers.reinforce(delta) and not _flags.has("reinforcements"):
		_flags["reinforcements"] = true
		_bark("More of them! Off the dunes on the right!", true)


func _crossing() -> void:
	pickers.disengage()
	interference = 0.
	marge.set_lights(marge.lights_on)
	checkpoint_z = Seam.boundary() - 25.0
	hud.interrupt()
	hud.objective("The Kettle   /   Watch the pink line")
	world.sound.cue("seam")
	player.shake(.47)
	world.keepsakes.listening = 3.2
	world.keepsakes.startled_side = -1.
	await get_tree().create_timer(1.55,false).timeout
	hud.say("DOT", "Hold on. We're on the pink!")
	await get_tree().create_timer(2.66, false).timeout
	if pickers.buggies.any(func(b): return b.state == "brake"):
		hud.say("DOT", "Look at them. Braking at the line.", 2.2)
	hud.saved.clear()  # Earlier tapes remain in the log and at the physical radio.
	fault = true
	surge = 1.8
	world.sound.cue("relay")
	hud.hint("The headlights may flicker. Replace the fuse at the red box on the map table.", 9.0)
	if marge.driver == "dot":
		marge.autopilot_speed = 7.0
	quiet_left = 10.
	if facts["wren"] == "":
		player.interactables.append(BUNK)
	hud.objective("Keep the headlights on through Frostwood")
	beat = "frostwood"


# Let the first crossing demonstrate the rule. The player can arrive with
# lights already on, ignore the request, or drive past during a fuse outage.
func _first_stilt() -> void:
	if stilt_stage == "done" or _flags.has("talking"): return
	var first: Dictionary = night.stilts[0]
	var distance := marge.position.distance_to(first.pos)
	if marge.position.z < first.pos.z-7. and stilt_stage != "noticed":
		hud.cancel_dark_warning()
		if marge.position.z > Seam.boundary()-222. and not hud.talking():
			hud.say("DOT", "Those tall creatures are Stilts. Our headlights freeze them. In the dark, they move again.")
		stilt_stage = "done"
		quiet_left = maxf(quiet_left,2.)
		return
	if stilt_stage == "approach":
		if distance > 98. or not night.encounter_active(): return
		world.sound.growl()
		stilt_stage = "listen"
		stilt_delay = 1.35
		return
	if stilt_delay > 0.: return
	if stilt_stage == "listen":
		if hud.talking(): return
		stilt_stage = "watch"
		if not first.lit:
			hud.say("DOT", "Wait. Look at the road.")
			return
	if stilt_stage == "noticed":
		if hud.talking(): return
		hud.say("DOT", "They can't move in the light.")
		stilt_stage = "done"
		quiet_left = maxf(quiet_left,4.)
		return
	if first.lit and marge.lights_on and not marge.brownout:
		if hud.talking(): return
		if stilt_stage=="asked" or (first.has("steps") and first.t < 1.):
			hud.say("DOT", "See that?")
		else:
			hud.say("DOT", "There. That's a Stilt.")
		stilt_stage = "noticed"
	elif stilt_stage == "watch" and first.has("steps") and not marge.lights_on and not hud.talking():
		hud.warn("Lights! Turn the headlights on!", true)
		stilt_stage = "asked"
		hud.hint("[F] Turn on the headlights",5.,"lights")
	elif stilt_stage == "asked" and not hud.talking() and not marge.lights_on:
		hud.say("DOT", "They can't move in the light.")
		stilt_stage = "done"
		quiet_left = maxf(quiet_left,4.)


func _frostwood() -> void:
	var z := marge.position.z
	_first_stilt()
	if stilt_stage == "done" and not _flags.has("last_tape") and quiet_left<=0. and not hud.talking() and not _flags.has("talking") and z > (Seam.boundary()-225.):
		_flags["last_tape"] = true
		_echo(SB3)
		hud.say("DOT", "...She knew I'd be on this road.")
	if z <= (Seam.boundary()-225.) and not _flags.has("last_tape"):
		# Fast drivers can listen at the radio after the immediate danger.
		_flags["last_tape"] = true
		for line in SB3:
			hud.tapes.append(line)
			hud.archive.append("JUNE  /  " + line)
	if z < (Seam.boundary()-243.) and not _flags.has("false_echo") and _flags.has("echo2"):
		_flags["false_echo"] = true
		hud.drop_queued_tape()
		# The radio repeats a private exchange verbatim, only if the player heard it.
		if facts.has("wally_reply"):
			hud.say("TRANSMISSION",facts.wally_reply)
		hud.say("TRANSMISSION", "Kid? It's cold out here. Can you stop a minute?", 3.1)
		hud._lines.append({"speaker":"TRANSMISSION","text":"Keep moving. June always gave the year.","time":3.2,"premonition":true})
		hud.say("DOT", "Keep moving. June always gave the year.", 3.2)
	if night.night > 0.3 and not _flags.has("dusk"):
		world.sound._motif("FROST")
		_flags["dusk"] = true
		if not marge.lights_on:
			world.sound.cue("relay")
			hud.hint("[F] Headlights   ·   Watch the road through the snow", 7.0,"lights")
	if beat == "frostwood" and z < STOWAWAY_Z and night.night > 0.45:
		beat = "to_end"
		if fault:
			_fix_relay("dot")
		if facts["wren"] != "":
			hud.objective("Find the edge of the woods")
			if facts["wren"] == "stay":
				world.sound.cue("relay")
				hud.say("WREN", "Listen. There's someone on the other end.")
			if marge.driver == "dot":
				marge.autopilot_speed = 10.
			return
		_flags["thump"] = true
		world.sound.cue("knock")
		hud.hint("A thump from the bunks   ·   Check the curtain or drive on", 7.0)
		hud.say("DOT", "That came from the bunks. Hello?")
		hud.say("WREN", "Please... don't open it yet.")
		hud.objective("Check the bunks or drive on")
		if player.mode == PlayerScript.Mode.SEAT:
			hud.hint("[E] Let Dot steer   ·   Check the bunks or keep going", 6.0)
	if beat == "to_end" and facts["wren"] == "" and z < END_Z + 120.0 and not _flags.has("wren_talk"):
		# A final reminder leaves the player free to keep going.
		# Nobody is forced into a conversation while driving.
		if not _flags.has("called"):
			_flags["called"] = true
			hud.hint("Someone in the bunks   ·   Investigate or drive on", 7.0)


func _fix_relay(who: String) -> void:
	fault = false
	marge.brownout = false
	marge.set_lights(marge.lights_on)
	facts["repair"] = who
	world.sound.cue("relay")
	if who == "dot":
		hud.hint("Dot fixed the fuse. The headlights are steady." if marge.lights_on else "Dot fixed the fuse. [F] Turn the headlights on.", 4.0)
	else:
		marge.set_lights(true)
		hud.hint("Lights restored   ·   June's spare fuse held.", 4.0)
		hud.objective("Follow the road into Frostwood")


func _on_interact(id: String) -> void:
	match id:
		"leave_seat":
			if beat == "wally_near":
				hud.hint("",0.0)
			elif beat == "chase":
				hud.hint("Yellow ladder to the roof",4.0)
			elif beat in ["intro","route"]:
				hud.hint("",0.0)
		"door_out":
			if beat == "wally_near" and player.mode == PlayerScript.Mode.WORLD:
				# Clear the rear corner first so the truck does not hide the counter.
				var target := (_van.get_node("Wally") as Node3D).global_position
				var local := marge.model.to_local(target)
				if local.z < 7.1:
					target = marge.model.to_global(Vector3(2.8 if local.x >= 0 else -2.8,0,7.4))
				var direction := target - player.global_position
				player.yaw = atan2(-direction.x,-direction.z)
				hud.objective("Meet the driver under the striped awning")
				hud.hint("Look at the driver and press [E] to talk", 7.0)
		"door_in":
			if beat in ["wally_near", "wally_done"]:
				hud.objective("Return to the wheel")
				hud.hint("Walk to CAB and press [E] at the wheel", 6.0)
		"marks":
			if not _flags.has("marks"):
				_flags["marks"] = true
				hud.say("DOT", "See those two lines? Same summer. She caught you standing on a spanner.")
				hud.say("DOT", "She kept both.")
		"bench":
			if fault:
				_fix_relay("player")
			elif spare:
				spare = false
				world.gun.improved = true
				facts["spring"] = "fast"
				world.sound.cue("relay")
				hud.hint("June's return spring fitted   ·   Harpoon reload 35% faster")
			else:
				world.run.workshop()
		"radio":
			if not hud.talking():
				hud.replay()
			else:
				hud.hint("Radio busy   ·   Pause to read the tapes")
		"wally":
			_wally_talk()
		"bunk":
			_wren_talk()


func _wally_talk() -> void:
	if _flags.has("wally_talk"):
		return
	_flags["wally_talk"] = true
	_remove("wally")
	player.frozen = true
	hud.objective("")
	hud.hint("",0.0)
	hud.interrupt()
	var foot: Vector3 = _van.get_node("Wally").position
	var side := clampf(_van.to_local(world.camera.global_position).z-foot.z,-1.0,1.0)
	var close_eye := foot+Vector3(1.04,1.525,side*.55)
	var together: bool = world.keepsakes.outside
	if together:
		var direction := -1. if side<0. else 1.
		await player.frame_speaker(_van,foot+Vector3(2.95,1.33,1.58*direction),foot+Vector3(.33,1.,0))
	else:
		await player.frame_speaker(_van,close_eye,foot+Vector3.UP*1.41)
	hud.say("WALLY", "Easy there. You with those boys in the buggies?")
	await hud.lines_done
	if together:
		var shot := Transform3D(Basis.looking_at(foot+Vector3.UP*1.41-close_eye),close_eye)
		await create_tween().set_trans(Tween.TRANS_SINE).tween_property(player,"closeup",shot,.05 if player.reduce_shake else .65).finished
	hud.ask(["Just saw the van. Need a hand?", "No. Which way did they go?"])
	var greeting: int = await hud.chosen
	if greeting == 0:
		hud.say("WALLY", "Oh. Sorry. Last lot helped themselves to my fuel.")
	else:
		hud.say("WALLY", "Over the ridge. Took my last can of fuel with them.")
	hud.say("WALLY", "I'm Wally. Listen, have you passed a woman with a red suitcase?")
	hud.say("WALLY", "My wife, Rosa. We said we'd meet here if we got split up.")
	hud.say("WALLY", "Forty years... I still park where she can see the sign.")
	await hud.lines_done
	hud.ask(["Give him a can of blend from the back", "Say you'll keep an eye out for Rosa", "Wish him luck and go"])
	var pick: int = await hud.chosen
	match pick:
		0:
			facts["wally"] = "blend"
			marge.fuel = maxf(0.,marge.fuel-8.)
			world.sound.world_cue("start",_van.global_position,-14.,.95)
			world.keepsakes.can.visible = false
			facts.wally_reply = "Blend! Burns anywhere. You're a saint."
		1:
			facts["wally"] = "rosa"
			world.keepsakes.rosa.visible = true
			facts.wally_reply = "That's all anybody can do. Dark hair, a laugh like a kettle. You'd know her."
		_:
			facts["wally"] = "luck"
			facts.wally_reply = "Thanks. Mind that ridge, will you?"
	hud.say("WALLY", facts.wally_reply)
	hud.say("WALLY", "Here. Take a peach ice. It's going to melt on me anyway.")
	hud.say("WALLY", "And if you see her... tell her I kept the van pink.")
	await hud.lines_done
	await player.release_view()
	player.frozen = false
	hud.hint("You got: a peach ice from Wally", 4.0)
	hud.objective("Return through the rear door")
	beat = "wally_done"


func _wren_talk() -> void:
	if _flags.has("wren_talk"):
		return
	var early := beat != "to_end"
	var previous_speed := marge.autopilot_speed
	var previous_objective := hud.objective_text
	if early:
		_flags["early_talk"] = true
		hud.finish_sentence()
	_flags["wren_talk"] = true
	_flags["talking"] = true
	marge.safe = true
	if marge.driver == "dot":
		marge.autopilot_speed = 0. if early else minf(marge.autopilot_speed, 7.0)
	_remove("bunk")
	player.frozen = true
	hud.objective("")
	hud.hint("Listen at the curtain",2.5)
	await player.frame_speaker(marge.body,Vector3(-.23,2.72,3.32),Vector3(.89,2.684,3.59))
	if hud.talking(): await hud.lines_done
	hud.hint("",0.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffcb88")
	lamp.light_energy = 1.1
	lamp.omni_range = 1.65
	lamp.position = Vector3(.28,2.79,3.19)
	marge.body.add_child(lamp)
	_wren.visible = true
	world.sound.cue("bunk")
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(curtain,"scale:z",.12,1.08).finished
	hud.say("WREN", "I'll get out. Just... past the woods. Please.")
	hud.say("DOT", "How long have you been back there?")
	hud.say("WREN", "Since the Car Deck. I tried to ask for a ride. You were already pulling away.")
	hud.say("DOT", "And you climbed in anyway?")
	if facts.has("dispatch") or facts.has("intercept"):
		hud.caption("DOT","Yellow coat. Headset. You're the girl the patrol is looking for.")
		hud.caption("WREN","I heard them calling out names. Then I heard mine. I hid when I saw their lights.")
	else:
		hud.caption("WREN","The patrol was checking every cab. I thought if I stayed quiet they'd miss me.")
	if _flags.has("false_echo"):
		hud.say("WREN", "The tape deck didn't click. That wasn't her.")
	await hud.lines_done
	var offer := "We'll hide you from the patrol. Stay." if facts.has("dispatch") or facts.has("intercept") else "You can stay. Help with the radio."
	hud.ask(["Who are you?", offer, "We're dropping you at the first town."])
	var pick: int = await hud.chosen
	match pick:
		0:
			facts["wren"] = "asked"
			hud.say("WREN", "Wren. Just Wren. I'm good with radios.")
			hud.say("WREN", "I used to fix them on the Deck.")
		1:
			facts["wren"] = "stay"
			hud.say("WREN", "You mean it? ... Thank you. I'm Wren.")
			hud.say("WREN", "I'm good with radios. I'll earn it.")
		_:
			facts["wren"] = "town"
			hud.say("WREN", "First town. Okay. I'm Wren.")
			hud.say("WREN", "I'll stay back here.")
	await hud.lines_done
	hud.wren_known = true
	if pick==1:
		hud.caption("WREN","Give me a dial, a desk and a little window. That’s all I’d need.")
	_wren.guarded = false
	hud.say("DOT", "All right, Wren. Next time you knock.")
	await hud.lines_done
	if facts["wren"] != "town":
		hud.fade(1.0,.32)
		await get_tree().create_timer(.36,false).timeout
		_wren.visible = false
		_wren_radio.visible = true
		world.sound.cue("step")
		await player.release_view()
		hud.fade(0.0,.47)
	else:
		await player.release_view()
	lamp.queue_free()
	if facts.wren=="stay": hud.hint("Park and make camp to build Wren’s radio station.",5.)
	if not early and facts["wren"] == "stay":
		world.sound.cue("relay")
		hud.say("WREN", "Listen. There's someone on the other end.")
		await hud.lines_done
	if early:
		_flags.erase("early_talk")
		hud.resume_tape()
	else:
		hud.saved.clear()
	player.frozen = false
	_flags.erase("talking")
	marge.safe = false
	if marge.driver == "dot":
		marge.autopilot_speed = previous_speed if early else 10.0
	hud.objective(previous_objective if early else "Find the edge of the woods")


var awaiting_horn := false
var answer := 0
var plan_revealed := false


func _last_signal() -> void:
	world.sound.cue("static")
	await get_tree().create_timer(1.0,false).timeout
	hud.live("Fortieth summer. Kid? Are you there?")
	if facts.wren=="stay":
		hud.say("WREN", "That's coming in live. Look at the needle.")
	else:
		hud.say("DOT", "That tape deck's empty.")
	await hud.lines_done
	hud.live("Hey, Kid. If you can hear me, sound the horn.")
	await hud.lines_done
	awaiting_horn = true
	while answer==0:
		await get_tree().physics_frame
	awaiting_horn = false
	facts["answered"] = answer==1
	if answer==1: world.keepsakes.listening = 2.
	await get_tree().create_timer(1.7,false).timeout
	if answer==1:
		hud.live("Oh, thank God. I hear you.")
	else:
		hud.live("Kid? Are you still there?")
	await hud.lines_done
	await get_tree().create_timer(.55,false).timeout
	hud.live("Under your seat, Kid. I left you a drawing.")
	await hud.lines_done
	world.sound.cue("static")


func _drawing() -> void:
	var plan := preload("res://game/demo/june_plan.gd").new()
	hud.show_drawing(plan)
	world.sound._layer("bunk",-16.,1.)
	await plan.unfold(player.reduce_shake)
	await get_tree().create_timer(1.35,false).timeout
	hud.say("DOT", "I watched June draw this three years ago.")
	await hud.lines_done
	await plan.focus_radio(player.reduce_shake)
	plan_revealed = true
	await get_tree().create_timer(1.,false).timeout
	if facts.wren=="":
		hud.say("DOT", "A radio room. Who's Wren?")
	else:
		hud.say("DOT", "Wren... she drew you a radio room.")
	await hud.lines_done
	var guest := _wren_radio if _wren_radio.visible else _wren
	guest.visible = true
	guest.look_out = false
	guest.guarded = false
	curtain.scale.z = .12
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffca97")
	lamp.light_energy = .48
	lamp.omni_range = 1.55
	guest.add_child(lamp)
	lamp.position = Vector3(.28,.89,-.53)
	# Cut to the actual passenger and keep the drawing clear of subtitles.
	var eye := Vector3(.235,.83,-.625) if guest==_wren_radio else Vector3(.175,.825,-.89)
	player.conversation_frame = guest
	player.closeup = Transform3D(Basis.looking_at(Vector3(0,.73,-.06)-eye),eye)
	await plan.lower(player.reduce_shake)
	plan.queue_free()
	if facts.wren=="":
		world.sound.cue("bunk")
		hud.say("WREN", "I'm Wren.")
		await hud.lines_done
		hud.wren_known = true
	# Only now have both routes established her name and shown the dated plan.
	await get_tree().create_timer(.55,false).timeout
	hud.ask(["Wren... June drew this three years ago.\n     How did she know you?", "Did you ask June for a radio room?"])
	var question: int = await hud.chosen
	facts["june_question"] = "garage" if question == 0 else "room"
	guest.guarded = true
	hud.say("WREN", "I've never met June.")
	await hud.lines_done
	await get_tree().create_timer(.85,false).timeout
	# She retreats into a familiar lie, then decides to trust the Kid.
	guest.guarded = false
	if question == 0:
		hud.say("WREN", "Sorry. I lied. She used to leave the garage door open for me.")
	else:
		hud.say("WREN", "Okay, I met her. All I asked for was a turn on the radio.")
	await hud.lines_done
	hud.say("WREN", "But I only met her four months ago. You said three years?")
	await hud.lines_done
	await get_tree().create_timer(1.48,false).timeout
	if facts.has("window"): hud.caption("WREN","Look where she put the desk. There’s room for my window.")
	hud.say("WREN", "How did she know my name?")
	await hud.lines_done
	if facts.has("token"):
		await get_tree().create_timer(.72,false).timeout
		hud.caption("WREN","I know that handwriting. She used to leave notes for you on the bench.")
		await hud.lines_done
	await get_tree().create_timer(1.1,false).timeout
	lamp.queue_free()


func _ending() -> void:
	beat = "end"
	marge.safe = true
	marge.driver = "dot" if marge.driver == "player" else marge.driver
	marge.autopilot_speed = 0.0
	player.frozen = true
	hud.drop_queued_tape()
	hud.objective("")
	hud.hint("", 0.0)
	if hud.talking(): await hud.lines_done
	# Always bring the final transmission into view, even from the bunk.
	marge.driver = "none"
	await player.frame_speaker(marge.body,Vector3(-.39,2.8,-3.56),Vector3(-.12,2.94,-9.))
	await _last_signal()
	await _drawing()
	# Give the Kid time with the object they took from June's workbench.
	if facts.has("token"):
		await player.frame_speaker(marge.body,Vector3(.53,2.67,-3.55),Vector3(.81,2.429,-4.035))
		world.sound.cue("bolt")
		await get_tree().create_timer(2.45,false).timeout
	# June gave the current year at the start of this same live call.
	world.sound.hush = 6.
	await player.frame_speaker(marge.body,Vector3(.119,2.678,-4.194),Vector3(.105,2.31,-4.27))
	world.sound.cue("relay")
	await get_tree().create_timer(.87,false).timeout
	hud.live("Forty-first summer.")
	await hud.lines_done
	world.sound.cue("static")
	await get_tree().create_timer(2.12,false).timeout
	var shore := preload("res://game/demo/far_shore.gd").new()
	world.add_child(shore)
	await shore.reveal(world)
	hud.fade(1.0,1.7)
	await get_tree().create_timer(1.93,false).timeout
	hud.card("PATCHWORK ROAD",hud.speech.credit())
	await get_tree().create_timer(2.1,false).timeout
	hud.card("","")
	world.sound.stop_all()
	var road: Array[String] = []
	road.append({"blend": "You gave Wally Pruitt a can of blend.", "rosa": "You promised Wally you'd look out for Rosa.", "luck": "You wished Wally luck.", "passed": "You drove past the ice-cream van."}[facts["wally"]])
	if facts.has("phone"):
		road.append({"answered":"You took the call at the Last Stop.","ignored":"You left the phone ringing.","passed":"You passed the Last Stop."}[facts.phone])
	if facts.has("rook"): road.append("Rook fled with his radio still on." if facts.rook=="fled" else "Rook stopped at the pink line.")
	var wrecked := int(facts["wrecked"])
	road.append("You didn't wreck a single Picker buggy." if wrecked == 0 else ("You wrecked one Picker buggy." if wrecked == 1 else "You wrecked %d Picker buggies." % wrecked))
	road.append("Old Marge made it with her hull at %d%%." % int(marge.hull))
	road.append({"asked": "Wren told you her name, and not much else.", "stay": "You let Wren stay.", "town": "Wren is staying until the first town. She says."}.get(facts["wren"], "Wren spoke up when she saw her name."))
	if facts["repair"] == "player":
		road.append("You kept the lights burning with June's spare fuse.")
	if facts.has("relay_kit"): road.append("You salvaged the spare plates at Relay Six.")
	if facts.has("dispatch") and facts["wren"]=="stay": road.append("You gave Wren shelter despite the patrol order.")
	if facts.has("beacon"): road.append("Rescue Six picked up the survey beacon.")
	if facts.has("sabotage"): road.append("You boarded %d Picker rigs."%facts.sabotage)
	if facts.has("fan"): road.append("You powered the fan at Shelter 8." if facts.fan else "You stripped the fan at Shelter 8.")
	road.append("Salvaged %d scrap. Fitted %d upgrades." % [world.run.recovered,world.run.upgrades.size()+world.yard.fitted.size()])
	if facts.has("token"): road.append("You carried June’s %s all the way."%world.story_props.NAMES[facts.token])
	if facts.wally=="rosa" and facts.has("aside4"): road.append("Rosa signed out tomorrow. Wally is still waiting.")
	if facts.has("quilt"): road.append("You made up the spare bunk with June’s quilt.")
	road.append("June heard your horn." if facts.answered else "You stayed quiet when June called.")
	road.append("A window flashed twice in reply." if facts.get("porch","")=="signal" else "You left a light on for June.")
	var journal := preload("res://game/demo/road_journal.gd").new()
	hud.add_child(journal)
	journal.setup(world,road)
	_flags["ended"] = true


func _unhandled_input(event: InputEvent) -> void:
	if awaiting_horn and not get_tree().paused:
		if event.is_action_pressed("horn"): answer = 1
		elif event.is_action_pressed("interact"): answer = -1
		if answer!=0: get_viewport().set_input_as_handled()
		return
	if not _flags.has("ended"):
		return
	if event.is_action_pressed("ui_accept"):
		get_tree().reload_current_scene()
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		get_tree().quit()
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_R:
			get_tree().reload_current_scene()
		elif k == KEY_Q:
			get_tree().quit()


func _on_hull(hull: float) -> void:
	if hull > 0.0 or _failing or beat == "end":
		return
	_failing = true
	player.frozen = true
	hud.interrupt()
	hud.say("DOT", "She's done! She can't take any more!")
	hud.fade(1.0, 1.5)
	await get_tree().create_timer(1.8, false).timeout
	hud.card("MARGE IS DOWN", "Back to the last stretch of road.")
	await get_tree().create_timer(2.5, false).timeout
	pickers.clear()
	marge.place_on_road(checkpoint_z)
	marge.hull = 70.0
	marge.hull_changed.emit(marge.hull)
	if beat == "chase":
		pickers.lead_wave(80.)
		facts.rook = "pursuit"
		interference = 0.
		_flags.erase("static")
		_flags.erase("reinforcements")
		_flags.erase("steering")
	player.sit()
	world._show_crew()
	hud.card("", "")
	hud.fade(0.0, 1.5)
	player.frozen = false
	hud.resume_tape()
	_failing = false


func _on_rammed(_dmg: float) -> void:
	facts["hits"] = int(facts["hits"]) + 1
	player.shake(0.7)
	_bark(["They're ramming us!", "Brace yourself!", "That's coming out of your share, Boss!", "Get them off her!"][randi() % 4])


func _on_wrecked(_left: int) -> void:
	if not pickers.player_wreck: return
	facts["wrecked"] = int(facts["wrecked"]) + 1
	_bark(["Got one!", "Ha! Scrap!", "That's one less!", "Nice shot, Boss!"][randi() % 4], true)


func _on_struck(_dmg: float) -> void:
	facts["struck"] = int(facts["struck"]) + 1
	player.shake(1.0)
	if not _failing and not marge.safe:
		if marge.lights_on:
			hud.hint("Stilt strike   ·   Repair the light relay", 4.0)
		else:
			hud.hint("Stilt strike   ·   [F] Turn on the headlights", 4.0,"lights")
		if not _flags.has("talking") and _bark_cool<=0.:
			hud.warn("It hit us!")
			_bark_cool = 6.


func _on_stilt_moving(distance: float) -> void:
	if stilt_stage == "done" and distance < 70.0 and not marge.lights_on and not _flags.has("pursuit") and not _flags.has("talking") and beat in ["frostwood","to_end"]:
		_flags["pursuit"] = true
		hud.hint("Stilt approaching   ·   [F] Headlights", 5.0,"lights")
		hud.warn("It's coming for us! Turn the headlights on!", true)


func _bark(line: String, force := false) -> void:
	if _flags.has("talking") or beat == "end" or _failing or _bark_cool > (3. if force else 0.):
		return
	if hud.talking(): return
	_bark_cool = 6.0
	hud.reaction("DOT", line)


func _remove(id: String) -> void:
	for i in range(player.interactables.size() - 1, -1, -1):
		if player.interactables[i]["id"] == id:
			player.interactables.remove_at(i)
