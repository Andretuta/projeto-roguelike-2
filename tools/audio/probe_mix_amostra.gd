extends SceneTree
## Sonda: refaz no desktop o que AudioDriverWeb::register_sample faz para registrar uma amostra
## (instanciar o playback, start(), mix(frames, 1.0, mix_rate * length)) e mede o pico do resultado,
## para comparar com o pico do arquivo (python, wave). Rodar: -s <este arquivo> (headless).

const FILES: Array[String] = [
	"res://assets/audio/sfx/sfx_heroi_acerto_01.wav",
	"res://assets/audio/sfx/sfx_heroi_acerto_02.wav",
	"res://assets/audio/sfx/sfx_heroi_acerto_03.wav",
	"res://assets/audio/sfx/sfx_ui_comecar.wav",
]


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var rate: float = AudioServer.get_mix_rate()
	print("SONDA mix_rate do servidor: %.0f Hz" % rate)
	for path: String in FILES:
		var stream: AudioStreamWAV = load(path) as AudioStreamWAV
		if stream == null:
			print("SONDA %s: não carregou" % path)
			continue
		var length: float = stream.get_length()
		var frames_total: int = int(rate * length)
		var playback: AudioStreamPlayback = stream.instantiate_playback()
		playback.start()
		var frames: PackedVector2Array = playback.mix_audio(1.0, frames_total)
		var peak_l: float = 0.0
		var peak_r: float = 0.0
		var sum_sq_l: float = 0.0
		for frame: Vector2 in frames:
			peak_l = maxf(peak_l, absf(frame.x))
			peak_r = maxf(peak_r, absf(frame.y))
			sum_sq_l += frame.x * frame.x
		var rms: float = sqrt(sum_sq_l / maxf(1.0, float(frames.size())))
		print("SONDA %s formato=%d estereo=%s taxa_arquivo=%d dur=%.3f s quadros=%d (pedidos %d) pico_L=%.4f pico_R=%.4f rms_L=%.4f" % [
				path.get_file(), stream.format, stream.stereo, stream.mix_rate, length, frames.size(), frames_total,
				peak_l, peak_r, rms])
	quit()
