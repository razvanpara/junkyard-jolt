extends Node
## Autoload. Plays pooled one-shot sounds and crossfades music.

const POOL_SIZE := 14
## The same sound is not retriggered faster than this, so crowds don't turn into noise.
const MIN_REPEAT_SECONDS := 0.045
const MUSIC_FADE_SECONDS := 0.5
const SILENT_DB := -50.0
const PAUSED_MUSIC_DB := -12.0

const SFX_DIR := "res://assets/audio/sfx/"
## name: [volume in dB, random pitch spread]
const SOUNDS := {
	"bolt_collect": [-7.0, 0.0],
	"combo_bonus": [-10.0, 0.0],
	"shockwave": [-3.0, 0.05],
	"wave_ready": [-20.0, 0.0],
	"enemy_hit": [-10.0, 0.18],
	"enemy_crush": [-7.0, 0.12],
	"enemy_spawn": [-19.0, 0.2],
	"player_hurt": [-3.0, 0.05],
	"exit_open": [-7.0, 0.0],
	"victory": [-4.0, 0.0],
	"defeat": [-5.0, 0.0],
	"explosion": [-3.0, 0.1],
	"power_up": [-7.0, 0.0],
	"boss_roar": [-4.0, 0.06],
	"steal": [-10.0, 0.05],
	"star": [-9.0, 0.0],
	"dash": [-9.0, 0.08],
	"spit": [-12.0, 0.1],
	"warp": [-9.0, 0.05],
	"sizzle": [-8.0, 0.1],
	"time_tick": [-8.0, 0.0],
	"ui_hover": [-16.0, 0.05],
	"ui_click": [-9.0, 0.03],
}
const MUSIC_FILES := {
	"menu": "res://assets/audio/music/menu_loop.mp3",
	"game": "res://assets/audio/music/game_loop.ogg",
}

var _music: Dictionary[String, AudioStream] = {}
var _streams: Dictionary[String, AudioStream] = {}
var _last_played: Dictionary[String, int] = {}
var _pool: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music_player: AudioStreamPlayer
var _music_name := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: String in SOUNDS:
		_streams[sound] = load(SFX_DIR + sound + ".wav")
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_pool.append(player)
	for track: String in MUSIC_FILES:
		_music[track] = load(MUSIC_FILES[track])
		_music[track].set("loop", true)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	add_child(_music_player)
	SaveData.settings_changed.connect(_apply_volumes)
	_apply_volumes()


func play(sound: String, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_played.get(sound, -1000) < MIN_REPEAT_SECONDS * 1000.0:
		return
	_last_played[sound] = now
	var player := _pool[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = _streams[sound]
	player.volume_db = SOUNDS[sound][0]
	player.pitch_scale = pitch * (1.0 + randf_range(-1.0, 1.0) * float(SOUNDS[sound][1]))
	player.play()


func play_music(track: String) -> void:
	set_music_urgency(1.0)
	if track == _music_name:
		_fade_music(0.0)
		return
	_music_name = track
	_fade_music(SILENT_DB)
	_music_tween.tween_callback(func() -> void:
		_music_player.stream = _music[track]
		_music_player.play())
	_music_tween.tween_property(_music_player, "volume_db", 0.0, MUSIC_FADE_SECONDS)


## Lowers the music behind menus and jingles.
func duck_music(ducked: bool) -> void:
	_fade_music(PAUSED_MUSIC_DB if ducked else 0.0)


## Speeds the track up slightly for the final countdown.
func set_music_urgency(pitch: float) -> void:
	_music_player.pitch_scale = pitch


func _fade_music(target_db: float) -> void:
	if _music_tween:
		_music_tween.kill()
	# A killed fade may not have started its track yet.
	if _music_name != "" and _music_player.stream != _music[_music_name] and target_db > SILENT_DB:
		_music_player.stream = _music[_music_name]
		_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", target_db, MUSIC_FADE_SECONDS)


func _apply_volumes() -> void:
	_set_bus_volume(&"Music", SaveData.music_volume * 0.6)
	_set_bus_volume(&"SFX", SaveData.sfx_volume)


func _set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)
