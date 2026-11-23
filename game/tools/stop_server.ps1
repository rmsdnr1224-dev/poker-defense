# 휴대폰 테스트 서버와 HTTPS 터널 종료
param([int]$Port = 8080)
Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue |
    ForEach-Object { Stop-Process -Id $_.OwningProcess -Force }
Get-Process cloudflared -ErrorAction SilentlyContinue | Stop-Process -Force
Write-Output "Server and tunnel stopped"
