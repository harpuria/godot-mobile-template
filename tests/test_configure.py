"""임시 프로젝트에서 실제 Godot CLI로 configure의 파일 보존, 최초 생성, 임시 ID 차단, 픽셀 아트 스위치를 검사한다."""
import configparser
import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[1]


class ConfigureTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.project = self.root / "project.godot"
        self.presets = self.root / "export_presets.cfg"
        self.project.write_text('config_version=5\n[application]\nconfig/name="Before sync"\n')
        for path in ("config/game.cfg", "config/products.json", "tools/configure.gd"):
            (self.root / path).parent.mkdir(exist_ok=True)
            shutil.copyfile(ROOT / path, self.root / path)
        self.game_cfg = self.root / "config/game.cfg"
        self.products = self.root / "config/products.json"

    def set_game_values(self, **values):
        """config/game.cfg의 `key=value` 줄을 바꾼다. 값은 Godot ConfigFile 문법 그대로 넘긴다."""
        text = self.game_cfg.read_text()
        for key, value in values.items():
            prefix = key + "="
            lines = [line for line in text.splitlines() if line.startswith(prefix)]
            self.assertEqual(len(lines), 1, key)
            text = text.replace(lines[0], prefix + value)
        self.game_cfg.write_text(text)

    def use_game_scene(self, package='"com.mystudio.testgame"'):
        self.set_game_values(main_scene='"res://game/main.tscn"', android_package=package, ios_bundle=package)

    def replace_product_ids(self):
        catalog = json.loads(self.products.read_text())
        for logical_id, product in catalog.items():
            product["android"] = "com.mystudio.testgame." + logical_id.lower()
            product["ios"] = "com.mystudio.testgame." + logical_id.lower()
        self.products.write_text(json.dumps(catalog))

    def assert_rejected_without_writes(self, *expected):
        project_before = self.project.read_bytes()
        result = self.configure()
        self.assertEqual(result.returncode, 1, result.stderr)
        for text in expected:
            self.assertIn(text, result.stderr)
        self.assertEqual(self.project.read_bytes(), project_before)
        self.assertFalse(self.presets.exists())
        return result

    def configure(self):
        return subprocess.run(
            [os.environ.get("GODOT", "godot"), "--headless", "--path", str(self.root),
             "--script", "res://tools/configure.gd"],
            capture_output=True, text=True, timeout=30,
        )

    def test_malformed_presets_preserve_both_files(self):
        self.presets.write_text('[preset.0]\nname="Android"\nvalue=]\n')
        project_before = self.project.read_bytes()
        presets_before = self.presets.read_bytes()
        result = self.configure()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("export_presets.cfg", result.stderr)
        self.assertEqual(self.project.read_bytes(), project_before)
        self.assertEqual(self.presets.read_bytes(), presets_before)

    def test_missing_presets_are_created_and_sync_is_repeatable(self):
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        presets = self.presets.read_bytes()
        for name in (b'Android', b'iOS', b'Android Google Play', b'Web'):
            self.assertIn(b'name="' + name + b'"', presets)
        project = self.project.read_bytes()
        self.assertNotIn(b'Before sync', project)
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.presets.read_bytes(), presets)
        self.assertEqual(self.project.read_bytes(), project)

    def test_reordered_presets_keep_options_and_new_stores_copy_android(self):
        self.presets.write_text(
            '[preset.0]\nname="iOS"\nplatform="iOS"\n'
            '[preset.0.options]\napplication/app_store_team_id="TEAM"\n'
            '[preset.1]\nname="Device Probe"\nplatform="Android"\ncustom_features="pgs_probe"\n'
            '[preset.1.options]\npackage/unique_name="com.example.probe"\n'
            '[preset.2]\nname="Android"\nplatform="Android"\n'
            '[preset.2.options]\narchitectures/x86_64=true\n'
            '[preset.3]\nname="Android Google Play"\nplatform="Android"\n'
            '[preset.3.options]\nscreen/immersive_mode=false\n'
        )
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        config = configparser.ConfigParser(interpolation=None)
        config.read(self.presets)
        self.assertEqual(config['preset.0']['name'], '"iOS"')
        self.assertEqual(config['preset.0.options']['application/app_store_team_id'], '"TEAM"')
        self.assertEqual(config['preset.1']['name'], '"Device Probe"')
        self.assertEqual(dict(config['preset.1.options']), {'package/unique_name': '"com.example.probe"'})
        self.assertEqual(config['preset.2']['export_path'], '"build/android/mobile-template.apk"')
        self.assertEqual(config['preset.3.options']['screen/immersive_mode'], 'false')
        self.assertEqual(config['preset.4']['name'], '"Web"')
        self.assertEqual(config['preset.4']['platform'], '"Web"')
        before = self.presets.read_bytes()
        self.assertEqual(self.configure().returncode, 0)
        self.assertEqual(self.presets.read_bytes(), before)

    def test_missing_base_keeps_custom_preset_in_first_position(self):
        self.presets.write_text('[preset.0]\nname="Linux QA"\nplatform="Linux"\n')
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        config = configparser.ConfigParser(interpolation=None)
        config.read(self.presets)
        self.assertEqual(dict(config['preset.0']), {'name': '"Linux QA"', 'platform': '"Linux"'})
        self.assertEqual(config['preset.1']['name'], '"Android"')
        self.assertEqual(config['preset.2']['name'], '"iOS"')

    def test_reserved_name_on_another_platform_preserves_both_files(self):
        self.presets.write_text('[preset.0]\nname="Android"\nplatform="Linux"\n')
        original = self.presets.read_bytes()
        project = self.project.read_bytes()
        result = self.configure()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Conflicting export preset 'Android'", result.stderr)
        self.assertEqual(self.presets.read_bytes(), original)
        self.assertEqual(self.project.read_bytes(), project)

    def test_game_scene_rejects_placeholder_package_and_bundle(self):
        self.set_game_values(main_scene='"res://game/main.tscn"')
        self.assert_rejected_without_writes(
            "app/android_package=com.example.mobiletemplate", "app/ios_bundle=com.example.mobiletemplate")

    def test_game_scene_rejects_placeholder_product_ids(self):
        self.use_game_scene()
        result = self.assert_rejected_without_writes(
            "REMOVE_ADS.android=com.example.game.remove_ads", "PREMIUM.ios=com.example.game.premium")
        self.assertNotIn("app/android_package", result.stderr)

    def test_local_product_override_counts_and_other_stores_are_still_checked(self):
        self.use_game_scene()
        catalog = json.loads(self.products.read_text())
        overrides = ", ".join(f'"{key}": "com.mystudio.testgame.{key.lower()}"' for key in catalog)
        (self.root / "config/android.local.cfg").write_text(f"[billing]\nandroid_product_ids={{{overrides}}}\n")
        result = self.assert_rejected_without_writes("REMOVE_ADS.ios=com.example.game.removeads")
        self.assertNotIn(".android=", result.stderr)

    def test_missing_store_preset_copies_android(self):
        self.presets.write_text(
            '[preset.0]\nname="iOS"\nplatform="iOS"\n'
            '[preset.0.options]\napplication/app_store_team_id="TEAM"\n'
            '[preset.1]\nname="Android"\nplatform="Android"\n'
            '[preset.1.options]\narchitectures/x86_64=true\n'
        )
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        config = configparser.ConfigParser(interpolation=None)
        config.read(self.presets)
        self.assertEqual(config['preset.2']['name'], '"Android Google Play"')
        self.assertEqual(config['preset.2']['platform'], '"Android"')
        self.assertEqual(config['preset.2.options']['architectures/x86_64'], 'true')
        self.assertNotIn('application/app_store_team_id', config['preset.2.options'])
        self.assertEqual(config['preset.3']['name'], '"Web"')

    def test_game_scene_with_own_ids_is_configured(self):
        self.use_game_scene()
        self.replace_product_ids()
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        config = configparser.ConfigParser(interpolation=None)
        config.read(self.presets)
        self.assertEqual(config["preset.0.options"]["package/unique_name"], '"com.mystudio.testgame"')
        # Google Play preset은 기능 플래그대로 결제·광고·Play Games SDK를 넣는다.
        for option in ("billing/include_sdk", "ads/include_sdk", "game_services/include_sdk"):
            self.assertEqual(config["preset.2.options"][option], "true", option)
        # 개발용 Android preset은 데모·진단 장면을 유지하고, iOS·스토어·Web preset은 demo/를 뺀다.
        self.assertNotIn("demo/*", config["preset.0"]["exclude_filter"])
        for section in ("preset.1", "preset.2", "preset.3"):
            self.assertIn("demo/*", config[section]["exclude_filter"].strip('"').split(","), section)

    def test_web_preset_is_threadless_dev_build(self):
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        config = configparser.ConfigParser(interpolation=None)
        config.read(self.presets)
        web = [s for s in config.sections() if config[s].get("name") == '"Web"']
        self.assertEqual(len(web), 1)
        self.assertEqual(config[web[0]]["platform"], '"Web"')
        self.assertEqual(config[web[0]]["export_path"], '"build/web/index.html"')
        self.assertEqual(config[web[0] + ".options"]["variant/thread_support"], "false")
        self.assertEqual(config[web[0] + ".options"]["vram_texture_compression/for_mobile"], "true")

    def test_pixel_art_switch_sets_and_restores_project_settings(self):
        keys = ("textures/canvas_textures/default_texture_filter=0",
                "2d/snap/snap_2d_transforms_to_pixel=true", "2d/snap/snap_2d_vertices_to_pixel=true")
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        for key in keys:
            self.assertNotIn(key, self.project.read_text())
        self.set_game_values(pixel_art="true")
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        project = self.project.read_text()
        for key in keys:
            self.assertIn(key, project)
        self.set_game_values(pixel_art="false")
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        project = self.project.read_text()
        for key in ("default_texture_filter", "snap_2d_transforms_to_pixel", "snap_2d_vertices_to_pixel"):
            self.assertNotIn(key, project)

    def window_sizes(self):
        """project.godot의 기본 화면·창 크기를 (가로, 세로, 창 가로, 창 세로)로 읽는다."""
        values = {}
        for line in self.project.read_text().splitlines():
            key, _, value = line.partition("=")
            if key.startswith("window/size/"):
                values[key.removeprefix("window/size/")] = int(value)
        return tuple(values.get(key) for key in (
            "viewport_width", "viewport_height", "window_width_override", "window_height_override"))

    def test_orientation_swaps_window_size_and_keeps_resolution(self):
        self.project.write_text(
            'config_version=5\n[application]\nconfig/name="Before sync"\n[display]\n'
            'window/size/viewport_width=720\nwindow/size/viewport_height=1280\n'
            'window/size/window_width_override=450\nwindow/size/window_height_override=800\n')
        for orientation, expected in (
                ("landscape", (1280, 720, 800, 450)), ("sensor_landscape", (1280, 720, 800, 450)),
                ("sensor", (1280, 720, 800, 450)), ("portrait", (720, 1280, 450, 800)),
                ("sensor_portrait", (720, 1280, 450, 800))):
            self.set_game_values(orientation=f'"{orientation}"')
            for _ in range(2):  # 다시 실행해도 크기가 그대로인지 함께 본다.
                result = self.configure()
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.window_sizes(), expected, orientation)

    def test_disabled_billing_ignores_example_products(self):
        self.use_game_scene()
        self.set_game_values(iap_enabled="false")
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_demo_scene_keeps_example_ids(self):
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("main_scene is the template demo", result.stdout)
        config = configparser.ConfigParser(interpolation=None)
        config.read(self.presets)
        for section in ("preset.0", "preset.1", "preset.2", "preset.3"):
            self.assertNotIn("demo/*", config[section]["exclude_filter"], section)


if __name__ == "__main__":
    unittest.main()
