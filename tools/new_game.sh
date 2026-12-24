#!/usr/bin/env bash
# 새 게임을 게임 스켈레톤으로 시작한다: 스켈레톤 복사 → 경로 치환 → config/game.cfg [app] 수정 → configure → 게임 검사.
# 사용법: tools/new_game.sh "게임 이름" com.mystudio.mygame [portrait|landscape|sensor|sensor_portrait|sensor_landscape]
# Godot 실행 파일은 GODOT 환경변수 → PATH의 godot → macOS 기본 설치 경로 순서로 찾고, 4.7.2가 아니면 멈춘다.
# import·게임 검사 출력은 임시 로그 폴더에 남기며 실패하면 그 내용을 보여 준다.
# macOS 기본 bash(3.2)와 Linux에서 동작하도록 bash 4 문법과 GNU 전용 옵션을 쓰지 않는다.
set -euo pipefail

usage() {
	echo "Usage: tools/new_game.sh <name> <package_id> [orientation]" >&2
	echo "  orientation: portrait (default), landscape, sensor, sensor_portrait, sensor_landscape" >&2
	exit 2
}

[ $# -ge 2 ] && [ $# -le 3 ] || usage
NAME="$1"
PACKAGE="$2"
ORIENTATION="${3:-portrait}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail() {
	echo "new_game: $1" >&2
	exit 1
}

[ -n "$NAME" ] || fail "name is empty."
case "$NAME" in
	*\"* | *\\*) fail "name must not contain \" or \\." ;;
esac
# 같은 ID를 Android 패키지와 iOS 번들 ID로 함께 쓴다. iOS는 밑줄, Android는 하이픈을 받지 않으므로 둘 다 뺀다.
echo "$PACKAGE" | grep -Eq '^[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+$' \
	|| fail "package_id must look like com.mystudio.mygame (lowercase letters and digits, at least one dot; no _ or -)."
case "$PACKAGE" in
	com.example | com.example.*) fail "package_id must not start with com.example. Use the game's own ID." ;;
esac
case "$ORIENTATION" in
	portrait | landscape | sensor | sensor_portrait | sensor_landscape) ;;
	*) fail "invalid orientation: $ORIENTATION" ;;
esac

# game/에는 템플릿 안내 파일만 있어야 한다. 이미 게임이 있으면 덮어쓰지 않는다.
for entry in game/* game/.[!.]*; do
	[ -e "$entry" ] || continue
	case "$entry" in
		game/README.md | game/.gitkeep) ;;
		*) fail "game/ already has $entry. Run this only once, on a fresh copy of the template." ;;
	esac
done

if [ -n "${GODOT:-}" ]; then
	GODOT_BIN="$GODOT"
elif command -v godot >/dev/null 2>&1; then
	GODOT_BIN="$(command -v godot)"
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
	GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot
else
	fail "Godot 4.7.2 not found. Set GODOT=/path/to/Godot or add godot to PATH."
fi
GODOT_VERSION="$("$GODOT_BIN" --version 2>/dev/null | tail -n 1)" || GODOT_VERSION=""
case "$GODOT_VERSION" in
	4.7.2.*) ;;
	*) fail "Godot 4.7.2 is required, but $GODOT_BIN reports '${GODOT_VERSION:-no version}'. Set GODOT=/path/to/Godot 4.7.2." ;;
esac

# 단계별 Godot 출력은 로그 파일에 남기고, 실패하면 경로와 함께 보여 준다.
LOG_DIR="$(mktemp -d "${TMPDIR:-/tmp}/new_game.XXXXXX")"

echo "1/5 Copy game skeleton into game/"
cp examples/game_skeleton/*.gd examples/game_skeleton/*.tscn game/
cp -R examples/game_skeleton/locale examples/game_skeleton/tests game/
rm -f game/tests/*.uid
grep -rl 'res://examples/game_skeleton' game | xargs perl -pi -e 's#res://examples/game_skeleton#res://game#g'

echo "2/5 Update config/game.cfg [app]"
# [app] 섹션 안의 키만 바꾼다. 값은 환경변수로 넘겨 특수문자 해석을 피한다.
NG_NAME="$NAME" NG_PACKAGE="$PACKAGE" NG_ORIENTATION="$ORIENTATION" perl -0pi -e '
	my %v = (
		name => $ENV{NG_NAME}, android_package => $ENV{NG_PACKAGE}, ios_bundle => $ENV{NG_PACKAGE},
		orientation => $ENV{NG_ORIENTATION}, main_scene => "res://game/title.tscn",
		init_script => "res://game/game_init.gd",
	);
	s{(\[app\]\n.*?)(?=\n\[|\z)}{
		my $section = $1;
		for my $key (keys %v) {
			$section =~ s/^\Q$key\E=.*$/$key="$v{$key}"/m or die "missing [app] $key\n";
		}
		$section;
	}se or die "missing [app] section\n";
' config/game.cfg

# 예제 상품(com.example.*)이 남아 있으면 결제를 꺼 둔다. 결제를 쓰려면 상품을 정의한 뒤 다시 켠다.
if grep -q '"com\.example\.' config/products.json && grep -q '^iap_enabled=true' config/game.cfg; then
	perl -pi -e 's/^iap_enabled=true$/iap_enabled=false/' config/game.cfg
	IAP_NOTE="iap_enabled=false (config/products.json still has template example products)."
else
	IAP_NOTE=""
fi

echo "3/5 Import project"
IMPORT_LOG="$LOG_DIR/import.log"
status=0
"$GODOT_BIN" --headless --path . --editor --import --quit >"$IMPORT_LOG" 2>&1 || status=$?
if [ "$status" -ne 0 ] || grep -Eq "SCRIPT ERROR|Parse Error" "$IMPORT_LOG"; then
	cat "$IMPORT_LOG" >&2
	fail "Godot import failed. Log: $IMPORT_LOG"
fi

echo "4/5 Apply config (tools/configure.gd)"
"$GODOT_BIN" --headless --path . --script res://tools/configure.gd

echo "5/5 Run game tests"
LOG="$LOG_DIR/game_tests.log"
status=0
"$GODOT_BIN" --headless --path . --scene res://game/tests/game_tests.tscn >"$LOG" 2>&1 || status=$?
grep -E "^GAME TESTS" "$LOG" || true
if [ "$status" -ne 0 ] || ! grep -Eq "^GAME TESTS.*, 0 failures$" "$LOG" || grep -Eq "SCRIPT ERROR|Parse Error|FAIL:" "$LOG"; then
	cat "$LOG" >&2
	fail "game tests failed. Log: $LOG"
fi

echo
echo "Logs: $LOG_DIR"
echo "Created \"$NAME\" ($PACKAGE, $ORIENTATION). Main scene: res://game/title.tscn"
[ -z "$IAP_NOTE" ] || echo "Note: $IAP_NOTE"
echo "Next: replace game/game_rules.gd with the game's rules and record the template source in docs/game/README.md (docs/template/APPLYING.md, step 5)."
