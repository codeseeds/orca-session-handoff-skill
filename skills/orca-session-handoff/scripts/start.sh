#!/usr/bin/env bash
# 이 Claude 세션의 교체를 예약한다: start.sh <인계서 절대 경로>
# 종료 0 = 예약됨, 3 = Orca 밖, 그 밖 = 실패(아무것도 비우지 않음)
set -euo pipefail
fail() { printf '[인계] %s\n' "$2" >&2; exit "$1"; }

HANDOFF="${1:?인계서 절대 경로}"
PROMPT="인계서 $HANDOFF 를 읽고 이어서 진행해줘."
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

[ -n "${ORCA_TERMINAL_HANDLE:-}" ] && command -v orca >/dev/null || fail 3 "Orca 터미널이 아닙니다. /clear는 사용자가 직접 입력해야 합니다."
case "$HANDOFF" in /*) ;; *) fail 2 "인계서는 절대 경로로 주세요: $HANDOFF" ;; esac
[ -s "$HANDOFF" ] || fail 2 "인계서가 없거나 비어 있습니다: $HANDOFF"

[ -n "${CLAUDE_CODE_SESSION_ID:-}" ] || fail 2 "현재 세션 ID를 알 수 없습니다."
SESSION="$(find -L "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects" -maxdepth 2 -name "$CLAUDE_CODE_SESSION_ID.jsonl" | head -1)"
[ -n "$SESSION" ] || fail 2 "현재 세션 기록 파일을 찾지 못했습니다."

# 값은 파일로 넘긴다 — macOS bash 3.2의 %q는 한글을 깨뜨려 명령줄에 실을 수 없다
JOB="$(mktemp)"
printf '%s\n' "$ORCA_TERMINAL_HANDLE" "$SESSION" "$HANDOFF" "$PROMPT" >"$JOB"
CMD="$(printf '%q ' bash "$DIR/swap.sh" "$JOB")"
WT=current
[ -z "${ORCA_WORKTREE_ID:-}" ] || WT="id:$ORCA_WORKTREE_ID"
orca terminal create --worktree "$WT" --title orca-session-handoff --command "$CMD" --json >/dev/null || fail 2 "보조 터미널을 만들지 못했습니다."
printf '[인계] 예약했습니다. 이 응답이 끝나면 세션을 비우고 새 세션에 보냅니다: %s\n' "$PROMPT"
