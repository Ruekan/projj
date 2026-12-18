extends RefCounted
## Outside distances in metres. Only the map converts interaction coordinates to pixels.
const EXTENT := Rect2(-85,-73,229,181)
const WEST := -47
const EAST := 82
const NORTH := -43
const SOUTH := 73
const GATE := 23.5
const TOWER_X := 2.92
const TOWER_Z := 3.89
const DECK := 3.6
const STAIR := 15.0
const WIDTH := 1.15
const RISE := 7.0
const OFFSETS := {
	"05.market":Vector2.ZERO, "05.lane":Vector2.ZERO,
	"street.rat":Vector2(-31,0), "street.trade":Vector2(30,0),
	"street.craft":Vector2(-12,-23), "street.north":Vector2(29,-24),
	"street.south":Vector2(30,25), "street.poor":Vector2(16,47),
	"street.shrine":Vector2(-28,26), "street.wall":Vector2(-46,0),
	"street.land":Vector2(89,0)
}
const SHIFTS := {
	"02":Vector2(-1,1),"03":Vector2(0,-2),"04":Vector2(1,0),
	"06":Vector2(0,-2),"08":Vector2(1,1),"09":Vector2(1,-2),
	"10":Vector2(1,0),"11":Vector2(0,-2),"12":Vector2(-1,-1),
	"13":Vector2(1,2),"14":Vector2(2,1),"15":Vector2(-3,0),
	"16":Vector2(-1,-2),"17":Vector2(1,2),"18":Vector2(-3,-1),
	"20":Vector2(1,1),"22":Vector2(-18,-24),
	"23":Vector2(-2,1),"24":Vector2(3,-4),"25":Vector2(4,1)
}
# Polylines are shared between the ground, map overview and route tests.
const LOOP := [[-57,22],[-58,-9],[-55,-24],[-58,-39],[-50,-52],[-14,-54],[15,-52],[51,-55],
	[84,-54],[94,-38],[92,-11],[89,4],[89,18],[90,23.5],[90,49],[95,70],[85,83],
	[46,86],[23,83],[-12,86],[-45,81],[-56,69],[-59,42],[-57,22]]
const TRACKS := [
	[4.2,[-85,24],[-58,22],[-47,23.5],[-15,23.5],[1,23.5],[15,23.5],[43,23.5],[64,22],[82,23.5],[92,23.5],[106,21],[114,17],[128,21],[144,26]],
	[3.0,[-38,-1],[-13,-1],[0,2],[14,2],[22,2],[31,0],[56,-2],[75,-2]],
	[2.6,[-40,-32],[-35,-22],[-21,-23],[5,-24],[32,-23],[52,-26],[73,-24]],
	[3.2,[-39,49],[-23,45],[-5,46],[10,47],[25,44],[37,44],[51,48],[69,47],[77,44]],
	[2.8,[-33,62],[-4,62],[12,64],[22,66],[38,65],[60,68],[75,65]],
	[2.9,[-25,-35],[-25,-15],[-24,-1],[-24,22],[-30,33],[-30,47],[-26,62]],
	[2.8,[-12,-31],[-12,-13],[-12,-1],[-7,6],[-6,21],[-12,30],[-12,46],[-6,61]],
	[3.2,[4,-35],[4,-23],[4,2],[4,19],[3,29],[2,46],[4,54],[12,64]],
	[3.4,[17,-36],[17,-24],[18,-9],[21,1],[22,16],[22,23],[19,31],[21,44],[14,54],[12,64]],
	[3.1,[32,-35],[32,-16],[31,0],[32,19],[31,29],[29,44],[30,65]],
	[2.5,[45,-34],[45,-4],[45,22],[46,39],[46,65]],
	[3.0,[59,-34],[59,-4],[59,19],[61,32],[60,50],[62,66]],
	[3.0,[74,-32],[76,-13],[76,12],[74,24],[76,45],[74,65]],
	[2.8,[-40,-34],[-41,0],[-41,23],[-40,47],[-33,62]],
	[2.1,[-38,3],[2,4],[32,3],[55,2],[75,3]],
	[2.0,[-32,30],[2,29],[25,30],[52,28],[75,30]],
	[2.2]+LOOP,
	[2.1,[90,0],[102,0],[114,-3],[134,0],[138,22],[128,44],[123,68],[95,70]],
	[2.2,[106,21],[106,1],[102,-14],[102,-32],[94,-38]],
	[2.1,[128,21],[124,10],[123,-19],[114,-30],[102,-32]],
	[2.1,[106,21],[105,32],[102,47],[110,62],[123,68]]
]
var pins: Dictionary[String,Vector2] = {}
var districts: Dictionary[String,String] = {}
var fences: Array[Rect2] = []
var signs: Array[Array] = []
var paths: Array[Vector4] = []
var widths: Array[float] = []
const FIELDS := [Rect2(95,30,8,14),Rect2(109,28,15,15),Rect2(109,46,13,9),
	Rect2(109,-25,11,15),Rect2(128,-19,10,12),Rect2(-39,53,10,6),
	Rect2(-19,51,13,7),Rect2(57,52,10,8),Rect2(7,-35,7,6)]
const BOARDS := [
	[5.7,25.9,"‹  Rathaus","Kirche  ↓"],[26.2,25.7,"Markt  ‹","Handel  ›"],
	[-25,21,"‹  Westtor","Rathaus  ›"],[3,0,"Bäcker  ↑","Speicher  ›"],
	[29,4,"Handwerk  ‹","Lager  ↑"],[62,25,"Osttor  ›","Wohnen  ↓"],
	[72,20,"‹  Brunnen","Mühle  ›"],[-14,43,"Obdach  ›","Markt  ↑"],
	[26,46,"Katen  ↓","Kirche  ‹"],[92,26,"Stadt  ‹","Hof  ↑"],
	[106,24,"Mühle  ›","Felder  ↓"],[13,-32,"Wehrgang  ↑","Markt  ↓"],
	[18,66,"Wehrgang  ↓","Markt  ↑"],[-55,26,"Stadt  ›","Wald  ↓"]
]


func _init() -> void:
	for route: Array in TRACKS:
		for j in range(2,route.size()):
			path(Vector2(route[j-1][0],route[j-1][1]),Vector2(route[j][0],route[j][1]),route[0])
	for row: Array in BOARDS:
		signs.append(row)
	_farms()


func path(a: Vector2, b: Vector2, width: float) -> void:
	paths.append(Vector4(a.x,a.y,b.x,b.y))
	widths.append(width)


func _farms() -> void:
	for r in FIELDS:
		for z: float in [r.position.y,r.end.y]:
			# Leave a gap for the farmer to enter each field.
			fences.append(Rect2(r.position.x,z,r.size.x*0.39,0.16))
			fences.append(Rect2(r.end.x-r.size.x*0.39,z,r.size.x*0.39,0.16))
		for x: float in [r.position.x,r.end.x]:
			fences.append(Rect2(x,r.position.y,0.16,r.size.y))
	for line: Rect2 in [Rect2(-20,31,5,0.16),Rect2(-2,34,0.16,7),Rect2(50,53,8,0.16),
			Rect2(34,-16,0.16,5),Rect2(69,32,5,0.16),Rect2(-37,34,5,0.16)]:
		fences.append(line)


func district(pos: Vector2) -> String:
	var p := pos/16.0
	if p.x<WEST-2 or p.x>EAST+2 or p.y<NORTH-2 or p.y>SOUTH+2:
		return "street.land"
	if minf(minf(p.x-WEST,EAST-p.x),minf(p.y-NORTH,SOUTH-p.y))<3:
		return "street.wall"
	if p.x>=0 and p.x<30 and p.y>=0 and p.y<28:
		return "05.lane" if pos.y<190 else "05.market"
	var best := INF
	var name := "05.market"
	for key in pins:
		var distance := p.distance_squared_to(pins[key])
		if distance<best:
			best = distance
			name = districts[key]
	return name


static func ramp(p: Vector2) -> float:
	if absf(p.x-STAIR)>0.88 or p.y<=NORTH or p.y>=SOUTH:
		return 0.0
	var depth := minf(p.y-NORTH,SOUTH-p.y)
	return clampf((RISE+WIDTH-depth)/RISE,0,1)


static func ring(p: Vector2) -> bool:
	var edge := minf(minf(p.x-WEST,EAST-p.x),minf(p.y-NORTH,SOUTH-p.y))
	return absf(edge)<=WIDTH


static func height(p: Vector2, elevated: bool) -> float:
	return DECK if elevated else ramp(p/16.0)*DECK


static func ground(p: Vector2) -> bool:
	var dx := minf(absf(p.x-WEST),absf(p.x-EAST))
	var dz := minf(absf(p.y-NORTH),absf(p.y-SOUTH))
	var outer := minf(absf(p.x-WEST+TOWER_X),absf(p.x-EAST-TOWER_X))
	if Vector2(outer,absf(p.y-GATE)-TOWER_Z).length_squared()<1.77*1.77:
		return false
	if dx<=1.55 and p.y>=NORTH-1.4 and p.y<=SOUTH+1.4:
		return absf(p.y-GATE)<2.06
	if dz<=1.5 and p.x>=WEST-1.55 and p.x<=EAST+1.55:
		return absf(p.x-STAIR)<=0.88 and p.y>NORTH+WIDTH and p.y<SOUTH-WIDTH
	if absf(p.x-STAIR)<1.53 and minf(p.y-NORTH,SOUTH-p.y)<RISE+WIDTH and p.y>NORTH and p.y<SOUTH:
		return absf(p.x-STAIR)<=0.88
	return true


static func step(from: Vector2, to: Vector2, elevated: bool) -> bool:
	if elevated:
		return ring(to) or (ramp(to)>0.95 and ground(to))
	if ring(to) and ramp(from)>0.95 and absf(to.x-STAIR)<=0.88:
		return true
	return ground(to)
