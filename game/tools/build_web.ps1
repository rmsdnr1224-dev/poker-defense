# 웹 빌드 생성: build\web\index.html
# 1) 모든 씬을 잠깐 실행해 스크립트 오류 검사  2) 자체 검사(족보 판정 + 한 판 자동 실행)  3) 내보내기
. "$PSScriptRoot\godot.ps1"
$out = Join-Path $ProjectDir "build\web"
New-Item -ItemType Directory -Force $out | Out-Null
# build 폴더를 Godot 가 프로젝트 리소스로 읽지 않도록
New-Item -ItemType File -Force (Join-Path $ProjectDir "build\.gdignore") | Out-Null
& $GodotExe --headless --path $ProjectDir --import 2>&1 | Out-Null

$errors = @()
foreach ($scene in Get-ChildItem (Join-Path $ProjectDir "scenes") -Filter *.tscn) {
    $log = & $GodotExe --headless --path $ProjectDir "res://scenes/$($scene.Name)" --quit-after 30 2>&1 | Out-String
    if ($log -match "SCRIPT ERROR|Parse Error|Failed to load") { $errors += "[$($scene.Name)]`n$log" }
}
if ($errors) { Write-Output $errors; Write-Output "BUILD FAILED: script errors"; exit 1 }

$check = & $GodotExe --headless --path $ProjectDir --script res://tools/selftest.gd 2>&1 | Out-String
if ($LASTEXITCODE -ne 0 -or $check -match "SCRIPT ERROR") { Write-Output $check; Write-Output "BUILD FAILED: selftest"; exit 1 }

& $GodotExe --headless --path $ProjectDir --export-release "Web" "build/web/index.html" 2>&1 | Out-Null
if (Test-Path "$out\index.html") { Write-Output "BUILD OK: $out" } else { Write-Output "BUILD FAILED: export"; exit 1 }
