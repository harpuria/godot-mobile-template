# 템플릿 적용 절차

이 템플릿을 새 게임이나 기존 게임 저장소에 적용하고, 이후 템플릿 버전을 올릴 때 따르는 절차다.
사람과 AI 에이전트 모두 이 문서를 기준으로 삼는다. 버전별 변경은 [CHANGELOG.md](CHANGELOG.md) 참고.

## 원칙

- GitHub의 template repository 기능을 전제하지 않고 아래의 clone → 복사 방법을 쓴다.
- 템플릿의 `.git/`과 `.godot/`은 가져오지 않으며 게임 저장소의 기존 파일·이력·원격 설정을 보존한다.
- 출처는 **저장소 URL + 태그 + 커밋 해시**로 남긴다(태그 없는 커밋이면 해시만 기록).
- `docs/template/`은 출처 참고용이다. 게임의 구현 계획·설계·검증 기록으로 쓰지 않는다.
- 데스크톱 기본 구조 검증과 모바일 내보내기·네이티브·실기기 검증은 구분해서 보고한다.

## 1. 템플릿 받기

비공개(private) 저장소라면 인증이 필요하다. 접근할 수 없으면 적용하지 말고 목표 버전과 차단 사유만 남긴다.

원격 태그를 먼저 확인해 원하는 태그로 내려받는다.

```bash
git ls-remote --tags https://github.com/harpuria/godot-mobile-template
git clone --depth 1 --branch v0.6.0 https://github.com/harpuria/godot-mobile-template /tmp/godot-mobile-template
git -C /tmp/godot-mobile-template rev-parse HEAD
```

목록에 태그가 없으면(`Remote branch v0.6.0 not found`) `--branch main`으로 받고 `autoload/game_config.gd`의 `TEMPLATE_VERSION`과 `rev-parse` 결과를 함께 기록한다.
4단계의 `tools/new_game.sh`, `demo/` 폴더, `Web` preset은 0.6.0부터 있다. 그보다 오래된 태그를 받았다면 4단계의 "기존 게임이나 직접 구성하는 경우"를 따른다.
기본 Godot MCP도 함께 가져오려면 선택한 버전에 `addons/godot_ai/plugin.cfg`와 클라이언트 설정이 있는지 확인한다.

## 2. 프로젝트로 복사하기

**새 프로젝트(빈 폴더):** `.git/`, `.godot/`을 빼고 전부 복사한 뒤, 사용자가 동의하면 Git을 초기화한다.

```bash
rsync -a --exclude .git --exclude .godot /tmp/godot-mobile-template/ ./
```

**기존 저장소:** 기존 파일을 덮어쓰지 않게 복사하고, 이름이 겹치는 파일은 아래 분류에 따라 병합한다.

```bash
rsync -a --ignore-existing --exclude .git --exclude .godot /tmp/godot-mobile-template/ ./
```

- 다른 Godot MCP를 쓰는 기존 게임은 `--exclude /addons/godot_ai/ --exclude /.mcp.json --exclude /.codex/config.toml`을 추가하고 `project.godot` 병합 시 기존 MCP 설정을 유지한다.
- 기존 프로젝트에 템플릿 전체를 그대로 덮어쓸 수는 없다. 필요한 서비스·관리자만 가져오고 기존 구조를 유지한다.

## 3. 파일 분류

### 그대로 유지 (프레임워크·애드온·참고 문서)

| 경로 | 역할 및 유지 이유 |
| --- | --- |
| `autoload/`, `core/`, `services/`, `ui/`, `tools/` | 공통 프레임워크(게임 코드는 `game/`에 작성) |
| `addons/play_game_services/`, `addons/android_services/` | 고정 Android AAR·라이선스·해시·내보내기 연결(기본 SDK 포함·`*_native_verified`는 `false`). `onestore/bin/`은 로컬 빌드 출력(Git 제외) |
| `native/android/onestore_iap/` | ONE store 결제 플러그인 소스와 `build.sh`(내보내기 제외, 미사용 시 제외 가능) |
| `examples/` | `game/`에 복사해 쓰는 레퍼런스(스켈레톤·구매 처리). 통합 검사·CI용, 내보내기 제외 |
| `scenes/bootstrap.*` | 진입점(수정 금지). 게임 초기화는 `app/init_script` 훅 사용 |
| `demo/` | 데모·전환 확인 화면과 테스트 음원(지우면 `tests/integration.tscn` 실패), `demo/probes/`의 `pgs_probe`·`android_services_probe` 진단 장면. 게임 장면을 쓰면 배포 프리셋에서 자동 제외 |
| `tests/` | 프레임워크 회귀 검사(게임 검사는 `game/tests/`에 별도 작성) |
| `docs/ARCHITECTURE.md`, `docs/CODEBASE_MAP.md`, `docs/DEVELOPMENT.md`, `docs/DEPENDENCIES.md`, `docs/GAME_SERVICES.md`, `docs/ANDROID_PLAY_GAMES.md`, `docs/ANDROID_SERVICES.md`, `docs/STORE_RELEASE.md`, `docs/ONESTORE.md`, `docs/PGS_ANDROID_DEPENDENCIES.txt`, `docs/ANDROID_SERVICES_DEPENDENCIES.txt` | 프레임워크 계약·의존성 근거·스토어 배포 절차 |
| `docs/template/` | 출처 버전의 변경·계획·검증 기록(읽기 전용 참고) |

### 게임에 맞게 수정·작성

| 경로 | 처리 방법 |
| --- | --- |
| `game/` | 게임 코드 위치(`game/README.md`의 API 안내 유지). 게임 검사는 `game/tests/`(내보내기 제외) |
| `config/game.cfg`, `config/products.json` | 아래 4단계에 따라 게임 값으로 수정 |
| `config/*.local.cfg` | 운영 ID·공개 키·`*_native_verified` 로컬 설정(Git·내보내기 제외) |
| `README.md` | 게임 소개로 교체 가능(개발 문서 링크와 `Dependency BOM` 섹션은 유지) |

### 기존 파일이 있으면 병합

| 경로 | 병합 기준 |
| --- | --- |
| `addons/godot_ai/`, `.codex/config.toml`, `.mcp.json` | 기본 MCP. 기존 설정이 있으면 필요한 서버 항목만 병합(사용자 선택 우선, [연결·교체](../DEVELOPMENT.md#godot-mcp)) |
| `project.godot`, `export_presets.cfg` | Autoload·렌더러·프리셋(`Android`, `iOS`, `Android Google Play`, `Android ONE store`, 개발 전용 `Web`). `tools/configure.gd`로 갱신 |
| `AGENTS.md` | Boundaries·Dependencies·Commands 규칙 유지 + 게임 결정 추가(유일한 지침 원본) |
| `CLAUDE.md` | 기존 파일이 있으면 `@AGENTS.md` 줄만 추가(지침 중복 금지) |
| `.github/workflows/ci.yml` | headless 통합 검사·`configure.gd` 동기화·문서 링크 검사 |
| `.gitignore`, `.gitattributes`, `.editorconfig` | Godot 캐시·빌드·서명 파일 제외 규칙 |

게임의 구현 계획과 검증 기록은 `docs/IMPLEMENTATION_PLAN.md`, `docs/VALIDATION.md` 등 게임 전용 문서로 따로 만든다.

## 4. 게임에 맞게 설정하기

**새 게임(2단계에서 빈 폴더에 복사한 경우):** 아래 한 명령이 스켈레톤 복사, `[app]` 설정, configure, 게임 검사를 한 번에 실행한다. 패키지 ID는 게임 고유값(`com.example.*` 금지, 영문 소문자·숫자와 점만 쓰고 `_`·`-` 불가), 방향은 `portrait`(기본)·`landscape`·`sensor`·`sensor_portrait`·`sensor_landscape` 중 하나다.

```bash
tools/new_game.sh "내 게임" com.mystudio.mygame portrait
```

- `godot`이 PATH에 없으면 `GODOT=/Applications/Godot.app/Contents/MacOS/Godot tools/new_game.sh ...`처럼 경로를 지정한다(macOS 기본 경로는 자동으로 찾는다). Godot이 4.7.2가 아니면 아무것도 바꾸지 않고 멈춘다.
- `game/`에 이미 게임 파일이 있으면 아무것도 바꾸지 않고 멈춘다. `config/products.json`에 예제 상품이 남아 있으면 `iap_enabled=false`로 꺼 두므로, 결제를 쓸 때는 상품을 정의한 뒤 다시 켜고 configure를 실행한다.
- 끝나면 버전·`build_number`와 쓰지 않는 기능 플래그만 아래 1·2번대로 확인하고 5단계로 간다.

**기존 게임이나 직접 구성하는 경우:**

1. `config/game.cfg`의 `[app]`을 수정한다: `name`, `version`(앱 버전), `build_number`, `android_package`, `ios_bundle`(`com.example.*` 금지), `orientation`, `main_scene`.
2. 쓰지 않는 기능은 `[features]`에서 `false`로 끈다. 상품은 `config/products.json`에 정의하며(`android`, `onestore`, `ios` 키), 배포 프리셋의 SDK 포함 옵션은 이 플래그에 맞춰 자동 설정된다. 결제를 켜 두면 예제 상품의 `com.example.*` ID도 게임 ID로 바꾸거나 예제 상품을 지운다.
3. 새 게임은 [examples/game_skeleton](../../examples/game_skeleton/README.md)을 `game/`에 복사해 시작한다. 직접 만든다면 저장 스키마·마이그레이션이 필요할 때 초기화 스크립트를 작성해 `[app] init_script`에 지정한다([game/README.md](../../game/README.md)).
4. `tools/configure.gd`를 실행해 `project.godot`과 `export_presets.cfg`에 반영하고 diff를 확인한다.

```bash
godot --headless --path . --script res://tools/configure.gd
```

- 실제 게임 서비스 ID와 서명 정보는 Git에 넣지 않는다([DEVELOPMENT.md](../DEVELOPMENT.md#설정), [ANDROID_PLAY_GAMES.md](../ANDROID_PLAY_GAMES.md)).
- `main_scene`을 게임 장면으로 바꾸고 `tools/configure.gd`를 실행하면 배포 프리셋에서 데모 파일이 빠진다.
- 이때 패키지·번들 ID나 결제를 켠 경우의 상품 ID가 `com.example`로 시작하면 configure가 파일을 바꾸지 않고 종료 코드 1로 끝나며 남은 항목을 출력한다. 출력된 값을 게임 ID로 바꾼 뒤 다시 실행한다.
- 결제를 쓰면 [examples/purchase_ledger](../../examples/purchase_ledger/README.md)를 `game/`에 복사하고, 출시 전 [STORE_RELEASE.md](../STORE_RELEASE.md) 점검표를 확인한다.

## 5. 출처 기록

게임의 `AGENTS.md` 프로젝트 정보에 아래 한 줄을 남긴다. 템플릿 파일을 의도적으로 수정·제외했다면 같은 곳에 짧게 적는다.

```text
- Template: godot-mobile-template v0.6.0 (https://github.com/harpuria/godot-mobile-template, commit <hash>), applied <YYYY-MM-DD>.
```

## 6. 검증

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --scene res://tests/integration.tscn
godot --headless --path . --scene res://tests/integration.tscn -- --disabled
godot --headless --path . --scene res://tests/integration.tscn -- --native
godot --headless --path . --scene res://examples/game_skeleton/tests/game_tests.tscn
python3 tools/check_docs.py
```

- 게임 스켈레톤을 복사했다면 `res://game/tests/game_tests.tscn`도 실행한다.
- 종료 코드 0, `INTEGRATION`·`GAME TESTS` 실패 0건, `SCRIPT ERROR`·`Parse Error` 없음, F5 실행 시 `main_scene` 열림과 초기화 스크립트 오류 없음을 확인한다. 기본 통합 검사는 `tests/fixtures/`의 검사 전용 설정을 쓰므로 게임이 상품·기능을 바꿔도 `tests/`를 고치지 않고 통과해야 한다.
- 이 결과는 데스크톱 기본 구조 검증이며 내보내기·네이티브·실기기 검증으로 보고하지 않는다.

## 템플릿 버전 업데이트

1. 현재 버전과 목표 버전 사이의 [CHANGELOG.md](CHANGELOG.md), 특히 “파생 게임 업데이트 시 주의”를 읽는다.
2. 템플릿 clone에서 두 버전 사이의 프레임워크 변경만 확인한다.

```bash
git -C /tmp/godot-mobile-template fetch --tags
git -C /tmp/godot-mobile-template diff v0.5.0 v0.6.0 -- autoload core services ui scenes demo tests tools addons examples native project.godot export_presets.cfg docs .github
```

3. 프레임워크 경로의 변경만 반영한다(`game/`, 게임이 바꾼 `config/` 값, 게임 문서는 덮어쓰지 않고 `config/game.cfg`는 새 키만 추가).
4. 위 검증 명령을 실행하고 F5로 확인한 뒤 출처 기록의 버전·커밋 해시·날짜를 갱신한다.
