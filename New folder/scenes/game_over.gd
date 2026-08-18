extends Control

@onready var final_score_label: Label = $FinalScoreLabel
@onready var play_again_button: Button = $PlayAgainButton

func _ready():
	final_score_label.text = "Final Score: " + str(GameData.final_score)
	
	# Make sure the button scales from its center
	play_again_button.pivot_offset = play_again_button.size / 2

func _on_play_again_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_play_again_button_mouse_entered() -> void:
	var tween = create_tween()
	tween.tween_property(play_again_button, "scale", Vector2(1.08, 1.08), 0.1)

func _on_play_again_button_mouse_exited() -> void:
	var tween = create_tween()
	tween.tween_property(play_again_button, "scale", Vector2(1.0, 1.0), 0.1)
