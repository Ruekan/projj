extends Resource
## One independently verifiable building with its adjacent street access.

const Room := preload("res://rules/room.gd")
const Passage := preload("res://rules/passage.gd")
const Grant := preload("res://rules/grant.gd")
const Station := preload("res://rules/station.gd")

@export var id: String
@export var owners: PackedStringArray
@export var rooms: Array[Room]
@export var passages: Array[Passage]
@export var stations: Array[Station]
@export var grants: Array[Grant]
