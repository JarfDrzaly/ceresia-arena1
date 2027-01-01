extends "res://scripts/lab.gd"
## Prison extends Labyrinth without altering its original project or the Manor.
const PrisonLevel = preload("res://scripts/prison_level.gd")
const PrisonTools = preload("res://scripts/prison_tools.gd")
const PrisonGuard = preload("res://scripts/prison_guard.gd")
const PrisonAmethyst = preload("res://scripts/prison_amethyst.gd")
const PrisonShot = preload("res://scripts/prison_shot.gd")
const PrisonChecks = preload("res://scripts/prison_checks.gd")
const PRI_START := 146
const PRI_ROOMS := ["PRI11","PRI12","PRI13","PRI14","PRI15","PRI16","PRI21","PRI22","PRI27","PRI28","PRI29","PRI210","PRI211","PRI25","PRI212","PRI213"]
const PRI_POS := [Vector2(2.5,2.5),Vector2(2,5.5),Vector2(10.5,7.1),Vector2(2,4.5),Vector2(18,4.5),Vector2(14.5,7),Vector2(2.5,2.5),Vector2(2,5.5),Vector2(10.5,7.5),Vector2(2,4.5),Vector2(2,4.5),Vector2(16.5,7.5),Vector2(18,4.5),Vector2(18,4.5),Vector2(9.5,7.5),Vector2(43,4.5)]
var in_prison: bool:
	get: return level.in_prison(screen)
var pri_song := 0
var pri_boss: Node2D
var pri_shots: Array[Node2D] = []
var pri_entry := Vector2.ZERO
var pri_grace := 0.0
var pri_alarm := false
var pri_kennel_wave := 0
var pri_notice := ""
var pri_won_wait := 0.0
var pri_alarm_count := 0

func _init() -> void:
	if OS.get_cmdline_user_args().has("--lab-selftest"):
		F.other_defaults={"start_at":108.0}
	super()
	build="Prison Dungeon 1"
	for i in SONGS.size():
		if SONGS[i][1]=="prison-iron-watch":
			pri_song=i

func _ready() -> void:
	super._ready()
	if in_prison:
		play_song(pri_song)
	panel.page=F.PAGES.size()-1
	if OS.get_cmdline_user_args().has("--prison-selftest"):
		var check := PrisonChecks.new()
		check.arena=self
		add_child(check)

func _make_level() -> Node2D:
	return PrisonLevel.new()
func _make_tools() -> Node2D:
	return PrisonTools.new()

func pri_stealth() -> bool:
	return in_prison and screen.id.begins_with("PRI1") and not level.pri_gear

func has_line() -> bool:
	return level.pri_line if in_prison else super.has_line()

func spell_open(who: String,i: int) -> bool:
	if not in_prison:
		return super.spell_open(who,i)
	return not pri_stealth() and i in [0,1]

func start_spot(from: int) -> Array:
	if from<PRI_START:
		return super.start_spot(mini(from,125))
	var i:=clampi(from-PRI_START,0,PRI_ROOMS.size()-1)
	level.pri_key=i>=4
	level.pri_gear=i>=4
	level.pri_first_won=i>=6
	level.bombs_taken=i>=4
	level.thorn_taken=i>=4
	level.arrows_taken=i>=4
	level.pri_line=i>=11 or i==7
	if i>=10:
		level.pri_foes_done["PRI28"]=true
	if i==13:
		level.pri_foes_done["PRI211"]=true
	if i==15:
		level.pri_works=true
	level.pri_lay()
	return [level.pri_spot(PRI_ROOMS[i],PRI_POS[i]),Vector2.UP if i in [0,6,8,11] else Vector2.RIGHT]

func reset() -> void:
	pri_boss=null
	pri_alarm=false
	pri_grace=0.0
	pri_won_wait=0.0
	pri_notice=""
	pri_clear_shots()
	super.reset()

func pri_clear_shots() -> void:
	for n in pri_shots:
		if is_instance_valid(n):
			n.queue_free()
	pri_shots.clear()

func _enter_screen() -> void:
	var before:=screen
	super._enter_screen()
	if screen==before:
		return
	pri_clear_shots()
	pri_boss=null
	if not in_prison:
		return
	pri_entry=lead().position
	pri_grace=1.65
	pri_alarm=false
	pri_notice=""
	level.pri_fight=false
	if screen.id=="PRI15" and level.pri_key and not level.pri_gear:
		level.pri_gear=true
		level.bombs_taken=true
		level.arrows_taken=true
		level.thorn_taken=true
		tool_display.take_bombs()
		sfx.play("upgrade")
		tool_display.report("Evidence recovered: weapons, learned magic and Popstone Bombs.")
	elif pri_stealth():
		tool_display.selected=Vector2i(-1,0)
		tool_display.bombs=0
		if screen.id=="PRI11":
			tool_display.report("No gear. Avoid the guards' sight, hide behind walls.")
	elif level.pri_line:
		tool_display.hold_item(1)
	else:
		tool_display.take_bombs()
	if not before or not level.in_prison(before):
		play_song(pri_song)
	if screen.id in ["PRI16","PRI213"]:
		var second: bool=screen.id=="PRI213"
		if not (level.pri_second_won if second else level.pri_first_won):
			pri_boss=PrisonAmethyst.new()
			pri_boss.arena=self
			pri_boss.position=level.pri_points[screen.id]["王"]
			pri_boss.configure(second)
			world.add_child(pri_boss)
			slimes.append(pri_boss)
			level.pri_fight=true
			play_file("boss-battle")
	elif pri_stealth():
		pri_place_patrols()
	elif not level.pri_foes_done.has(screen.id):
		match screen.id:
			"PRI22": pri_guard_at("red patrol",Vector2(4.5,4.5))
			"PRI28":
				pri_kennel_wave=0
				pri_guard_at("dog",Vector2(8.5,3.5))
				pri_guard_at("dog",Vector2(12.5,5.5))
			"PRI210": pri_guard_at("shield",Vector2(15.5,4.5))
			"PRI211":
				pri_guard_at("captain",Vector2(10.5,4.5))
				pri_guard_at("shield",Vector2(6.5,3.5))
				pri_guard_at("red shield",Vector2(13.5,5.5))
	level.pri_lay()
	cam.zoom=Vector2.ONE*view_size()
	cam.reset_smoothing()

## Fixed authored route: markers from the ASCII; turns before proceeding around a wall.
func pri_place_patrols() -> void:
	var routes: Array=[]
	match screen.id:
		"PRI11": routes=[[Vector2(3.5,5.5),Vector2(16.5,5.5)]]
		"PRI12": routes=[[Vector2(2.5,4.5),Vector2(20.5,4.5)],[Vector2(14.5,6.5),Vector2(22.5,6.5)]]
		"PRI13": routes=[[Vector2(16.5,1.5),Vector2(16.5,7.5)],[Vector2(2.5,7.5),Vector2(2.5,1.5)]]
		"PRI14": routes=[[Vector2(2.5,3.5),Vector2(6.5,3.5),Vector2(6.5,4.5),Vector2(11.5,4.5),Vector2(11.5,2.5),Vector2(16.5,2.5),Vector2(11.5,2.5),Vector2(11.5,4.5),Vector2(2.5,4.5)]]
	for i in level.pri_patrols.get(screen.id,[]).size():
		var n: Node2D=PrisonGuard.new()
		n.arena=self
		n.position=level.pri_patrols[screen.id][i]
		var path: Array[Vector2]=[]
		for p in routes[i]:
			path.append(level.pri_spot(screen.id,p))
		n.configure("patrol",true,path)
		world.add_child(n)
		slimes.append(n)

func pri_guard_at(kind: String, at: Vector2) -> void:
	var n: Node2D=PrisonGuard.new()
	n.arena=self
	n.position=level.pri_spot(screen.id,at)
	var path: Array[Vector2]=[n.position,n.position+Vector2(24,0)]
	n.configure(kind,false,path)
	world.add_child(n)
	slimes.append(n)

func _watch_song() -> void:
	if not in_prison:
		super._watch_song()

func _tick_world(dt: float) -> void:
	if in_prison and pri_stealth():
		for h in heroes:
			h.attack_buffer=0
			h.spell_buffer=0
			h.charging=false
			h.heavy_ready=false
			h.spell_charging=false
			h.action=""
	pri_grace=maxf(0,pri_grace-dt)
	super._tick_world(dt)
	if not in_prison:
		return
	_show_heights(dt)
	if pri_alarm:
		pri_restart_room()
		return
	for n in pri_shots.duplicate():
		n.tick(dt)
		if n.dead:
			pri_shots.erase(n)
			n.queue_free()
	if fade_t>0 or not scene.is_empty():
		return
	var h:=lead()
	if h.z>0 or h.fall_t>0 or tool_display.hooking():
		return
	var p: Dictionary=level.pri_points.get(screen.id,{})
	if p.has("鍵") and not level.pri_key and h.position.distance_to(p["鍵"])<TAKE:
		level.pri_key=true
		level.pri_lay()
		sfx.play("solved")
		tool_display.report("Evidence room key! Return through the Guard Mess.")
	if p.has("鎖") and not level.pri_line and h.position.distance_to(p["鎖"])<TAKE:
		level.pri_line=true
		level.pri_lay()
		tool_display.hold_item(1)
		add_fx("upgrade",h.position)
		play_jingle()
		tool_display.report("Latchline! Face a ring, then R / RT. F / LT switches to bombs.")
	if p.has("柄") and h.position.distance_to(p["柄"])<TAKE:
		var corridor: bool=screen.id=="PRI22"
		if not (level.pri_lever if corridor else level.pri_works):
			if corridor and not level.pri_foes_done.has("PRI22"):
				tool_display.report("Defeat the guard before opening the gate.")
				return
			if corridor:
				level.pri_lever=true
			else:
				level.pri_works=true
			level.pri_lay()
			sfx.play("solved")
			tool_display.report("The iron gate opens." if corridor else "The paper maze is open.")
	if p.has("宝") and gift=="" and not level.amulets_taken.has(screen.id) and h.position.distance_to(p["宝"])<TAKE:
		gift="heart" if screen.id=="PRI22" else "magic"
		gift_t=0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id])<FOUNTAIN_REACH:
		_drink()
	if p.has("札") and h.position.distance_to(p["札"])<28 and pri_notice!=screen.id:
		pri_notice=screen.id
		tool_display.report("Guard turns before walking. Wait beyond the cone." if screen.id=="PRI14" else "Remember this far ledge. A chain can reach it later.")
	if pri_won_wait>0:
		pri_won_wait=maxf(0,pri_won_wait-dt)
	if screen.id=="PRI16" and level.pri_first_won and pri_won_wait<=0 and Input.is_action_just_pressed("talk"):
		pri_begin_second()

func pri_restart_room() -> void:
	pri_alarm_count+=1
	sfx.play("deny")
	pri_alarm=false
	fade_t=0
	for s in slimes:
		s.queue_free()
	slimes.clear()
	lead().position=pri_entry
	lead().cancel()
	lead().clear_ground()
	safe_spot=pri_entry
	_rejoin()
	partner().modulate.a=1
	pri_grace=1.65
	pri_place_patrols()
	tool_display.report("Alarm! Back to the room entrance.")
	cam.position=lead().position
	cam.reset_smoothing()

func pri_shot(at: Vector2,heading: Vector2,damage: int,chasing: bool) -> void:
	var n: Node2D=PrisonShot.new()
	n.arena=self
	n.position=at
	n.heading=heading
	n.hp_damage=damage
	n.chasing=chasing
	world.add_child(n)
	pri_shots.append(n)

func slime_beaten(s: Node2D) -> void:
	if not in_prison:
		super.slime_beaten(s)
		return
	var at:=s.position
	slimes.erase(s)
	s.queue_free()
	add_fx("puff",at)
	sfx.play("splat")
	if s==pri_boss:
		pri_boss=null
		pri_clear_shots()
		level.pri_fight=false
		if screen.id=="PRI16":
			level.pri_first_won=true
			pri_won_wait=0.8
			end_words=["Amethyst defeated!","X begins the second visit (playtest)."]
		else:
			level.pri_second_won=true
			end_words=["Amethyst defeated again!","Prison Dungeon playtest complete."]
		end_t=30
		play_jingle()
		level.pri_lay()
		return
	if slimes.is_empty():
		if screen.id=="PRI28" and pri_kennel_wave==0:
			pri_kennel_wave=1
			pri_guard_at("patrol",Vector2(13.5,4.5))
		else:
			level.pri_foes_done[screen.id]=true
			level.pri_lay()
			sfx.play("solved")
			tool_display.report("The room is clear.")
	roll_drop(at)

func pri_begin_second() -> void:
	level.pri_key=true
	level.pri_gear=true
	level.bombs_taken=true
	level.pri_line=false
	tool_display.take_bombs()
	var p: Vector2=level.pri_spot("PRI21",Vector2(2.5,2.5))
	for h in heroes:
		h.hp=h.max_hp
		h.mp=h.max_mp
		h.cancel()
		h.clear_ground()
	lead().position=p
	safe_spot=p
	_rejoin()
	_enter_screen()
	end_words=["Second visit","Gear intact. A new way leads through the drain."]
	end_t=5

func _after_defeat() -> void:
	if not in_prison:
		super._after_defeat()
		return
	for s in slimes:
		s.queue_free()
	slimes.clear()
	pri_clear_shots()
	pri_boss=null
	level.pri_fight=false
	for h in heroes:
		h.down_t=0
		h.hurt_t=0
		h.hp=h.max_hp
		h.safe_t=1.5
		h.cancel()
		h.clear_ground()
	lead().position=pri_entry
	safe_spot=pri_entry
	_rejoin()
	screen=null
	_enter_screen()

func collide_enemy(p: Vector2,r: float) -> Vector2:
	return keep_big(p,"~",r) if in_prison else super.collide_enemy(p,r)

func view_size() -> float:
	if in_prison:
		return 0.9 if screen.id in ["PRI16","PRI213"] else 1.2
	return super.view_size()

func _fit_camera() -> void:
	super._fit_camera()
	if in_prison:
		cam.zoom=Vector2.ONE*view_size()

func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if in_prison and pri_boss:
		_boss_bar(h,"Amethyst II" if screen.id=="PRI213" else "Amethyst",pri_boss)

