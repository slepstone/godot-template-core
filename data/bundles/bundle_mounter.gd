class_name BundleMounter
extends RefCounted

var mounted: PackedStringArray = PackedStringArray()
var skipped: PackedStringArray = PackedStringArray()


## Mounts each path via loader `(String) -> bool`. Failures are skipped; remaining continue.
func mount_all(paths: PackedStringArray, loader: Callable) -> void:
	mounted = PackedStringArray()
	skipped = PackedStringArray()
	for path: String in paths:
		if loader.call(path):
			mounted.append(path)
		else:
			skipped.append(path)
