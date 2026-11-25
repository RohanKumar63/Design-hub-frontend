<#
.SYNOPSIS
  Builds the Android app with MOCK data or REAL (server) data.

.EXAMPLE
  ./tool/build_apk.ps1 real              # real data, debug APK
  ./tool/build_apk.ps1 mock              # sample data, no server needed
  ./tool/build_apk.ps1 real -Release     # release APK
  ./tool/build_apk.ps1 real -Install     # build, then install on the phone
  ./tool/build_apk.ps1 real -Server https://my-server.example.com

.NOTES
  The switch itself lives in lib/core/config/api_config.dart
  (ApiConfig.useMockData, read from --dart-define=USE_MOCK).
  A plain `flutter build apk` / `flutter test` stays on mock data.
#>
param(
  # mock = bundled sample data; real = the backend at -Server.
  [Parameter(Position = 0)]
  [ValidateSet('mock', 'real')]
  [string]$Data = 'real',

  # Backend address (no /api at the end). Only used with `real`.
  [string]$Server = 'https://xrvchha4brib1ubwhpdr54me.200.234.46.28.sslip.io/',

  # Release build instead of debug.
  [switch]$Release,

  # Install on the connected phone (adb) after building.
  [switch]$Install
)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

$mode = if ($Release) { 'release' } else { 'debug' }
$defines = @()
if ($Data -eq 'real') {
  if ([string]::IsNullOrWhiteSpace($Server)) {
    throw 'Real data needs a server: add -Server https://...'
  }
  $defines += '--dart-define=USE_MOCK=false'
  $defines += "--dart-define=API_BASE_URL=$($Server.TrimEnd('/'))"
  Write-Host "Building $mode APK with REAL data from $Server" -ForegroundColor Green
} else {
  $defines += '--dart-define=USE_MOCK=true'
  Write-Host "Building $mode APK with MOCK data (no server)" -ForegroundColor Yellow
}

flutter build apk "--$mode" @defines
if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }

$apk = "build/app/outputs/flutter-apk/app-$mode.apk"
Write-Host "APK: $apk ($Data data)" -ForegroundColor Green

if ($Install) {
  adb install -r $apk
  if ($LASTEXITCODE -ne 0) { throw 'Install failed: is the phone connected and unlocked?' }
  Write-Host 'Installed on the phone.' -ForegroundColor Green
}
