extends Resource
## One definition for both sides. Anchors are arrival cells inside each room.

@export var id: String
## Weltanker der F6-Raumprobe, leer für innere Übergänge und P04.3.
@export var entrance: String
@export_enum("door", "stairs", "open") var kind: String
@export var a: String
@export var b: String
@export var anchor_a := Vector2i(-1, -1)
@export var anchor_b := Vector2i(-1, -1)
@export_range(0, 3) var lock_level: int
@export var lock_group: String
## Guaranteed egress even without a key or permission, independent of opening hours.
@export var free_from_a: bool
@export var free_from_b: bool
