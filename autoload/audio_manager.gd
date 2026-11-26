extends Node
## Central audio hub. Pooled SFX players plus one music player.
## Missing files are tolerated so the game runs before audio is authored.

const AUDIO_DIR := "res://assets/generated/audio/"
const SFX_POOL_SIZE := 16
const SFX_NAMES := [
	"shoot", "reload", "zombie_growl", "zombie_death",
	"player_hurt", "wave_start", "purchase", "game_over",
]

var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _music_player: AudioStreamPlayer

func _ready() -> void:
	_load_streams()
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.volume_db = -12.0
	add_child(_music_player)


func _load_streams() -> void:
	for sfx_name in SFX_NAMES:
		_streams[sfx_name] = _find_stream(sfx_name)
	_streams["ambience"] = _find_stream("ambience")


func _find_stream(base: String) -> AudioStream:
	for ext in [".wav", ".ogg", ".mp3"]:
		var path: String = AUDIO_DIR + base + ext
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Play a one-shot effect on the first free channel.
func play_sfx(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


func play_music(sound: String = "ambience") -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	if _music_player.playing and _music_player.stream == stream:
		return
	_music_player.stream = stream
	_music_player.play()


func stop_music() -> void:
	_music_player.stop()