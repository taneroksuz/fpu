# Implements the core for an FPGA board and prints its resources. Runs from any
# directory in Windows PowerShell.
#
#   .\fpga\run.ps1 vivado|quartus [variant ...]
#
# All variants of fpga\config.tcl are built when none is given. Reports go to
# build\fpga\<tool>\<variant>\. The tools cannot keep their projects on a
# network drive such as the WSL share \\wsl.localhost\..., for a checkout there
# the reports go to %LOCALAPPDATA%\<project>\fpga\<tool>\.
#
# Environment: VIVADO and QUARTUS_SH override the tool commands, FPGA_BUILD
# overrides the directory of the reports.

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("vivado", "quartus")]
    [string]$Tool,
    [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
    [string[]]$Variant = @()
)

$ErrorActionPreference = "Stop"

function Test-NetworkPath([string]$Path) {
    if ($Path.StartsWith("\\")) {
        return $true
    }
    $Drive = New-Object System.IO.DriveInfo ([IO.Path]::GetPathRoot($Path))
    return $Drive.DriveType -eq [IO.DriveType]::Network
}

$Vivado    = if ($env:VIVADO)     { $env:VIVADO }     else { "vivado" }
$QuartusSh = if ($env:QUARTUS_SH) { $env:QUARTUS_SH } else { "quartus_sh" }

$Fpga   = Convert-Path $PSScriptRoot
$Root   = Split-Path -Parent $Fpga
$Script = Join-Path $Fpga "$Tool\synthesis.tcl"
$Build  = if ($env:FPGA_BUILD) {
    $env:FPGA_BUILD
} elseif (Test-NetworkPath $Root) {
    Join-Path $env:LOCALAPPDATA "$(Split-Path -Leaf $Root)\fpga\$Tool"
} else {
    Join-Path $Root "build\fpga\$Tool"
}

# Tcl reads a backslash as an escape character
$Script   = $Script.Replace("\", "/")
$BuildArg = $Build.Replace("\", "/")

Write-Host "build directory: $Build"
New-Item -ItemType Directory -Force -Path $Build | Out-Null
Push-Location $Build
try {
    if (Test-Path "summary.txt") {
        Remove-Item "summary.txt"
    }
    switch ($Tool) {
        "vivado" {
            & $Vivado -nojournal -log vivado.log -mode batch -source $Script -tclargs $BuildArg @Variant
        }
        "quartus" {
            & $QuartusSh -t $Script $BuildArg @Variant
        }
    }
    if ($LASTEXITCODE -ne 0) {
        throw "$Tool failed with exit code $LASTEXITCODE"
    }
}
finally {
    Pop-Location
}
