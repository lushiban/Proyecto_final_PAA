param(
  [Parameter(Mandatory = $true)]
  [string]$ExecutablePath,
  [string]$SendToDir = (Join-Path $env:APPDATA 'Microsoft\Windows\SendTo')
)

$ErrorActionPreference = 'Stop'
$resolvedExe = (Resolve-Path -LiteralPath $ExecutablePath).Path
if (-not (Test-Path -LiteralPath $resolvedExe -PathType Leaf)) {
  throw "No se encontró el ejecutable de LocalDrop: $ExecutablePath"
}
if (-not (Test-Path -LiteralPath $SendToDir)) {
  New-Item -ItemType Directory -Path $SendToDir -Force | Out-Null
}
$shortcutPath = Join-Path $SendToDir 'LocalDrop.lnk'
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $resolvedExe
$shortcut.WorkingDirectory = Split-Path -Parent $resolvedExe
$shortcut.Description = 'Enviar archivos con LocalDrop'
$shortcut.Save()
Write-Output "Acceso directo registrado en $shortcutPath"
