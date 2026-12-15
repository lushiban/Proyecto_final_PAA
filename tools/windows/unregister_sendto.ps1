param(
  [string]$SendToDir = (Join-Path $env:APPDATA 'Microsoft\Windows\SendTo')
)

$ErrorActionPreference = 'Stop'
$shortcutPath = Join-Path $SendToDir 'LocalDrop.lnk'
if (Test-Path -LiteralPath $shortcutPath) {
  Remove-Item -LiteralPath $shortcutPath -Force
  Write-Output "Acceso directo eliminado: $shortcutPath"
} else {
  Write-Output "No existía acceso directo en $shortcutPath"
}
