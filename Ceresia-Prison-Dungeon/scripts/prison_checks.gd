extends "res://scripts/lab_checks.gd"

func _ready() -> void:
	await frames(5)
	if OS.get_cmdline_user_args().has("--part=route"):
		await pri_route()
		check("Full visit route reaches final victory",arena.level.pri_second_won)
	elif OS.get_cmdline_user_args().has("--part=bosses"):
		for slot in [151,161]:
			await in_room(slot)
			seed(slot)
			var won:=await pri_fight_live(150)
			check("Real X attacks defeat Amethyst at slot %d" % slot,won and (arena.level.pri_first_won if slot==151 else arena.level.pri_second_won),[arena.screen.id,where()])
	else:
		await pri_checks()
	let_go()
	arena.reset()
	await frames(10)
	print("Prison checks: %d passed, %d failed" % [passed,failed])
	get_tree().quit(1 if failed else 0)

func pri_checks() -> void:
	var l: Node2D=arena.level
	check("No map parse problems",l.problems.is_empty(),l.problems)
	check("16 separate prison rooms",l.screens.filter(func(s):return l.in_prison(s)).size()==16)
	l.pri_key=true
	l.pri_line=true
	l.pri_works=true
	l.pri_foes_done={"PRI28":true,"PRI211":true}
	l.pri_lay()
	for way in "ⒶⒷⒸⒹⒺⒻⒼⒽⒾⒿⓀⓁⓂⓃ":
		check("Paired door "+way,l.links.has(way) and l.links[way].size()==2)
		if not l.links.has(way):
			continue
		for at in l.links[way]:
			var arrival: Array=l.arrival(way,at)
			check("  safe reciprocal arrival",l.is_safe(arrival[0]) and l.screen_at(arrival[0])!=l.screen_at(at),[way,l.screen_at(arrival[0]).id,arrival[0],l.at(arrival[0])])
	for i in arena.PRI_ROOMS.size():
		await in_room(146+i)
		check("Start at %d: %s" % [146+i,arena.PRI_ROOMS[i]],arena.screen.id==arena.PRI_ROOMS[i] and l.is_safe(hero().position),[arena.screen.id,l.at(hero().position)])
		check("  camera zoom correct",is_equal_approx(arena.cam.zoom.x,0.9 if i in [5,15] else 1.2),arena.cam.zoom)
		check("  dungeon song set",arena.song==arena.pri_song,arena.song)
	await in_room(146)
	check("First visit unarmed and no magic",arena.pri_stealth() and not arena.spell_open("dani",0) and not arena.spell_open("dani",1) and not arena.spell_open("angela",1) and arena.tool_display.selected.x==-1)
	check("One guard in first room",arena.slimes.size()==1)
	var g: Node2D=arena.slimes[0]
	var hp: int=g.hp
	g.take_hit(99,Vector2.ZERO)
	check("Stealth guards cannot be attacked",g.hp==hp)
	await tap("attack")
	check("Strike input disabled in stealth",hero().action=="")
	arena.pri_grace=0
	g.facing=Vector2.LEFT
	hero().position=g.position+Vector2.LEFT*10
	var alarm_before: int=arena.pri_alarm_count
	await frames(4)
	check("Detection restarts the room",arena.pri_alarm_count>alarm_before and arena.screen.id=="PRI11" and hero().position.distance_to(arena.pri_entry)<16,[arena.pri_alarm_count,hero().position,arena.pri_entry])
	await in_room(146)
	for e in arena.slimes:
		e.ai_off=true
	arena.pri_grace=999
	check("Cell path traversable with actual walk input",await path([[2.5,5.5],[18.5,5.5]]),where())
	check("Door traversal enters corridor",await door(19.6,5.5,"PRI12"))
	await in_room(149)
	check("Laundry key blocks evidence until taken",l.way_shut("Ⓓ","PRI13"))
	arena.pri_grace=999
	hero().position=l.pri_points["PRI14"]["鍵"]
	arena._rejoin()
	await frames(5)
	check("Laundry key opens evidence",l.pri_key and not l.way_shut("Ⓓ","PRI13"))
	var evidence: Array=l.into("Ⓓ","PRI15")
	hero().position=evidence[0]
	arena._rejoin()
	arena._enter_screen()
	await frames(3)
	check("Evidence restores gear and spells",l.pri_gear and arena.spell_open("dani",0) and arena.spell_open("dani",1) and arena.spell_open("angela",0) and arena.spell_open("angela",1) and not arena.spell_open("dani",2) and not arena.spell_open("angela",2) and arena.tool_display.selected.x==0)
	await in_room(151)
	check("Amethyst I stats",arena.pri_boss!=null and arena.pri_boss.hp==50 and arena.pri_boss.damage==2)
	var b: Node2D=arena.pri_boss
	b.hp=15
	b.state="cast"
	b.state_t=0.02
	await frames(4)
	check("First Amethyst casts a shot and late skull-heart",arena.pri_shots.size()>=2,arena.pri_shots.size())
	b.state="rest"
	b.take_hit(99,Vector2.ZERO)
	await frames(6)
	check("First boss victory flag",l.pri_first_won)
	arena.pri_begin_second()
	await frames(3)
	check("Second visit begins in same cell with recovered gear",arena.screen.id=="PRI21" and l.pri_gear and not l.pri_line)
	await in_room(154)
	check("Drain entry safe and without Latchline",not l.pri_line and l.is_safe(hero().position))
	check("Walk to drain takeoff",await path([[8.5,7.5]]),where())
	check("Actual jump from drain entrance to safe island",await hop(8.5,5.5) and l.is_safe(hero().position),where())
	check("Actual two-tile gap jump to next island",await hop(11.5,5.5) and l.is_safe(hero().position),where())
	await in_room(155)
	check("Kennels two dogs",arena.slimes.size()==2 and arena.slimes.all(func(e):return e.kind=="dog"))
	for e in arena.slimes.duplicate():
		e.take_hit(99,Vector2.ZERO)
	await frames(6)
	check("Kennel patrol reinforcement",arena.slimes.size()==1 and arena.slimes[0].kind=="patrol")
	arena.slimes[0].take_hit(99,Vector2.ZERO)
	await frames(6)
	check("Clear kennels unlocks vault",l.pri_foes_done.has("PRI28") and not l.way_shut("Ⓘ","PRI28"))
	await in_room(156)
	check("Latchline not preowned in vault",not l.pri_line)
	hero().position=l.pri_points["PRI29"]["鎖"]
	arena._rejoin()
	await frames(8)
	check("Taking Latchline equips it and opens ringway",l.pri_line and arena.tool_display.selected.x==1 and not l.way_shut("Ⓙ","PRI29"))
	hero().position=here(7.5,5.5)
	arena._rejoin()
	await frames(3)
	var got:=await throw_line(Vector2.RIGHT)
	check("Real tool input crosses chain vault gap",got.x>13.0 and l.is_safe(hero().position),[got,arena.tool_display.status()])
	await in_room(153)
	check("Broken corridor gate initially closed",l.way_shut("Ⓕ","PRI22")==false and not l.pri_lever)
	for e in arena.slimes.duplicate():
		e.take_hit(99,Vector2.ZERO)
	hero().position=here(9.5,4.5)
	arena._rejoin()
	await frames(15)
	got=await throw_line(Vector2.RIGHT)
	check("Real Latchline crosses corridor",got.x>15.0 and l.is_safe(hero().position),[got,arena.tool_display.status()])
	hero().position=l.pri_points["PRI22"]["柄"]
	arena._rejoin()
	await frames(5)
	check("Lever opens old gate",l.pri_lever and not l.solid(l.pri_points["PRI22"]["柵"]))
	hero().position=l.pri_points["PRI22"]["宝"]
	arena._rejoin()
	await frames(5)
	check("Heart Amulet selection",arena.gift=="heart")
	arena.give_amulet("dani")
	check("Heart Amulet persists",l.amulets_taken.has("PRI22"))
	await in_room(157)
	for e in arena.slimes.duplicate():
		e.state="rest"
		e.take_hit(99,Vector2.ZERO)
	hero().position=here(11.5,5.5)
	arena._rejoin()
	await frames(15)
	got=await throw_line(Vector2.LEFT)
	check("Ringway line crosses to western bank",got.x<6.5 and l.is_safe(hero().position),got)
	hero().position=here(4.5,5.5)
	arena._rejoin()
	await frames(8)
	got=await throw_line(Vector2.UP)
	check("Ringway line reaches elevated north bank",got.y<2.5 and l.rise_at(hero().position)>0,got)
	await in_room(158)
	check("Barracks captain and two shield guards",arena.slimes.size()==3)
	check("Red shield guard 12HP 3 damage",arena.slimes.any(func(e):return e.kind=="shield" and e.red and e.hp==12 and e.damage==3))
	for e in arena.slimes.duplicate():
		e.state="rest"
		e.take_hit(99,Vector2.ZERO)
	await frames(6)
	check("Barracks clear unlocks evidence room",not l.way_shut("Ⓜ","PRI211"))
	await in_room(159)
	hero().position=here(10.5,3.5)
	arena._rejoin()
	await frames(4)
	got=await throw_line(Vector2.LEFT)
	check("Latchline reaches evidence ledge",got.x<5.0 and l.is_safe(hero().position),[got,arena.tool_display.status()])
	hero().position=l.pri_points["PRI25"]["宝"]
	arena._rejoin()
	await frames(5)
	check("Magic Amulet selection",arena.gift=="magic")
	arena.give_amulet("angela")
	check("Magic Amulet persists",l.amulets_taken.has("PRI25"))
	await in_room(160)
	check("Ring Works lever locks boss door",l.way_shut("Ⓝ","PRI212"))
	hero().position=here(10.5,7.5)
	arena._rejoin()
	await frames(4)
	got=await throw_line(Vector2.UP)
	check("Latchline reaches middle ring",got.y<4.6 and l.is_safe(hero().position),[got,arena.tool_display.status()])
	hero().position=here(10.5,3.5)
	arena._rejoin()
	await frames(4)
	got=await throw_line(Vector2.LEFT)
	check("Latchline reaches west bank",got.x<4.5 and l.is_safe(hero().position),[got,arena.tool_display.status()])
	hero().position=l.pri_points["PRI212"]["柄"]
	arena._rejoin()
	await frames(5)
	check("Ring Works lever opens boss door",l.pri_works and not l.way_shut("Ⓝ","PRI212"))
	await in_room(161)
	check("Amethyst II stats",arena.pri_boss!=null and arena.pri_boss.hp==60 and arena.pri_boss.damage==3)
	b=arena.pri_boss
	b.state="cast"
	b.state_t=0.9
	hero().position=b.position-Vector2(40,0)
	arena._rejoin()
	hero().facing=Vector2.RIGHT
	await tap("use_tool")
	await until(func():return not arena.tool_display.hooking(),4)
	await frames(4)
	check("Latchline stun interrupts rematch cast",b.frozen_t>0 and b.state=="rest",[b.frozen_t,b.state,arena.tool_display.status()])
	b.frozen_t=0
	b.hp=18
	b.state="cast"
	b.state_t=0.02
	await frames(6)
	check("Three chasing skull-hearts in third phase",arena.pri_shots.filter(func(s):return s.chasing).size()==3,arena.pri_shots.size())
	b.state="rest"
	b.take_hit(99,Vector2.ZERO)
	await frames(4)
	check("Rematch complete",l.pri_second_won and arena.pri_boss==null and arena.pri_shots.is_empty())
	await in_room(108)
	check("Older Labyrinth still starts",arena.screen.id=="LAB1")
	await in_room(76)
	check("Older Windom still starts",arena.screen.id.begins_with("WINDOM"))


## Press attack with real controls; no HP shortcuts on enemies. Refill hero HP
## only so this test measures combat completion rather than AI survival skill.
func pri_fight_live(seconds: float) -> bool:
	if hero().who!="angela":
		await tap("swap")
	var frames_used:=0
	var room_id: String=arena.screen.id
	var goal:=Vector2.ZERO
	while arena.screen.id==room_id and not arena.slimes.is_empty() and frames_used<int(seconds*60):
		for h in arena.heroes:
			h.hp=h.max_hp
		var h:=hero()
		var s: Node2D=arena.slimes[0]
		for e in arena.slimes:
			if e.position.distance_squared_to(h.position)<s.position.distance_squared_to(h.position):
				s=e
		if h.position.distance_to(s.position)<39 and s.clear_line(h.position):
			stop()
			h.facing=h.position.direction_to(s.position)
			if h.action=="" and h.hurt_t<=0 and arena.hitstop<=0 and s.state!="blink":
				await tap("attack")
				frames_used+=3
		else:
			if frames_used%10==0 or goal==Vector2.ZERO or h.position.distance_to(goal)<12:
				goal=arena.level.next_step(h.position,s.position)
			steer_to(goal,3.0)
		await frames(1)
		frames_used+=1
	stop()
	return arena.screen.id==room_id and arena.slimes.is_empty()

func pri_safe_stealth() -> void:
	# A separate test checks live vision, invulnerability and room reset. Here
	# isolate layout and doors: patrols remain drawn but do not pursue.
	arena.pri_grace=999.0
	for g in arena.slimes:
		g.ai_off=true

func pri_route() -> void:
	seed(627)
	var l: Node2D=arena.level
	await in_room(146)
	pri_safe_stealth()
	if not await path([[2.5,5.5],[18.5,5.5]]) or not await door(19.6,5.5,"PRI12"): return
	pri_safe_stealth()
	if not await path([[2.5,4.5],[10.5,4.5],[10.5,1.5]]) or not await door(10.5,0.4,"PRI13"): return
	pri_safe_stealth()
	if not await path([[10.5,4.5],[18.5,4.5]]) or not await door(19.6,4.5,"PRI14"): return
	pri_safe_stealth()
	if not await path([[11.5,4.5],[11.5,2.5],[16.5,2.5]]): return
	check("Route: real walking obtains evidence key",l.pri_key)
	if not await path([[11.5,2.5],[11.5,4.5],[1.5,4.5]]) or not await door(0.4,4.5,"PRI13"): return
	pri_safe_stealth()
	if not await door(0.4,4.5,"PRI15"): return
	check("Route: entering evidence recovers gear",l.pri_gear)
	if not await path([[12.5,4.5],[12.5,1.5],[14.5,1.5]]) or not await door(14.5,0.4,"PRI16"): return
	var won:=await pri_fight_live(90)
	check("Route: Amethyst I defeated by real X attacks",won and l.pri_first_won)
	if not won: return
	await frames(60)
	await tap("talk")
	await frames(6)
	check("Route: X continues to second visit",arena.screen.id=="PRI21")
	if arena.screen.id!="PRI21": return
	if not await path([[2.5,5.5],[10.5,5.5],[10.5,1.5]]) or not await door(10.5,0.4,"PRI27"): return
	if not await path([[8.5,7.5]]): return
	if not await hop(8.5,5.5) or not await hop(11.5,5.5): 
		check("Route: drain first jumps",false,where()); return
	if not await path([[13.4,5.5]]) or not await hop(16.5,5.5):
		check("Route: drain final jump",false,where()); return
	if not await path([[18.5,4.5]]) or not await door(19.6,4.5,"PRI28"): return
	won=await pri_fight_live(60)
	check("Route: clear kennel waves with X",won and l.pri_foes_done.has("PRI28"))
	if not won: return
	if not await path([[18.5,4.5]]) or not await door(19.6,4.5,"PRI29"): return
	if not await path([[6.5,4.5],[7.85,5.5]]): return
	check("Route: Latchline collected by walking",l.pri_line)
	if not l.pri_line: return
	var got:=await throw_line(Vector2.RIGHT)
	check("Route: vault gap crossed",got.x>13.0,got)
	if got.x<=13: return
	if not await path([[14.5,1.5],[16.5,1.5]]) or not await door(16.5,0.4,"PRI210"): return
	if not await path([[14.5,6.5],[14.5,4.5]]) or arena.screen.id!="PRI210":
		check("Route: move away from Ringway entry before fighting",false,[arena.screen.id,where()]); return
	won=await pri_fight_live(50)
	check("Route: Ringway shield guard defeated with X",won and l.pri_foes_done.has("PRI210"),[arena.screen.id,where()])
	if not won: return
	if not await path([[11.15,5.5]]): return
	got=await throw_line(Vector2.LEFT)
	check("Route: Ringway west crossing",got.x<6,got)
	if got.x>=6: return
	if not await path([[4.5,5.5]]): return
	got=await throw_line(Vector2.UP)
	check("Route: Ringway stair crossing",got.y<2.4,got)
	if got.y>=2.4: return
	if not await path([[6.5,1.5]]) or not await door(6.5,0.4,"PRI212"): return
	if not await path([[10.5,7.5]]): return
	got=await throw_line(Vector2.UP)
	check("Route: Ring Works middle ring",got.y<4.6,got)
	if got.y>=4.6: return
	got=await throw_line(Vector2.LEFT)
	check("Route: Ring Works west bank",got.x<4.6,got)
	if got.x>=4.6: return
	if not await path([[1.5,5.5],[1.5,4.5]]) or not await door(0.4,4.5,"PRI213"): return
	check("Route: Ring Works solved by proximity",l.pri_works)
	won=await pri_fight_live(110)
	check("Route: Amethyst II defeated by real X attacks",won and l.pri_second_won)
