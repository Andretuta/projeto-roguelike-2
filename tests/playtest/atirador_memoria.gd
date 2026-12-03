extends Node
## Memória de vídeo de uma sala com Atiradores (casa_pesos_3, a que mais os tem), na MESMA conta do robô
## (Performance.RENDER_TEXTURE_MEM_USED, que conta mipmaps sempre). Roda uma vez por processo: antes × depois do atlas v6.
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_memoria.tscn -- --sala=casa_pesos_3 --rotulo=antes

class QuietInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _ready() -> void:
	var room_id: String = "casa_pesos_3"
	var label: String = "?"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--sala="):
			room_id = argument.trim_prefix("--sala=")
		elif argument.begins_with("--rotulo="):
			label = argument.trim_prefix("--rotulo=")
	var enemies: Dictionary = GameData._read("res://assets/data/combat_enemies.json")["enemies"]
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = QuietInput.new()
	room.room_id = room_id
	add_child(room)
	await get_tree().create_timer(1.0, true).timeout
	# Garante 4 Atiradores na sala (a onda deles pode vir mais adiante).
	var entry: Dictionary = enemies["atirador_ponteiros"]
	for index: int in 4:
		var shooter: Enemy = (load(str(entry["scene"])) as PackedScene).instantiate()
		shooter.setup(&"atirador_ponteiros", entry, 0.0)
		room.world.add_enemy(shooter, Vector2(14.0 + float(index) * 0.7, 10.0))
	var counts: Dictionary = {}
	for second: int in 3:
		await get_tree().create_timer(1.0, true).timeout
		counts.clear()
		for enemy: Enemy in room.world.enemies:
			counts[str(enemy.enemy_id)] = int(counts.get(str(enemy.enemy_id), 0)) + 1
	var with_atlas: bool = false
	for enemy: Enemy in room.world.enemies:
		if enemy.enemy_id == &"atirador_ponteiros" and enemy._sprite != null:
			with_atlas = not enemy._sprite._atlas.is_empty()
	var atlas: Dictionary = ActorSprite._atlas_of("atirador")
	var size: Vector2 = atlas.get("size", Vector2.ZERO)
	print("[memoria] %s sala=%s inimigos=%s atirador_com_atlas=%s atlas=%dx%d textura_na_gpu=%.2f MB" % [
			label, room_id, str(counts), with_atlas, int(size.x), int(size.y),
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	get_tree().quit(0)
