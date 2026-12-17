extends SceneTree

const SIZES: Dictionary = {
	"courtyard_test": Vector2i(248, 168),
	"traveller": Vector2i(24, 32),
	"smith": Vector2i(24, 32),
	"walk": Vector2i(384, 32),
	"house": Vector2i(128, 128),
	"oak": Vector2i(72, 88),
	"well": Vector2i(48, 52),
	"chest": Vector2i(24, 20),
	"bread": Vector2i(16, 16),
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var failures: int = 0
	for key: String in SIZES:
		var texture: Texture2D = load("res://assets/a01/%s.png" % key) as Texture2D
		if texture == null or Vector2i(texture.get_size()) != SIZES[key]:
			push_error(key + " fehlt oder hat falsche Maße")
			failures += 1
			continue
		var img: Image = texture.get_image()
		if img == null or img.get_used_rect().size == Vector2i.ZERO or (key != "courtyard_test" and img.get_pixel(0, 0).a > 0.0):
			push_error(key + " Alpha oder Inhalt fehlerhaft")
			failures += 1
	var scene: PackedScene = load("res://scenes/a01.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var root_node: Node = scene.instantiate()
	root.add_child(root_node)
	var sprite: Sprite2D = root_node.get_node("Walker/Walk") as Sprite2D
	var standing: Sprite2D = root_node.get_node("Walker/Traveller") as Sprite2D
	var player: AnimationPlayer = root_node.get_node("AnimationPlayer") as AnimationPlayer
	if sprite == null or sprite.hframes != 16 or player == null or not player.has_animation("walk"):
		failures += 1
	else:
		player.play("walk")
		player.advance(0.0)
		if not standing.visible or sprite.visible:
			failures += 1
		var sequence: Array[int] = [0,1,2,3,4,5,6,7,4,5,6,7,8,9,10,11,12,13,14,15,12,13,14,15]
		for i: int in range(sequence.size()):
			player.seek(0.91 + 0.14 * i, true)
			if sprite.frame != sequence[i] or not sprite.visible or standing.visible:
				push_error("Laufbild %d falsch" % i)
				failures += 1
		player.advance(0.14)
		if not standing.visible or sprite.visible:
			failures += 1
	root_node.free()
	print("A01 Fehler ", failures)
	quit(0 if failures == 0 else 1)
