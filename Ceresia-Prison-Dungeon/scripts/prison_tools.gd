extends "res://scripts/lab_tools.gd"
## In this prison only bombs recovered after confiscation and the later Latchline are available.
func cycle() -> void:
	if not arena.in_prison:
		super.cycle()
		return
	if arena.pri_stealth() or hooking() or not arena.level.pri_line:
		return
	hold_item(LATCH if selected.x==0 else 0)
	report(NAMES[selected.x])
func activate() -> void:
	if not arena.in_prison:
		super.activate()
		return
	if arena.pri_stealth():
		report("Gear confiscated. Sneak past the guards.")
		return
	if cooldown>0 or hooking():
		return
	if selected.x==LATCH and arena.level.pri_line:
		cooldown=0.22
		start_hook(arena.lead(),arena.lead().facing.normalized(),false)
	elif selected.x==0:
		var before:=bombs
		cooldown=0.22
		use_bomb(arena.lead(),arena.lead().facing.normalized(),false)
		if bombs<before:
			bomb_left=F.n("bomb_fuse")
			arena.lead().plant_t=HeroSprites.PLANT_TIME
			arena.sfx.play("tick")
func line_reach() -> float:
	return arena.level.tile*7.1 if arena.in_prison else super.line_reach()

func status() -> String:
	if not arena.in_prison:
		return super.status()
	if notice_t>0:
		return notice
	if arena.pri_stealth():
		return "Stealth: no gear. Avoid the patrols' sight."
	if selected.x==LATCH:
		return "R / RT: Latchline. Face a pole or foe. F / LT: Bombs."
	return "R / RT: Popstone Bombs  %d/%d%s" % [bombs,capacity(),"  F / LT: Latchline" if arena.level.pri_line else ""]
