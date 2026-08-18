extends Node2D

@export_subgroup("Properties")
@export var width: int = 7
@export var height: int = 8
@export var offset: int = 68

@export_subgroup("Scenes")
@export var tile_scene: PackedScene
@export var sparkles_scene: PackedScene

@export_subgroup("Tiles")
@export var textures: Array[Texture2D]

@export_subgroup("Cursors")
@export var open_hand_cursor: Texture2D
@export var closed_hand_cursor: Texture2D

@onready var container = $Board
@onready var score_label: Label = $UI/ScoreLabel
@onready var time_label: Label = $UI/TimeLabel

@onready var combo_label: Label = $UI/ComboLabel
# State
var grid = []
var first_touch = Vector2i(-1, -1)
var is_swapping = false
var combo_count: int = 0
var score: int = 0
var time_left: float = 60.0

func create_colored_squares() -> Array[Texture2D]:
	var colors = [
		Color.RED,
		Color.GREEN,
		Color.BLUE,
		Color.YELLOW,
		Color.PURPLE,
		Color.ORANGE
	]
	
	var new_textures: Array[Texture2D] = []
	
	for color in colors:
		var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
		
		# Darker border color
		var border_color = color.darkened(0.25)
		img.fill(border_color)
		
		# Lighter inner square (gives a soft 3D look)
		var inner_color = color.lightened(0.15)
		for x in range(12, 116):
			for y in range(12, 116):
				img.set_pixel(x, y, inner_color)
		
		var tex = ImageTexture.create_from_image(img)
		new_textures.append(tex)
	
	return new_textures

func _ready():
	textures = create_colored_squares()
	set_cursor(open_hand_cursor)
	randomize()
	setup_grid_array()
	process_board_state()
	center_grid_on_screen()
	get_viewport().size_changed.connect(center_grid_on_screen)
	update_ui()

func _process(delta):
	if time_left <= 0:
		return                    # already finished
	
	time_left -= delta
	update_ui()
	
	if time_left <= 0:
		time_left = 0
		update_ui()
		GameData.final_score = score
		get_tree().change_scene_to_file("res://scenes/game_over.tscn")
			
func update_ui():
	score_label.text = "Score: " + str(score)
	time_label.text = "Time: " + str(ceil(time_left))
	
	# Make the timer blink when under 10 seconds
	if time_left <= 10.0 and time_left > 0:
		time_label.modulate = Color(1, 0.3, 0.3) if int(time_left * 2) % 2 == 0 else Color.WHITE
	else:
		time_label.modulate = Color.WHITE

func center_grid_on_screen():
	container.position = get_viewport_rect().size / 2.0 - Vector2(width - 1, height - 1) * offset / 2.0

func setup_grid_array():
	grid = []
	for x in width:
		grid.append([])
		grid[x].resize(height)
		grid[x].fill(null)
	
	for x in width:
		for y in height:
			spawn_at(x, y)

func spawn_at(x, y):
	var created_piece = tile_scene.instantiate()
	var random_index = randi_range(0, textures.size() - 1)
	container.add_child(created_piece)
	created_piece.set_tile_type(str(random_index), textures[random_index])
	created_piece.tile_pressed.connect(_on_tile_pressed)
	created_piece.grid_position = Vector2i(x, y)
	created_piece.position = grid_to_pixel(x, y)
	grid[x][y] = created_piece

func _on_tile_pressed(grid_position: Vector2i):
	if not is_swapping:
		first_touch = grid_position
		set_cursor(closed_hand_cursor)

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if first_touch != Vector2i(-1, -1):
				var local_mouse_pos = container.get_local_mouse_position()
				calculate_swipe(local_mouse_pos)

func calculate_swipe(final_pos: Vector2):
	var difference = final_pos - grid_to_pixel(first_touch.x, first_touch.y)
	if difference.length() > 32:
		var other_touch = first_touch
		if abs(difference.x) > abs(difference.y):
			other_touch.x += 1 if difference.x > 0 else -1
		else:
			other_touch.y += 1 if difference.y > 0 else -1
		
		if is_within_grid(other_touch):
			handle_swap_logic(first_touch, other_touch)
			Audio.play("res://sounds/tile-swap.ogg", false, randf_range(0.8, 1.2), 0.3)
		
		set_cursor(open_hand_cursor)
		first_touch = Vector2i(-1, -1)

func handle_swap_logic(pos_a: Vector2i, pos_b: Vector2i):
	is_swapping = true
	swap_pieces(pos_a, pos_b)
	await get_tree().create_timer(0.3).timeout
	
	if find_matches().size() > 0:
		process_board_state()
	else:
		swap_pieces(pos_a, pos_b)
		Audio.play("res://sounds/tile-swap.ogg", false, 2, 0.3)
		await get_tree().create_timer(0.3).timeout
		is_swapping = false

func swap_pieces(a: Vector2i, b: Vector2i):
	var piece_a = grid[a.x][a.y]
	var piece_b = grid[b.x][b.y]
	
	if piece_a and piece_b:
		grid[a.x][a.y] = piece_b
		grid[b.x][b.y] = piece_a
		piece_a.grid_position = b
		piece_b.grid_position = a
		piece_a.move_to(grid_to_pixel(b.x, b.y), false)
		piece_b.move_to(grid_to_pixel(a.x, a.y), false)

func find_matches() -> Array:
	var matched_dict = {}
	
	for y in height:
		for x in range(width - 2):
			var p1 = grid[x][y]
			var p2 = grid[x+1][y]
			var p3 = grid[x+2][y]
			if p1 and p2 and p3 and p1.type == p2.type and p1.type == p3.type:
				for p in [p1, p2, p3]:
					matched_dict[p] = true
	
	for x in width:
		for y in range(height - 2):
			var p1 = grid[x][y]
			var p2 = grid[x][y+1]
			var p3 = grid[x][y+2]
			if p1 and p2 and p3 and p1.type == p2.type and p1.type == p3.type:
				for p in [p1, p2, p3]:
					matched_dict[p] = true
	
	return matched_dict.keys()

func process_board_state():
	combo_count = 0
	var matches = find_matches()
	
	while matches.size() > 0:
		combo_count += 1
		show_combo_text(combo_count)
		shake(6.0 + combo_count * 2.0)   # stronger shake on bigger combos
		Audio.play("res://sounds/tile-match.ogg", true, 1.0 + (combo_count * 0.1))
		
		# Add score here
		score += matches.size() * 10 * combo_count
		update_ui()
		
		for piece in matches:
			var effect = sparkles_scene.instantiate()
			effect.position = piece.position
			container.add_child(effect)
			
			grid[piece.grid_position.x][piece.grid_position.y] = null
			var tween = piece.create_tween()
			tween.tween_property(piece, "scale", Vector2.ZERO, 0.2)
			tween.finished.connect(piece.queue_free)
		
		await get_tree().create_timer(0.3).timeout
		await collapse_columns()
		await refill_board()
		matches = find_matches()
	
	is_swapping = false

func collapse_columns():
	for x in width:
		for y in range(height - 1, -1, -1):
			if grid[x][y] == null:
				for k in range(y - 1, -1, -1):
					if grid[x][k] != null:
						grid[x][y] = grid[x][k]
						grid[x][k] = null
						grid[x][y].grid_position = Vector2i(x, y)
						grid[x][y].move_to(grid_to_pixel(x, y))
						break
	await get_tree().create_timer(0.3).timeout

func refill_board():
	for x in width:
		for y in height:
			if grid[x][y] == null:
				spawn_at(x, y)
				grid[x][y].position.y -= offset * 2
				grid[x][y].move_to(grid_to_pixel(x, y))
	await get_tree().create_timer(0.3).timeout

func grid_to_pixel(column: int, row: int) -> Vector2:
	return Vector2(offset * column, offset * row)

func is_within_grid(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height

func set_cursor(cursor_texture: Texture2D):
	Input.set_custom_mouse_cursor(cursor_texture, Input.CURSOR_ARROW, Vector2(16, 16))

func show_combo_text(combo: int):
	if combo <= 1:
		return
	
	var messages = {
		2: "Noicee!",
		3: "Great!",
		4: "Demmm!",
		5: "Incredible!",
		6: "Unbelievable!"
	}
	
	var message = messages.get(combo, "WAOO!")
	combo_label.text = message
	combo_label.visible = true
	combo_label.modulate.a = 1.0
	combo_label.scale = Vector2(0.5, 0.5)
	
	var tween = create_tween()
	tween.tween_property(combo_label, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_property(combo_label, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_interval(0.6)
	tween.tween_property(combo_label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func(): combo_label.visible = false)

func shake(intensity: float = 8.0, duration: float = 0.25):
	var original_pos = container.position
	var tween = create_tween()
	
	for i in range(8):
		var offset = Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		tween.tween_property(container, "position", original_pos + offset, duration / 8.0)
	
	# Return to original position and re-center just in case
	tween.tween_property(container, "position", original_pos, 0.05)
	tween.tween_callback(center_grid_on_screen)
