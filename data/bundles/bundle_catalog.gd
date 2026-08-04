class_name BundleCatalog
extends RefCounted

## Returns Mount Order filenames from a Bundle Directory listing (.pck only, sorted by name).
static func mount_order_from_names(names: PackedStringArray) -> PackedStringArray:
	var bundles: Array[String] = []
	for name: String in names:
		if name.get_extension().to_lower() == "pck":
			bundles.append(name)
	bundles.sort()
	return PackedStringArray(bundles)


## Full paths of Bundles in the directory, in Mount Order. Missing/unreadable dir → empty.
static func discover_paths(directory: String) -> PackedStringArray:
	var dir: DirAccess = DirAccess.open(directory)
	if dir == null:
		return PackedStringArray()
	var names: PackedStringArray = PackedStringArray()
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while entry != "":
		if not dir.current_is_dir():
			names.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	var ordered: PackedStringArray = mount_order_from_names(names)
	var paths: PackedStringArray = PackedStringArray()
	for name: String in ordered:
		paths.append(directory.path_join(name))
	return paths
