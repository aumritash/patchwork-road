extends Node3D
## Revealed only after the last live transmission. The road remains open in the valley.
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const Ground := preload("res://game/demo/ground.gd")
var porch:MeshInstance3D
var light_rows: Array[Node3D] = []
func block(st:SurfaceTool,p:Vector3,size:Vector3,c:String) -> void:
	Kit.box(st,Transform3D(Basis(),p),size,Color(c))

func build(game) -> void:
	var m = game.marge
	position = m.position
	rotation.y = m.yaw
	var st := Kit.begin()
	for j in 6:
		var lamps := Kit.begin()
		for i in 8:
			var side := 1. if i%2 else -1.
			var n := i/2
			var base := Vector3(side*(8.+n*7.2+j*1.54),0,-31.-j*10.-n*1.9)
			var ground := to_global(base)
			base.y = Ground.height(ground.x,ground.z)-position.y
			var h := 4.1+j*2.08+sin(i*12.1+j*7.4)*2.8
			var w := 5.1+cos(i-j)*.94
			block(st,base+Vector3.UP*(h*.5-1.),Vector3(w,h+2.,6.2),["35405a","52434b","2b3548"][(i+j)%3])
			block(st,base+Vector3.UP*(h+.17),Vector3(w+.47,.41,6.6),"a6b9c8")
			block(st,base+Vector3(w*.26,h+.81,0),Vector3(.65,1.7,.83),"443742")
			for floor_id in int(h/2.1):
				for k in 4:
					var a := base+Vector3((k-1.5)*w*.2,1.13+floor_id*2.08,3.149)
					block(st,a,Vector3(.82,1.14,.1),"0e1927")
					if i==1 and j==0 and floor_id==0 and k==1:
						var pane := Kit.begin()
						block(pane,a+Vector3.BACK*.092,Vector3(.62,.89,.043),"ffcf78")
						porch = Cab.mesh(self,"The last window",pane,true)
						porch.hide()
						var pool := OmniLight3D.new()
						porch.add_child(pool)
						pool.position = a+Vector3(.12,.24,1.21)
						pool.light_color = Color("ffae58")
						pool.light_energy = 3.9
						pool.omni_range = 5.2
						# A single occupied ground-floor room, recognizable by the same
						# red curtains and enamel pendant as the berth on the Car Deck.
						for s in [-1.,1.]:
							block(st,a+Vector3(s*.34,0,.167),Vector3(.147,1.06,.052),"9c4228")
						block(st,a+Vector3(0,-.57,.185),Vector3(1.04,.1,.27),"bcb8a5")
						var door := a+Vector3(1.18,-.09,.13)
						block(st,door,Vector3(.99,2.11,.17),"714537")
						block(st,door+Vector3(.29,-.035,.117),Vector3(.09,.093,.06),"d89d53")
						block(st,door+Vector3(0,1.17,.37),Vector3(1.64,.131,1.05),"b7c6ce")
						for n_step in 2:
							block(st,door+Vector3(0,-.99-n_step*.095,.245+n_step*.33),Vector3(1.33,.13,.36),"6b6665")
						var lamp := Kit.begin()
						Kit.limb(lamp,door+Vector3(0,.847,.38),door+Vector3(0,1.113,.38),.21,.075,14,Color("ffb56a"))
						Cab.mesh(porch,"Pendant",lamp,true)
					elif (i*3+j+k+floor_id)%4:
						block(lamps,a+Vector3.BACK*.092,Vector3(.62,.89,.043),"ffb657" if k%2 else "ffe2a4")
			if i==j:
				var top := base+Vector3(0,h+7.,0)
				for s in [-1.,1.]: Kit.beam(st,base+Vector3(s,h,0),top,.18,Cab.INK)
				block(lamps,top,Vector3(.48,.53,.49),"ff683e")
			if i<2:
				var pole := Vector3(4.2*side,0,base.z+9.)
				Kit.beam(st,pole-Vector3.UP*3.,pole+Vector3.UP*4.7,.145,Cab.INK)
				block(lamps,pole+Vector3.UP*4.7,Vector3(.51,.33,.44),"ffd891")
		var row := Cab.mesh(self,"Windows",lamps,true)
		row.hide()
		light_rows.append(row)
	Cab.mesh(self,"Across the valley",st)

func reveal(game) -> void:
	build(game)
	game._mat(game.post).set_shader_parameter("far_shore",true)
	var hud = game.hud
	var player = game.player
	var sound = game.sound
	var heard:bool = game.director.facts.answered
	await player.frame_speaker(self,Vector3(0,5.6,-6.6),Vector3(0,7.4,-58.))
	sound.phrase.clear()
	sound._motif("BEACON")
	for j in 6:
		await get_tree().create_timer(.62,false).timeout
		light_rows[j if heard else 5-j].show()
		if j%2==0: sound._layer("relay",-22.,.66+j*.08)
	hud.caption("DOT","That wasn’t there yesterday.")
	await hud.lines_done
	await get_tree().create_timer(1.45,false).timeout
	# The camera stays on the town until the player chooses how to leave it.
	var closer := Vector3(2.22,2.81,-13.6)
	var shot := Transform3D(Basis.looking_at(Vector3(6.9,1.98,-30.)-closer),closer)
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(player,"closeup",shot,.05 if player.reduce_shake else 2.15).finished
	var choices:Array[String] = ["Flash the headlights twice for June","Leave the cab light on for her"]
	hud.ask(choices)
	var reply:int = await hud.chosen
	game.director.facts.porch = "signal" if reply==0 else "lamp"
	var m = game.marge
	if reply==0:
		m.brownout = false
		m.set_lights(false)
		for i in 2:
			await get_tree().create_timer(.45,false).timeout
			sound.cue("relay")
			m.set_lights(true)
			await get_tree().create_timer(.46,false).timeout
			m.set_lights(false)
		await get_tree().create_timer(1.56,false).timeout
		for i in 2:
			porch.show()
			await get_tree().create_timer(.55,false).timeout
			porch.hide()
			await get_tree().create_timer(.43,false).timeout
		m.set_lights(true)
	else:
		var warm := OmniLight3D.new()
		m.body.add_child(warm)
		warm.position = Vector3(0,3.14,-3.67)
		warm.light_color = Color("ffb869")
		warm.omni_range = 3.9
		warm.light_energy = 0.
		sound.cue("relay")
		await player.frame_speaker(m.body,Vector3(-.55,2.87,-3.38),Vector3(-.34,3.245,-4.032))
		await create_tween().tween_property(warm,"light_energy",1.48,.85).finished
		await get_tree().create_timer(1.45,false).timeout
		await player.frame_speaker(self,Vector3(2.22,2.81,-13.6),Vector3(6.9,1.98,-30.))
		await get_tree().create_timer(.9,false).timeout
	porch.show()
	sound.music_seen.erase("HOME")
	sound._motif("HOME")
	await get_tree().create_timer(4.65,false).timeout
