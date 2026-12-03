extends Node
## Memória de vídeo de uma sala com Tiques, com o Tique 3D e com a reserva (Corda-Curta a 55%), na MESMA conta do robô
## (Performance.RENDER_TEXTURE_MEM_USED, que conta mipmaps sempre). A chave art_3d é mexida só em memória.
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/tique_memoria.tscn -- --art3d=1 --sala=casa_pesos_2

class QuietInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _ready() -> void:
	var art_3d: bool = true
	var room_id: String = "casa_pesos_2"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--art3d="):
			art_3d = argument.trim_prefix("--art3d=") == "1"
		elif argument.begins_with("--sala="):
			room_id = argument.trim_prefix("--sala=")
	var enemies: Dictionary = GameData._read("res://assets/data/combat_enemies.json")["enemies"]
	(enemies["tique"] as Dictionary)["art_3d"] = art_3d
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = QuietInput.new()
	room.room_id = room_id
	add_child(room)
	var counts: Dictionary = {}
	await get_tree().create_timer(1.0, true).timeout
	# Os Tiques chegam numa onda mais adiante: aqui nascem 6 de uma vez, como o enxame do jogo.
	var entry: Dictionary = enemies["tique"]
	for index: int in 6:
		var tique: Enemy = (load(str(entry["scene"])) as PackedScene).instantiate()
		tique.setup(&"tique", entry, 0.0)
		room.world.add_enemy(tique, Vector2(20.0 + float(index) * 0.5, 15.0))
	for second: int in 3:
		await get_tree().create_timer(1.0, true).timeout
		counts.clear()
		for enemy: Enemy in room.world.enemies:
			counts[str(enemy.enemy_id)] = int(counts.get(str(enemy.enemy_id), 0)) + 1
	var tique_atlas: bool = false
	for enemy: Enemy in room.world.enemies:
		if enemy.enemy_id == &"tique" and enemy._sprite != null:
			tique_atlas = not enemy._sprite._atlas.is_empty()
	print("[memoria] art_3d=%s sala=%s inimigos=%s tique_com_atlas=%s textura_na_gpu=%.2f MB" % [
			art_3d, room_id, str(counts), tique_atlas, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	get_tree().quit(0)
