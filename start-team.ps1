# Poker Defense - start the Claude Code agent team (lead + coder + artist)
# Remote Control is on, so you can also steer it from the Claude app (Code tab) on your phone.
Set-Location $PSScriptRoot
$env:CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1"
claude --permission-mode acceptEdits --remote-control "poker-defense" "Read docs/lead-prompt.md and follow it exactly. Reply in Korean."
