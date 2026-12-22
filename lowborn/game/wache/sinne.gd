extends RefCounted
## Eine Sichtkette gehört einer konkreten Person. Schall weckt und dreht den Blick,
## erzeugt aber weder einen Täter noch rückwirkend eine Beobachtung.
const Life := preload("res://game/city_life.gd")
const Atlas := Life.Book.Atlas


static func steps(ctx: Dictionary) -> float:
	if not ctx.get("moving",false):
		return 0.0
	var daily: Dictionary = ctx.daily
	var noise := 2.8
	if ctx.get("running",false):
		noise = 6.5
	elif ctx.get("quiet",false):
		noise = 1.15
		if daily.get("skills",{}).get("quiet",{}).size()>=3:
			noise *= 0.88
	if ctx.get("wood",ctx.inside):
		noise += 1.5
	if daily.get("soft",false):
		noise *= 0.68
	var carried := float(daily.get("load",0))
	if ctx.get("lined",false) and carried>0:
		noise -= 0.18
	noise += minf(6,carried*(0.26 if ctx.get("strong",false) else 0.32))
	if carried>=10:
		noise += 1.0
	if ctx.get("wet",false):
		noise += 0.45
	if ctx.get("steady",false) and ctx.get("quiet",false):
		noise *= 0.92
	if daily.get("exhausted",false):
		noise += 1.3
	return noise


static func _outside(plan: Atlas,a: Vector2,b: Vector2) -> bool:
	var start := plan.height(a)+1.55
	var finish := plan.height(b)+1.4
	for i in range(1,5):
		var f := i*0.2
		if plan.height(a.lerp(b,f))>=lerpf(start,finish,f):
			return false
	for key in Atlas.cells([a,b],0.1):
		var tile: Atlas.Sector = plan.tiles.get(key)
		if not tile:
			continue
		for h in tile.houses:
			for i in range(h.shape.size()):
				if Geometry2D.segment_intersects_segment(a,b,h.shape[i-1],h.shape[i])!=null:
					return false
		for wall in tile.barriers:
			var hit: Variant = Geometry2D.segment_intersects_segment(a,b,wall.a,wall.b)
			if hit==null:
				continue
			var opening := false
			for g: Atlas.Gate in plan.gates.values():
				if g.at.distance_to(hit)<2.5:
					opening = true
					break
			if not opening:
				return false
	return true


static func _objects(ctx: Dictionary,a: Vector2,b: Vector2) -> bool:
	var life: Life = ctx.life
	var room: String = ctx.room
	if not life.walker.book.bounds.has(room):
		return true
	var bounds: Rect2 = life.walker.book.bounds[room]
	var corners := [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,
		Vector2(bounds.position.x,bounds.end.y)]
	var cut := false
	for i in range(4):
		if Geometry2D.segment_intersects_segment(a,b,corners[i-1],corners[i])!=null:
			cut = true
			break
	if not cut:
		return true
	var what := life.walker.book.furnishing[room]
	return what not in ["Schrank","Regal","Fassstapel","Hochschrank"] and not (
		ctx.get("quiet",false) and what in ["Tisch","Truhe","Bett","Theke"])


static func _origins(ctx: Dictionary,posts: Dictionary) -> Dictionary:
	var life: Life = ctx.life
	var coords: Dictionary = ctx.get("coords",{})
	var faces: Dictionary = ctx.get("faces",{})
	var out := {}
	for id: String in ctx.people:
		if posts.has(id) or not life.residents.has(id):
			continue
		var r := life.residents[id]
		var at: Vector2 = coords.get(id,Vector2.INF)
		if not at.is_finite() and not ctx.inside:
			at = r.position(life.walker.map,life.now())
		var face: Vector2 = faces.get(id,Vector2.ZERO)
		var exact := face.is_finite() and not face.is_zero_approx()
		if not exact:
			# Beim Zeitsprung existiert kein Animationsbild. Erst die Wegrichtung,
			# dann der Platz am Tisch bzw. eine feste Blickrichtung am Aufenthaltsort.
			face = Vector2.ZERO
			if r.trail:
				face = r.position(life.walker.map,life.now()-0.15).direction_to(
					r.position(life.walker.map,life.now()+0.15))
			elif ctx.inside and at.is_finite() and life.walker.book.bounds.has(ctx.room):
				face = at.direction_to(life.walker.book.bounds[ctx.room].get_center())
			elif r.mode==Life.Mode.ENTRY:
				face = -life.walker.map.doors[Life.Routes.door(r.at)].normal
			if face.is_zero_approx():
				face = Vector2.DOWN.rotated(posmod(id.hash(),8)*PI/4)
		var busy: bool = ctx.get("away",{}).has(id)
		out[id] = {"pos":at,"face":face.normalized(),"exact":exact,"distance":float(ctx.people[id]),
			"range":12.0,"sleep":not busy and r.action()=="Schlaf","room":ctx.room}
	# Schlafende hinter einer Wand hören gedämpft, auch wenn sie unsichtbar sind.
	if ctx.inside:
		var rooms: Dictionary = ctx.get("rooms",{})
		for id: String in rooms:
			if out.has(id) or not life.residents.has(id):
				continue
			var other: String = rooms[id]
			if not life.walker.book.rooms.has(other) or not life.walker.book.rooms.has(ctx.room):
				continue
			for key in life.walker.book.rooms[ctx.room].passages:
				var p := life.walker.book.passages[key]
				if life.walker.book.other(p,ctx.room)!=other:
					continue
				var distance: float = ctx.pos.distance_to(life.walker.book.point(p,ctx.room))
				var loss := 0.8 if p.kind in ["stairs","open"] else 2.7
				if life.walker.latched.get(key,false):
					loss += 2.5
				out[id] = {"pos":Vector2.INF,"face":Vector2.ZERO,"distance":distance+loss,
					"range":0.0,"sleep":life.residents[id].action()=="Schlaf","room":other}
	else:
		for id: String in posts:
			var point: Dictionary = posts[id]
			var at: Vector2 = coords.get(id,point.pos)
			var face: Vector2 = faces.get(id,point.face)
			if not face.is_finite() or face.is_zero_approx():
				face = point.face
			var distance := at.distance_to(ctx.pos)
			if distance<=maxf(point.range,20):
				out[id] = {"pos":at,"face":face.normalized(),"exact":true,"distance":distance,
					"range":point.range,"sleep":false,"room":""}
	return out


static func listen(sound: Dictionary,room: String,at: Vector2,tick: float) -> Vector2:
	# Erst nach dem Geräusch umschauen, und nur zu dessen altem Ort.
	if not at.is_finite() or not sound.get("notice",false) or sound.room!=room:
		return Vector2.ZERO
	var age := tick-float(sound.tick)
	if age<=0.0 or age>12.0:
		return Vector2.ZERO
	return at.direction_to(Vector2(sound.x,sound.z))


static func _visible(ctx: Dictionary,person: Dictionary,others: Dictionary) -> bool:
	var here: Vector2 = ctx.pos
	var at: Vector2 = person.pos
	var distance := float(person.distance)
	if distance>person.range or person.room!=ctx.room:
		return false
	if ctx.get("cover","")=="high" or (ctx.get("cover","")=="low" and ctx.get("quiet",false)):
		var shelter: Variant = ctx.get("shelter")
		if not shelter or shelter.crosses(at,here,0.0):
			return false
	var life: Life = ctx.life
	if not ctx.inside and life.walker.layer!=Atlas.GROUND:
		return false
	if not at.is_finite():
		return ctx.inside
	# Hörkontakt allein macht die Person nicht rundum sehend.
	var exact: bool = person.get("exact",false)
	if distance>(0.45 if exact else 1.3) and person.face.dot(at.direction_to(here))<0.44:
		return false
	if ctx.inside:
		if not _objects(ctx,at,here):
			return false
	elif not _outside(life.walker.map,at,here):
		return false
	for other: Dictionary in others.values():
		var p: Vector2 = other.pos
		if p.is_finite() and p.distance_to(at)>0.42 and p.distance_to(here)>0.42:
			if Atlas.nearest(p,at,here).distance_squared_to(p)<0.064:
				return false
	return true


static func observe(ctx: Dictionary,posts: Dictionary,state: Dictionary,extra: float,record: bool) -> Dictionary:
	var noise := maxf(extra,steps(ctx))
	var tick := int(ctx.get("tick",int(ctx.time)*4))
	var others := _origins(ctx,posts)
	var mask := 0.0
	for person: Dictionary in others.values():
		if not person.sleep and person.distance<7.0:
			mask += 0.24
	mask = clampf(mask-0.5,0,2.4)
	if ctx.get("room","")=="b078.werk" and ctx.people.has("npc.smith.hanno"):
		var city: Life = ctx.life
		if city.residents.has("npc.smith.hanno") and city.residents["npc.smith.hanno"].action() not in ["Schlaf","Mittag","Essen","Ruhe"]:
			mask += 2.2
	var dark: bool = ctx.get("dark",false) and not ctx.get("lit",false)
	var result := {"noise":noise,"seen":false,"known":false,"attention":0.0,"witnesses":{}}
	var next := {}
	for id: String in others:
		if state.absent.has(id):
			continue
		var eye: Dictionary = others[id]
		var memory: Dictionary = state.eyes.get(id,{})
		var distance := float(eye.distance)
		var pulse: bool = extra>0 or int(memory.get("tick",-1))!=tick
		var heard := noise>0 and noise-mask>=distance
		var wake := int(memory.get("wake",-1))
		var turn := int(memory.get("turn",-1))
		var awake: bool = not eye.sleep or wake>tick
		var fatigue := maxf(0,float(memory.get("sum",0))-maxi(0,tick-int(memory.get("tick",tick)))*0.23)
		if pulse and heard:
			fatigue += 1.0+maxf(0,noise-mask-distance)
			if fatigue>=4.5 or awake:
				wake = tick+36
			turn = tick+12
		if awake and not eye.get("exact",false) and turn>=tick and eye.pos.is_finite():
			var direction := listen(state.sounds.get(id,{}),ctx.room,eye.pos,tick)
			if not direction.is_zero_approx() and not ctx.life.residents[id].trail:
				eye.face = direction
		var seen := awake and _visible(ctx,eye,others)
		var same: bool = memory.get("seen",false) and memory.get("room") == ctx.room and tick-int(memory.tick)<=4
		var first := int(memory.first) if same and seen else tick
		var attention := 0.0
		if seen:
			var need := (8.0 if dark else 2.5)+distance*0.34
			if ctx.get("hood",false):
				need += 1.4
			attention = 1.0 if distance<=1.35 else minf(1,(tick-first+1)/need)
			if distance>(4.5 if dark else 12.0):
				attention = minf(0.75,attention)
			result.seen = true
			result.known = result.known or attention>=1
			result.attention = maxf(result.attention,attention)
		if seen or heard or wake>tick or turn>tick:
			next[id] = {"seen":seen,"room":ctx.room,"first":first,"tick":tick,
				"wake":wake,"turn":turn,"sum":fatigue,"known":attention>=1}
		if seen or heard:
			result.witnesses[id] = {"seen":seen,"known":attention>=1,"heard":heard,
				"first":first,"distance":distance,"awake":awake}
	if record:
		state.eyes = next
		for id: String in result.witnesses:
			if result.witnesses[id].heard:
				state.sounds[id] = {"room":ctx.room,"time":int(ctx.time),"tick":tick,
					"x":ctx.pos.x,"z":ctx.pos.y,"notice":extra>=2.0 or noise>=5.0}
		for id: String in state.sounds.keys():
			if state.sounds[id].time+12<=ctx.time:
				state.sounds.erase(id)
	return result
