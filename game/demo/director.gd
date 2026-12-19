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
const ECHO2_Z := 360.0
const CHASE_Z := 270.0
const WAVE2_Z := 110.0
const STOWAWAY_Z := -400.0
const SIGN_Z := -660.0
const END_Z := -672.0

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
var facts := {"wally": "passed", "wrecked": 0, "wren": "", "hits": 0, "struck": 0}
var checkpoint_z := 700.0
var _van: Node3D
var _wren: Node3D
var _wren_radio: Node3D
var _flags := {}
var _bark_cool := 0.0
var _seat_nag := 0.0
var _failing := false


func setup(w: Node3D) -> void:
	world = w
	_van = Props.wally_van(WALLY_Z)
	world.add_child(_van)
	world.add_child(Props.frostwood_sign(SIGN_Z))
	_wren = Props.wren()
	_wren.visible = false
	marge.body.add_child(_wren)
	_wren_radio = Props.wren_at_radio(RigBuilder.FLOOR_V)
	_wren_radio.visible = false
	marge.body.add_child(_wren_radio)
	player.interacted.connect(_on_interact)
	marge.hull_changed.connect(_on_hull)
	pickers.rammed.connect(_on_rammed)
	pickers.wrecked.connect(_on_wrecked)
	night.struck.connect(_on_struck)
	night.stilt_moving.connect(_on_stilt_moving)
	checkpoint_z = marge.position.z
	if marge.position.z < CHASE_Z:
		# Started further down the road (testing): skip what's behind us.
		_flags["echo1"] = true
		_flags["echo2"] = true
		facts["wally"] = "passed"
		beat = "pre_chase"
		if marge.position.z < Seam.Z:
			beat = "frostwood"
			_flags["crossed"] = true
		return
	_intro()


func _intro() -> void:
	hud.black()
	hud.fade(0.0, 2.5)
	hud.card("PATCHWORK ROAD", "Route Nine, Sunbleach. The fortieth summer.")
	await get_tree().create_timer(3.5).timeout
	hud.card("", "")
	_echo(SB1)
	hud.say("DOT", "She recorded that? On what?")
	hud.say("DOT", "Biscuit's on his bed. Don't tell him what she said.")
	hud.say("DOT", "The Ribs are past Port Nowhere. Keep her in the middle of the road, Boss. This is Picker country.")
	hud.objective("Drive Route Nine to the Ribs")
	beat = "route"


func _echo(lines: Array) -> void:
	for l: String in lines:
		hud.say("JUNE", l, 2.4 + l.length() * 0.06)


func _physics_process(delta: float) -> void:
	if marge == null:
		return
	_bark_cool -= delta
	var z := marge.position.z
	match beat:
		"route":
			if z < WALLY_Z + 90.0:
				beat = "wally_near"
				hud.say("DOT", "Is that... music? Out here?")
				hud.objective("Pull over by the ice-cream van")
		"wally_near":
			var d := marge.position.distance_to(_van.global_position)
			if d < 32.0 and absf(marge.speed) < 0.6 and not _flags.has("wally_stop"):
				_flags["wally_stop"] = true
				hud.objective("Talk to the ice-cream man")
				if player.mode != PlayerScript.Mode.WORLD:
					hud.hint("Get up [E], walk to the back door, and step outside", 6.0)
				player.interactables.append({"id": "wally", "frame": "world", "pos": _van.global_transform * Vector3(2.0, 1.6, 0.9), "prompt": "Talk to Wally", "reach": 3.0, "modes": ["WORLD"]})
			if z < WALLY_Z - 45.0 and not _flags.has("wally_talk"):
				hud.say("DOT", "Fine. Leave the old man to it. He's been stuck longer than we have.")
				_remove("wally")
				_to_pre_chase()
		"wally_done":
			if player.mode != PlayerScript.Mode.WORLD:
				_to_pre_chase()
		"pre_chase":
			if z < ECHO2_Z and not _flags.has("echo2"):
				_flags["echo2"] = true
				hud.say("DOT", "Radio's going again.")
				_echo(SB2)
				hud.say("DOT", "The whale. She means the Ribs. Everyone knows they came with the ship.")
			if z < CHASE_Z:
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
	hud.objective("Drive on to the Ribs")


func _start_chase() -> void:
	beat = "chase"
	checkpoint_z = marge.position.z + 30.0
	pickers.spawn_wave(3, 95.0)
	hud.clear_lines()
	hud.say("DOT", "Boss. Dust behind us. A lot of dust.")
	if facts["wally"] != "passed":
		hud.say("DOT", "Pickers! They heard that jingle for miles.")
	else:
		hud.say("DOT", "Pickers! Floor it!")
	hud.say("DOT", "June's gun's on the roof. Get up there. I'll steer.")
	hud.objective("Get to June's harpoon gun on the roof")


func _chase(delta: float) -> void:
	var z := marge.position.z
	if player.mode == PlayerScript.Mode.SEAT:
		_seat_nag += delta
		if _seat_nag > 7.0:
			_seat_nag = -12.0
			hud.hint("Get up [E] and Dot steers. The ladder to the roof is in the middle of the cabin.", 6.0)
	if player.mode == PlayerScript.Mode.TURRET and not _flags.has("on_gun"):
		_flags["on_gun"] = true
		hud.objective("Keep the Pickers off her")
		hud.hint("Click to fire. Aim a little ahead of them.", 6.0)
	if marge.driver == "dot" and not _flags.has("steering"):
		_flags["steering"] = true
		hud.say("DOT", "I'm not driving. I'm steering.")
		marge.autopilot_speed = 14.0
	if z < WAVE2_Z and not _flags.has("wave2"):
		_flags["wave2"] = true
		if pickers.alive() < 3:
			pickers.spawn_wave(2, 70.0)
			_bark("More of them! Off the dunes on the right!", true)
	if Seam.d(marge.position.x, z) > 0.0:
		beat = "crossing"
		_crossing()


func _crossing() -> void:
	checkpoint_z = Seam.Z - 25.0
	hud.clear_lines()
	hud.say("DOT", "Hold on. We're on the pink!")
	await get_tree().create_timer(3.5).timeout
	hud.say("DOT", "They stopped. They actually stopped.")
	hud.say("DOT", "Ha! Sit there and cook, you sun-blind lunatics!")
	_echo(SB3)
	hud.say("DOT", "...She knew I'd be on this road.")
	hud.say("DOT", "Doesn't matter. Keep going. We find somewhere to stop before dark.")
	hud.objective("Follow the road into Frostwood")
	beat = "frostwood"


func _frostwood() -> void:
	var z := marge.position.z
	if night.night > 0.3 and not _flags.has("dusk"):
		_flags["dusk"] = true
		hud.say("DOT", "It's getting dark fast. Lights, Boss.")
		if not marge.lights_on:
			hud.hint("[F] Lights. Lights on after dark: the Stilts freeze in light.", 7.0)
	if beat == "frostwood" and z < STOWAWAY_Z and night.night > 0.45:
		beat = "to_end"
		_flags["thump"] = true
		hud.say("DOT", "Did you hear that? From the back.")
		hud.say("DOT", "That wasn't Biscuit. He's asleep.")
		hud.objective("Check the bunks")
		if player.mode == PlayerScript.Mode.SEAT:
			hud.hint("Get up [E]. Dot will steer.", 5.0)
		player.interactables.append({"id": "bunk", "frame": "rig", "pos": Vector3(0.75, 2.2, 3.7), "prompt": "Pull back the curtain", "reach": 2.2, "modes": ["RIG"]})
	if beat == "to_end" and facts["wren"] == "" and z < END_Z + 120.0 and not _flags.has("wren_talk"):
		# Wren gives herself up before the end, whether you looked or not.
		_wren_talk()


func _on_interact(id: String) -> void:
	match id:
		"wally":
			_wally_talk()
		"bunk":
			_wren_talk()


func _wally_talk() -> void:
	if _flags.has("wally_talk"):
		return
	_flags["wally_talk"] = true
	_remove("wally")
	# He turns to face you. His figure is built turned 0.6 PI in its node.
	var wally := _van.get_node_or_null("Wally") as Node3D
	if wally != null:
		var to := player.global_position - wally.global_position
		wally.global_rotation = Vector3(0.0, atan2(-to.x, -to.z) - PI * 0.6, 0.0)
	player.frozen = true
	hud.say("WALLY", "Afternoon! Don't mind the music. She's been stuck on that tune since the Promenade.")
	hud.say("WALLY", "Stuck in second gear, too. Fifteen miles an hour across the whole Run. You'd be amazed what you see at fifteen.")
	hud.say("WALLY", "Name's Wally Pruitt. I'm looking for my wife. Rosa.")
	hud.say("WALLY", "She was at her sister's on the Long Night, and the line came down between us. Forty years ago, now.")
	await hud.lines_done
	hud.ask(["Give him a can of blend from the back", "Say you'll keep an eye out for Rosa", "Wish him luck and go"])
	var pick: int = await hud.chosen
	match pick:
		0:
			facts["wally"] = "blend"
			hud.say("WALLY", "Blend! Burns anywhere. You're a saint.")
		1:
			facts["wally"] = "rosa"
			hud.say("WALLY", "That's all anybody can do. Dark hair, a laugh like a kettle. You'd know her.")
		_:
			facts["wally"] = "luck"
			hud.say("WALLY", "Luck, he says. I've had forty years of luck. Ha!")
	hud.say("WALLY", "Here. One for the dog. He looks like a rocky road man.")
	hud.say("WALLY", "Lights on past the pink, and don't stop in Picker country. Which you just did. Bye now!")
	await hud.lines_done
	player.frozen = false
	hud.hint("You got: one ice cream (for Biscuit)", 4.0)
	hud.objective("Back aboard")
	beat = "wally_done"


func _wren_talk() -> void:
	if _flags.has("wren_talk"):
		return
	_flags["wren_talk"] = true
	_flags["talking"] = true
	if marge.driver == "dot":
		marge.autopilot_speed = minf(marge.autopilot_speed, 7.0)
	_remove("bunk")
	_wren.position = Vector3(0.0, RigBuilder.FLOOR_V, 3.2)
	if player.mode == PlayerScript.Mode.SEAT:
		# You're at the wheel: she comes up the aisle, and you turn round.
		_wren.position = Vector3(-0.1, RigBuilder.FLOOR_V, 1.0)
		player.yaw = PI
		player.pitch = deg_to_rad(-4.0)
	# She turns to face you, wherever you are in the cabin.
	var you := player.global_position - Proxy.ORIGIN - _wren.position
	_wren.rotation.y = atan2(-you.x, -you.z) if player.mode == PlayerScript.Mode.RIG else 0.0
	_wren.visible = true
	player.frozen = true
	hud.clear_lines()
	hud.say("WREN", "Don't turn around.")
	hud.say("WREN", "...Okay, you can turn around. Hi. I'm from Sporefall.")
	hud.say("DOT", "You are not from Sporefall. Nobody comes out of Sporefall that clean.")
	hud.say("WREN", "I've been in your bunk since the Car Deck. Your dog knows. He didn't say anything.")
	await hud.lines_done
	hud.ask(["Who are you?", "You can stay. Sit down.", "We're dropping you at the first town."])
	var pick: int = await hud.chosen
	match pick:
		0:
			facts["wren"] = "asked"
			hud.say("WREN", "Wren. Just Wren. I'm good with radios.")
			hud.say("WREN", "You've got a really good radio.")
		1:
			facts["wren"] = "stay"
			hud.say("WREN", "...Okay. Thanks. I'm Wren.")
			hud.say("WREN", "I'm good with radios. I'll earn it.")
		_:
			facts["wren"] = "town"
			hud.say("WREN", "Sure. Fine. I'm Wren, by the way. I'm good with radios.")
			hud.say("WREN", "You'll want me before the first town.")
	hud.say("DOT", "Great. A stowaway. June would've loved this.")
	await hud.lines_done
	_wren.visible = false
	_wren_radio.visible = true
	player.frozen = false
	_flags.erase("talking")
	if marge.driver == "dot":
		marge.autopilot_speed = 10.0
	hud.objective("Find the edge of the woods")


func _ending() -> void:
	beat = "end"
	marge.driver = "dot" if marge.driver == "player" else marge.driver
	marge.autopilot_speed = 0.0
	player.frozen = true
	hud.clear_lines()
	hud.objective("")
	hud.fade(1.0, 2.0)
	await get_tree().create_timer(2.2).timeout
	var road := PackedStringArray()
	road.append({"blend": "You gave Wally Pruitt a can of blend.", "rosa": "You promised Wally you'd look out for Rosa.", "luck": "You wished Wally luck.", "passed": "You drove past the ice-cream van."}[facts["wally"]])
	var wrecked := int(facts["wrecked"])
	road.append("You didn't wreck a single Picker buggy." if wrecked == 0 else ("You wrecked one Picker buggy." if wrecked == 1 else "You wrecked %d Picker buggies." % wrecked))
	road.append("Old Marge made it with her hull at %d%%." % int(marge.hull))
	road.append({"asked": "Wren told you her name, and not much else.", "stay": "You let Wren stay.", "town": "Wren is staying until the first town. She says."}.get(facts["wren"], "Wren is still in the bunk."))
	hud.card("PATCHWORK ROAD", "\n".join(road) + "\n\nThat's the end of the demo. Thanks for driving Old Marge.\nWishlist Patchwork Road on Steam (coming soon).\n\nR: drive it again    Q: quit")
	_flags["ended"] = true


func _unhandled_input(event: InputEvent) -> void:
	if not _flags.has("ended"):
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_R:
			get_tree().reload_current_scene()
		elif k == KEY_Q:
			get_tree().quit()


func _on_hull(hull: float) -> void:
	if hull > 0.0 or _failing:
		return
	_failing = true
	player.frozen = true
	hud.clear_lines()
	hud.say("DOT", "She's done! She can't take any more!")
	hud.fade(1.0, 1.5)
	await get_tree().create_timer(1.8).timeout
	hud.card("MARGE IS DOWN", "Back to the last stretch of road.")
	await get_tree().create_timer(2.5).timeout
	pickers.clear()
	marge.place_on_road(checkpoint_z)
	marge.hull = 70.0
	marge.hull_changed.emit(marge.hull)
	if beat == "chase":
		pickers.spawn_wave(3, 80.0)
		_flags.erase("wave2")
	player.sit()
	hud.card("", "")
	hud.fade(0.0, 1.5)
	player.frozen = false
	_failing = false


func _on_rammed(_dmg: float) -> void:
	facts["hits"] = int(facts["hits"]) + 1
	player.shake(0.7)
	_bark(["They're ramming us!", "Left side! No, right side! Both sides!", "That's coming out of your share, Boss!", "Get them off her!"][randi() % 4])


func _on_wrecked(_left: int) -> void:
	facts["wrecked"] = int(facts["wrecked"]) + 1
	_bark(["Got one!", "Ha! Scrap!", "That's one less!", "Nice shot, Boss!"][randi() % 4], true)


func _on_struck(_dmg: float) -> void:
	facts["struck"] = int(facts["struck"]) + 1
	player.shake(1.0)
	_bark("What was THAT? Lights! Lights!", true)


func _on_stilt_moving(distance: float) -> void:
	if distance < 55.0 and not marge.lights_on:
		_bark("Something's walking out there. Boss, the lights!")


func _bark(line: String, force := false) -> void:
	if _bark_cool > 0.0 and not force:
		return
	_bark_cool = 6.0
	hud.say("DOT", line, 2.2)


func _remove(id: String) -> void:
	for i in range(player.interactables.size() - 1, -1, -1):
		if player.interactables[i]["id"] == id:
			player.interactables.remove_at(i)
