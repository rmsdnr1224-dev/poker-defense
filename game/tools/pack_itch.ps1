# itch.io 업로드용 zip 만들기 (HTML5 는 index.html 이 zip 최상단에 있어야 한다)
# 먼저 tools\build_web.ps1 (또는 play.ps1) 로 build\web 을 만든 뒤 실행한다
. "$PSScriptRoot\godot.ps1"
$web = Join-Path $ProjectDir "build\web"
$zip = Join-Path $ProjectDir "build\poker-defense-web.zip"
if (-not (Test-Path (Join-Path $web "index.html"))) {
    Write-Output "NO BUILD: tools\build_web.ps1 를 먼저 돌리세요"
    exit 1
}
Remove-Item $zip -ErrorAction SilentlyContinue
Compress-Archive -Path (Join-Path $web "*") -DestinationPath $zip
Write-Output ("ZIP OK: $zip ({0:N1} MB)" -f ((Get-Item $zip).Length / 1MB))
