extends Node

const EDITOR_BUNDLE_DIR: String = "res://bundles"
const EXPORT_BUNDLE_DIR_NAME: String = "bundles"

var _mounter: BundleMounter = BundleMounter.new()


func _ready() -> void:
	var directory: String = bundle_directory()
	_ensure_dir(directory)
	var paths: PackedStringArray = BundleCatalog.discover_paths(directory)
	_mounter.mount_all(paths, _load_pack)


func bundle_directory() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path(EDITOR_BUNDLE_DIR)
	return _export_install_dir().path_join(EXPORT_BUNDLE_DIR_NAME)


## Directory that owns the exported game (parent of a macOS .app, else the executable's folder).
func _export_install_dir() -> String:
	var exe_dir: String = OS.get_executable_path().get_base_dir()
	if OS.get_name() == "macOS" and exe_dir.ends_with("/Contents/MacOS"):
		return exe_dir.get_base_dir().get_base_dir().get_base_dir()
	return exe_dir


func get_mounted() -> PackedStringArray:
	return _mounter.mounted


func get_skipped() -> PackedStringArray:
	return _mounter.skipped


func _load_pack(path: String) -> bool:
	var ok: bool = ProjectSettings.load_resource_pack(path, true)
	if ok:
		print("BundleMount: Mounted %s" % path)
	else:
		push_warning("BundleMount: failed to Mount %s — skipping" % path)
	return ok


func _ensure_dir(directory: String) -> void:
	var err: Error = DirAccess.make_dir_recursive_absolute(directory)
	if err != OK and err != ERR_ALREADY_EXISTS:
		push_warning("BundleMount: could not create Bundle Directory %s (%s)" % [directory, error_string(err)])
