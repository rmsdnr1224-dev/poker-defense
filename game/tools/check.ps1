# 스크립트 오류 검사 + 자체 검사 (족보 판정이 프로토타입과 같은지, 한 판 자동 실행)
. "$PSScriptRoot\godot.ps1"
& $GodotExe --headless --path $ProjectDir --import 2>&1 | Out-Null
$log = & $GodotExe --headless --path $ProjectDir --script res://tools/selftest.gd 2>&1 | Out-String
Write-Output $log
if ($LASTEXITCODE -ne 0 -or $log -match "SCRIPT ERROR") { exit 1 }
exit 0
