# Windows Defender's exclusions for the build output of kyoten and the kama packages checked out beside it (the owner,
# 2026-12-18, AGENTS.kyoten.md, Build). Defender's machine-learning verdict quarantines a freshly built program now and
# then, which fails every case run after it, and in a mutation run would read as a mutation caught. Only folders named
# out/ are excluded, never a checkout or its sources. Run once a machine, in a PowerShell run as administrator:
#   powershell -ExecutionPolicy Bypass -File tools\defender-exclusions.ps1 [-Log <file>]
# It is safe to run again, as a package is cloned beside kyoten, and it ends with what Defender holds.
#Requires -RunAsAdministrator
param([string]$Log)
$ErrorActionPreference = 'Stop'
if ($Log) { Start-Transcript -Path $Log -Force | Out-Null }
$kyoten = Split-Path -Parent $PSScriptRoot
$beside = Split-Path -Parent $kyoten
# kyoten, and each worktree of it beside it: a * is one folder ("Matches a single folder", Microsoft's exclusions page),
# and an exclusion covers everything under the folder it names.
$paths = @(
    "$kyoten\out",
    "$beside\*\tools\kyoten\out",
    "$beside\*\tools\kyoten\tests\out",
    "$beside\*\tools\kyoten\tests\fixtures\*\out",
    "$beside\*\tools\fixtures\*\out",
    "$beside\*\engine\out",
    "$beside\*\engine\tests\out",
    "$beside\*\physics_jolt\out",
    "$beside\*\physics_jolt\tests\out",
    "$beside\*\templates\*\out",
    "$beside\*\examples\games\*\out"
)
# Each kama package beside kyoten: its out/, and those one and two folders down (tests\out, examples\cube\out).
foreach ($p in Get-ChildItem -Path $beside -Directory -Filter 'kama-*') {
    $paths += "$($p.FullName)\out", "$($p.FullName)\*\out", "$($p.FullName)\*\*\out"
}
Add-MpPreference -ExclusionPath $paths
$held = @((Get-MpPreference).ExclusionPath)
$missing = @($paths | Where-Object { $held -notcontains $_ })
"{0} paths asked, {1} missing from Defender's list" -f $paths.Count, $missing.Count
$missing | ForEach-Object { "missing: $_" }
$paths | ForEach-Object { "excluded: $_" }
$mp = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
& $mp -CheckExclusion -path "$kyoten\tools\kyoten\out\kyoten.exe"
& $mp -CheckExclusion -path "$kyoten\engine\src\frame"
if ($Log) { Stop-Transcript | Out-Null }
