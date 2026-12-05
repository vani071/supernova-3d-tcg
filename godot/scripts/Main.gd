extends Node
## Main scene coordinator wiring CosmicArena3D and GameHUD.

@onready var arena: CosmicArena3D = $CosmicArena3D
@onready var hud: GameHUD = $UILayer/GameHUD


func _ready() -> void:
	hud.bind_arena(arena)
