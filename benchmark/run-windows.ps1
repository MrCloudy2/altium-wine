# SPDX-License-Identifier: LGPL-2.1-or-later
# powershell -ExecutionPolicy Bypass -File run-windows.ps1 [-Scenario full.scn] [-Runs 5]
# Result: results\windows-<time>.csv next to this script.
# Takes over the Altium window: do not touch mouse and keyboard while it runs.
# To stop early: create the file C:\altbench\stop
param([string]$Scenario = 'full.scn', [int]$Runs = 5)
$ErrorActionPreference = 'Stop'
$B = $PSScriptRoot; $C = 'C:\altbench'
if (-not (Test-Path "$B\$Scenario")) { throw "no scenario $Scenario" }
if (-not (Test-Path "$B\projects")) { throw 'the projects folder is missing, use the package from make-package.sh' }
if (Get-Process X2 -ErrorAction SilentlyContinue) { throw 'Altium is running. Save your work and close it first.' }
New-Item -ItemType Directory -Force $C, "$B\results" | Out-Null
Remove-Item "$C\stop", "$C\part.csv" -ErrorAction SilentlyContinue
Copy-Item "$B\altbench.cs", "$B\AltBench.pas", "$B\AltBench.PrjScr", "$B\$Scenario" $C -Force
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /platform:x64 /optimize+ /r:System.Drawing.dll "/out:$C\altbench.exe" "$C\altbench.cs"
if ($LASTEXITCODE) { throw 'compiling failed' }
$Out = "$B\results\windows-$(Get-Date -Format yyyyMMdd-HHmmss).csv"
$Lines = New-Object System.Collections.Generic.List[string]
$Lines.Add('system,run,test,metric,value,unit,note')
function Info($Name, $Text) { $Lines.Add("windows,0,info.$Name,text,0,," + ("$Text" -replace '[,\r\n]+', '; ')) }
Info cpu (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
Info memory ('{0:0} GB' -f ((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB))
Info gpu ((Get-CimInstance Win32_VideoController | ForEach-Object { "$($_.Name) $($_.DriverVersion) $($_.CurrentRefreshRate) Hz" }) -join '; ')
$Os = Get-CimInstance Win32_OperatingSystem
Info os "$($Os.Caption) $($Os.Version)"
Info governor ((powercfg /getactivescheme) -join ' ')
Info load_before (Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average
$Defender = 'unknown'; try { $Defender = (Get-MpComputerStatus).RealTimeProtectionEnabled } catch { }
Info defender $Defender
Info altium ((Get-Item 'C:\Program Files\Altium\*\X2.EXE' | ForEach-Object { $_.VersionInfo.ProductVersion }) -join ' ')
for ($R = 1; $R -le $Runs; $R++) {
    Write-Host "=== run $R of $Runs"
    if (Test-Path "$C\work") { Remove-Item "$C\work" -Recurse -Force }
    Copy-Item "$B\projects" "$C\work" -Recurse
    & "$C\altbench.exe" "$C\$Scenario" "$C\part.csv" windows $R
    if (Test-Path "$C\part.csv") {
        Get-Content "$C\part.csv" -Encoding UTF8 | Select-Object -Skip 1 | ForEach-Object { $Lines.Add($_) }
        Remove-Item "$C\part.csv"
    }
    [IO.File]::WriteAllLines($Out, $Lines)
    if (Test-Path "$C\stop") { Write-Host 'stopped'; break }
}
if (Test-Path "$C\shots") { Copy-Item "$C\shots" "$B\results" -Recurse -Force }   # pictures of failed tests
Write-Host "Result: $Out"
