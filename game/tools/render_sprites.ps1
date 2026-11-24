# FBX → 도트 스프라이트 PNG 렌더 (render_sprites.py 실행용 래퍼)
# 규격: docs/art/style-guide-v2.md 4-2 표. 출력은 Aseprite 로 가져가 정리한다 (4-3)
#
#   tools\render_sprites.ps1 -In D:\fbx\unit_heart_melee.fbx
#   tools\render_sprites.ps1 -In D:\fbx            # 폴더 안 FBX 전부
#   tools\render_sprites.ps1 -Test                 # FBX 없이 큐브로 동작 확인
#   tools\render_sprites.ps1 -In ... -Height 56    # 골리앗 48×56 같은 예외
param(
	[string]$In,
	[string]$Out,
	[int]$Height = 0,
	[switch]$Test
)

$Blender = "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe"  # Steam 설치본 Blender 5.3.0
$Py = Join-Path $PSScriptRoot "render_sprites.py"
$Repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
# 렌더 중간 산출물 (Aseprite 입력). art\src 는 .aseprite 원본(결정 16)이라 렌더물은 art\render 로 분리.
# ※ art/render 는 아직 .gitignore 에 없음 — git 제외 여부는 팀장 결정 대기
if (-not $Out) { $Out = Join-Path $Repo "art\render" }

if (-not (Test-Path $Blender)) { Write-Output "RENDER FAILED: Blender 없음 ($Blender)"; exit 1 }
if (-not $Test -and -not $In) { Write-Output "RENDER FAILED: -In <폴더|파일.fbx> 또는 -Test 가 필요합니다"; exit 1 }

$argv = @("--out", $Out)
if ($Test) { $argv += "--test" } else { $argv += @("--in", $In) }
if ($Height -gt 0) { $argv += @("--height", "$Height") }

& $Blender --background --python $Py -- @argv
if ($LASTEXITCODE -ne 0) { Write-Output "RENDER FAILED"; exit 1 }
Write-Output "RENDER OK: $Out"
exit 0
