param(
    [string]$Godot = (Join-Path $PSScriptRoot '../.tools/godot/Godot_v4.5.1-stable_win64_console.exe'),
    [switch]$TestOnly
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$engine = (Resolve-Path -LiteralPath $Godot).Path
$out = Join-Path $root 'build'
$release = Join-Path $out 'Hailing'
$envBefore = $env:APPDATA

function Invoke-HailingCheck {
    param([string]$Name, [string[]]$Options, [string]$Expect, [string]$Project = 'game')
    $log = Join-Path $out "$Name.log"
    & $engine --headless --path $Project @Options 2>&1 | Tee-Object -FilePath $log | Out-Host
    if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|Parse Error|SCRIPT ERROR|CrashHandlerException')) {
        throw "$Name failed, see $log"
    }
    if ($Expect -and !(Select-String -LiteralPath $log -Pattern $Expect)) {
        throw "$Name did not reach its expected result, see $log"
    }
}

Push-Location -LiteralPath $root
try {
    New-Item -ItemType Directory -Force -Path $release | Out-Null
    if ($engine.StartsWith((Join-Path $root '.tools'), [System.StringComparison]::OrdinalIgnoreCase)) {
        $env:APPDATA = (New-Item -Path '.tools/runtime' -ItemType Directory -Force).FullName
    }
    Invoke-HailingCheck -Name 'import' -Options @('--import')
    Invoke-HailingCheck -Name 'movement' -Options @('--script','../tests/movement/test_movement.gd','--','--town') -Expect 'Movement: .*0 failures'
    Invoke-HailingCheck -Name 'lamps' -Options @('--script','../tests/movement/test_lamps.gd') -Expect 'Lamps: .*0 failures'
    Invoke-HailingCheck -Name 'world' -Options @('--script','../tests/world/test_town.gd','--','--heroes') -Expect 'World: .*0 failures'
    Invoke-HailingCheck -Name 'playtest' -Options @('--script','../tests/playtest.gd') -Expect 'PLAYTEST .*0 failed'
    Invoke-HailingCheck -Name 'battle' -Project 'tests/battle' -Options @('--script','run.gd') -Expect 'battle checks=\d+ failures=0'
    if (!$TestOnly) {
        Invoke-HailingCheck -Name 'export' -Options @('--export-release','Windows Desktop')
        $exe = Join-Path $release 'Hailing.exe'
        $smokeLog = Join-Path $out 'release-test.log'
        $test = Join-Path $root 'tests/playtest.gd'
        $check = Start-Process -FilePath $exe -ArgumentList @('--headless','--script',"`"$test`"",'--log-file',"`"$smokeLog`"") -PassThru -Wait -WindowStyle Hidden
        if ($check.ExitCode -ne 0 -or !(Select-String -LiteralPath $smokeLog -Pattern 'PLAYTEST .*0 failed') -or (Select-String -LiteralPath $smokeLog -Pattern 'ERROR:')) {
            throw "Release tests failed, see $smokeLog"
        }
        Copy-Item -LiteralPath 'third_party/godot/LICENSE.txt','third_party/godot/COPYRIGHT.txt','PLAY.md' -Destination $release
        Compress-Archive -LiteralPath $release -DestinationPath (Join-Path $out 'Hailing-v0.1-P1-Windows.zip') -Force
        Get-FileHash -LiteralPath $exe -Algorithm SHA256 | Format-List
    }
} finally {
    $env:APPDATA = $envBefore
    Pop-Location
}
