# 웹빌드를 GitHub Pages(gh-pages 브랜치)에 올린다.
# 주소: https://rmsdnr1224-dev.github.io/poker-defense/  (반영까지 1~2분)
# 작업 중인 파일은 건드리지 않는다 (임시 인덱스만 사용).
$ErrorActionPreference = "Stop"
& "$PSScriptRoot\build_web.ps1"

$web = Resolve-Path "$PSScriptRoot\..\build\web"
$repo = Resolve-Path "$PSScriptRoot\..\.."
New-Item -ItemType File "$web\.nojekyll" -ErrorAction SilentlyContinue | Out-Null

$env:GIT_DIR = "$repo\.git"
$env:GIT_WORK_TREE = $web
$env:GIT_INDEX_FILE = "$env:TEMP\pages.index"
Remove-Item $env:GIT_INDEX_FILE -ErrorAction SilentlyContinue
try {
    Push-Location $web
    git add -f -A .
    $tree = (git write-tree).Trim()
    $commit = (git commit-tree $tree -m "웹빌드 배포 (GitHub Pages)").Trim()
    git push origin "${commit}:refs/heads/gh-pages" --force
} finally {
    Pop-Location
    Remove-Item Env:GIT_DIR, Env:GIT_WORK_TREE, Env:GIT_INDEX_FILE -ErrorAction SilentlyContinue
}
Write-Host "`n완료: https://rmsdnr1224-dev.github.io/poker-defense/  (1~2분 뒤 반영)"
