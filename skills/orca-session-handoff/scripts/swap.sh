#!/usr/bin/env bash
# 보조 터미널에서 돈다(start.sh가 띄운다): swap.sh <작업 파일: 대상 터미널 · 대상 세션 기록 · 인계서 · 보낼 문장, 한 줄씩>
# 순서: 대상이 쉴 때까지 대기 → /clear → 새 세션 기록 + 대기 → 문장 전송 → 새 기록에서 제출 확인.
# 새 세션을 확인하지 못하면 문장을 보내지 않고, 어느 단계도 다시 보내지 않는다(두 번 도는 일을 막는다).
set -euo pipefail
{ IFS= read -r TERMINAL; IFS= read -r SESSION; IFS= read -r HANDOFF; IFS= read -r PROMPT; } <"$1"
rm -f "$1"
PROJECT="$(dirname "$SESSION")"
IDLE_MS="${HANDOFF_IDLE_MS:-600000}"
POLL_SECONDS="${HANDOFF_POLL_SECONDS:-60}"
BEFORE="$(mktemp)"
trap 'rm -f "$BEFORE"' EXIT

say() { printf '[인계] %s\n' "$*"; }
stop() { say "멈춤 — $*"; exit 1; }
wait_idle() {
  local out
  out="$(orca terminal wait --terminal "$TERMINAL" --for tui-idle --timeout-ms "$1" --json)" || return 1
  grep -Eq '"satisfied": *true' <<<"$out"
}
send() { orca terminal send --terminal "$TERMINAL" --text "$1" --enter --wait-submit 10 --json >/dev/null; }
sessions() { find "$PROJECT" -maxdepth 1 -name '*.jsonl' | sort; }
created() { sessions | comm -13 "$BEFORE" -; }
poll() {
  local tries=0
  until "$@"; do
    tries=$((tries + 1))
    [ "$tries" -lt "$POLL_SECONDS" ] || return 1
    sleep 1
  done
}
session_changed() { [ -n "$(created)" ]; }
submitted() { grep -F '"type":"user"' "$NEW" | grep -qF "$PROMPT"; }

say "세션이 응답을 끝내기를 기다립니다"
wait_idle "$IDLE_MS" || stop "세션이 멈추지 않았습니다. 아무것도 보내지 않았습니다"
[ -s "$HANDOFF" ] || stop "인계서가 없습니다. 아무것도 보내지 않았습니다"

say "세션을 비웁니다"
sessions >"$BEFORE"
send /clear || stop "/clear를 보내지 못했습니다. 대상 터미널을 봐 주세요"
poll session_changed || stop "새 세션이 보이지 않습니다. 인계서 문장을 보내지 않았습니다: $PROMPT"
[ "$(created | wc -l)" -eq 1 ] || stop "새 세션 기록이 둘 이상이라 가리지 못합니다. 인계서 문장을 보내지 않았습니다: $PROMPT"
NEW="$(created)"
wait_idle 60000 || stop "새 세션이 준비되지 않았습니다. 인계서 문장을 보내지 않았습니다: $PROMPT"

say "인계서를 읽으라고 보냅니다"
send "$PROMPT" || stop "문장을 보내지 못했습니다. 대상 터미널을 봐 주세요: $PROMPT"
poll submitted || stop "새 세션 기록에서 문장을 확인하지 못했습니다. 다시 보내기 전에 대상 터미널을 봐 주세요"
say "새 세션이 이어받았습니다"
if [ -n "${ORCA_TERMINAL_HANDLE:-}" ]; then
  orca terminal close --terminal "$ORCA_TERMINAL_HANDLE" --json >/dev/null
fi
