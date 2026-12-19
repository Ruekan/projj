extends Resource
## Local cell coordinates start at (0, 0). Only streets are unconditional refuges.

@export var id: String
@export var title: String
@export var level: int
@export_enum("street", "public", "work", "private", "secure") var zone: String
@export var size: Vector2i
@export var owner: String
@export var passages: PackedStringArray
