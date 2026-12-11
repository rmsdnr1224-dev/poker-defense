# 밸런스 회귀 테스트 (백로그 5번): 봇이 여러 판을 자동 플레이해 20/26/39 통과율·클리어율을 출력
# 규칙·수치는 바꾸지 않는다 — 결과만 본다 (밸런스 조정은 총괄)
#
#   tools\balance_test.ps1                    # 기본 100판 (판당 약 11초 → 약 20분)
#   tools\balance_test.ps1 -Games 300         # 더 정확하게 (약 1시간)
#   tools\balance_test.ps1 -Games 20          # 빨리 확인 (약 4분)
#   tools\balance_test.ps1 -Seed 12345        # 다른 난수로 비교
#
# 같은 -Games·-Seed 면 항상 같은 결과가 나온다 (회귀 비교용)
param(
	[int]$Games = 100,
	[int]$Seed = 20261124
)

. "$PSScriptRoot\godot.ps1"
# 긴 실행이라 화면에 바로 흘리면서 파일에도 남긴다 (중간 경과를 볼 수 있게)
# 판마다 새 파일: 옛 로그를 성공으로 오판하지 않고, 멈춰 있는 옛 Godot 이 파일을 잡고 있어도 막히지 않는다
$LogFile = Join-Path $env:TEMP ("poker-defense-balance-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".log")
& $GodotExe --headless --path $ProjectDir --script res://tools/balance_test.gd -- --games $Games --seed $Seed 2>&1 |
	Tee-Object -FilePath $LogFile
Write-Output "로그: $LogFile"
if (Select-String -Path $LogFile -Pattern "SCRIPT ERROR" -Quiet) { exit 1 }
if (-not (Select-String -Path $LogFile -Pattern "BALANCE TEST DONE" -Quiet)) { exit 1 }
exit 0
