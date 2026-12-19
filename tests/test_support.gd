extends RefCounted


static func prepare_main(main: Node, test_name: String) -> Dictionary:
	var base_dir := OS.get_environment("TEMP")
	if base_dir.is_empty():
		base_dir = ProjectSettings.globalize_path("user://test-tmp")
	var directory := base_dir.path_join("my-first-game-tests").path_join(
		"%s-%d-%d" % [test_name, OS.get_process_id(), Time.get_ticks_usec()]
	)
	DirAccess.make_dir_recursive_absolute(directory)
	var manager = main.get_node_or_null("SettingsManager")
	if manager != null:
		manager.set("settings_path", directory.path_join("settings.cfg"))
		manager.set("progress_path", directory.path_join("progress.cfg"))
		manager.set("apply_window_mode", false)
	return {"directory": directory}


static func cleanup_main(context: Dictionary) -> void:
	var directory: String = context.get("directory", "")
	if directory.is_empty() or not DirAccess.dir_exists_absolute(directory):
		return
	for file_name in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file_name))
	DirAccess.remove_absolute(directory)
