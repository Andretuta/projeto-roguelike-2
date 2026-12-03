class_name JamSave
extends RefCounted
## O que o jam guarda entre visitas: quantas vezes o herói morreu, quantas vezes
## chegou ao fim e se o som está mudo. Um arquivo pequeno em user:// (no navegador,
## o Godot guarda user:// no armazenamento do site, IndexedDB). Se não der para
## gravar, tudo vale só nesta sessão, sem erro na tela.
##
## Dia mostrado = start_day + mortes × day_per_death (assets/data/jam.json).
## Misericórdia escondida: o herói leva dano × (1 − mercy_per_death × min(mortes,
## mercy_max_deaths)); nunca aparece na tela.
##
## Robô e testes: persist = false (ou o argumento --sem-salvar depois de "--")
## deixa tudo só na memória e não mexe no arquivo de quem joga nesta máquina.

const NO_SAVE_ARG: String = "--sem-salvar"
const SECTION: String = "jam"

## Falso: nada vai para o disco (robô, testes).
static var persist: bool = true
## Arquivo; os testes trocam por um de teste.
static var path: String = ""

static var _loaded: bool = false
static var _deaths: int = 0
static var _wins: int = 0
static var _muted: bool = false


## Mortes guardadas.
static func deaths() -> int:
	_ensure_loaded()
	return _deaths


## Vezes que o herói chegou ao fim (a tela "Continua.").
static func wins() -> int:
	_ensure_loaded()
	return _wins


## O dia de agora: começa em 4.381 e sobe 1 a cada morte.
static func day() -> int:
	var cfg: Dictionary = GameData.jam()
	return int(GameData.num(cfg, "start_day", 4381.0)) + deaths() * int(GameData.num(cfg, "day_per_death", 1.0))


## Multiplicador do dano que o herói leva agora (1,00 · 0,93 · 0,86 · 0,79).
static func mercy_scale() -> float:
	return mercy_scale_for(deaths())


## A conta da misericórdia para um número de mortes.
static func mercy_scale_for(death_count: int) -> float:
	var cfg: Dictionary = GameData.jam()
	var per: float = GameData.num(cfg, "mercy_per_death", 0.07)
	var cap: int = int(GameData.num(cfg, "mercy_max_deaths", 3.0))
	return 1.0 - per * float(clampi(death_count, 0, cap))


## Mais uma morte: sobe o dia e grava. Devolve o total de mortes.
static func add_death() -> int:
	_ensure_loaded()
	_deaths += 1
	_save()
	return _deaths


## Mais uma chegada ao fim; grava. Vencer não mexe no dia.
static func add_win() -> int:
	_ensure_loaded()
	_wins += 1
	_save()
	return _wins


static func muted() -> bool:
	_ensure_loaded()
	return _muted


static func set_muted(value: bool) -> void:
	_ensure_loaded()
	_muted = value
	_save()


## A chave da fala do Relojoeiro na tela de morte (design/narrativa.md, tabela de
## textos do jam): por mortes; morrer para o Vigia vale por cima das falas por
## mortes; depois de já ter vencido, vale por cima de todas.
static func death_line_key(death_count: int, win_count: int, by_boss: bool = false) -> String:
	var cfg: Dictionary = GameData.jam()
	if win_count > 0:
		return str(cfg.get("death_line_after_win", "hist.morte.depois"))
	if by_boss:
		return str(cfg.get("death_line_boss", "hist.morte.vigia"))
	var key: String = ""
	var lines: Array = cfg.get("death_lines", [])
	for value: Variant in lines:
		var line: Dictionary = value
		if death_count >= int(GameData.num(line, "from", 1.0)):
			key = str(line.get("key", ""))
	return key


## Esquece o que está na memória e lê de novo (testes). Não se chama reload():
## JamSave.reload() chamaria o Script.reload() da Godot, que zera persist e path.
static func read_again() -> void:
	_loaded = false
	_deaths = 0
	_wins = 0
	_muted = false
	_ensure_loaded()


static func _file() -> String:
	if path != "":
		return path
	return str(GameData.jam().get("save_file", "user://timerush.cfg"))


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if OS.get_cmdline_user_args().has(NO_SAVE_ARG):
		persist = false
	if not persist or not FileAccess.file_exists(_file()):
		return
	var file: ConfigFile = ConfigFile.new()
	if file.load(_file()) != OK:
		return
	var cfg: Dictionary = GameData.jam()
	_deaths = maxi(0, int(file.get_value(SECTION, str(cfg.get("save_key", "timerush_mortes")), 0)))
	_wins = maxi(0, int(file.get_value(SECTION, str(cfg.get("wins_key", "timerush_vitorias")), 0)))
	_muted = bool(file.get_value(SECTION, str(cfg.get("muted_key", "som_mudo")), false))


static func _save() -> void:
	if not persist:
		return
	var cfg: Dictionary = GameData.jam()
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, str(cfg.get("save_key", "timerush_mortes")), _deaths)
	file.set_value(SECTION, str(cfg.get("wins_key", "timerush_vitorias")), _wins)
	file.set_value(SECTION, str(cfg.get("muted_key", "som_mudo")), _muted)
	file.save(_file())  # erro: fica só na sessão
