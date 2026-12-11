$ErrorActionPreference = 'Stop'
$credentialPath = Join-Path $PSScriptRoot '.quant-client-token.dpapi'
if (-not (Test-Path -LiteralPath $credentialPath)) {
    throw 'Secure credentials are missing. Use the deployment credential setup first.'
}
$secure = Get-Content -LiteralPath $credentialPath -Raw | ConvertTo-SecureString
$payload = [System.Net.NetworkCredential]::new('', $secure).Password | ConvertFrom-Json
$priorApi = $env:QUANT_API_TOKEN
$priorStrategy = $env:STRATEGY_ADMIN_TOKEN
$priorUrl = $env:QUANT_API_URL
try {
    $env:QUANT_API_TOKEN = $payload.api_token
    $env:STRATEGY_ADMIN_TOKEN = $payload.strategy_token
    $env:QUANT_API_URL = 'https://irtiqaa.freemyip.com/quant'
    $exe = Join-Path $PSScriptRoot 'build/windows/x64/runner/Release-walk-forward-r1/binance_quant_ui.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        $exe = Join-Path $PSScriptRoot 'build/windows/x64/runner/Release/binance_quant_ui.exe'
    }
    if (-not (Test-Path -LiteralPath $exe)) { throw 'Build the Windows release before launching.' }
    Start-Process -FilePath $exe -WorkingDirectory $PSScriptRoot
}
finally {
    $env:QUANT_API_TOKEN = $priorApi
    $env:STRATEGY_ADMIN_TOKEN = $priorStrategy
    $env:QUANT_API_URL = $priorUrl
    $payload = $null
    $secure.Dispose()
}
