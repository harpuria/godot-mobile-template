# 게임 폴더 (`game/`)

게임 전용 장면, 스크립트, 에셋, 저장 스키마를 두는 폴더다.

## 시작하기

`config/game.cfg`의 `app/main_scene`을 게임의 첫 장면 경로로 변경한다.

처음 시작할 때는 [게임 스켈레톤 예제](../examples/game_skeleton/README.md)를 이 디렉터리로 복사한다.
타이틀·플레이·결과 장면, 일시정지·Android 뒤로가기, 저장, 번역, 게임 전용 검사(`game/tests/`, 내보내기 제외)가 들어 있다.

## 공통 기능 사용하기

기능별 단계와 예제는 [자주 하는 작업](../docs/HOWTO.md)에 있다.

- **광고:** `App.ads.show_rewarded("revive")`로 표시하고, 보상은 `rewarded_completed` 신호에서 지급한다.
- **구매:** `App.billing.purchase("REMOVE_ADS")`로 요청하고, 성공·취소·실패 신호를 처리한다.
- **저장:** `SaveManager.set_value("progress", {...})`로 값을 기록하고 필요 시 `SaveManager.flush()`로 즉시 저장한다.
- **설정:** `Settings.set_setting("my_option", value)`를 사용한다. `language`가 빈 값이면 기기 언어를 따른다.
- **사운드:** `AudioManager.play_sfx(stream)`으로 효과음을 재생한다.
- **장면:** `SceneManager.change_scene("res://game/main.tscn")`으로 화면을 전환한다.

> 게임 코드는 모바일 플랫폼 플러그인에 직접 의존하면 안 된다.

## 초기화 훅 작성 규칙

게임별 `schema_version`과 마이그레이션은 이 디렉터리의 초기화 스크립트에서 등록한다.
`config/game.cfg`의 `app/init_script`에 경로를 지정하면 `bootstrap`이 `App.initialize()` 전에 호출한다.

```gdscript
# game/game_init.gd — init_script="res://game/game_init.gd"
extends RefCounted

func before_app_initialize() -> void:
	SaveManager.schema_version = 2
	SaveManager.register_migration(1, func(old: Dictionary) -> Dictionary:
		old["new_field"] = 0
		return old)
```

## 구매 지급

게임은 `purchase_token`(네이티브)·`transaction_id`(Mock) 기준 중복 지급 방지와 영구 권한(entitlement) 정책을 직접 정의해야 한다.
시작점으로 `examples/purchase_ledger/purchase_ledger.gd`를 이 디렉터리로 복사해 지급 규칙을 수정한다([구매 처리 예제 안내](../examples/purchase_ledger/README.md)).
Mock 거래는 실제 결제 증거가 아니다. 프레임워크 검증용 데모·진단 장면과 음원은 `demo/`에 있다.
