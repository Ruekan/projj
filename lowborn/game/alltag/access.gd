extends "res://game/alltag/trade.gd"
## Ein Versuch bindet nur die Quelle. Die Lage wird vor jedem Schritt erneut
## geprüft. Abbruch gibt sie frei, ohne bereits gemachte Geräusche zu löschen.

const LOCATIONS := {
	COAT:["b051.laden","b051.theke","b051.kammer"],IRON:["b078.lager"],
	RING:["b052.pack"],"cloth.02":["b052.pack"],"spoon.01":["b054.fass"],
	SEAL:["b138.siegel"],"brooch.01":["b108.kammer"],
	"seal.01":["b158.archiv"],"goblet.01":["b173.werk"]
}
const FINDS := ["Zinnbecher","Leinenband","Holzkamm","Schnalle","Wollhaube","Lederriemen","Spiegel","Kleiner Leuchter"]


func access(ctx: Dictionary) -> bool:
	var place: String = ctx.house
	var now := int(data.time)
	var to: String = ctx.get("to","")
	if place!="B-001" and not ctx.inside and not _front(ctx):
		return false
	match place:
		"B-001":
			return true
		ROOMS:
			return now<int(data.rent) and to in ["","b109.stube","b109.oben"]
		"B-054":
			return to=="b054.gast" and now<int(data.guest)
		"B-017":
			return _available(ctx,FENNA) and to in ["","b017.stube"]
		"B-019":
			return data.introduced and _available(ctx,MIRA) and to in ["","b019.stube","b019.werk"]
		"B-078":
			return _carried(IRON) and _item(IRON).loan and to in ["","b078.laden","b078.werk"]
		"B-173","B-184":
			return now<int(data.court_until) and _carried("pass.court") and to in ["","b173.stube","b184.stube"]
	return false


func _door_type(ctx: Dictionary) -> String:
	match ctx.door:
		"B-051.side": return "window"
		"B-138.side": return "balcony"
		"B-054.side": return "cellar"
	return ctx.get("kind","door")


func _group(ctx: Dictionary) -> String:
	match ctx.house:
		"B-051": return "shop"
		"B-052": return "pack"
		"B-054": return "cellar"
		"B-184": return "kitchen"
		"B-078": return "iron"
	return ctx.house


func _door_default(locked: bool,latched: bool) -> Dictionary:
	return {"locked":locked,"latched":latched,"open":false,"actor":"","time":-1,"touched":false}


func door_state(ctx: Dictionary) -> Dictionary:
	var door: String = ctx.get("door","")
	var locked: bool = ctx.get("locked",false)
	var latched: bool = ctx.get("latched",false)
	if door.is_empty():
		return _door_default(locked,latched)
	var kind := _door_type(ctx)
	if kind=="window":
		latched = true
		locked = false
	elif kind=="balcony":
		locked = false
	elif kind=="cellar":
		locked = true
	if not data.doors.has(door):
		data.doors[door] = _door_default(locked,latched)
	var state: Dictionary = data.doors[door]
	if not state.touched:
		state.locked = locked
		state.latched = latched
	return state


func _change(state: Dictionary,actor: String,locked: bool,latched: bool,opened: bool) -> void:
	state.actor = actor
	state.time = data.time
	state.touched = true
	state.locked = locked
	state.latched = latched
	state.open = opened


func _door_actions(ctx: Dictionary,list: Array) -> void:
	if ctx.get("door","").is_empty():
		return
	var state := door_state(ctx)
	var kind := _door_type(ctx)
	if kind in ["open","stairs"] and ctx.allowed:
		return
	var window := kind=="window"
	var climb := kind in ["window","balcony"]
	var heavy := not _hands() or weight()>5
	var blinded: bool = bool(ctx.get("dark",false)) and not ctx.get("lit",false) and int(state.get("checked",-99))<int(data.time)-2
	if window and blinded:
		_option(list,"inspect","Fenster vorsichtig prüfen","1 Min · kann klappern")
	if ctx.inside and (window or ctx.door=="B-052.back"):
		_option(list,"latch","Innenriegel bewegen" if blinded else ("Riegel zurückschieben" if state.latched else "Riegel vorschieben"),"1 Min · hörbar")
	if kind in ["open","stairs"]:
		_option(list,"cross","Hindurchgehen · unerlaubt","2 Min · keine neue Erlaubnis")
		return
	if state.open:
		_option(list,"close","Flügel schließen" if window else "Tür zuziehen","1 Min · Schloss bleibt frei")
	elif not window and not state.latched:
		for id: String in _held("player"):
			if not _item(id).group.is_empty():
				var hint := "1 Min · gewährt kein Zutrittsrecht"
				_option(list,"key/"+id,("Aufschließen · " if state.locked else "Verschließen · ")+_item(id).name,hint,"Hände voll" if not _hands() else "")
		if state.locked:
			var reason := "Hände voll" if not _hands() else ""
			if not _carried(KIT) or int(data.uses)<=0:
				reason = "Werkzeug bei Hanno · B-078"
			_option(list,"probe","Schloss abtasten · unerlaubt","1/3 · 1 Min · hörbar · verbraucht einen Werkzeugversuch",reason)
	if climb or kind=="cellar" or state.touched or (not ctx.allowed and not state.locked):
		var reason := ""
		if climb and heavy:
			reason = "Zu schwer zum Klettern"
		elif climb and (ctx.get("landing_blocked",false) or ctx.get("blocked",false)):
			reason = "Landung versperrt"
		elif not ctx.inside and state.latched and not blinded:
			reason = "Innenriegel vorgeschoben"
		elif not ctx.inside and state.locked:
			reason = "Verschlossen"
		var title := "Klettern" if climb else "Hindurchgehen"
		var illegal: bool = not (ctx.allowed or access(ctx)) and not (ctx.inside and ctx.door.begins_with("B-"))
		_option(list,"cross",title+(" · unerlaubt" if illegal else ""),"2 Min · keine neue Erlaubnis",reason)


func _door_action(action: String,ctx: Dictionary) -> Dictionary:
	var state := door_state(ctx)
	var r := _result("",1)
	var owner: String = LENZ if ctx.house in ["B-051","B-052"] else ctx.house
	match action:
		"inspect":
			state.checked = data.time
			r.msg = "Riegel vorgeschoben" if state.latched else "Riegel frei"
			r.crime = _crime("noise","",owner,3)
		"latch":
			_change(state,"player",false,not state.latched,false)
			r.msg = "Riegel vorgeschoben" if state.latched else "Flügel angelehnt · Riegel frei"
			r.crime = _crime("noise","",owner,4)
			r.latch = state.latched
		"close":
			_change(state,"player",false,false,false)
			r.msg = "Geschlossen · unverschlossen"
			r.crime = _crime("noise","",owner,3)
		"cross":
			var exit: bool = ctx.inside and ctx.door.begins_with("B-")
			if not exit and (state.locked or state.latched):
				state.checked = data.time
				r.msg = "Innenriegel hält" if state.latched else "Verschlossen"
				r.blocked = true
				r.crime = _crime("noise","",owner,4)
				return r
			var illegal: bool = not exit and not (ctx.allowed or access(ctx))
			_change(state,"player",false,false,true)
			r.minutes = 2
			r.enter = true
			r.msg = "Durchgang offen"
			r.crime = _crime("breakin" if illegal else "noise","",owner,3)
			if illegal and ctx.get("quiet",false) and not ctx.get("risk",{}).get("seen",false):
				_skill("quiet",ctx.door)
		"probe":
			_reserve("",{"type":"probe","door":ctx.door,"stage":1,"owner":owner,"room":ctx.room})
			data.uses -= 1
			r.msg = "Abgetastet · langsam halten, laut aufdrücken oder abbrechen"
			r.crime = _crime("attempt","",owner,4)
		_:
			var id := action.get_slice("/",1)
			if _item(id).group!=_group(ctx):
				r = _deny("Schlüssel passt nicht")
				r.minutes = 1
				r.crime = _crime("noise","",owner,4)
				return r
			_change(state,"player",not state.locked,false,false)
			r.msg = "Abgeschlossen" if state.locked else "Aufgeschlossen · Zutrittsrecht unverändert"
			r.crime = _crime("noise","",owner,2)
	r.door = ctx.door
	return r


func _pocket(ctx: Dictionary) -> String:
	var id: String = ctx.get("target","")
	if id.is_empty():
		id = ctx.get("near","")
	if id.is_empty() or id=="npc.player" or not ctx.get("people",{}).has(id):
		return ""
	if float(ctx.people[id])>REACH:
		return ""
	return id


func _alert(id: String) -> int:
	return int(data.alert.get(id,0))


func _moving(ctx: Dictionary,id: String) -> bool:
	var city: Variant = ctx.get("life")
	if city!=null and city.residents.has(id):
		return city.residents[id].mode!=0
	return ctx.get("moving",false)


func pocket_reason(ctx: Dictionary,id: String) -> String:
	if float(ctx.people.get(id,INF))>REACH:
		return "Näher heran · höchstens %s m"%("%.2f"%REACH).replace(".",",")
	if _moving(ctx,id):
		return "Warte, bis die Person stehen bleibt"
	if _alert(id)>=100:
		return "Zu aufgebracht · Abstand halten und warten"
	if not _hands():
		return "Beide Hände voll · erst Last ablegen"
	if int(data.purses.get(id,0))<=0 and _held(id).is_empty():
		return "Tasche leer"
	return ""


func _grip_alert() -> int:
	var base := 15 if _trained("pocket") else 30
	var stitched: bool = data.get("rpg",{}).get("pocket",false) and equipped("Brust")=="extra.coat"
	return base-5 if stitched else base


func _pocket_actions(ctx: Dictionary,list: Array) -> void:
	var target := _pocket(ctx)
	if target.is_empty():
		return
	var cash := int(data.purses.get(target,0))
	var reason := pocket_reason(ctx,target)
	var hint := "1/2 · Unerlaubter Griff · 1 Min · Unruhe %d/100 (+%d)"%[_alert(target),_grip_alert()]
	if cash>0:
		_option(list,"pocket/cash/"+target,"Taschendiebstahl · %d Kupfer wählen"%cash,hint,reason)
	var pieces := _held(target)
	for id: String in pieces:
		_option(list,"pocket/"+id+"/"+target,"Taschendiebstahl · "+_item(id).name,hint,reason if reason else _capacity(id))
	if cash==0 and pieces.is_empty():
		_option(list,"empty","Tasche leer","Keine Gelegenheit","Kein Inhalt")


func _find(ctx: Dictionary) -> String:
	return "find."+str(ctx.house)


func _search_actions(ctx: Dictionary,list: Array) -> void:
	if not ctx.inside or not ctx.desk or ctx.house in ["B-001","B-002","B-003",ROOMS]:
		return
	var fixed := false
	var count := 0
	for id: String in data.items:
		var obj := _item(id)
		if obj.origin!=ctx.house or id in [CARGO,"pass.court"] or id.begins_with("find."):
			continue
		fixed = true
		var location := "brooch.01" if id.begins_with("brooch.") else id
		if obj.holder!=ctx.house or (LOCATIONS.has(location) and not ctx.room in LOCATIONS[location]):
			continue
		count += 1
		_option(list,"search/"+id,"Fach durchsuchen · "+obj.name,"1/2 · Unerlaubt · 1 Min suchen, 1 Min einstecken · %d Last"%obj.weight,_capacity(id))
	if not fixed and (not ctx.has("deposit") or ctx.deposit.room==ctx.room):
		var id := _find(ctx)
		if not data.items.has(id) or _item(id).holder==ctx.house:
			count += 1
			_option(list,"search/"+id,"Fach durchsuchen · unerlaubt","1/2 · 1 Min suchen, 1 Min einstecken · kleines Stück","Keine freie Hand" if not _hands() else "")
	if count==0:
		_option(list,"empty","Kein greifbares Stück","Fach leer","Keine Ware hier")


func _attempt(action: String,ctx: Dictionary) -> Dictionary:
	var parts := action.split("/")
	var pocket := parts[0]=="pocket"
	var id := parts[1]
	var who: String = parts[2] if pocket else ctx.house
	if id.begins_with("find.") and not data.items.has(id):
		var index := posmod(id.hash(),FINDS.size())
		var deposit: Dictionary = ctx.get("deposit",{})
		data.items[id] = _piece(deposit.get("name",FINDS[index]),deposit.get("owner",ctx.house),
			ctx.house,1,deposit.get("value",3+index))
	var job := {"type":parts[0],"target":who,"room":ctx.room,"house":ctx.house,"shift":_shop_shift(ctx),
		"allowed":ctx.allowed,"stage":1,"moving":_moving(ctx,who) if pocket else false}
	if pocket:
		data.alert[who] = mini(100,_alert(who)+_grip_alert())
	_reserve(id,job)
	var title: String = _item(id).name if id!="cash" else "Kupfer"
	var r := _result("Griff bereit · "+title+" einstecken oder abbrechen?",1)
	r.crime = _crime("attempt",id,who if pocket else _item(id).owner,2 if pocket else 4)
	r.crime.pocket = pocket
	return r


func _shop_shift(ctx: Dictionary) -> bool:
	if ctx.house=="B-051" and ctx.get("away",{}).has(LENZ):
		return false
	if ctx.house=="B-051" and ctx.get("life")!=null:
		return ctx.life.shop_open()
	return ctx.house in ["B-051","B-052","B-078","B-158"] and int(data.time)%DAY in range(480,1080)


func _job_error(ctx: Dictionary) -> String:
	var j: Dictionary = data.job
	if j.is_empty():
		return ""
	if data.jail or ctx.get("running",false):
		return "Versuch unterbrochen"
	if int(data.time)-int(j.since)>8:
		return "Gelegenheit vorbei"
	if j.type=="sale":
		return "" if _available(ctx,j.trader) and _carried(j.item) else "Übergabe unterbrochen"
	if ctx.room!=j.room or not _hands():
		return "Außer Reichweite oder Hände belegt"
	if j.type=="probe":
		if ctx.door!=j.door or not _carried(KIT):
			return "Schloss außer Reichweite"
		var state := door_state(ctx)
		if not state.locked or state.latched:
			return "Verschluss geändert"
		return ""
	if ctx.house!=j.house or j.allowed!=ctx.allowed:
		return "Ort oder Berechtigung geändert"
	if j.type=="search" and _shop_shift(ctx)!=j.get("shift",false):
		return "Schichtwechsel · Zugriff neu prüfen"
	if j.type=="pocket":
		if _pocket(ctx)!=j.target or _moving(ctx,j.target):
			return "Person bewegt sich oder ist zu weit weg · nichts genommen"
		if _alert(j.target)>=100:
			return "Unruhe bei 100 · Griff abgebrochen, nichts genommen"
	elif not ctx.desk:
		return "Fach außer Reichweite"
	if j.item=="cash":
		if int(data.purses.get(j.target,0))<=0:
			return "Leerer Beutel"
		return ""
	var item := _item(j.item)
	if item.holder!=j.target or item.reserved!=j.serial:
		return "Stück bereits vergeben"
	return _capacity(j.item)


func _finish(action: String,ctx: Dictionary) -> Dictionary:
	var job: Dictionary = data.job
	var issue := _job_error(ctx)
	if not issue.is_empty():
		return _stop(issue)
	if int(data.time)<=int(job.since) and job.type!="sale":
		return _deny("Einen Augenblick warten")
	if job.type=="sale":
		return _sale(ctx)
	if job.type=="probe":
		if action=="rush" and int(job.stage)==1 and int(data.uses)>0:
			data.uses -= 1
			var speed := _result("Schloss aufgedrückt · Tür noch zu",1)
			speed.crime = _crime("attempt","",job.owner,7 if _trained("lock") else 11)
			_change(door_state(ctx),"player",false,false,false)
			_skill("lock",ctx.door)
			_release()
			return speed
		var right := action=="align" or (_trained("lock") and action=="adjust")
		var r := _result("Gehalten · Kerbe bestätigen",1)
		r.crime = _crime("attempt","",job.owner,2 if action=="align" else 4)
		if action=="hold":
			job.stage = 2
			job.since = data.time
			return r
		if right and int(job.stage)==2:
			_change(door_state(ctx),"player",false,false,false)
			_skill("lock",ctx.door)
			r.msg = "Schloss offen · Tür noch zu"
			r.door = ctx.door
		else:
			r.msg = "Fehlgriff · Schloss hält"
			r.crime.noise = 10
			r.blocked = true
		_release()
		return r
	var id: String = job.item
	var who: String = job.target
	var pocket: bool = job.type=="pocket"
	var value := 2
	var title := "2 K"
	var owner := who
	var noise := 2 if pocket else (3 if _trained("search") else 4)
	if id=="cash":
		value = Supply.take_purse(data,who)
		if value<=0:
			return _stop("Der Beutel ist leer.")
		title = "%d K"%value
		_receipt("Fremde Kupfer",value,who)
	else:
		var obj := _item(id)
		owner = obj.owner
		_move(id,"player")
		obj.taken = data.time
		obj.stolen = true
		value = obj.value
		title = obj.name
		_receipt("Eingesteckt",0,id)
	if pocket:
		data.alert[who] = mini(100,_alert(who)+15)
		_skill("pocket",who)
	else:
		_skill("search",id)
	_release()
	var r := _result("Eingesteckt · "+title,1)
	r.crime = _crime("theft",id,owner,noise,value)
	r.crime.pocket = pocket
	return r


func _inventory_check(ctx: Dictionary) -> void:
	# Ein Haus bemerkt den Verlust erst beim Nachsehen. Die Person kennt das
	# Stück, aber nur ein Zeuge kann ein Gesicht benennen.
	for id: String in data.items:
		if not id.begins_with("find."):
			continue
		var obj := _item(id)
		if not obj.stolen or obj.holder==obj.origin or not _has_shift(ctx,obj.owner,obj.origin):
			continue
		var local: Dictionary = data.notices.get(obj.owner,{})
		if local.has(id):
			continue
		local[id] = data.time
		data.notices[obj.owner] = local
		data.alert[obj.owner] = 45
		var door: String = obj.origin+".back"
		if ctx.get("life") and ctx.life.walker.map.doors.has(door):
			var gate: Dictionary = data.doors.get(door,_door_default(true,false))
			_change(gate,obj.owner,true,false,false)
			data.doors[door] = gate


func _controls(ctx: Dictionary) -> void:
	if int(data.time)%15==0:
		_inventory_check(ctx)
	var m := int(data.time)%DAY
	var day := int(data.time)-m
	var w: Dictionary = data.window
	var y: Dictionary = data.yard
	if m==0:
		w.check = day+760
		y.inside = false
		y.result = ""
		if data.doors.has("B-052.back"):
			var gate: Dictionary = data.doors["B-052.back"]
			if gate.actor==LENZ:
				gate.touched = false
	if m>=760 and m<=765 and int(w.check)<=int(data.time) and int(w.check)>=day:
		if _has_shift(ctx,LENZ,"B-051") and not ctx.get("window_blocked",false):
			var state: Dictionary = data.doors.get("B-051.side",_door_default(false,true))
			w.result = "Riegel in Ordnung"
			if not state.latched or state.open:
				w.worried = true
				w.result = "Lenz sichert das Fenster"
				_change(state,LENZ,false,true,false)
			data.doors["B-051.side"] = state
			w.check = day+DAY+760
		elif m==765:
			w.result = "Kontrolle ausgefallen"
			w.check = day+DAY+760
	if m==1210 and _has_shift(ctx,LENZ,"B-052"):
		var gate: Dictionary = data.doors.get("B-052.back",_door_default(true,false))
		var key: bool = _item(PACK).holder==LENZ or ctx.get("yard_replacement",false)
		y.inside = key or (not gate.locked and not gate.latched)
		if not y.inside:
			y.result = "Lenz braucht Ersatz bei Rika"
			y.delay = day+1290
			y.replacement = day+DAY+430
		elif not key:
			y.result = "Offener Hof · Lenz bemerkt den fehlenden Schlüssel"
		else:
			y.result = "Hofkontrolle"
	var duty: bool = ctx.get("yard_replacement",false) or _has_shift(ctx,LENZ,"B-052") or _has_shift(ctx,RIKA,"B-052")
	if m==1260 and (y.inside or ctx.get("yard_replacement",false)) and duty:
		var gate: Dictionary = data.doors.get("B-052.back",_door_default(true,false))
		_change(gate,LENZ,true,true,false)
		data.doors["B-052.back"] = gate
		y.result = "Hoftür von innen gesichert"
	if m==430 and int(y.replacement)>0 and int(y.replacement)<=int(data.time) and _has_shift(ctx,RIKA,"B-052"):
		y.replacement = 0
		y.result = "Rika bringt einen Ersatzschlüssel"
		y.inside = true
	if m in [480,1080,1250] and _has_shift(ctx,LENZ,"B-051") and _item(COAT).holder!="B-051" and int(data.cloth_loss)<0:
		data.cloth_loss = data.time
		data.alert[LENZ] = 45
		data.notices[LENZ] = {COAT:data.time}
		if data.doors.has("B-051.back"):
			_change(data.doors["B-051.back"],LENZ,true,false,false)
