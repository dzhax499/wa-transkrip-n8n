<#
.SYNOPSIS
  Membuat/menyalakan session WAHA "default" dengan NOWEB store aktif dan webhook ke n8n.
.EXAMPLE
  .\scripts\start-waha-session.ps1
#>

$ErrorActionPreference = "Stop"

$envFile = Join-Path $PSScriptRoot "..\.env"
$apiKey = "ganti-api-key-waha-kamu"
$wahaPort = "3000"

if (Test-Path $envFile) {
  Get-Content $envFile | ForEach-Object {
    if ($_ -match '^\s*WAHA_API_KEY\s*=\s*(.+)$') { $apiKey = $Matches[1].Trim() }
    if ($_ -match '^\s*WAHA_PORT\s*=\s*(.+)$') { $wahaPort = $Matches[1].Trim() }
  }
}

$baseUrl = "http://localhost:$wahaPort"
$headers = @{
  "X-Api-Key"    = $apiKey
  "Content-Type" = "application/json"
}

$body = @{
  name   = "default"
  start  = $true
  config = @{
    noweb    = @{
      store = @{
        enabled  = $true
        fullSync = $false
      }
    }
    webhooks = @(
      @{
        url    = "http://n8n:5678/webhook/wa-transkrip"
        events = @("message.any")
      }
    )
  }
} | ConvertTo-Json -Depth 6

Write-Host "Menghubungi WAHA di $baseUrl ..."
try {
  $res = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/sessions" -Headers $headers -Body $body
  Write-Host "Session 'default' berhasil dibuat & dijalankan!" -ForegroundColor Green
  $res | ConvertTo-Json -Depth 4
} catch {
  Write-Host "Session mungkin sudah ada — mencoba memperbarui konfigurasi & start ulang..." -ForegroundColor Yellow
  Invoke-RestMethod -Method Put -Uri "$baseUrl/api/sessions/default" -Headers $headers -Body $body | Out-Null
  Invoke-RestMethod -Method Post -Uri "$baseUrl/api/sessions/default/start" -Headers $headers | Out-Null
  Write-Host "Session 'default' berhasil diperbarui & dijalankan!" -ForegroundColor Green
}

Write-Host ""
Write-Host "Langkah selanjutnya:" -ForegroundColor Cyan
Write-Host "1. Buka WAHA Dashboard di $baseUrl/dashboard lalu scan QR WhatsApp kamu."
Write-Host "2. Buka n8n di http://localhost:5678, import workflows/wa-transkrip-n8n.json, lalu klik Active."
