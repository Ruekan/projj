extends RefCounted
## Eine Gegenbuchung je Transfer. Die Börse ist weder Ladenkasse noch Haushaltskredit.
const WEEK := preload("res://rules/wochenplan.tres")
const PORTER := "npc.porter.annet"
const GROCER := "npc.grocer.lenz"
const POCKET := "purse."
const HOME := "home."


static func _record(e: Dictionary,why: String,source: String,to: String,n: int) -> void:
	e.order += 1
	e.log.append([e.order,why,source,to,n])
	if e.log.size()>40:
		e.log.pop_front()


static func movement(e: Dictionary,source: String,to: String,n: int,why: String) -> void:
	if n==0:
		return
	e.debits[source] = int(e.debits.get(source,0))-n
	e.debits[to] = int(e.debits.get(to,0))+n
	_record(e,why,source,to,n)


static func pay(d: Dictionary,source: String,to: String,n: int,why: String) -> bool:
	if n<0 or int(d.accounts[source])<n:
		return false
	d.accounts[source] -= n
	d.accounts[to] += n
	movement(d.supply,source,to,n,why)
	return true


static func _wallet(d: Dictionary,id: String,account: String,amount: int,why: String) -> bool:
	var before := int(d.purses[id])
	if amount==0 or before+amount<0 or int(d.accounts[account])<amount:
		return false
	d.purses[id] = before+amount
	d.accounts[account] -= amount
	var address := POCKET+id
	if amount>0:
		movement(d.supply,account,address,amount,why)
	else:
		movement(d.supply,address,account,-amount,why)
	_journal(d,id,account,before,why)
	return true


static func _journal(d: Dictionary,id: String,other: String,before: int,why: String) -> void:
	var book: Dictionary = d.supply.finance.events
	var lines: Array = book.get(id,[])
	lines.append([d.supply.order,d.time,why,other,before,d.purses[id]])
	if lines.size()>5:
		lines.pop_front()
	book[id] = lines


static func pawn(d: Dictionary,id: String,amount: int) -> bool:
	var before := int(d.purses.get(id,0))
	if not d.purses.has(id) or before<amount or int(d.cash)+amount<0 or amount==0:
		return false
	d.purses[id] = before-amount
	d.cash += amount
	var reason := "Pfandkredit" if amount>0 else "Pfand ausgelöst"
	if amount>0:
		movement(d.supply,POCKET+id,"player",amount,reason)
	else:
		movement(d.supply,"player",POCKET+id,-amount,reason)
		var left := int(d.cash)
		for owner: String in d.loot.keys():
			var rest := mini(left,int(d.loot[owner]))
			if rest>0:
				d.loot[owner] = rest
				left -= rest
			else:
				d.loot.erase(owner)
	_journal(d,id,"player",before,reason)
	return true


static func take_purse(d: Dictionary,id: String) -> int:
	var amount := int(d.purses.get(id,0))
	if amount<=0:
		return 0
	d.purses[id] = 0
	d.loot[id] = int(d.loot.get(id,0))+amount
	d.cash += amount
	movement(d.supply,POCKET+id,"player",amount,"Fremde Kupfer")
	_journal(d,id,"player",amount,"Verlust")
	return amount


static func _opening(id: String) -> int:
	match id.get_slice(".",1):
		"elite","king","mayor","chamberlain": return 7
		"haendler","buerger","grocer","courier","tap": return 4
		"arbeiter","klerus","sister": return 0
	return 2


static func enrol(d: Dictionary) -> bool:
	# Alte Stände kennen nur bereits geleerte Beutel. Die übrigen werden einmalig
	# aus dem vorhandenen Vermögen abgezweigt, auch bei knappem Altbestand.
	var legacy: Dictionary = d.purses
	var missing := legacy.size()
	d.purses = {}
	d.supply.finance = {"events":{},"shift":{},"loads":0,"letters":0,"support":0,
		"exports":0,"tax":0,"transport":0,"demand":0,"settled":0}
	for row: Dictionary in WEEK.source:
		var id: String = row.id
		var account := HOME+str(row.home)
		if not d.accounts.has(account):
			d.accounts[account] = 0
		d.purses[id] = 0
		var amount := _opening(id)
		if legacy.has(id):
			missing -= 1
			amount = int(legacy[id])
		var coins := mini(amount,int(d.accounts.households))
		if coins>0:
			_wallet(d,id,"households",coins,"Bargeld zu Beginn")
		if int(d.accounts.households)>0:
			pay(d,"households",account,1,"Haushaltsanteil")
	return missing==0


static func _integer(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value)==floorf(float(value))


static func finances_valid(d: Dictionary) -> bool:
	if not d.supply.has("finance"):
		for key: String in d.accounts:
			if key.begins_with(HOME):
				return false
		return enrol(d)
	var f: Variant = d.supply.finance
	if not f is Dictionary or not f.get("events") is Dictionary or not f.get("shift") is Dictionary:
		return false
	for field: String in ["loads","letters","support","exports","tax","transport","demand","settled"]:
		var value: Variant = f.get(field)
		if not _integer(value) or int(value)<0:
			return false
	if d.purses.size()!=WEEK.source.size() or int(f.transport)>int(f.loads) or int(f.settled)>int(d.supply.day):
		return false
	for who: String in f.shift:
		if not d.purses.has(who) or not f.shift[who] is bool or not f.shift[who]:
			return false
	for who: String in f.events:
		if not d.purses.has(who):
			return false
	for row: Dictionary in WEEK.source:
		var home := HOME+str(row.home)
		if not d.purses.has(row.id) or not d.accounts.has(home):
			return false
		for address: String in [home,POCKET+str(row.id)]:
			var start: Variant = d.supply.money_open.get(address,0)
			var change: Variant = d.supply.debits.get(address,0)
			if not _integer(start) or not _integer(change):
				return false
			var actual := int(d.accounts[home]) if address==home else int(d.purses[row.id])
			if int(start)+int(change)!=actual:
				return false
		var entries: Variant = f.events.get(row.id,[])
		if not entries is Array or entries.size()>5:
			return false
		var last := -1
		var balance := -1
		for line: Variant in entries:
			if not line is Array or line.size()!=6 or not line[2] is String or not line[3] is String:
				return false
			for index: int in [0,1,4,5]:
				if not _integer(line[index]) or int(line[index])<0:
					return false
			if int(line[0])<=last or int(line[0])>int(d.supply.order) or int(line[1])>int(d.time):
				return false
			if balance>=0 and int(line[4])!=balance:
				return false
			last = int(line[0])
			balance = int(line[5])
		if balance>=0 and balance!=int(d.purses[row.id]):
			return false
	return true


static func attendance(d: Dictionary,ctx: Dictionary) -> void:
	# Für das volle Ensemble entscheidet der tatsächliche Arbeitsplatz.
	# In den kleinen Proben gelten die Verträge der ausgelassenen Bewohner.
	var city: Variant = ctx.get("life")
	var weekday := posmod(int(d.supply.day)-1,7)
	var present: Dictionary = d.supply.finance.shift
	var away: Dictionary = ctx.get("away",{})
	for row: Dictionary in WEEK.source:
		var id: String = row.id
		if away.has(id) or row.days[weekday]=="frei" or present.has(id):
			continue
		if city!=null and city.residents.has(id):
			var worker: Variant = city.residents[id]
			if worker.mode!=0 or worker.at!=row.work or worker.action() in ["Schlaf","Freizeit","Frühstück","Mittag","Essen","Ruhe"]:
				continue
		present[id] = true


static func payroll(d: Dictionary,late: bool) -> void:
	var f: Dictionary = d.supply.finance
	for row: Dictionary in WEEK.source:
		var id: String = row.id
		if (id==GROCER)!=late:
			continue
		if id==PORTER:
			if int(d.supply.minutes.get(id,0))>=120 and int(d.supply.baked)>0:
				_wallet(d,id,"porters",3,"Annet · Lastendienst")
		elif f.shift.has(id):
			var wage := 4 if _opening(id)>=4 else 3
			_wallet(d,id,"households",wage,"Schichtlohn "+str(row.work))


static func save_at_home(d: Dictionary,ctx: Dictionary) -> void:
	var city: Variant = ctx.get("life")
	for row: Dictionary in WEEK.source:
		var id: String = row.id
		if city!=null and city.residents.has(id):
			var person: Variant = city.residents[id]
			if person.at!=row.home or not person.inside() or ctx.get("away",{}).has(id):
				continue
		var account := HOME+str(row.home)
		var surplus := int(d.purses[id])-maxi(2,_opening(id))
		if surplus>0:
			_wallet(d,id,account,-surplus,"Zu Hause hinterlegt")
		# Überschuss über der Familienreserve geht an die Einkaufsgemeinschaft.
		if int(d.accounts[account])>6:
			pay(d,account,"households",int(d.accounts[account])-6,"Haushaltsumlage")


static func bread_sales(d: Dictionary,baker: String,sales: int) -> int:
	var left := sales
	var count: int = WEEK.source.size()
	for i: int in range(count):
		if left<=0:
			break
		var row: Dictionary = WEEK.source[(i+int(d.supply.day)*83)%count]
		var id: String = row.id
		if not _wallet(d,id,baker,-2,"Brotstand"):
			d.supply.finance.support += 1
			var account := HOME+str(row.home)
			if not pay(d,account,baker,2,"Brot aus der Haushaltskasse"):
				continue
		left -= 1
	return left


static func household_meals(d: Dictionary,meals: int) -> int:
	for row: Dictionary in WEEK.source:
		if meals<=0:
			break
		if pay(d,HOME+str(row.home),"kitchen",1,"Zweite Mahlzeit"):
			meals -= 1
	return meals
