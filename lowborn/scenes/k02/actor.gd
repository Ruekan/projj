extends Node3D
## Jointed low-poly actor. Local +Z is forward, and the root is the collision footpoint.
const Look := preload("res://scenes/k02/appearance.gd")
const Tailor := preload("res://scenes/k02/tailor.gd")
const HIP := 0.88
const ANKLE := 0.13
const THIGH := 0.426
const SHIN := 0.407
const ELBOW := 0.293
const HAND := 0.268
const UP := Vector3.UP
var appearance := Look.new()
var rig: Node3D
var chest: Node3D
var head: Node3D
var cargo: MeshInstance3D
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var feet: Array[Node3D] = []
var arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var phase := 0.0
var clock := 0.0
var stride := 0.0
var sprint := 0.0
var crouch := 0.0
var lift := 0.0
var resting := 0.0
var moving := false
var heading := 0.0


func _joint(parent: Node3D, label: String) -> Node3D:
	var joint := Node3D.new()
	joint.name = label
	parent.add_child(joint)
	return joint


func dress(outfit: Look) -> void:
	if rig and appearance.parts == outfit.parts:
		return
	appearance.parts.assign(outfit.parts)
	if rig:
		rig.free()
	for set_of_joints: Array in [thighs,shins,feet,arms,forearms]:
		set_of_joints.clear()
	var maker := Tailor.new(appearance)
	rig = _joint(self,"Rig")
	rig.scale = appearance.build_scale()
	chest = _joint(rig,"Torso")
	head = _joint(chest,"Head")
	maker.torso(chest)
	maker.head(head)
	for side: String in ["Left","Right"]:
		var thigh := _joint(rig,side+"Thigh")
		var shin := _joint(rig,side+"Shin")
		var foot := _joint(rig,side+"Foot")
		maker.leg(thigh,shin,foot)
		thighs.append(thigh)
		shins.append(shin)
		feet.append(foot)
		var upper := _joint(chest,side+"Arm")
		var fore := _joint(chest,side+"Forearm")
		maker.arm(upper,fore)
		arms.append(upper)
		forearms.append(fore)
	cargo = maker.iron(chest)
	cargo.visible = false
	_pose()


func reset_motion(direction: Vector2, bearing_load: bool = false) -> void:
	heading = atan2(direction.x,direction.y)
	rotation.y = heading
	phase = 0.0
	stride = 0.0
	sprint = 0.0
	crouch = 0.0
	moving = false
	lift = float(bearing_load)
	cargo.visible = bearing_load
	_pose()


func set_load(loaded: bool) -> void:
	if cargo.visible != loaded:
		cargo.visible = loaded
		# Interactions can finish while the simulation is paused.
		lift = float(loaded)
		_pose()


# Advance only with real displacement. Held keys at a wall must not cycle feet.
func advance(dt: float, travel: Vector2, direction: Vector2, quiet: bool, running: bool,
		loaded: bool, asleep: bool = false) -> void:
	if dt <= 0.0:
		return
	clock += dt
	var distance := travel.length()
	moving = distance > 0.00001
	if direction.length_squared() > 0.00001:
		heading = atan2(direction.x,direction.y)
	rotation.y = rotate_toward(rotation.y,heading,dt*15.0)
	var was_moving := stride
	stride = move_toward(stride,float(moving),dt*9.0)
	sprint = move_toward(sprint,float(running and moving and not quiet),dt*6.0)
	crouch = move_toward(crouch,float(quiet),dt*5.2)
	resting = move_toward(resting,float(asleep),dt*3.0)
	lift = move_toward(lift,float(loaded),dt*7.0)
	cargo.visible = loaded
	if moving:
		if was_moving == 0:
			phase = 0.0
		phase = fposmod(phase+distance/(_cycle()*rig.scale.z),1.0)
	_pose()


func _cycle() -> float:
	return (1.84+0.74*sprint-0.58*crouch)*(1.0-0.14*lift)


# Analytic two-link solution. The pole specifies the knee/elbow bend direction.
func _solve(a: Node3D,b: Node3D,start: Vector3,end: Vector3,pole: Vector3,l1: float,l2: float) -> void:
	var axis := start.direction_to(end)
	var reach := clampf(start.distance_to(end),absf(l1-l2)+0.0001,l1+l2-0.0001)
	var along := (reach*reach+l1*l1-l2*l2)/(2.0*reach)
	var normal := pole.slide(axis).normalized()
	var joint := start + axis*along + normal*sqrt(maxf(0,l1*l1-along*along))
	a.transform = Transform3D(Basis(Quaternion(Vector3.DOWN,start.direction_to(joint))),start)
	b.transform = Transform3D(Basis(Quaternion(Vector3.DOWN,joint.direction_to(start+axis*reach))),joint)


func _step(i: int,side: float,hips: Vector3) -> void:
	var t := fposmod(phase+i*0.5,1.0)
	var contact := 0.48-0.15*sprint+0.08*crouch
	var swing := clampf((t-contact)/(1.0-contact),0.0,1.0)
	var forward := _cycle()*(contact*0.5-minf(t,contact)+contact*smoothstep(0,1,swing))
	var rise := sin(PI*swing)
	var heel := (0.157+0.18*sprint-0.047*crouch)*rise
	forward -= sprint*0.18*rise
	var ankle := Vector3(side*(0.15+0.029*crouch),ANKLE+stride*heel,
			lerpf(side*0.068,forward,stride))
	var start := hips+Vector3(side*0.129,0,side*0.03*stride*cos(phase*TAU))
	# Keep joints connected at full extension. Only adjust the airborne foot or step length.
	var reach := THIGH+SHIN-0.0005
	var span := sqrt(maxf(0.0,reach*reach-pow(start.y-ankle.y,2)-pow(start.x-ankle.x,2)))
	ankle.z = clampf(ankle.z,start.z-span,start.z+span)
	feet[i].transform = Transform3D(Basis(UP,side*0.135)*
			Basis(Vector3.RIGHT,stride*rise*(0.38+0.54*sprint)*cos(swing*PI)),ankle)
	_solve(thighs[i],shins[i],start,ankle,Vector3(side*0.14,0,1),THIGH,SHIN)


func _reach(i: int,side: float,swing: float) -> void:
	var shoulder := Vector3(0.289*side,0.519,0.007)
	var arm_wave := cos((phase+0.02)*TAU)*side*stride
	var bend := sprint*0.83+crouch*0.46
	var angle := -0.08 + arm_wave*(0.58+0.38*sprint) - 0.26*bend
	var elbow := Vector3(0.082*side,-cos(angle)*0.28,sin(angle)*0.28)
	var fore := angle+0.39+0.97*bend
	var free := shoulder+elbow+Vector3(0.026*side,-cos(fore)*0.254,sin(fore)*0.254)
	free += Vector3(side*0.028*absf(swing),0.03*crouch,0.096*crouch)
	var grip := cargo.transform * Vector3(side*0.397,-0.085,0.014)
	var target := free.lerp(grip,lift)
	_solve(arms[i],forearms[i],shoulder,target,Vector3(side*0.41,-0.72,-1),ELBOW,HAND)


func _pose() -> void:
	var wave := sin(phase*TAU)*stride
	var breath := sin(clock*2.85)
	var bob := -cos((phase-0.06)*TAU*2.0)*stride*(0.026+sprint*0.031)
	var hips := Vector3(0.036*wave,HIP-0.223*crouch-0.032*lift-0.033*stride+bob,-0.108*crouch)
	var lean := 0.04+0.08*stride+0.18*sprint+0.41*crouch-0.047*lift+0.27*resting
	chest.position = hips
	chest.rotation = Vector3(lean+0.009*breath,-wave*(0.113+0.081*sprint)*(1-0.7*lift),wave*0.043)
	head.position = Vector3(0,0.91+0.009*breath,0.032)
	head.rotation = Vector3(-0.77*lean+0.014*breath+0.47*resting,
			0.095*wave+sin(clock*1.09)*0.045*(1-stride),-0.03*wave)
	cargo.position = Vector3(0,0.36+0.017*breath,0.433)
	cargo.rotation.x = -lean*0.7
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		_step(i,side,hips)
		_reach(i,side,wave)
