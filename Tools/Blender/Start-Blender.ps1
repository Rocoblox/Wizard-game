# Opens a Blender window whose MCP bridge listens on the given port (default 9880).
# Usage:  powershell -File Tools\Blender\Start-Blender.ps1 -Port 9881 [-BlendFile file.blend]
param([int]$Port = 9880, [string]$BlendFile = "")

$blender = "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
$startup = Join-Path $PSScriptRoot "start_bridge.py"

$argList = @()
if ($BlendFile -ne "") { $argList += "`"$BlendFile`"" }
$argList += @("--python", "`"$startup`"", "--", "$Port")

Start-Process -FilePath $blender -ArgumentList $argList
