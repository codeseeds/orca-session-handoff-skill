# orca-session-handoff

[Orca](https://orca.computer) 터미널 안에서 도는 Claude Code 세션이 **인계서를 쓰고 → 스스로 `/clear` 하고 → 새 세션에 인계서를 읽혀 이어서 진행**하게 하는 스킬.

A Claude Code skill that lets a session running inside an Orca terminal write a handoff note, clear itself, and have the fresh session pick the work back up.

## 왜 필요한가

Claude Code는 자기 세션에 `/clear`를 보낼 수 없다. 이 스킬은 보조 Orca 터미널을 하나 띄워, 그 터미널이 현재 응답이 끝나기를 기다렸다가 `/clear`를 보내고, 새 세션 기록이 생긴 것을 확인한 뒤 "인계서 {경로} 를 읽고 이어서 진행해줘."를 보낸다. 확신이 없는 단계에서는 보내지 않고 멈춘다(같은 문장을 두 번 보내 일이 두 번 도는 것을 막는다).

## 요구사항

- **Orca** — `orca` CLI가 PATH에 있을 것
- **Claude Code** — 세션이 Orca 터미널 안에서 돌 것(`ORCA_TERMINAL_HANDLE` 환경변수). Orca 밖이면 인계서만 쓰고 `/clear`는 사용자에게 맡긴다.
- **bash** (macOS 기본 bash 3.2 포함)

## 설치 (user scope 권장)

```bash
claude plugin marketplace add codeseeds/orca-session-handoff-skill
claude plugin install orca-session-handoff@orca-session-handoff --scope user
```

새 세션(또는 `/reload-plugins`)에서 스킬 목록에 `orca-session-handoff`가 보이면 된다.

> ⚠️ 예전 이름 `~/.claude/skills/session-handoff/`가 남아 있으면 같은 일을 하는 스킬이 두 벌 등록된다. 플러그인으로 옮겼다면 그 폴더는 지운다.

### 업데이트 / 제거

```bash
claude plugin marketplace update orca-session-handoff
claude plugin update orca-session-handoff@orca-session-handoff
claude plugin uninstall orca-session-handoff@orca-session-handoff
```

## 사용법

Orca 터미널 안의 Claude Code 세션에서:

```
인계서 쓰고 clear 하고 이어서 진행해줘
```

| 말한 것 | 하는 일 |
|---|---|
| clear · 세션 비우기 · 넘기기까지 | 정리 → 인계서 → 교체 예약 → 응답 종료 |
| 인계서만 | 인계서만 쓰고 clear까지 할지 묻는다 |
| "컨텍스트 찼어" | 인계하고 clear할지 묻는다 |

인계서는 기본으로 `~/.claude/handoffs/{프로젝트}-{YYYY-MM-DD-HHMM}.md`에 쓴다. 교체 중에는 입력창에 글을 쓰지 않는다. 실패하면 까닭이 보조 터미널 `orca-session-handoff`에 남는다(성공하면 탭이 저절로 닫힌다).

환경변수: `HANDOFF_IDLE_MS`(응답 종료 대기, 기본 600000), `HANDOFF_POLL_SECONDS`(새 세션 확인 대기, 기본 60).

## 라이선스

MIT
