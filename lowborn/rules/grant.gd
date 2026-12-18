extends Resource
## Permission templates only. Runtime checks will also require a valid shift or invitation.

@export_enum("visitor", "supplier", "worker", "resident", "custodian") var role: String
@export_enum("enter", "unlock", "use", "carry", "take") var action: String
@export var target: String
