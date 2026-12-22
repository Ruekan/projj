extends "res://scenes/tour_street.gd"
## Dachform, Holz, Farbsäume und Nutzzeichen im selben Sektornetz wie die Hülle.
const PALETTES := {"arm":"776043","markt":"a05338","handel":"704039","handwerk":"55453d",
	"burger":"855242","reich":"39495a","amt":"46555b","burg":"39394b"}


# Nur für den Export. Das Bild der unveränderlichen Häuser entsteht einmal
# in derselben temporären Kopie wie das Paket. Keine Spielstände im Vorrat.
const SHELL := "res://stadtbild.res"
var ready_meshes := false


func restore_static(atlas: Atlas,shapes: Dictionary[Vector2i,ArrayMesh]) -> bool:
	if not ResourceLoader.exists(SHELL):
		return false
	var archive := ResourceLoader.load(SHELL,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	if not archive or archive.get_meta("catalog","")!=atlas.source.catalog:
		return false
	var tiles: Dictionary = archive.get_meta("tiles",{})
	var pixels: PackedByteArray = archive.get_meta("mask",PackedByteArray())
	if tiles.is_empty() or pixels.size()!=1280*1088*3:
		return false
	for id: Vector2i in tiles:
		if not tiles[id] is ArrayMesh or tiles[id].get_surface_count()!=1:
			return false
	map = atlas
	lamps = archive.get_meta("lamps")
	hearths = archive.get_meta("hearths")
	ground_mask = Image.create_from_data(1280,1088,false,Image.FORMAT_RGB8,pixels)
	for h: Atlas.Building in atlas.houses.values():
		for key in Atlas.cells(h.shape,42):
			if not nearby.has(key):
				nearby[key] = []
			nearby[key].append(h)
	shapes.assign(tiles)
	ready_meshes = true
	return true


func build(atlas: Atlas) -> void:
	if not ready_meshes:
		super.build(atlas)


func _roof(h: Atlas.Building,eaves: PackedVector3Array,tint: Color,slate: Color,num: int,stone: bool) -> void:
	var local := slate.lerp(Color(PALETTES[h.district]),0.59)
	local.a = slate.a
	super._roof(h,eaves,tint,local,num,stone)
	if num in [21,110,158,172,173,174,176,179]:
		return
	var pitch := clampf(eaves[0].distance_to(eaves[1])*(0.30+0.041*(num%5)),2.55,7.6)
	var a := eaves[0].lerp(eaves[1],0.5)+UP*pitch
	var b := eaves[3].lerp(eaves[2],0.5)+UP*(pitch+0.04*(num%6))
	var along := a.direction_to(b)
	var s := along.cross(UP)
	var peak := a.lerp(b,0.36 if num%2 else 0.62)
	match h.district:
		"arm":
			for i in range(3):
				var t := 0.22+0.26*i
				var post := a.lerp(b,t)+UP*0.19
				for corner in [0,1]:
					var low := eaves[corner].lerp(eaves[3-corner],t)
					_spar(post,low+UP*0.10,along,0.12,OAK.darkened(0.13))
		"markt":
			var head := peak+UP*1.25
			_post(peak,0.06,1.52,IRON)
			_spar(head-s*0.64,head+s*0.64,along,0.085,BRASS)
			m.triangle(head+s*0.48-UP*0.39,head+s*1.01,head+s*0.48+UP*0.33,BRASS)
			m.box(head+UP*0.18,0.19,0.19,0.22,BRASS)
		"handel":
			var start := a-along*0.35
			for i in range(5):
				var point := start-UP*(pitch*i/5.0)
				var width := eaves[0].distance_to(eaves[1])*(i+0.77)/10.0
				m.rail(point-s*width,point+s*width,0.35,pitch/4.7,Color("824b3b4d"))
				m.rail(point-s*width+UP*pitch/5,point+s*width+UP*pitch/5,0.44,0.13,LINEN)
		"handwerk":
			for side: int in [-1,1]:
				var flue := peak+s*side*0.44-UP*0.94
				m.box(flue,0.66,0.69,2.4,Color("6d42354d"))
				m.box(flue+UP*2.35,0.84,0.84,0.31,CHAR)
				if side>0:
					hearths.append(flue+UP*2.66)
		"burger":
			for side: int in [-1,1]:
				_spar(a+s*side*1.3-UP*0.91,a-s*side*0.63+UP*0.65,along,0.16,OAK)
				m.box(a-s*side*0.63+UP*0.64,0.18,0.20,0.20,LINEN)
		"reich":
			m.box(peak-UP*0.63,1.42,1.42,1.41,ASHLAR)
			m.spire(peak+UP*0.77,1.33,2.66,local)
			_post(peak+UP*3.35,0.09,0.49,BRASS)
		"amt":
			for side: int in [-1,1]:
				var tip := a+s*side*0.59-UP*0.5
				m.box(tip,0.37,0.37,1.65,ASHLAR)
				m.spire(tip+UP*1.61,0.37,0.69,LINEN)
		"burg":
			_post(peak,0.075,2.55,BRASS)
			var cord := peak+UP*2.4
			_panel(cord,cord+Vector3.RIGHT*1.57,cord+Vector3.RIGHT*1.57-UP*0.95,cord-UP*0.92,MADDER)
			_spar(cord-UP*0.5,cord-UP*0.5+Vector3.RIGHT*1.56,Vector3.BACK,0.14,BRASS)


func _freight(p: Vector3,n: Vector3,s: Vector3,drop: bool) -> void:
	# Zettel und Siegel sitzen am Pfosten neben dem Tor. Die Ablage bleibt eben.
	var panel := p-n*0.23+s*1.52+UP*0.82
	m.rail(panel-s*0.61,panel+s*0.61,0.12,1.20,TIMBER)
	for edge: int in [-1,1]:
		var bar := panel+s*0.59*edge
		m.rail(bar-s*0.06,bar+s*0.06,0.18,1.23,OAK)
	m.rail(panel-s*0.72+UP*1.2,panel+s*0.72+UP*1.2,0.36,0.10,CHAR)
	var page := panel+n*0.09+UP*0.12
	_plank(page-s*0.41,page+s*0.41,0.94,LINEN)
	for i in range(4):
		var ink := page+UP*(0.78-i*0.13)+n*0.012
		_plank(ink-s*0.28,ink+s*(0.26-0.09*(i%3)),0.036,TIMBER)
	var wax := page+n*0.03+UP*0.11+s*0.18
	m.rail(wax-s*0.10,wax+s*0.10,0.054,0.18,MADDER)
	var mark := p+n*0.73+UP*0.075
	for i in range(-2,3):
		var slat := mark+n*i*0.26
		m.rail(slat-s*0.91,slat+s*0.91,0.25,0.045,OAK if i%2 else TIMBER)
	for side: int in [-1,1]:
		var line := mark+s*0.74*side+UP*0.05
		m.rail(line-n*0.55,line+n*0.55,0.12,0.01,LINEN if drop else BRASS)
	if drop:
		m.rail(mark-s*0.63+UP*0.05,mark+s*0.63+UP*0.05,0.15,0.01,LINEN)


func _features(h: Atlas.Building) -> void:
	super._features(h)
	var d := h.doors[0]
	var n := Vector3(d.normal.x,0,d.normal.y)
	var s := n.cross(UP)
	var p := _at(d.at)+n*0.45
	if h.id in ["B-002","B-005","B-064"]:
		_freight(p,n,s,h.id=="B-002")
	if h.id=="B-229":
		var hub := p+s*3.17+UP*1.78
		m.rail(hub-n*0.74,hub+n*0.41,0.37,0.42,TIMBER)
		for j in range(16):
			var spoke := UP.rotated(n,j*TAU/16)*1.62
			var edge := hub+spoke
			_spar(hub,edge,n,0.13,OAK)
			_spar(edge,hub+spoke.rotated(n,TAU/16),n,0.22,CHAR)
			m.rail(edge-n*0.28,edge+n*0.31,0.3,0.16,OAK)
	if h.district=="markt" or h.id in ["B-002","B-005","B-064","B-080"]:
		var hem := p+UP*2.61
		var colour := MOSS if h.district=="arm" else (MADDER if h.id.hash()%2 else WOAD)
		for i in range(-4,4):
			var a := hem+s*i*0.44-n*0.31
			var b := a+s*0.44
			var shift := n*1.26-UP*0.31
			var cotton := colour if i%2 else LINEN
			_panel(a,b,b+shift,a+shift,cotton)
			_plank(a+shift-UP*0.19,b+shift-UP*0.19,0.2,cotton)
		for j: int in [-1,1]:
			var edge := hem+s*j*1.68
			_spar(edge-UP*0.94-n*0.31,edge+n*0.91-UP*0.36,s,0.13)
	if h.id in ["B-161","B-163","B-164","B-176"]:
		for i in range(-3,4):
			_post(p+s*(2.5+i*0.20)+UP*0.76,0.04,1.61,IRON)
		m.rail(p+s*1.84+UP*1.57,p+s*3.16+UP*1.57,0.09,0.085,IRON)
