class_name TrackSign
extends Area3D

@export var hint_text: String = "Fresh deer hoofprints — heading north toward the sunlit meadow"


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.context_hint_changed.emit(hint_text)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.context_hint_changed.emit("")
