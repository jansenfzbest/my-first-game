extends Node

signal settings_changed
signal high_score_changed(high_score: int)

const DEFAULT_SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_PROGRESS_PATH := "user://progress.cfg"
const MIN_VOLUME := 0.0
const MAX_VOLUME := 1.0

@export var settings_path: String = DEFAULT_SETTINGS_PATH
@export var progress_path: String = DEFAULT_PROGRESS_PATH
@export var apply_window_mode: bool = true

var master_volume: float = 1.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var muted: bool = false
var fullscreen: bool = false
var high_score: int = 0


func _ready() -> void:
	load_settings()
	load_high_score()
	apply_settings()


func load_settings() -> bool:
	_set_default_settings()
	var config := ConfigFile.new()
	var error := _load_config(config, settings_path)
	if error != OK:
		apply_audio_settings()
		return false

	master_volume = _read_volume(config, "audio", "master_volume", 1.0)
	music_volume = _read_volume(config, "audio", "music_volume", 1.0)
	sfx_volume = _read_volume(config, "audio", "sfx_volume", 1.0)
	muted = _read_bool(config, "audio", "muted", false)
	fullscreen = _read_bool(config, "display", "fullscreen", false)
	apply_audio_settings()
	settings_changed.emit()
	return true


func load_high_score() -> void:
	high_score = 0
	var config := ConfigFile.new()
	var error := _load_config(config, progress_path)
	if error == OK:
		high_score = _read_non_negative_int(config, "progress", "high_score", 0)
	high_score_changed.emit(high_score)


func apply_settings() -> void:
	apply_audio_settings()
	apply_display_settings()


func apply_audio_settings() -> void:
	_set_bus_volume(&"Master", master_volume)
	_set_bus_volume(&"Music", music_volume)
	_set_bus_volume(&"SFX", sfx_volume)
	AudioServer.set_bus_mute(_ensure_bus(&"Master"), muted)


func apply_display_settings() -> void:
	if not apply_window_mode or DisplayServer.get_name() == "headless":
		return
	var target_mode := (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


func save_settings() -> Error:
	_ensure_parent_directory(settings_path)
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "muted", muted)
	config.set_value("display", "fullscreen", fullscreen)
	return config.save(settings_path)


func save_high_score() -> Error:
	_ensure_parent_directory(progress_path)
	var config := ConfigFile.new()
	config.set_value("progress", "high_score", high_score)
	return config.save(progress_path)


func set_master_volume(value: float) -> void:
	master_volume = _sanitize_volume(value, 1.0)
	_after_setting_changed()


func set_music_volume(value: float) -> void:
	music_volume = _sanitize_volume(value, 1.0)
	_after_setting_changed()


func set_sfx_volume(value: float) -> void:
	sfx_volume = _sanitize_volume(value, 1.0)
	_after_setting_changed()


func set_muted(value: bool) -> void:
	muted = value
	_after_setting_changed()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	apply_display_settings()
	_after_setting_changed()


func update_high_score(new_score: int) -> bool:
	if new_score <= high_score:
		return false
	high_score = new_score
	save_high_score()
	high_score_changed.emit(high_score)
	return true


func reset_to_defaults(save: bool = false) -> void:
	_set_default_settings()
	apply_audio_settings()
	apply_display_settings()
	if save:
		save_settings()
	settings_changed.emit()


func _after_setting_changed() -> void:
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func _set_default_settings() -> void:
	master_volume = 1.0
	music_volume = 1.0
	sfx_volume = 1.0
	muted = false
	fullscreen = false


func _read_volume(
	config: ConfigFile,
	section: String,
	key: String,
	default_value: float
) -> float:
	if not config.has_section_key(section, key):
		return default_value
	return _sanitize_volume(config.get_value(section, key), default_value)


func _sanitize_volume(value: Variant, default_value: float) -> float:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return default_value
	var numeric := float(value)
	if is_nan(numeric) or is_inf(numeric):
		return default_value
	return clampf(numeric, MIN_VOLUME, MAX_VOLUME)


func _read_bool(
	config: ConfigFile,
	section: String,
	key: String,
	default_value: bool
) -> bool:
	if not config.has_section_key(section, key):
		return default_value
	var value = config.get_value(section, key)
	if typeof(value) != TYPE_BOOL:
		return default_value
	return value


func _read_non_negative_int(
	config: ConfigFile,
	section: String,
	key: String,
	default_value: int
) -> int:
	if not config.has_section_key(section, key):
		return default_value
	var value = config.get_value(section, key)
	if typeof(value) != TYPE_INT:
		return default_value
	return maxi(int(value), 0)


func _set_bus_volume(bus_name: StringName, linear_volume: float) -> void:
	var bus_index := _ensure_bus(bus_name)
	var clamped := clampf(linear_volume, MIN_VOLUME, MAX_VOLUME)
	var volume_db := linear_to_db(clamped) if clamped > 0.0001 else -80.0
	AudioServer.set_bus_volume_db(bus_index, volume_db)


func _ensure_bus(bus_name: StringName) -> int:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		return bus_index
	AudioServer.add_bus()
	bus_index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_index, bus_name)
	if bus_name != &"Master":
		AudioServer.set_bus_send(bus_index, &"Master")
	return bus_index


func _ensure_parent_directory(path: String) -> void:
	var absolute_path := ProjectSettings.globalize_path(path)
	var parent := absolute_path.get_base_dir()
	if not parent.is_empty() and not DirAccess.dir_exists_absolute(parent):
		DirAccess.make_dir_recursive_absolute(parent)


func _load_config(config: ConfigFile, path: String) -> Error:
	var previous_error_printing := Engine.print_error_messages
	Engine.print_error_messages = false
	var error := config.load(path)
	Engine.print_error_messages = previous_error_printing
	return error
