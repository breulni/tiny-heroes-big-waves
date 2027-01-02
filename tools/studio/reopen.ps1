# Builds the test place and opens it in our own Studio window; closes only the window of an earlier build of this script.
$root = Split-Path (Split-Path $PSScriptRoot)
$name = 'Heroes-dev'
$own = Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like "*tiny-heroes-big-waves*\build\$name*" }
if ($own) { $own | Stop-Process; Start-Sleep -Milliseconds 800 }
Set-Location $root
rojo build test.project.json -o "build\$name.rbxl" | Out-Null
$exe = (Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
Start-Process $exe -ArgumentList "`"$root\build\$name.rbxl`""
for ($i = 0; $i -lt 60; $i++) {
	Start-Sleep -Milliseconds 700
	if (Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like "*\$name*" }) { break }
}
Start-Sleep 3
# give the mapped files of this window back to Windows, otherwise it pushes other windows out of memory
Add-Type 'using System;using System.Runtime.InteropServices;public class Mem{[DllImport("psapi.dll")]public static extern bool EmptyWorkingSet(IntPtr h);}'
Get-Process RobloxStudioBeta | Where-Object { $_.MainWindowTitle -like "*\$name*" } | ForEach-Object { [void][Mem]::EmptyWorkingSet($_.Handle) }
"open, {0:n1} GB free" -f ((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB)
