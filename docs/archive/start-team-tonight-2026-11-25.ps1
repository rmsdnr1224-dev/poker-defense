# 2026-11-25 저녁 임시 실행: 어제처럼 에이전트 팀으로 진행 (근욱 님 지시). 귀가 후 저토큰 방식으로 다시 시작할 때 이 창은 닫는다.
Set-Location $PSScriptRoot
$env:CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1"
$p = @"
오늘 저녁(근욱 님 귀가 전까지)만 예외로 어제처럼 에이전트 팀으로 진행한다 (근욱 님 지시). CLAUDE.md의 '팀·팀원 만들지 않는다 / 서브에이전트 이름 금지' 규칙만 이번 세션에 한해 해제하고, 나머지 규칙(금지 사항, 아트·레퍼런스·라이선스 규칙, 보고 방식, 커밋)은 그대로 지킨다.
1. docs/archive/lead-prompt-2026-11-25.md 의 방식대로 리드로서 팀원 coder, artist 2명을 만든다. 팀원 모델은 sonnet.
2. 할 일 목록은 docs/backlog.md 의 '대기'를 위에서부터. 먼저 git status의 커밋 안 된 A6 UI 작업부터 마무리·확인·커밋한다. coder는 코드 항목, artist는 아트·사운드·아이콘 항목을 맡는다.
3. 멈추지 않고 계속한다. 항목 3개마다 docs/보고.md(5줄 이내: 끝낸 일/참고 레퍼런스/막힌 것/폰 테스트 주소) 갱신 후 커밋.
4. 근욱 님이 귀가해서 이 세션을 끝내면 그 시점까지 커밋되어 있어야 하므로 항목 하나 끝날 때마다 커밋한다.
한국어로 답한다.
"@
claude --model sonnet --fallback-model haiku --permission-mode acceptEdits --remote-control "poker-defense" $p
