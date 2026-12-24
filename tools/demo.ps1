param(
    [string]$Godot = (Join-Path $PSScriptRoot '../.tools/godot/Godot_v4.5.1-stable_win64_console.exe'),
    [switch]$TestOnly
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$engine = (Resolve-Path -LiteralPath $Godot).Path
$out = Join-Path $root 'build'
$release = Join-Path $out 'Hailing-v0.1.5'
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

function Test-HailingRelease {
    param([string]$Script, [string]$LogName, [string]$Expect, [string[]]$Extra = @())
    $log = Join-Path $out $LogName
    $test = Join-Path $root $Script
    $arguments = @('--headless','--quit-after','1200','--script',"`"$test`"",'--log-file',"`"$log`"")
    $check = Start-Process -FilePath (Join-Path $release 'Hailing.exe') -ArgumentList ($arguments + $Extra) -PassThru -Wait -WindowStyle Hidden
    if ($check.ExitCode -ne 0 -or !(Select-String -LiteralPath $log -Pattern $Expect) -or (Select-String -LiteralPath $log -Pattern 'ERROR:|Parse Error|SCRIPT ERROR')) {
        throw "Release tests failed, see $log"
    }
    Get-Content -LiteralPath $log -Encoding UTF8 | Select-String -Pattern $Expect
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
    Invoke-HailingCheck -Name 'duel-rules' -Project 'tests/battle' -Options @('--script','duel_test.gd') -Expect 'duel checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'duel-art' -Options @('--quit-after','100','--script','../tools/duel_art/check.gd') -Expect 'Duel art: 4/4 OK'
    Invoke-HailingCheck -Name 'runner' -Options @('--script','../tests/runner/run.gd') -Expect 'runner checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'duel-playtest' -Options @('--quit-after','1200','--script','../tests/duel_playtest.gd') -Expect 'DUEL-PLAYTEST \d+ checks, 0 failed'
    Invoke-HailingCheck -Name 'duel-motion' -Options @('--quit-after','1200','--script','../tests/duel_motion.gd') -Expect 'DUEL-MOTION .* errors=0'
    Invoke-HailingCheck -Name 'prairie' -Options @('--quit-after','1200','--script','../tests/prairie.gd') -Expect 'PRAIRIE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'p4-gallery' -Options @('--quit-after','1200','--script','../tests/p4_02.gd','--','--text') -Expect 'P4-02 gallery: \d+ checks, 0 failures'
    Invoke-HailingCheck -Name 'p4-rules' -Options @('--quit-after','1200','--script','../tests/p4_03.gd') -Expect 'P4_03 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'p4-growth' -Options @('--quit-after','1200','--script','../tests/p4_04.gd') -Expect 'P4_04 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'p4-integration' -Options @('--quit-after','1200','--script','../tests/p4_journey.gd') -Expect 'P4-UI checks=\d+ errors=0'
    if (!$TestOnly) {
        Invoke-HailingCheck -Name 'export' -Options @('--export-release','Windows Desktop')
        $exe = Join-Path $release 'Hailing.exe'
        Test-HailingRelease 'tests/playtest.gd' 'release-test.log' '^PLAYTEST \d+ checks, 0 failed'
        Test-HailingRelease 'tests/duel_playtest.gd' 'release-duel.log' '^DUEL-PLAYTEST \d+ checks, 0 failed'
        Test-HailingRelease 'tests/duel_motion.gd' 'release-motion.log' '^DUEL-MOTION .* errors=0'
        $saveId = [DateTime]::UtcNow.Ticks.ToString()
        Test-HailingRelease 'tests/prairie.gd' 'release-prairie.log' '^PRAIRIE checks=\d+ errors=0' @('--','--write',$saveId)
        Test-HailingRelease 'tests/prairie.gd' 'release-resume.log' '^PRAIRIE checks=\d+ errors=0' @('--','--read',$saveId)
        Test-HailingRelease 'tests/p4_journey.gd' 'release-p4.log' '^P4-UI checks=\d+ errors=0' @('--','--write',$saveId)
        Test-HailingRelease 'tests/p4_journey.gd' 'release-p4-read.log' '^P4-UI checks=\d+ errors=0' @('--','--read',$saveId)
        Copy-Item -LiteralPath 'third_party/godot/LICENSE.txt','third_party/godot/COPYRIGHT.txt','PLAY.md' -Destination $release
        Compress-Archive -LiteralPath $release -DestinationPath "$release-Windows.zip" -Force
        Get-FileHash -LiteralPath $exe -Algorithm SHA256 | Format-List
    }
} finally {
    $env:APPDATA = $envBefore
    Pop-Location
}
