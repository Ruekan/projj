extends "res://rules/city_interiors.gd"
## Die acht Handgrundrisse bleiben erhalten. Alle Zusatzräume verwenden dieselben
## Raum- und Übergangsregeln. Der Außenzugang ist stets die ID aus dem Meterplan.
const RECORD := "res://rules/viertel.json"
const FLOORS := ["stube","oben","dach","turm"]
const WINDOW := {"B-051":"kammer","B-052":"pack","B-078":"werk","B-108":"stube"}
# Empfang, Betrieb, Verwahrung, sichtbare Einrichtung des Betriebs
const DEEP := {
	2:["Gästetafel","Suppenkessel","Brotlade","Herd"],
	3:["Wärmestube","Schlafsaal","Wäschekammer","Strohsack"],
	17:["Fennas Wohnküche","Hinterstube","Pfandtruhe","Zählbrett"],
	19:["Ankauf","Sortiertisch","Kupferfach","Eisen"],
	21:["Vorhalle","Andachtsraum","Opferstock","Krug"],
	29:["Waagsaal","Prüftisch","Gewichtssatz","Zählbrett"],
	30:["Laubengang","Tuchstände","Zunftlade","Ballen"],
	39:["Brotbank","Teigstube","Mehlkasten","Herd"],
	50:["Ladentisch","Backofen","Vorratskammer","Herd"],
	53:["Musterstube","Spannrahmen","Stofflager","Ballen"],
	56:["Zollschranke","Abfertigung","Zollbuch","Zählbrett"],
	64:["Fährstube","Tauwerk","Frachtkasten","Karren"],
	66:["Annahme","Schüttboden","Saatecke","Ballen"],
	74:["Schaufenster","Goldwaage","Feinwerk","Zählbrett"],
	80:["Anprobe","Schneidertisch","Seidenlade","Ballen"],
	109:["Mietstiege","Waschküche","Wäschefach","Krug"],
	110:["Kirchenschiff","Chor","Sakristei","Tisch"],
	111:["Pforte","Krankensaal","Arzneischrank","Bett"],
	139:["Meldestelle","Wachbank","Schlüsselbrett","Tresen"],
	140:["Silbersaal","Poliertisch","Silberkasten","Auslage"],
	159:["Annahmeschalter","Schreibstube","Siegelkammer","Zählbrett"],
	161:["Meldestube","Wachsaal","Asservatenraum","Tresen"],
	162:["Vorhalle","Verhandlungssaal","Urteilsbuch","Zählbrett"],
	163:["Entlassung","Aufsicht","Zelle","Tisch"],
	164:["Abholung","Registratur","Verwahrkammer","Zählbrett"],
	172:["Audienz","Ankleide","Privatgemach","Auslage"],
	173:["Lieferhalle","Hoftafel","Kronrat","Ausschank"],
	174:["Vorhalle","Hofaltar","Sakristei","Krug"],
	175:["Botenstiege","Hofkanzlei","Siegelarchiv","Zählbrett"],
	176:["Wachschleuse","Zählkammer","Schatzgewölbe","Zählbrett"],
	180:["Befehlsstube","Wachwechsel","Waffenraum","Eisen"],
	184:["Annahme","Königsherd","Speisekammer","Herd"],
	185:["Anlieferung","Kornschütte","Hofreserve","Ballen"],
	188:["Stallgasse","Sattelkammer","Reitzeug","Karren"],
	229:["Sackwaage","Mahlgang","Mehlkammer","Ballen"]
}
const CRAFT := {"arm":"Krug","markt":"Auslage","handel":"Ballen","handwerk":"Amboss",
	"burger":"Tisch","amt":"Zählbrett","reich":"Auslage","burg":"Truhe"}
const CONTENT := {
	"arm":["Nadelbüchse","Wollband","Holzkamm","Zinngriff"],
	"markt":["Waaggewicht","Pfeffertüte","Rechenpfennige","Messingbecher"],
	"handel":["Bernsteinknopf","Bleisiegel","Schiffsglocke","Schreibgriffel"],
	"handwerk":["Bronzeschnalle","Kupferdraht","Feile","Schnitzmesser"],
	"burger":["Gebetsperlen","Pilgerzeichen","Leinenhaube","Salbendose"],
	"reich":["Seidenbeutel","Perlenbesatz","Silberkamm","Bergkristall"],
	"amt":["Siegelwachs","Tintenfass","Zinnmarke","Pergamentrolle"],
	"burg":["Hofabzeichen","Goldborte","Wappenbecher","Kerzenleuchter"]
}
var deposit: Dictionary[String,Dictionary] = {}
var register: Dictionary
var beds: Dictionary[String,String] = {}
var places: Dictionary[String,String] = {}
var mats: Dictionary[String,Dictionary] = {}


func _init(atlas: Atlas) -> void:
	super(atlas)
	register = JSON.parse_string(FileAccess.get_file_as_string(RECORD))
	for h in plan.houses.values():
		if h.id in SAMPLES:
			continue
		_build(h)
	for s in sites:
		var id := houses[s.rooms[0].id]
		var row: Dictionary = register.houses[id]
		site = s
		house = id
		prefix = "b"+id.right(3)+"."
		var h := plan.houses[id]
		var n := id.right(3).to_int()
		var items: Array = CONTENT[h.district]
		var resource := prefix+("fach" if row.deep else "werk")
		if not rooms.has(resource):
			resource = entries[id+".front"].b
		deposit[id] = {"name":items[(n+int(row.block))%items.size()],"owner":row.keeper,
			"room":resource,"value":(9 if h.district in ["reich","burg"] else 3)+n%4}
		if WINDOW.has(id):
			_entrance("side",WINDOW[id],"e" if id!="B-078" else "w")
		if not row.households.is_empty():
			s.owners = PackedStringArray()
			for owner: String in row.households:
				s.owners.append(owner.to_lower().replace("-","."))
		elif not row.users.is_empty():
			s.owners = PackedStringArray(row.users)
		for r in s.rooms:
			if r.zone!="street":
				r.owner = s.owners[0]
	furnishing["b108.kammer"] = "Schrank"
	for key: String in register.beds:
		var allocation: Array = register.beds[key]
		var h := plan.houses[allocation[0]]
		var bedroom := "b"+h.id.right(3)+"."+str(FLOORS[h.floors-1])
		beds[key] = {"B-001":"b001.boden","B-051":"b051.dach","B-052":"b052.boden",
			"B-054":"b054.gast","B-108":"b108.kammer","B-138":"b138.kammer",
			"B-158":"b158.rat","B-003":"b003.werk"}.get(h.id,bedroom)
		places[allocation[1]] = beds[key]
	validate()
	for key in beds:
		var id := beds[key]
		if id!="b001.boden" and rooms.has(id):
			_mat(id,register.beds[key][1])
	for key in plan.doors:
		if not entries.has(key):
			errors.append("Zugang "+key)
	for key in beds:
		if not rooms.has(beds[key]):
			errors.append("Schlafplatz "+key)


func _mat(id: String,person: String) -> void:
	# Feste Seitenreihen. Schrank, Durchgänge und mittlerer Gang bleiben frei.
	var size := Vector2(rooms[id].size)/16.0
	if not mats.has(id):
		mats[id] = {}
	var row: Dictionary = mats[id]
	for z: float in [0.76,size.y-0.76,1.56,size.y-1.56,2.4,size.y-2.4,size.y*0.5]:
		for x: float in [size.x-1.62,1.62]:
			var p := Vector2(x,z)
			var mat := Rect2(p-Vector2(1.09,0.38),Vector2(2.18,0.76))
			if bounds[id].intersects(mat) or row.values().has(p):
				continue
			var open := true
			for key in rooms[id].passages:
				if mat.grow(0.39).has_point(point(passages[key],id)):
					open = false
			if open:
				row[person] = p
				return
	errors.append("Keine freie Schlafmatte für "+person+" in "+id)


func _build(h: Atlas.Building) -> void:
	_begin(h.id)
	var n := h.id.right(3).to_int()
	var shared := h.access.begins_with("Kunden") or h.access.begins_with("Vorraum")
	var zone := "public" if shared else ("work" if h.district=="burg" else "private")
	var standard := ["Diele" if not shared else "Verkauf",h.title,"Vorrat",CRAFT[h.district]]
	var info: Array = DEEP.get(n,standard)
	var depth := 7+n%3
	var width := 8+((n/3)%4)
	var deep := bool(register.houses[h.id].deep)
	var seats := int(register.houses[h.id].beds)
	_room("stube",info[0],0,width,depth,zone,"Auslage" if shared else "Tisch")
	# Die Wärmestube und der Schlafsaal teilen das öffentliche Hausrecht.
	var use := "work" if shared or deep else zone
	_room("werk",info[1],0,width-1,depth,"public" if n==3 else use,info[3])
	_entrance("front","stube","s")
	_link("stube","n","werk","s","open" if n in [2,3,17,21,30,110,111] else "door")
	if entries_for(h,"back"):
		_entrance("back","werk","n")
	if deep:
		_room("fach",info[2],0,6,6,"secure","Strohsack" if n==163 else ("Regal" if n%2 else "Truhe"))
		_link("werk","e","fach","w","door","kammer")
		if n in [29,30,56,64,74,111,161,162,173,188,229]:
			_link("stube","e","fach","s","door","kammer")
	if h.cellar:
		_room("keller","Gewölbe" if h.district in ["amt","burg"] else "Vorratskeller",-1,width,6,"work","Fässer")
		_link("werk","w","keller","s","stairs")
	for index in range(1,h.floors):
		var bed := index==h.floors-1 and seats>0
		var title := ["","Wohnstube","Dachstube","Turmstube"][index] as String
		if bed:
			title = "Schlafkammer"
		if n==109 and index==1:
			title = "Mietzimmer"
			bed = true
		if h.district=="burg" and not bed:
			title = ["","Galerie","Dienerstube","Obergemach"][index]
		_room(FLOORS[index],title,index,width-1,depth,"private","Bett" if bed else "Fach")
		_link(FLOORS[index-1],"w" if index==1 else "n",FLOORS[index],"s","stairs")
	if entries_for(h,"side"):
		if n==173:
			_entrance("side","oben","e")
		else:
			_entrance("side","stube","e")


func entries_for(h: Atlas.Building,key: String) -> bool:
	return plan.doors.has(h.id+"."+key)
