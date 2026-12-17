extends Resource
const Lettering := preload("res://data/lettering.gd")
## Reusable draw list in native pixels. No game state or simulation.

@export var code: String
@export var title: String
@export var size: Vector2i
@export var details: Dictionary
@export var textures: Array[Texture2D]
# Each layer is a texture index, origin, destination size and horizontal cell index.
@export var parts: Array


func render(frame: int = 0, direction: int = 0) -> Image:
	var result := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var layers := parts.duplicate()
	var facing := posmod(direction, 4)
	if code.begins_with("actions_") and facing == 2:
		layers.reverse()
	for part: Array in layers:
		var texture := textures[int(part[0])]
		var origin := Vector2i(part[1], part[2])
		var target := Vector2i(part[3], part[4])
		# A headless texture can share its backing image across render calls.
		var source := texture.get_image()
		if code.begins_with("actions_") and int(part[0]) != 0 and facing == 3:
			source = source.duplicate() as Image
		if source.get_format() != Image.FORMAT_RGBA8:
			source.convert(Image.FORMAT_RGBA8)
		if code.begins_with("actions_"):
			var sequence: Array = details.sequence
			var index := posmod(frame, sequence.size())
			var pose: Dictionary = details.poses[facing][index]
			if int(part[0]) == 0:
				source = source.get_region(Rect2i(Vector2i(sequence[index], facing) * target, target))
				for change: Array in details.patches[facing][index]:
					source.set_pixel(change[0], change[1], Color(change[2]))
			else:
				var grip: Array = pose.hands[1]
				if details.anchor == "load":
					grip = pose.load
					var sway: int = [-1, -1, 1, 1][index]
					origin = Vector2i(clampi(int(grip[0]) - 16, -5, 5) + sway, int(pose.y) - 16)
					if facing == 2:
						origin.y -= 4
				else:
					origin = Vector2i(grip[0], grip[1]) - Vector2i(21, 25)
					if facing == 3:
						source.flip_x()
						origin.x += 11
		elif texture.resource_path.contains("/doors/") or texture.resource_path.contains("/storage/"):
			source = source.get_region(Rect2i(Vector2i(posmod(frame, 3) * target.x, 0), target))
		if texture.resource_path.contains("/widgets/widgets_03"):
			source = _panel(source.get_region(Rect2i(0, 5, 32, 14)), target)
		elif texture.resource_path.contains("/widgets/widgets_01"):
			source = _panel(source, target)
		elif source.get_size() != target:
			source.resize(target.x, target.y, Image.INTERPOLATE_NEAREST)
		result.blend_rect(source, Rect2i(Vector2i.ZERO, target), origin)
		if code == "actions_01" and int(part[0]) == 1 and facing != 2:
			for side: int in [7, 22]:
				if (facing == 1 and side == 22) or (facing == 3 and side == 7):
					continue
				var palm := origin + Vector2i(side, 24)
				result.fill_rect(Rect2i(palm, Vector2i(4, 4)), Color("372331"))
				result.fill_rect(Rect2i(palm + Vector2i.ONE, Vector2i(2, 2)), Color("f6b271"))
	if code.begins_with("views_"):
		Lettering.decorate(result, int(code.right(2)), title)
	return result


static func _panel(source: Image, target: Vector2i) -> Image:
	# Preserve the bevel and corner rivets when expanding frames and buttons.
	var width := source.get_width()
	var height := source.get_height()
	var border := Vector2i(6, 5)
	var src_x := [0, border.x, width - border.x, width]
	var src_y := [0, border.y, height - border.y, height]
	var dst_x := [0, border.x, target.x - border.x, target.x]
	var dst_y := [0, border.y, target.y - border.y, target.y]
	var panel := Image.create_empty(target.x, target.y, false, Image.FORMAT_RGBA8)
	for j: int in range(3):
		for i: int in range(3):
			var start := Vector2i(src_x[i], src_y[j])
			var at := Vector2i(dst_x[i], dst_y[j])
			var patch := source.get_region(Rect2i(start, Vector2i(src_x[i + 1], src_y[j + 1]) - start))
			var extent := Vector2i(dst_x[i + 1], dst_y[j + 1]) - at
			patch.resize(extent.x, extent.y, Image.INTERPOLATE_NEAREST)
			panel.blit_rect(patch, Rect2i(Vector2i.ZERO, extent), at)
	return panel


func layout(viewport: Vector2i) -> Image:
	var panel := render()
	if not code.begins_with("views_"):
		return panel
	var available := viewport.max(size)
	var factor := mini(floori(float(available.x) / size.x), floori(float(available.y) / size.y))
	var scaled := size * factor
	var margin := available - scaled
	var at := Vector2i(margin.x >> 1, margin.y >> 1)
	if details.align == "bottom":
		at.y = margin.y
	elif details.align == "top":
		at.y = 0
	var result := Image.create_empty(available.x, available.y, false, Image.FORMAT_RGBA8)
	panel.resize(scaled.x, scaled.y, Image.INTERPOLATE_NEAREST)
	result.blit_rect(panel, Rect2i(Vector2i.ZERO, scaled), at)
	return result
