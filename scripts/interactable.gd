class_name Interactable
extends Area3D
## Bagay na puwedeng gamitin ng player gamit ang E. Ang `night.gd` ang nagpapasya kung ano ang mangyayari.

@export var id := ""
@export var prompt := "Gamitin"
@export var enabled := true
## Ilang segundong hahawakan ang E (0 = isang pindot lang).
@export var hold_time := 0.0

signal used(who: Interactable)

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group("interactable")

func use() -> void:
	if enabled:
		used.emit(self)
