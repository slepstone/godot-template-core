#!/usr/bin/env bash
# Build a temporary Godot project that mounts this addon at res://addons/bootstrap_core and run tests.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE_PIN="$(tr -d '[:space:]' < "${ROOT}/.godot-version")"
GODOT_BIN="${GODOT_BIN:-godot}"
TEMPLATE_SHELL="${TEMPLATE_SHELL:-${ROOT}/../godot-game-template}"

DEV="${ROOT}/.dev_project"
rm -rf "${DEV}"
mkdir -p "${DEV}/addons/bootstrap_core" "${DEV}/data/localization" "${DEV}/data/persistence"
mkdir -p "${DEV}/tests" "${DEV}/scenes/transitions" "${DEV}/scenes/loading" "${DEV}/scenes/ui" "${DEV}/autoload"

rsync -a \
	--exclude '.git/' \
	--exclude '.dev_project/' \
	--exclude '.github/' \
	--exclude 'tests/' \
	--exclude 'tools/' \
	--exclude 'fixtures/' \
	--exclude 'README.md' \
	--exclude '.gitignore' \
	"${ROOT}/" "${DEV}/addons/bootstrap_core/"

cp "${ROOT}/fixtures/data/localization/locale_catalog.tres" "${DEV}/data/localization/locale_catalog.tres"
cp "${ROOT}/tests/run_tests.gd" "${DEV}/tests/run_tests.gd"
cp "${ROOT}/tests/test_preparation_failure_overlay.gd" "${DEV}/tests/test_preparation_failure_overlay.gd"
cp "${ROOT}/tests/test_preparation_failure_overlay.tscn" "${DEV}/tests/test_preparation_failure_overlay.tscn"
if [[ -f "${ROOT}/tests/test_preparation_failure_overlay.gd.uid" ]]; then
	cp "${ROOT}/tests/test_preparation_failure_overlay.gd.uid" "${DEV}/tests/test_preparation_failure_overlay.gd.uid"
fi

# Minimal shell stubs so SceneChange / Persistence autoloads can load during import.
cat > "${DEV}/scenes/transitions/fade_transition.tscn" <<'TSCN'
[gd_scene format=3]

[ext_resource type="Script" path="res://addons/bootstrap_core/scenes/transitions/transition.gd" id="1"]

[node name="FadeTransition" type="CanvasLayer"]
script = ExtResource("1")
TSCN

python3 - "${TEMPLATE_SHELL}" "${DEV}" <<'PY'
import sys
from pathlib import Path
shell = Path(sys.argv[1])
dev = Path(sys.argv[2])
src = shell / "scenes/loading/preparation_failure_overlay.tscn"
text = src.read_text().replace(
	"res://scenes/loading/preparation_failure_overlay.gd",
	"res://addons/bootstrap_core/scenes/loading/preparation_failure_overlay.gd",
)
(dev / "scenes/loading/preparation_failure_overlay.tscn").write_text(text)
PY

cat > "${DEV}/data/persistence/persistence_config.tres" <<'TRES'
[gd_resource type="Resource" script_class="PersistenceConfig" format=3]

[ext_resource type="Script" path="res://addons/bootstrap_core/data/persistence/persistence_config.gd" id="1"]

[resource]
script = ExtResource("1")
TRES

cat > "${DEV}/scenes/ui/menu_shell.tscn" <<'TSCN'
[gd_scene format=3]

[node name="MenuShell" type="Control"]
TSCN

# CI-only composition scenes (product composition lives in the Game Project shell).
cat > "${DEV}/autoload/scene_change.tscn" <<'TSCN'
[gd_scene format=3]

[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/scene_change.gd" id="1_scene_change"]
[ext_resource type="PackedScene" path="res://scenes/transitions/fade_transition.tscn" id="2_fade_transition"]
[ext_resource type="PackedScene" path="res://scenes/loading/preparation_failure_overlay.tscn" id="3_failure_overlay"]
[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/reveal_block_coordinator.gd" id="4_reveal_block_coordinator"]

[node name="SceneChange" type="Node" node_paths=PackedStringArray("reveal_block_coordinator")]
script = ExtResource("1_scene_change")
default_transition_scene = ExtResource("2_fade_transition")
preparation_fallback_scene = "res://scenes/ui/menu_shell.tscn"
reveal_block_coordinator = NodePath("RevealBlockCoordinator")

[node name="RevealBlockCoordinator" type="Node" parent="." node_paths=PackedStringArray("reveal_block_warning_timer")]
script = ExtResource("4_reveal_block_coordinator")
failure_overlay_scene = ExtResource("3_failure_overlay")
reveal_block_warning_timer = NodePath("RevealBlockWarningTimer")

[node name="RevealBlockWarningTimer" type="Timer" parent="RevealBlockCoordinator"]
one_shot = true
TSCN

cat > "${DEV}/autoload/settings.tscn" <<'TSCN'
[gd_scene format=3]

[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/settings.gd" id="1_root"]
[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/audio_settings.gd" id="2_audio"]
[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/display_settings.gd" id="3_display"]
[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/controls_settings.gd" id="4_controls"]
[ext_resource type="Resource" path="res://data/localization/locale_catalog.tres" id="5_locale_catalog"]

[node name="Settings" type="Node" node_paths=PackedStringArray("_audio_settings", "_display_settings", "_controls_settings")]
script = ExtResource("1_root")
_audio_settings = NodePath("AudioSettings")
_display_settings = NodePath("DisplaySettings")
_controls_settings = NodePath("ControlsSettings")

[node name="AudioSettings" type="Node" parent="."]
script = ExtResource("2_audio")

[node name="DisplaySettings" type="Node" parent="."]
script = ExtResource("3_display")
locale_catalog = ExtResource("5_locale_catalog")

[node name="ControlsSettings" type="Node" parent="."]
script = ExtResource("4_controls")
TSCN

cat > "${DEV}/autoload/persistence.tscn" <<'TSCN'
[gd_scene format=3]

[ext_resource type="Script" path="res://addons/bootstrap_core/autoload/persistence.gd" id="1_persistence"]
[ext_resource type="Resource" path="res://data/persistence/persistence_config.tres" id="2_config"]

[node name="Persistence" type="Node"]
script = ExtResource("1_persistence")
config = ExtResource("2_config")
storage_kind = 0
slot_count = 3
TSCN

cat > "${DEV}/project.godot" <<'EOF'
; Engine configuration file.
config_version=5

[application]

config/name="Bootstrap Core CI"
config/features=PackedStringArray("4.7", "Forward Plus")

[autoload]

BundleMount="*res://addons/bootstrap_core/autoload/bundle_mount.gd"
Settings="*res://autoload/settings.tscn"
ActiveController="*res://addons/bootstrap_core/autoload/active_controller.gd"
Persistence="*res://autoload/persistence.tscn"
SceneChange="*res://autoload/scene_change.tscn"
EOF

cp "${ROOT}/.godot-version" "${DEV}/.godot-version"

echo "bootstrap-core: running tests with ${GODOT_BIN} (Engine Pin ${ENGINE_PIN})"
cd "${DEV}"
"${GODOT_BIN}" --headless --path . --import || true
"${GODOT_BIN}" --headless --path . --script res://tests/run_tests.gd
