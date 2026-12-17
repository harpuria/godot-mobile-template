## 공개 config를 Godot 프로젝트 및 export preset에 동기화하는 개발 도구이다.
## 개발용 Android/iOS/Web preset과 스토어 배포 preset(Google Play AAB, ONE store APK)을 함께 관리한다.
extends SceneTree

const DEMO_SCENE := "res://demo/main.tscn"
const PRESETS_PATH := "res://export_presets.cfg"
const BASE_EXCLUDE := "tests/*,game/tests/*,tools/*,docs/*,examples/*,native/*,addons/godot_ai/*,*.md,config/*.local.*"
## 게임 main_scene이 데모가 아니면 iOS·스토어·Web preset에서 데모·진단 장면과 음원(`demo/`)을 제외한다.
## 개발용 Android preset은 진단 preset을 복제하는 원본이라 `demo/`를 유지한다.
const RELEASE_EXCLUDE := "demo/*"
const INCLUDE := "config/game.cfg,config/products.json"
const PRODUCTS_PATH := "res://config/products.json"
## 결제 상품 ID의 로컬 override 원본. Android exporter와 같은 순서(game.cfg → 이 파일)로 읽는다.
const LOCAL_ANDROID_CONFIG := "res://config/android.local.cfg"
## 템플릿이 넣어 둔 임시 ID의 접두어. 게임 장면을 쓰는 설정에서는 배포 ID로 허용하지 않는다.
const PLACEHOLDER_DOMAIN := "com.example"
## 스토어 preset 이름 → 배포 설정. 이름이 preset 식별자이므로 바꾸지 않는다.
const STORE_PRESETS := {
	"Android Google Play": {"store": "google_play", "export_format": 1, "export_path": "build/android/game-google-play.aab"},
	"Android ONE store": {"store": "onestore", "export_format": 0, "export_path": "build/android/game-onestore.apk"},
}

## 개발 전용 Web preset. 같은 Wi-Fi의 휴대폰 브라우저로 빠르게 플레이해 보는 용도이며 스토어 배포물이 아니다.
const WEB_PRESET := "Web"
const WEB_EXPORT_PATH := "build/web/index.html"
## 고정 방향별로 긴 변이 가로(true)인지 세로(false)인지. `sensor`는 없으므로 화면 크기를 그대로 둔다.
const LANDSCAPE_ORIENTATIONS := {"landscape": true, "sensor_landscape": true, "portrait": false, "sensor_portrait": false}
## 방향에 맞춰 가로·세로를 바꾸는 화면 크기 설정 쌍(기본 화면, 데스크톱 창).
const WINDOW_SIZE_SETTINGS := [
	["display/window/size/viewport_width", "display/window/size/viewport_height"],
	["display/window/size/window_width_override", "display/window/size/window_height_override"],
]
## `[app] pixel_art`가 켜지면 바꾸는 프로젝트 설정과 켠 값·끈 값(Godot 기본값).
const PIXEL_ART_SETTINGS := {
	"rendering/textures/canvas_textures/default_texture_filter": [0, 1],
	"rendering/2d/snap/snap_2d_transforms_to_pixel": [true, false],
	"rendering/2d/snap/snap_2d_vertices_to_pixel": [true, false],
}

var _config := ConfigFile.new()

func _initialize() -> void:
	if _config.load("res://config/game.cfg") != OK:
		push_error("Cannot load config/game.cfg")
		quit(1)
		return
	var orientations := {"landscape": 0, "portrait": 1, "sensor_landscape": 4, "sensor_portrait": 5, "sensor": 6}
	var orientation := str(_config.get_value("app", "orientation", "portrait"))
	if not orientations.has(orientation):
		push_error("Invalid orientation: " + orientation)
		quit(1)
		return
	var build_number := int(_config.get_value("app", "build_number", 1))
	if build_number < 1:
		push_error("app/build_number must be a positive integer")
		quit(1)
		return
	var main_scene := str(_config.get_value("app", "main_scene", DEMO_SCENE))
	if main_scene != DEMO_SCENE:
		var placeholders := _placeholder_ids()
		if not placeholders.is_empty():
			push_error("Template placeholder IDs (%s) remain while main_scene is a game scene. Replace them with the game's own IDs before export: %s" % [PLACEHOLDER_DOMAIN, ", ".join(placeholders)])
			quit(1)
			return
	var presets := ConfigFile.new()
	var error := presets.load(PRESETS_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Cannot load %s: %s" % [PRESETS_PATH, error_string(error)])
		quit(1)
		return
	var managed := _managed_sections(presets)
	if managed.is_empty():
		quit(1)
		return
	ProjectSettings.set_setting("application/config/name", _config.get_value("app", "name"))
	ProjectSettings.set_setting("application/config/version", _config.get_value("app", "version"))
	ProjectSettings.set_setting("display/window/handheld/orientation", orientations[orientation])
	_match_window_to_orientation(orientation)
	var pixel_art := bool(_config.get_value("app", "pixel_art", false))
	for setting in PIXEL_ART_SETTINGS:
		ProjectSettings.set_setting(setting, PIXEL_ART_SETTINGS[setting][0 if pixel_art else 1])
	if ProjectSettings.save() != OK:
		push_error("Cannot save project.godot")
		quit(1)
		return
	_ensure_base(presets, managed["Android"], "Android", "build/android/mobile-template.apk")
	_ensure_base(presets, managed["iOS"], "iOS", "build/ios/mobile-template.zip")
	_ensure_base(presets, managed[WEB_PRESET], "Web", WEB_EXPORT_PATH)
	# 스레드 없는 빌드는 COOP/COEP 헤더 없이 편집기의 로컬 서버로 열 수 있고, 휴대폰 GPU용 ETC2/ASTC 텍스처를 넣는다.
	presets.set_value(managed[WEB_PRESET] + ".options", "variant/thread_support", false)
	presets.set_value(managed[WEB_PRESET] + ".options", "vram_texture_compression/for_mobile", true)
	for preset_name in STORE_PRESETS:
		if not presets.has_section(managed[preset_name]):
			_add_store(presets, preset_name, managed[preset_name], managed["Android"])
	var release_exclude := BASE_EXCLUDE
	if main_scene != DEMO_SCENE:
		release_exclude += "," + RELEASE_EXCLUDE
	else:
		print("main_scene is the template demo; iOS, store and Web presets keep demo files.")
	for section in _preset_sections(presets):
		var preset_name := str(presets.get_value(section, "name", ""))
		var options := section + ".options"
		# 진단 preset은 별도 package와 feature를 쓰므로 사용자 설정을 그대로 둔다.
		if "probe" in str(presets.get_value(section, "custom_features", "")):
			continue
		match str(presets.get_value(section, "platform", "")):
			"Android":
				presets.set_value(options, "package/unique_name", _config.get_value("app", "android_package"))
				presets.set_value(options, "package/name", _config.get_value("app", "name"))
				presets.set_value(options, "version/name", _config.get_value("app", "version"))
				presets.set_value(options, "version/code", build_number)
				presets.set_value(options, "permissions/vibrate", true)
				if STORE_PRESETS.has(preset_name):
					_apply_store(presets, section, STORE_PRESETS[preset_name], release_exclude)
			"iOS":
				presets.set_value(options, "application/bundle_identifier", _config.get_value("app", "ios_bundle"))
				presets.set_value(options, "application/short_version", _config.get_value("app", "version"))
				presets.set_value(options, "application/version", str(build_number))
				presets.set_value(section, "exclude_filter", release_exclude)
			"Web":
				# Web에는 진단 장면이 없으므로 게임 장면을 쓰면 데모도 뺀다.
				presets.set_value(section, "exclude_filter", release_exclude)
	error = presets.save(PRESETS_PATH)
	if error != OK:
		push_error("Cannot save %s: %s" % [PRESETS_PATH, error_string(error)])
		quit(1)
		return
	print("Configuration synchronized: %s (%dx%d), build %s, pixel_art %s" % [orientation,
		int(ProjectSettings.get_setting("display/window/size/viewport_width")),
		int(ProjectSettings.get_setting("display/window/size/viewport_height")), build_number, pixel_art])
	quit(0)

## 가로·세로 고정 방향이면 기본 화면과 창 크기의 긴 변을 그 방향으로 맞춘다. 크기 값 자체는 바꾸지 않고
## 두 값의 순서만 정하므로 게임이 고른 해상도는 유지되고, 다시 실행해도 결과가 같다. 0(미설정)인 창 크기는 건너뛴다.
func _match_window_to_orientation(orientation: String) -> void:
	if not LANDSCAPE_ORIENTATIONS.has(orientation):
		return
	var landscape: bool = LANDSCAPE_ORIENTATIONS[orientation]
	for pair in WINDOW_SIZE_SETTINGS:
		var width := int(ProjectSettings.get_setting(pair[0], 0))
		var height := int(ProjectSettings.get_setting(pair[1], 0))
		if width <= 0 or height <= 0 or (width > height) == landscape or width == height:
			continue
		ProjectSettings.set_setting(pair[0], height)
		ProjectSettings.set_setting(pair[1], width)

## 옵션이나 메타데이터를 제외한 preset.N 섹션을 반환한다.
func _preset_sections(presets: ConfigFile) -> Array[String]:
	var result: Array[String] = []
	for section in presets.get_sections():
		if section.begins_with("preset.") and section.trim_prefix("preset.").is_valid_int():
			result.append(section)
	return result

## 이름과 플랫폼이 일치하는 기존 섹션을 유지하고, 누락된 preset에만 빈 번호를 배정한다.
func _managed_sections(presets: ConfigFile) -> Dictionary:
	var names := ["Android", "iOS"] + STORE_PRESETS.keys() + [WEB_PRESET]
	var managed := {}
	for section in _preset_sections(presets):
		var preset_name := str(presets.get_value(section, "name", ""))
		if preset_name not in names:
			continue
		var platform := preset_name if preset_name in ["iOS", WEB_PRESET] else "Android"
		var is_probe := "probe" in str(presets.get_value(section, "custom_features", ""))
		if managed.has(preset_name) or is_probe or presets.get_value(section, "platform", "") != platform:
			push_error("Conflicting export preset '%s' in [%s]. Expected one non-probe %s preset." % [preset_name, section, platform])
			return {}
		managed[preset_name] = section
	var index := 0
	for preset_name in names:
		if managed.has(preset_name):
			continue
		while presets.has_section("preset.%d" % index) or presets.has_section("preset.%d.options" % index):
			index += 1
		managed[preset_name] = "preset.%d" % index
		index += 1
	return managed

## 개발용 기본 preset(Android·iOS·Web)의 이름·경로·필터를 고정한다. signing·Gradle 선택은 유지한다.
func _ensure_base(presets: ConfigFile, section: String, platform: String, path: String) -> void:
	presets.set_value(section, "name", platform)
	presets.set_value(section, "platform", platform)
	presets.set_value(section, "runnable", true)
	presets.set_value(section, "export_filter", "all_resources")
	presets.set_value(section, "include_filter", INCLUDE)
	presets.set_value(section, "exclude_filter", BASE_EXCLUDE)
	presets.set_value(section, "export_path", path)
	presets.set_value(section, "script_export_mode", 2)
	if platform == "Android" and not presets.has_section_key(section + ".options", "gradle_build/use_gradle_build"):
		presets.set_value(section + ".options", "gradle_build/use_gradle_build", false)

## 새 스토어 preset은 현재 Android 기본 preset의 설정을 상속한다.
func _add_store(presets: ConfigFile, preset_name: String, target: String, android: String) -> void:
	for suffix in ["", ".options"]:
		for key in presets.get_section_keys(android + suffix):
			presets.set_value(target + suffix, key, presets.get_value(android + suffix, key))
	presets.set_value(target, "name", preset_name)

## Gradle·배포 형식·SDK 포함 여부를 기능 플래그와 스토어 정책에 맞춘다.
func _apply_store(presets: ConfigFile, section: String, store: Dictionary, exclude: String) -> void:
	var options := section + ".options"
	var google: bool = store.store == "google_play"
	presets.set_value(section, "runnable", false)
	presets.set_value(section, "custom_features", store.store)
	presets.set_value(section, "export_filter", "all_resources")
	presets.set_value(section, "include_filter", INCLUDE)
	presets.set_value(section, "exclude_filter", exclude)
	presets.set_value(section, "export_path", store.export_path)
	presets.set_value(section, "script_export_mode", 2)
	presets.set_value(options, "gradle_build/use_gradle_build", true)
	presets.set_value(options, "gradle_build/export_format", store.export_format)
	# ONE store 배포물에는 Google Play Billing·Play Games를 넣지 않는다.
	presets.set_value(options, "billing/include_sdk", google and _feature("iap"))
	presets.set_value(options, "billing/onestore_include_sdk", not google and _feature("iap"))
	presets.set_value(options, "ads/include_sdk", _feature("ads"))
	presets.set_value(options, "game_services/include_sdk", google and _feature("game_services"))

func _feature(feature: String) -> bool:
	return bool(_config.get_value("features", feature + "_enabled", false))

## 게임 설정에 남은 템플릿 임시 ID를 `위치=값` 목록으로 반환한다. 패키지·번들 ID는 항상 보고,
## 상품 ID는 결제를 켠 경우에만 실제로 쓰일 값(로컬 override 우선, 없으면 products.json)을 본다.
func _placeholder_ids() -> Array[String]:
	var found: Array[String] = []
	for key in ["android_package", "ios_bundle"]:
		var value := str(_config.get_value("app", key, ""))
		if _is_placeholder(value):
			found.append("app/%s=%s" % [key, value])
	if not _feature("iap") or not FileAccess.file_exists(PRODUCTS_PATH):
		return found
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRODUCTS_PATH))
	if not parsed is Dictionary:
		found.append("config/products.json is not a JSON object")
		return found
	var overrides := {"android": _billing_override("android_product_ids"), "onestore": _billing_override("onestore_product_ids")}
	for logical_id in parsed:
		var product: Variant = parsed[logical_id]
		if not product is Dictionary:
			continue
		for store in ["android", "onestore", "ios"]:
			var override: Dictionary = overrides.get(store, {})
			var value := str(override.get(logical_id, product.get(store, "")))
			if _is_placeholder(value):
				found.append("%s.%s=%s" % [logical_id, store, value])
	return found

## `[billing]`의 상품 ID override를 읽는다. 로컬 파일에 키가 있으면 game.cfg 값을 통째로 대체한다.
func _billing_override(key: String) -> Dictionary:
	var result: Variant = _config.get_value("billing", key, {})
	var local := ConfigFile.new()
	if local.load(LOCAL_ANDROID_CONFIG) == OK and local.has_section_key("billing", key):
		result = local.get_value("billing", key)
	return result if result is Dictionary else {}

func _is_placeholder(value: String) -> bool:
	return value == PLACEHOLDER_DOMAIN or value.begins_with(PLACEHOLDER_DOMAIN + ".")
