# 밸런스 회귀 테스트 (백로그 5번): 봇이 여러 판을 자동 플레이해 20/26/39 통과율·클리어율을 출력
# 규칙·수치는 바꾸지 않는다 — 결과만 본다 (밸런스 조정은 총괄)
#
#   tools\balance_test.ps1                    # 기본 300판, 고정 시드 (약 1시간)
#   tools\balance_test.ps1 -Games 30          # 빨리 보기 (약 6분)
#   tools\balance_test.ps1 -Seed 12345        # 다른 난수로 비교
#
# 같은 -Games·-Seed 면 항상 같은 결과가 나온다 (회귀 비교용)
param(
	[int]$Games = 300,
	[int]$Seed = 20261124
)

. "$PSScriptRoot\godot.ps1"
$log = & $GodotExe --headless --path $ProjectDir --script res://tools/balance_test.gd -- --games $Games --seed $Seed 2>&1 | Out-String
Write-Output $log
if ($LASTEXITCODE -ne 0 -or $log -match "SCRIPT ERROR" -or $log -notmatch "BALANCE TEST DONE") { exit 1 }
exit 0
