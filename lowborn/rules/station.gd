extends Resource
## Static interaction point. No inventory or current holder belongs in this definition.

@export var id: String
@export var room: String
@export var owner: String
@export_enum("storage", "workbench", "counter") var kind: String
