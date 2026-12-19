extends SceneTree
## Historischen Schreiber mit künstlichem Zustand benutzen. Kein Zugriff auf Spielerdateien.
const Store := preload("res://game/save_store.gd")
const State := Store.State
const Day := State.Day
const Map := Day.Map


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var version := args[0].to_int()
	var d := Day.new()
	var parts: Array[int] = [0,1,1,0,0,1,0,0,0,0]
	match version:
		1:
			d.copper = 8
			d.t.room = Map.SHOP
			d.t.foot = d.t.map.points[Map.SHOP][Map.DESK]
			d.act("sale")
			d.t.room = Map.MARKET
			d.t.foot = d.t.map.points[Map.MARKET]["bed"]
			d.act("stash")
		2:
			d.t.room = Map.STORE
			d.t.foot = d.t.map.points[Map.STORE][Map.IRON]
			d.tick(0.16,Vector2.ZERO,true,false)
			d.act("steal")
			d.watch.sound(158)
			d.tick(1.0/60,Vector2.ZERO,true,false)
		3:
			d.call("enable_city")
			d.advance(239,true)
			d.t.room = "street.trade"
			d.t.foot = d.t.map.points[d.t.room]["03.back"]
		4:
			d.call("enable_world")
			d.advance(690,true)
			d.t.room = "street.wall"
			d.t.foot = Vector2(-47,23.5)*16
			d.t.set("elevated",true)
	var data := State.capture(d,parts,0.78,1,1.8)
	if version==1:
		data.erase("view")
		data.version = 1
	data.serial = 40+version
	if data.version!=version:
		quit(1)
		return
	var f := FileAccess.open(args[1],FileAccess.WRITE)
	f.store_string(Store.envelope(data))
	f.close()
	print("P20 Archiv ",version," ",data.iron," ",d.t.room)
	quit()
