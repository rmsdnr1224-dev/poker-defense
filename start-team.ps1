# Poker Defense - start the Claude Code agent team (lead + coder + artist)
# Remote Control is on, so you can also steer it from the Claude app (Code tab) on your phone.
# Model: Opus by default. If Opus is busy or unavailable (e.g. usage limit), it falls back to Sonnet
#        and tries Opus again at the start of each turn.
# Low-usage mode: run  .\start-team.ps1 -Model sonnet
param([string]$Model = "opus")
Set-Location $PSScriptRoot
$env:CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1"
$fallback = if ($Model -eq "opus") { "sonnet" } else { "haiku" }
claude --model $Model --fallback-model $fallback --permission-mode acceptEdits --remote-control "poker-defense" "Read docs/lead-prompt.md and follow it exactly. Reply in Korean."
