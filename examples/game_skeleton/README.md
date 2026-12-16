# 게임 스켈레톤 예제

새 게임의 출발점으로 쓰는 최소 구조다. 타이틀 → 플레이 → 결과 흐름, 일시정지, Android 뒤로가기, 저장, 번역, 게임 전용 검사를 포함한다.
`examples/`는 내보내기에서 제외되며 CI가 이 예제의 검사를 실행한다. 게임 코드는 이 폴더를 직접 불러오지 않고 `game/`으로 복사해 사용한다.

| 파일 | 역할 |
| --- | --- |
| `game_init.gd` | `app/init_script` 훅. 저장 스키마 버전과 번역(`locale/*.po`)을 등록한다 |
| `game_rules.gd` | 장면과 분리한 게임 규칙(10초 탭 점수). 여기부터 게임 규칙으로 교체한다 |
| `game_session.gd` | 예제 경로(`ROOT`), 장면 사이에 넘기는 결과, `SaveManager` 진행 기록을 관리한다 |
| `title.*`, `play.*`, `result.*` | 화면 세 개. UI는 스크립트에서 생성하고 `SceneManager`로 이동한다 |
| `locale/en.po`, `locale/ko.po` | 번역 파일. 저장 복구 팝업의 `SAVE_RECOVERY_*` 키를 포함한다 |
| `tests/game_tests.*` | 게임 전용 headless 검사 실행기 |

## 쓰는 법

저장소 루트에서 실행한다(비어 있는 `game/`, 즉 `README.md`만 있는 상태 기준, macOS/Linux 셸 예시).

```bash
# 1. 장면·스크립트와 번역·검사 폴더 복사 (.uid 제외)
cp examples/game_skeleton/*.gd examples/game_skeleton/*.tscn game/
cp -R examples/game_skeleton/locale examples/game_skeleton/tests game/
rm game/tests/*.uid

# 2. 예제 경로를 game/ 경로로 치환
grep -rl 'res://examples/game_skeleton' game | xargs perl -pi -e 's#res://examples/game_skeleton#res://game#g'
```

`.uid` 파일은 복사하지 않는다. 같은 UID가 두 곳에 있으면 Godot가 충돌을 경고하며, 다음 import 시 새 UID가 자동으로 만들어진다.

`config/game.cfg`의 `[app]`을 아래처럼 바꾸고 `tools/configure.gd`를 실행한다.
패키지·번들 ID가 `com.example`로 시작하면 configure가 오류로 끝나므로 게임 ID로 함께 바꾼다. 결제를 켜 두었다면 `config/products.json`의 예제 상품 ID도 바꾸거나 `[features] iap_enabled=false`로 끈다.

```ini
android_package="com.mystudio.mygame"
ios_bundle="com.mystudio.mygame"
main_scene="res://game/title.tscn"
init_script="res://game/game_init.gd"
```

```bash
godot --headless --path . --script res://tools/configure.gd
```

검사는 다음 명령으로 실행하며 종료 코드 0과 `GAME TESTS: N checks, 0 failures`를 확인한다.

```bash
godot --headless --path . --scene res://game/tests/game_tests.tscn
```

## 따르는 계약

- **초기화:** 검사 실행기도 `bootstrap`과 같은 순서(게임 훅 → `App.initialize()`)로 시작한다. F6으로 장면만 실행하면 훅이 호출되지 않아 번역 키가 그대로 보이므로 F5로 실행한다.
- **저장:** `SaveManager.set_value()` 후 `flush()`로 라운드 결과를 즉시 기록한다. JSON 숫자는 `int(...)`로 읽는다.
- **일시정지:** `SceneTree.paused`를 쓰지 않고 장면의 `paused` 값으로 규칙 진행만 멈춘다. `App.paused`(백그라운드)와 `App.back_requested`(Android 뒤로가기) 신호를 구독한다.
- **종료:** 타이틀 화면의 뒤로가기는 `App.request_quit()`으로 저장 후 종료한다.
- **번역:** 고정 문구는 번역 키를 `text`에 넣고, 숫자가 들어가는 문구는 `tr("KEY") % 값`을 쓴다. 언어를 추가하면 `game_init.gd`의 `LOCALES`와 `SettingsPanel.languages`를 함께 수정한다.
- **검사:** `game/tests/`는 모든 내보내기 프리셋에서 제외된다. 규칙을 바꾸면 `game_tests.gd`의 해당 검사도 같이 수정한다.

## 포함하지 않는 것

- 광고·결제 연동. API는 [game/README.md](../../game/README.md), 구매 지급은 [구매 처리 예제](../purchase_ledger/README.md)를 참고한다.
- 실행 중 언어 변경 시 이미 생성된 `tr()` 문구의 즉시 갱신(장면을 다시 열면 반영된다).
- 공통 테마·아트·사운드. 실기기 화면 검증(Safe Area, 회전, 터치)은 데스크톱 검사로 대신할 수 없다.
