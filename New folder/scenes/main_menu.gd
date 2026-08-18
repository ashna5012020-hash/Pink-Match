extends Control

func _ready():
	# Wait one frame so the scene is fully ready
	await get_tree().process_frame
	
	var music = $MusicPlayer
	music.reparent(get_tree().root)
	
	if not music.playing:
		music.play()

func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_play_button_mouse_entered():
	var tween = create_tween()
	tween.tween_property($PlayButton, "scale", Vector2(1.08, 1.08), 0.1)

func _on_play_button_mouse_exited():
	var tween = create_tween()
	tween.tween_property($PlayButton, "scale", Vector2(1.0, 1.0), 0.1)
