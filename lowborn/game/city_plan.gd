extends RefCounted
## One graph for entrances, rooms, street junctions and stair landings.
const Map := preload("res://game/smithy_map.gd")
const Site := Map.Site
const SQUARE := "street.rat"
const HALL := "01.eg.halle"
const MAIL := "01.eg.post"
const CLERK := "01.eg.schreib"
const DUTY := "01.eg.flur"
const GUARD := "01.eg.wache"
const CITY_HALL := "01.front"
const POST := "01.back"
const UP := "01.up"
const DOWN := "01.down"
const VAULT := "01.kasse"
const ARCHIVE := "01.ug.archiv"
const GALLERY := "01.og.galerie"
const FILES := "01.dienst"
const CHECKPOINT := "01.posten"
var map: Map
var site := Site.new()
var locks: Dictionary[String,int] = {}
var signs: Dictionary[String,String]
var houses: Dictionary[String,String]
var streets: Dictionary[String,Array] = {}


func _init(layout: Map) -> void:
	map = layout
	signs = layout.street_signs
	houses = layout.building_titles
	site.id = "stadt"
	# Keep the original P00 resources immutable when extending the smithy.
	for r in Map.SITE.rooms:
		map.rooms[r.id] = r.duplicate()
		map.rooms[r.id].passages = r.passages.duplicate()
		if map.old_street(r.id):
			map.rooms[r.id].size = Vector2i(Map.STREET/16)
		site.rooms.append(map.rooms[r.id])
	for edge in Map.SITE.passages:
		site.passages.append(edge)
	site.owners = Map.SITE.owners.duplicate()
	site.stations.assign(Map.SITE.stations)
	site.grants.assign(Map.SITE.grants)
	site.owners.append("stadt")
	houses["05"] = "Schmiede"
	_street(SQUARE,"Rathausplatz",32)
	_road("rat",Map.MARKET,SQUARE,Vector2i(6,24),Vector2i(15,21),"Rathausplatz","Marktbrunnen")
	_town_hall()
	_expand()


func _room(id: String, title: String, art: String, zone: String, width: int = 14, depth: int = 12) -> void:
	var r := Site.Room.new()
	r.id = id
	r.size = Vector2i(width,depth)
	r.zone = zone
	if zone!="street":
		r.owner = "betrieb."+id.left(2)
		if r.owner not in site.owners:
			site.owners.append(r.owner)
	site.rooms.append(r)
	map.rooms[id] = r
	map.titles[id] = title
	map.points[id] = {}
	map.props[id] = []
	map.room_art[id] = art


func _street(id: String, title: String, width: int = 42) -> void:
	_room(id,title,"street","street",width,24)
	streets[id] = []


func _link(id: String, a: String, b: String, start: Vector2i, end: Vector2i,
		kind: String = "open", level: int = 0, hours: int = 0, both: bool = false) -> void:
	var p := Site.Passage.new()
	p.id = id
	p.kind = kind
	p.a = a
	p.b = b
	p.anchor_a = start
	p.anchor_b = end
	p.free_from_a = both
	p.free_from_b = true
	if level:
		p.lock_group = id+".key"
		p.lock_level = level
		locks[id] = hours
	map.edges[id] = p
	site.passages.append(p)
	for room: String in [a,b]:
		var exits := map.rooms[room].passages
		exits.append(id)
		map.rooms[room].passages = exits
		map.points[room][id] = map.anchor(room,p)


func _road(id: String, a: String, b: String, start: Vector2i, end: Vector2i,
		outward: String, back: String) -> void:
	var key := "road."+id
	_link(key,a,b,start,end,"open",0,0,true)
	signs[a+key] = outward
	signs[b+key] = back


func _facade(street: String, house: String, title: String, x: int, width: int,
		first: String, second: String, back_x: int = 0) -> void:
	houses[house] = title
	var mid := x*16+8
	streets[street].append(house)
	map.fronts[house] = street
	map._prop(street,"buildings_"+house,mid,232,width*16,128,true)
	var front := house+".front"
	_link(front,street,first,Vector2i(x,15),Vector2i(map.rooms[first].size.x/2,10),"door",1,1)
	signs[street+front] = title
	if second:
		var rear := house+".back"
		_link(rear,street,second,Vector2i(x+back_x,5),Vector2i(6,1),"door",2,2)
		signs[street+rear] = (title+" · " if house=="01" else "")+map.title(second)
		map.backs[house] = rear


func _town_hall() -> void:
	_room(HALL,"Bürgerhalle","hall","public",22)
	_room(MAIL,"Poststelle","post","work")
	_room(CLERK,"Schreibstube","office","work")
	_room(GUARD,"Wachstube","guard","work")
	_room(DUTY,"Dienstflur","landing","work",16)
	_room(GALLERY,"Galerie","gallery","work",16)
	_room("01.og.rat","Ratssaal","council","work",18)
	_room("01.og.amt","Amtszimmer","office","private")
	_room(ARCHIVE,"Stadtarchiv","archive","secure",16)
	_room("01.ug.kasse","Stadtkasse","vault","secure")
	_facade(SQUARE,"01","Rathaus",15,11,HALL,MAIL,-3)
	_link("01.schalter",HALL,MAIL,Vector2i(4,1),Vector2i(6,10))
	_link("01.kanzlei",HALL,CLERK,Vector2i(16,1),Vector2i(6,10),"door",1,1)
	_link("01.wache",HALL,GUARD,Vector2i(20,6),Vector2i(1,6))
	_link("01.postgang",MAIL,CLERK,Vector2i(12,6),Vector2i(1,6))
	_link(FILES,CLERK,DUTY,Vector2i(12,6),Vector2i(1,6),"door",2,2)
	_link(CHECKPOINT,GUARD,DUTY,Vector2i(7,1),Vector2i(8,10),"door",2,1)
	_link(UP,DUTY,GALLERY,Vector2i(5,2),Vector2i(12,9),"stairs")
	_link(DOWN,DUTY,ARCHIVE,Vector2i(11,2),Vector2i(4,2),"stairs")
	_link("01.rat",GALLERY,"01.og.rat",Vector2i(4,1),Vector2i(8,10),"door",1,1)
	_link("01.amt","01.og.rat","01.og.amt",Vector2i(16,6),Vector2i(1,6),"door",2,2)
	_link(VAULT,ARCHIVE,"01.ug.kasse",Vector2i(14,6),Vector2i(1,6),"door",3,3)
	map._prop(DUTY,"files",136,107,78,16,true)
	map._prop(DUTY,"street_08",218,157,24,16)
	map._prop(HALL,"writings",175,74,80,18)
	for x: int in [64,274]:
		map._prop(HALL,"street_03",x,144,61,13)
		map._prop(HALL,"street_03",x,108,61,13)
	map._prop(MAIL,"parcels",62,69,55,18)
	map._prop(MAIL,"street_08",168,154,32,14)
	map._prop(MAIL,"street_09",185,54,23,17)
	map._prop(CLERK,"writings",64,73,54,18)
	map._prop(CLERK,"files",164,51,55,14,true)
	map._prop(CLERK,"writings",168,148,47,18)
	map._prop(GUARD,"arms",46,54,55,17,true)
	map._prop(GUARD,"street_03",154,142,58,14)
	map._prop(GUARD,"storage_01",181,57,38,15)
	map._prop(GALLERY,"files",160,54,56,16,true)
	map._prop(GALLERY,"street_03",63,146,52,13)
	map._prop("01.og.rat","council",144,92,142,26)
	for z: int in [51,125]:
		map._prop("01.og.rat","street_03",144,z,122,12)
	map._prop("01.og.amt","writings",120,104,75,19)
	map._prop("01.og.amt","files",177,45,54,16,true)
	map._prop("01.og.amt","furniture_07",58,48,42,16,true)
	for x: int in [63,167]:
		map._prop(ARCHIVE,"files",x,88,60,14,true)
		map._prop(ARCHIVE,"files",x,148,60,14,true)
	map._prop("01.ug.kasse","coins",145,104,61,19)
	map._prop("01.ug.kasse","storage_01",78,52,41,16)
	map._prop("01.ug.kasse","storage_01",166,51,39,16)
	map._prop(SQUARE,"street_04",107,244,10,7)
	map._prop(SQUARE,"street_04",368,244,10,7)
	map._prop(SQUARE,"street_06",60,110,34,19,true)
	map._prop(SQUARE,"street_08",94,106,22,12)
	map._prop(SQUARE,"street_03",145,315,55,13)
	map._prop(SQUARE,"wood_01",390,320,22,14,true)
	map._prop(SQUARE,"wood_04",83,263,27,13)


const TRADE := "street.trade"
const CRAFT := "street.craft"
const NORTH := "street.north"
const SOUTH := "street.south"
const POOR := "street.poor"
const SHRINE := "street.shrine"
const WALL := "street.wall"
const LAND := "street.land"
const ESTATES := [
	# Number, name, street, frontage, second entrance index (-1 none, -2 external stair),
	# ground floor rooms, upper rooms, cellar rooms. The first room owns the front door.
	["02","Taverne",TRADE,8,1,["Gastraum|inn|public","Küchenhof|yard","Küche|kitchen","Vorratsraum|pantry"],["Gästezimmer|bedroom","Wirtskammer|bedroom"],["Fasslager|cellar"]],
	["03","Krämer",TRADE,22,1,["Laden|shop|public","Packhof|yard","Packraum|warehouse","Vorrat|pantry"],["Wohnung|home"],[]],
	["04","Markthalle",TRADE,36,2,["Marktstände|stalls|public","Waage|scales|public","Lagerboxen|warehouse"],[],[]],
	["06","Bäckerei",CRAFT,8,2,["Brotladen|bakery|public","Backstube|oven","Mehlhof|yard","Mehlkammer|pantry"],["Bäckerwohnung|home"],[]],
	["07","Schreinerei",CRAFT,22,2,["Annahme|shop|public","Werkbank|carpenter","Holzschuppen|wood"],[],[]],
	["08","Schneiderei",CRAFT,36,-2,["Anprobe|tailor|public","Nähtisch|loom","Stofflager|cloth"],["Wohnung|home"],[]],
	["09","Lagerhaus",NORTH,8,3,["Waage|scales|public","Warenbucht West|warehouse","Warenbucht Ost|pantry","Kontor|office"],[],[]],
	["10","Bürgerhaus I",NORTH,22,2,["Diele|lounge|private","Tischraum|home|private","Innenhof|yard|private"],["Schlafkammer|bedroom"],[]],
	["11","Bürgerhaus II",NORTH,36,2,["Wohnküche|kitchen|private","Speisekammer|pantry|private","Garten|garden|private"],["Schlafraum|bedroom"],[]],
	["12","Mietshaus",SOUTH,8,-2,["Hausflur|lounge|private","Gemeinschaftsstube|home|private"],["Treppenabsatz|lounge","Mietzimmer|bedroom","Vermieterzimmer|bedroom"],[]],
	["13","Bürgerhaus IV",SOUTH,22,-1,["Diele|lounge|private","Nähstube|loom|private"],["Schlafzimmer|bedroom"],[]],
	["14","Bürgerhaus V",SOUTH,36,1,["Stube|home|private","Küche|kitchen|private"],["Schlafzimmer|bedroom"],["Vorratskeller|cellar"]],
	["15","Wohnhaus",POOR,8,2,["Küche|kitchen|private","Wohnwerkstatt|carpenter|private","Hof|yard|private"],["Schlafzimmer|bedroom","Lagerplatz|warehouse"],[]],
	["16","Kate I",POOR,22,-1,["Wohn- und Schlafraum|cottage|private"],[],[]],
	["17","Kate II",POOR,36,-1,["Wohnküche|kitchen|private","Lagerraum|warehouse|private"],[],[]],
	["18","Kate III",SHRINE,8,-1,["Stube|cottage|private","Waschplatz|wash|private"],[],[]],
	["19","Obdach",SHRINE,22,-1,["Vorraum|lounge|public","Schlafsaal|dorm|public","Fächer|lockers|public"],[],[]],
	["20","Kirche",SHRINE,36,1,["Kirchenschiff|church|public","Sakristei|office","Ausgabe|pantry|public"],[],[]],
	["21","Wachhaus",WALL,11,1,["Meldestelle|post|public","Torhof|yard","Wachraum|guard","Rüstkammer|arms"],["Ruheraum|dorm"],[]],
	["22","Gefängnis",WALL,32,1,["Aufnahme|office|public","Diensthof|yard","Verwahrung|lockers","Zellengang|jail","Zelle West|cell","Zelle Ost|cell"],[],[]],
	["23","Bauernhof",LAND,8,3,["Bauernstube|home|private","Schlafkammer|bedroom|private","Vorrat|pantry","Wirtschaftshof|yard"],[],[]],
	["24","Mühle",LAND,22,2,["Kornannahme|scales|public","Mahlraum|mill","Mehllager|pantry"],["Müllerwohnung|home"],[]],
	["25","Scheune",LAND,36,2,["Tenne|barn","Heuboden|straw","Gerätebereich|wood"],[],[]]
]


func _expand() -> void:
	for street: Array in [[TRADE,"Handelsplatz"],[CRAFT,"Handwerk"],[NORTH,"Speichergasse"],
			[SOUTH,"Bürgergasse"],[POOR,"Katenweg"],[SHRINE,"Kirchplatz"],[WALL,"Stadtmauer"],[LAND,"Umland"]]:
		_street(street[0],street[1],46)
	# Connected plazas use the same paired passages as interiors. No fast travel.
	_road("markt",Map.MARKET,TRADE,Vector2i(23,24),Vector2i(22,21),"Handelsplatz","Marktbrunnen")
	_road("handwerk",Map.LANE,CRAFT,Vector2i(24,5),Vector2i(22,21),"Handwerk","Liefergasse")
	_road("lager",Map.LANE,NORTH,Vector2i(5,4),Vector2i(8,21),"Lagerhaus","Liefergasse")
	_road("kirche",Map.MARKET,SHRINE,Vector2i(3,18),Vector2i(22,21),"Kirchplatz","Marktbrunnen")
	_road("amt",SQUARE,TRADE,Vector2i(27,17),Vector2i(3,17),"Handelsplatz","Rathaus")
	_road("wall",SQUARE,WALL,Vector2i(4,17),Vector2i(22,21),"Stadtmauer","Rathaus")
	_road("waren",TRADE,NORTH,Vector2i(42,17),Vector2i(3,17),"Lagerhaus","Handelsplatz")
	_road("werk",TRADE,CRAFT,Vector2i(22,3),Vector2i(3,17),"Handwerk","Handelsplatz")
	_road("wohn",CRAFT,SOUTH,Vector2i(42,17),Vector2i(3,17),"Bürgergasse","Handwerk")
	_road("haus",NORTH,SOUTH,Vector2i(42,17),Vector2i(22,21),"Bürgergasse","Speichergasse")
	_road("kate",SOUTH,POOR,Vector2i(42,17),Vector2i(3,17),"Katenweg","Bürgergasse")
	_road("arm",POOR,SHRINE,Vector2i(42,17),Vector2i(3,17),"Kirchplatz","Katenweg")
	_road("tor",SHRINE,WALL,Vector2i(42,17),Vector2i(22,3),"Stadtmauer","Kirchplatz")
	_road("west",WALL,LAND,Vector2i(3,17),Vector2i(3,17),"Westtor · Hof","Westtor · Stadt")
	_road("east",WALL,LAND,Vector2i(42,17),Vector2i(42,17),"Osttor · Mühle","Osttor · Stadt")
	for record: Array in ESTATES:
		_estate(record)
	_smithy()
	map.titles["19.bed"] = "Bett im Obdach"
	map.points["19.eg.1"]["19.bed"] = Vector2(52,79)
	map.points["06.eg.0"]["bread"] = Vector2(52,79)
	for district in streets:
		if district==SQUARE:
			continue
		for x: int in [16,30]:
			map._prop(district,"street_04",x*16,238,10,7)
			map._prop(district,"street_07",x*16,103,20,13)
		for x: int in [155,583]:
			map._prop(district,"wood_01",x,353,20,14,true)
			map._prop(district,"wood_04",x-12,363,28,12)
		if district==LAND:
			for x: int in [105,312,548]:
				map._prop(LAND,"wood_08",x,301,47,17)
		elif district==TRADE:
			map._prop(TRADE,"town_03",246,331,68,25,true)
		else:
			map._prop(district,"street_03",290,331,55,12)


func _estate(record: Array) -> void:
	var id: String = record[0]
	var ground := _floor(id,"eg",record[5])
	var upper := _floor(id,"og",record[6])
	var lower := _floor(id,"ug",record[7])
	var back: int = record[4]
	var second := ""
	if back>=0:
		second = ground[back]
	elif back==-2:
		second = upper[0]
	var width := 10 if id in ["04","20","21","22","25"] else (6 if id in ["16","17","18"] else 8)
	_facade(record[2],id,record[1],record[3],width,ground[0],second)
	if id in ["19","21","22"]:
		locks[id+".front"] = 6
	elif id in ["02","20"]:
		locks[id+".front"] = 5
	elif map.rooms[ground[0]].zone=="private":
		locks[id+".front"] = 4
	if back==-2:
		var step := map.edges[id+".back"]
		step.kind = "stairs"
		step.lock_level = 0
		step.lock_group = ""
		locks.erase(step.id)
	if upper and id!="08":
		var base: String = ground[0] if id in ["10","12","13","14","15"] else ground[1]
		_link(id+".up",base,upper[0],Vector2i(4,2),Vector2i(10,9),"stairs")
	if lower:
		_link(id+".down",ground[0],lower[0],Vector2i(10,2),Vector2i(4,2),"stairs")


func _floor(id: String, level: String, rooms: Array) -> Array[String]:
	var result: Array[String] = []
	for i in range(rooms.size()):
		var info: PackedStringArray = rooms[i].split("|")
		var key := "%s.%s.%d" % [id,level,i]
		var zone := "private" if level=="og" else "work"
		if info.size()>2:
			zone = info[2]
		_room(key,info[0],info[1],zone)
		_furnish(key,info[1])
		if i>0:
			var prev := i-1
			var start := Vector2i(12,6)
			var end := Vector2i(1,6)
			# Tenants, independent cells and charity visitors need a common approach.
			if id=="12" and level=="og" and i==2 or id=="22" and i==5 or id=="20" and i==2:
				prev = i-2
				start = Vector2i(6,10) if level=="og" else Vector2i(6,1)
				end = Vector2i(6,1) if level=="og" else Vector2i(6,10)
			_link(key+".door",result[prev],key,start,end,"door",0 if zone=="public" else 1,4)
		result.append(key)
	return result


func _smithy() -> void:
	_room("05.eg.flur","Privatflur","lounge","private")
	_room("05.og.wohnung","Schmiedewohnung","home","private")
	_room("05.ug.vorrat","Kohlenkeller","cellar","work")
	_room("05.ug.reserve","Eisenreserve","warehouse","secure")
	_link("smith.hall",Map.WORK,"05.eg.flur",Vector2i(12,10),Vector2i(6,1),"door",2,4)
	_link("smith.up","05.eg.flur","05.og.wohnung",Vector2i(10,2),Vector2i(10,9),"stairs")
	_link("smith.down","05.eg.flur","05.ug.vorrat",Vector2i(4,2),Vector2i(4,2),"stairs")
	_link("smith.stock","05.ug.vorrat","05.ug.reserve",Vector2i(12,6),Vector2i(1,6),"door",2,2)
	for key: String in ["05.eg.flur","05.og.wohnung","05.ug.vorrat","05.ug.reserve"]:
		_furnish(key,map.room_art[key])


func _furnish(room: String, art: String) -> void:
	var stock: Array
	match art:
		"inn": stock = ["street_03","bar","furniture_03","street_07"]
		"kitchen": stock = ["oven","pan","street_02","street_09"]
		"yard": stock = ["street_06","street_02","wood_08","street_07"]
		"garden": stock = ["wood_01","wood_04","street_02","wood_04"]
		"pantry": stock = ["street_09","street_09","storage_01","street_07"]
		"cellar": stock = ["street_07","street_07","street_07","street_07"]
		"warehouse": stock = ["street_08","storage_01","street_08","street_07"]
		"bedroom": stock = ["furniture_01","furniture_07","street_03","storage_01"]
		"home","cottage": stock = ["furniture_01","furniture_03","street_03","storage_01"]
		"lounge": stock = ["furniture_07","street_03","wood_04","street_03"]
		"shop": stock = ["files","writings","storage_01","street_08"]
		"stalls": stock = ["bar","bolts","street_09","street_08"]
		"scales": stock = ["storage_01","scale","street_09","street_08"]
		"bakery": stock = ["bread","bread","street_09","storage_01"]
		"oven": stock = ["oven","bread","street_09","wood_08"]
		"carpenter": stock = ["wood_08","furniture_10","street_03","wood_08"]
		"wood": stock = ["wood_08","wood_08","street_08","wood_08"]
		"tailor": stock = ["bolts","mannequin","furniture_07","street_03"]
		"loom": stock = ["bolts","bolts","furniture_03","street_03"]
		"cloth": stock = ["bolts","files","storage_01","storage_01"]
		"wash": stock = ["street_02","wood_08","street_02","street_07"]
		"dorm": stock = ["furniture_01","furniture_01","furniture_01","furniture_01"]
		"church": stock = ["altar","altar","street_03","street_03"]
		"guard","arms": stock = ["arms","arms","storage_01","street_03"]
		"post","office": stock = ["files","writings","storage_01","furniture_07"]
		"lockers": stock = ["storage_01","storage_01","storage_01","storage_01"]
		"jail","cell": stock = ["bars","bars","furniture_01","street_02"]
		"mill": stock = ["stone","street_09","street_09","wood_08"]
		"barn","straw": stock = ["bale","bale","wood_08","bale"]
		_: stock = ["furniture_03","street_07","storage_01","street_03"]
	for i in range(stock.size()):
		var high: bool = stock[i] in ["files","wood_01","arms","furniture_07","bars","oven","mannequin"]
		var x := 52 if i%2==0 else 168
		var y := 72 if i<2 else 148
		var width := 22 if stock[i] in ["street_09","street_07"] else 43
		map._prop(room,stock[i],x,y,width,17,high)


# Convert the P04 layouts once. Keep the old coordinates available for save migration.
const Land := Map.Land
var old_doors: Dictionary[String,Vector2] = {}


func join_streets() -> void:
	var land := Land.new()
	map.land = land
	var outdoors := map.props[Map.MARKET]
	for item: Map.Prop in outdoors.duplicate():
		if not item.base.has_area():
			outdoors.erase(item)
	var original := outdoors.size()
	for p in site.passages.duplicate():
		if not p.id.begins_with("road."):
			continue
		for room: String in [p.a,p.b]:
			var exits := map.rooms[room].passages
			exits.remove_at(exits.find(p.id))
			map.rooms[room].passages = exits
			map.points[room].erase(p.id)
			signs.erase(room+p.id)
		map.edges.erase(p.id)
		site.passages.erase(p)
	for street: String in streets:
		for item: Map.Prop in map.props[street]:
			if not item.art.begins_with("buildings_"):
				continue
			var id := item.art.right(2)
			var offset: Vector2 = Land.OFFSETS[street]+Land.SHIFTS.get(id,Vector2.ZERO)
			item.foot += offset*16
			item.base.position += offset*16
			outdoors.append(item)
			land.pins[id] = item.base.get_center()/16
			land.districts[id] = street
			var doors: Array[String] = [id+".front"]
			if id in map.backs:
				doors.append(id+".back")
			for key in doors:
				var entry: Vector2 = map.points[street][key]
				old_doors[key] = entry
				map.points[street][key] = entry+offset*16
				var start := entry/16+offset
				var dir := 1.0 if key==doors[0] else -1.0
				land.path(start-Vector2(0,dir),start+Vector2(0,dir*3.1),1.86)
		map.props[street].clear()
	land.pins["05"] = Vector2(15.5,12)
	land.districts["05"] = Map.MARKET
	_details()
	map.surroundings.assign(outdoors.slice(original))
	outdoors.resize(original)
	map._index()


func _details() -> void:
	var land := map.land
	for p: Vector2 in [Vector2(106,32),Vector2(125,47),Vector2(106,-12)]:
		map._prop(Map.MARKET,"hay",int(p.x*16),int(p.y*16)+8,38,16,true)
	for f in land.fences:
		map._prop(Map.MARKET,"fence",roundi(f.get_center().x*16),roundi(f.end.y*16),
			roundi(f.size.x*16),roundi(f.size.y*16))
	for i in range(land.signs.size()):
		var row := land.signs[i]
		map._prop(Map.MARKET,"guide_"+str(i),roundi(row[0]*16),roundi(row[1]*16)+2,5,4)
	for pos: Vector2 in [Vector2(-24.4,15),Vector2(-7.3,15),Vector2(-40,20),Vector2(-39,27),
			Vector2(33,18),Vector2(44,14),Vector2(57,15),Vector2(73,21),Vector2(73,26),
			Vector2(-11,-9),Vector2(5,-9),Vector2(19,-8),Vector2(30,-8),Vector2(48,-10),
			Vector2(-11,40),Vector2(2,42),Vector2(16,43),Vector2(31,40),Vector2(44,42),Vector2(59,42),
			Vector2(-30,12),Vector2(69,43),Vector2(16,62),Vector2(42,61),Vector2(59,65)]:
		map._prop(Map.MARKET,"street_04",roundi(pos.x*16),roundi(pos.y*16),9,7)
	for row: Array in [
		["street_06",-29,9,38,21],["street_08",-26,9,22,12],["street_03",-22,20,55,13],
		["street_03",-10,20,55,13],["town_03",42,20,70,26],["street_09",45,20,20,10],
		["street_06",63,18,37,22],["street_08",66,18,25,11],["wood_08",15,-7,44,16],
		["street_07",6,-9,16,12],["street_06",41,-9,38,21],["street_08",34,-10,28,12],
		["street_03",5,43,42,12],["street_03",14,44,46,12],["street_02",-20,43,28,14],
		["street_09",37,62,20,10],["wood_08",57,64,42,16],["street_06",99,19,40,22],
		["street_09",116,13,22,12],["street_09",118,13,22,12],["wood_08",133,18,44,16],
		["street_03",49,44,45,13],["street_07",57,40,18,12],["street_03",25,-31,47,12]]:
		map._prop(Map.MARKET,row[0],row[1]*16,row[2]*16,row[3],row[4],row[0] in ["street_06","town_03"])
	for pos: Vector2 in [Vector2(-24,17),Vector2(-8,18),Vector2(5,-3),Vector2(36,20),
			Vector2(70,18),Vector2(-34,28),Vector2(-35,43),Vector2(-25,49),Vector2(18,38),
			Vector2(23,36),Vector2(60,37),Vector2(31,51),Vector2(33,62),Vector2(63,57),
			Vector2(38,-30),Vector2(6,-32),Vector2(51,-32),Vector2(-20,-14),Vector2(-29,-26),
			Vector2(-31,5),Vector2(56,-15),Vector2(71,5),Vector2(93,18),Vector2(103,14),
			Vector2(124,19),Vector2(132,27),Vector2(103,57),Vector2(100,27),Vector2(131,-2)]:
		map._prop(Map.MARKET,"wood_01",int(pos.x*16),int(pos.y*16),15,11,true)
	# Woods are seeded, with a clear verge on both sides of the actual trail.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4193
	var trees: Array[Vector2] = []
	for i in range(465):
		var pos := Vector2(rng.randf_range(-84,143),rng.randf_range(-72,107))
		if i>=280 and not trees.is_empty():
			var source := trees[rng.randi_range(0,trees.size()-1)]
			pos = source+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2.4,6.0)
		if not Land.EXTENT.grow(-1).has_point(pos):
			continue
		if Rect2(-53,-49,141,128).has_point(pos) or Rect2(88,-35,55,107).has_point(pos):
			continue
		var away := true
		for line in land.paths:
			if Geometry2D.get_closest_point_to_segment(pos,Vector2(line.x,line.y),Vector2(line.z,line.w)).distance_squared_to(pos)<10:
				away = false
				break
		if away:
			for existing in trees:
				if existing.distance_squared_to(pos)<4:
					away = false
					break
		if away:
			trees.append(pos)
			if i%6==0:
				map._prop(Map.MARKET,"rocks",roundi(pos.x*16),roundi(pos.y*16),22,17)
			else:
				map._prop(Map.MARKET,"grove",roundi(pos.x*16),roundi(pos.y*16),11,9,true)


func from_legacy(room: String, foot: Vector2) -> Vector2:
	if map.old_street(room):
		if map.clear(room,foot):
			return foot
		# A signpost can occupy a previously valid position on the market.
		for radius in range(4,36,4):
			for i in range(8):
				var free := foot+Vector2.from_angle(i*PI/4)*radius
				if map.clear(room,free) and map.land.district(free)==room:
					return free
		return Map.START
	var around := foot+Vector2(Land.OFFSETS[room])*16
	var best := INF
	var fallback := Map.START
	for id: String in map.points[room]:
		var delta: Vector2 = foot-old_doors[id]
		if delta.length_squared()<best:
			best = delta.length_squared()
			fallback = map.points[room][id]
			around = fallback+delta
	# On a changed parcel preserve the nearest door, including the side of the wall.
	for i in range(13):
		var pos := around.lerp(fallback,i/12.0)
		if map.clear(room,pos) and map.land.district(pos)==room:
			return pos
	return fallback
