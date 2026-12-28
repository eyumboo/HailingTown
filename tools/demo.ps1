param(
    [string]$Godot = (Join-Path $PSScriptRoot '../.tools/godot/Godot_v4.5.1-stable_win64_console.exe'),
    [switch]$TestOnly
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$engine = (Resolve-Path -LiteralPath $Godot).Path
$out = Join-Path $root 'build'
$release = Join-Path $out 'Hailing-v0.2.11'
$envBefore = $env:APPDATA

# 只给仍需从旧试验入口回归的测试传 --lab。普通发行默认关闭。
function Get-HailingTestArguments {
    param([string[]]$Flags, [string]$Script)
    if ($Script -match '(^|/)(duel_motion|duel_playtest|p4_journey|p4_trip|p5_adventure|p6_04_trip|p6_adventure|p7_04|p7_motion|p8_families|p8_travel|prairie|review_history|wave_04|wave_trip)\.gd$') {
        if ($Flags -notcontains '--') { $Flags += '--' }
        $Flags += '--lab'
    }
    return $Flags
}

function Invoke-HailingCheck {
    param([string]$Name, [string[]]$Options, [string]$Expect, [string]$Project = 'game')
    $log = Join-Path $out "$Name.log"
    $testPath = $Options | Where-Object { $_ -like '*.gd' } | Select-Object -First 1
    $Options = @(Get-HailingTestArguments -Flags $Options -Script $testPath)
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
    $Extra = @(Get-HailingTestArguments -Flags $Extra -Script $Script)
    $frameLimit = if ($Script -eq 'tests/p17_01.gd') { '6000' } else { '2400' }
    $arguments = @('--headless','--quit-after',$frameLimit,'--script',"`"$test`"",'--log-file',"`"$log`"")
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
    Invoke-HailingCheck -Name 'sliding' -Options @('--quit-after','1200','--script','../tests/movement/test_sliding.gd') -Expect 'Sliding: \d+ checks, 0 failures'
    Invoke-HailingCheck -Name 'world' -Options @('--script','../tests/world/test_town.gd','--','--heroes') -Expect 'World: .*0 failures'
    Invoke-HailingCheck -Name 'playtest' -Options @('--quit-after','2400','--script','../tests/playtest.gd') -Expect 'PLAYTEST .*0 failed'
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
    Invoke-HailingCheck -Name 'p4-art' -Options @('--quit-after','1200','--script','../tests/p4_01.gd') -Expect 'P4-01 OK frames=.*trials=50'
    Invoke-HailingCheck -Name 'p4-integration' -Options @('--quit-after','1200','--script','../tests/p4_journey.gd') -Expect 'P4-UI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'wave-art' -Options @('--quit-after','1200','--script','../tests/wave2_01.gd') -Expect 'Wave2 art: 45 new, 5 existing, [1-9]\d* alpha samples, 0 errors'
    Invoke-HailingCheck -Name 'wave-gallery' -Options @('--quit-after','1200','--script','../tests/wave_02.gd','--','--live') -Expect 'Wave-02 gallery live=true art=true: \d+ checks, 0 failures'
    Invoke-HailingCheck -Name 'wave-rules' -Options @('--quit-after','1200','--script','../tests/wave_03.gd') -Expect 'WAVE_03 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'wave2-rules' -Options @('--quit-after','1200','--script','../tests/wave2_03.gd') -Expect 'WAVE2_03 samples=45 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'trial-feedback' -Options @('--quit-after','600','--script','../tests/trial_feedback.gd') -Expect 'TRIAL feedback checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'wave-reviews' -Options @('--quit-after','1200','--script','../tests/wave_04.gd') -Expect 'WAVE_04 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'wave-trip' -Options @('--quit-after','1200','--script','../tests/wave_trip.gd') -Expect 'WAVE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'coast-world' -Options @('--quit-after','1200','--script','../tests/p5_02.gd') -Expect 'P5-02: \d+ checks, 0 failures'
    Invoke-HailingCheck -Name 'coast-combat' -Options @('--quit-after','1200','--script','../tests/p5_03.gd') -Expect 'P5_03 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'coast-save' -Options @('--quit-after','2400','--script','../tests/p5_04.gd') -Expect 'P5_04 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'coast-trip' -Options @('--quit-after','1200','--script','../tests/p5_adventure.gd') -Expect 'P5-UI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'vault-world' -Options @('--quit-after','1200','--script','../tests/p6_02.gd') -Expect 'P6-02: \d+ checks, 0 failures'
    Invoke-HailingCheck -Name 'vault-combat' -Options @('--quit-after','1200','--script','../tests/p6_03.gd') -Expect 'P6_03 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'vault-save' -Options @('--quit-after','2400','--script','../tests/p6_04.gd') -Expect 'P6_04 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'vault-menus' -Options @('--quit-after','1200','--script','../tests/p6_04_trip.gd') -Expect 'P6_04_TRIP checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'vault-trip' -Options @('--quit-after','1200','--script','../tests/p6_adventure.gd') -Expect 'P6-UI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'wild-turns' -Options @('--quit-after','1200','--script','../tests/p7_02.gd') -Expect 'P7-02: \d+ checks, \d+ frames, 0 failures'
    Invoke-HailingCheck -Name 'skill-ink' -Options @('--quit-after','1200','--script','../tests/p7_03.gd') -Expect 'P7_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'battle-speed' -Options @('--quit-after','1200','--script','../tests/p7_04.gd','--','--comic') -Expect 'P7_04 checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'motion-room' -Options @('--quit-after','1200','--script','../tests/p7_motion.gd') -Expect 'P7-UI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'glass-coast_moves' -Options @('--quit-after','1200','--script','../tests/p8_coast_moves.gd') -Expect 'P8_COAST_MOVES checks=\d+ errors=0 frames=\d+'
    Invoke-HailingCheck -Name 'glass-crest' -Options @('--quit-after','1200','--script','../tests/p8_crest.gd') -Expect 'P8_CREST PASS families=49 frames=\d+ checks=\d+ failures=0'
    Invoke-HailingCheck -Name 'glass-panels' -Options @('--quit-after','1200','--script','../tests/p8_panels.gd') -Expect 'P8 panels checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'glass-families' -Options @('--quit-after','1200','--script','../tests/p8_families.gd') -Expect 'P8-FAMILY families=58 forms=164 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'glass-travel' -Options @('--quit-after','1200','--script','../tests/p8_travel.gd') -Expect 'P8-TRAVEL checks=\d+ errors=0 frames=1677'
    Invoke-HailingCheck -Name 'care-01' -Options @('--quit-after','1200','--script','../tests/p9_01.gd') -Expect 'P9_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'care-03' -Options @('--quit-after','1200','--script','../tests/p9_03.gd') -Expect 'P9_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'care-04' -Options @('--quit-after','1200','--script','../tests/p9_04.gd') -Expect 'P9_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'care-balance' -Options @('--quit-after','1200','--script','../tests/p9_balance.gd') -Expect 'P9-BALANCE matches=96 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'care-tour' -Options @('--quit-after','1200','--script','../tests/p9_tour.gd') -Expect 'P9-TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-02' -Options @('--quit-after','1200','--script','../tests/p10_02.gd') -Expect 'P10_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-03' -Options @('--quit-after','1200','--script','../tests/p10_03.gd') -Expect 'P10_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-04' -Options @('--quit-after','1200','--script','../tests/p10_04.gd') -Expect 'P10_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-difficulty' -Options @('--quit-after','1200','--script','../tests/p10_difficulty.gd') -Expect 'P10-DIFFICULTY matches=168 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-field' -Options @('--quit-after','1200','--script','../tests/p10_difficulty.gd','--','--field') -Expect 'P10-DIFFICULTY matches=72 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-01' -Options @('--quit-after','1200','--script','../tests/p10_01.gd') -Expect 'P10_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'tactics-tour' -Options @('--quit-after','1200','--script','../tests/p10_tour.gd') -Expect 'P10-TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-01' -Options @('--quit-after','2400','--script','../tests/p11_01.gd') -Expect 'P11_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-02' -Options @('--quit-after','2400','--script','../tests/p11_02.gd') -Expect 'P11_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-03' -Options @('--quit-after','2400','--script','../tests/p11_03.gd') -Expect 'P11_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-04' -Options @('--quit-after','2400','--script','../tests/p11_04.gd') -Expect 'P11_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-rooms' -Options @('--quit-after','2400','--script','../tests/p11_rooms.gd') -Expect 'P11_ROOMS checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-guide' -Options @('--quit-after','2400','--script','../tests/p11_guide.gd') -Expect 'P11_GUIDE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-hud' -Options @('--quit-after','2400','--script','../tests/p11_hud.gd') -Expect 'P11_HUD checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-tour' -Options @('--quit-after','2400','--script','../tests/p11_tour.gd') -Expect 'P11_tour checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'life-jobs' -Options @('--quit-after','2400','--script','../tests/p11_jobs.gd') -Expect 'P11_JOBS checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-01' -Options @('--quit-after','2400','--script','../tests/p12_01.gd') -Expect 'P12_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-02' -Options @('--quit-after','2400','--script','../tests/p12_02.gd') -Expect 'P12_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-03' -Options @('--quit-after','2400','--script','../tests/p12_03.gd') -Expect 'P12_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-04' -Options @('--quit-after','2400','--script','../tests/p12_04.gd') -Expect 'P12_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-guide' -Options @('--quit-after','2400','--script','../tests/p12_guide.gd') -Expect 'P12_GUIDE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-hidden' -Options @('--quit-after','2400','--script','../tests/p12_hidden.gd') -Expect 'P12_HIDDEN checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-collection' -Options @('--quit-after','2400','--script','../tests/p12_collection.gd') -Expect 'P12_COLLECTION checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'habitat-tour' -Options @('--quit-after','2400','--script','../tests/p12_tour.gd') -Expect 'P12_TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-02' -Options @('--quit-after','2400','--script','../tests/p13_02.gd') -Expect 'P13_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-03' -Options @('--quit-after','2400','--script','../tests/p13_03.gd') -Expect 'P13_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-04' -Options @('--quit-after','2400','--script','../tests/p13_04.gd') -Expect 'P13_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-cup' -Options @('--quit-after','2400','--script','../tests/p13_cup.gd') -Expect 'P13_CUP matches=48 families=58 relays=15 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-lab' -Options @('--quit-after','2400','--script','../tests/p13_lab.gd') -Expect 'P13_LAB checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-filter' -Options @('--quit-after','2400','--script','../tests/p13_filter.gd') -Expect 'P13_FILTER checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-ui' -Options @('--quit-after','2400','--script','../tests/p13_ui.gd') -Expect 'P13_UI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-paths' -Options @('--quit-after','2400','--script','../tests/p13_paths.gd') -Expect 'P13_PATHS checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'cup-ladder' -Options @('--quit-after','2400','--script','../tests/p13_ladder.gd') -Expect 'P13_LADDER checks=\d+ errors=0 wins=24'
    Invoke-HailingCheck -Name 'cup-tour' -Options @('--quit-after','2400','--script','../tests/p13_tour.gd') -Expect 'P13_TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-02' -Options @('--quit-after','3000','--script','../tests/p14_02.gd') -Expect 'P14_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-03' -Options @('--quit-after','3000','--script','../tests/p14_03.gd') -Expect 'P14_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-03_balance' -Options @('--quit-after','3000','--script','../tests/p14_03_balance.gd') -Expect 'P14_03_BALANCE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-04' -Options @('--quit-after','3000','--script','../tests/p14_04.gd') -Expect 'P14_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-atlas' -Options @('--quit-after','3000','--script','../tests/p14_atlas.gd') -Expect 'P14_ATLAS checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-bui' -Options @('--quit-after','3000','--script','../tests/p14_bui.gd') -Expect 'P14_BUI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-isle' -Options @('--quit-after','3000','--script','../tests/p14_isle.gd') -Expect 'P14_ISLE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-console' -Options @('--quit-after','3000','--script','../tests/p14_console.gd') -Expect 'P14_CONSOLE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'isle-tour' -Options @('--quit-after','3000','--script','../tests/p14_tour.gd') -Expect 'P14_TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-01' -Options @('--quit-after','3000','--script','../tests/p15_01.gd') -Expect 'P15_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-02' -Options @('--quit-after','3000','--script','../tests/p15_02.gd') -Expect 'P15_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-03' -Options @('--quit-after','3000','--script','../tests/p15_03.gd') -Expect 'P15_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-04' -Options @('--quit-after','3000','--script','../tests/p15_04.gd') -Expect 'P15_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-chart' -Options @('--quit-after','3000','--script','../tests/p15_chart.gd') -Expect 'P15_CHART checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-bui' -Options @('--quit-after','3000','--script','../tests/p15_bui.gd') -Expect 'P15_BUI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-audio' -Options @('--quit-after','3000','--script','../tests/p15_audio.gd') -Expect 'P15_AUDIO checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-run' -Options @('--quit-after','3000','--script','../tests/p15_run.gd') -Expect 'P15_RUN checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'dive-tour' -Options @('--quit-after','3000','--script','../tests/p15_tour.gd') -Expect 'P15_TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-01' -Options @('--quit-after','3000','--script','../tests/p16_01.gd') -Expect 'P16_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-02' -Options @('--quit-after','3000','--script','../tests/p16_02.gd') -Expect 'P16_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-03' -Options @('--quit-after','3000','--script','../tests/p16_03.gd') -Expect 'P16_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-04' -Options @('--quit-after','3000','--script','../tests/p16_04.gd') -Expect 'P16_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-chart' -Options @('--quit-after','3000','--script','../tests/p16_chart.gd') -Expect 'P16_CHART checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-bui' -Options @('--quit-after','3000','--script','../tests/p16_bui.gd') -Expect 'P16_BUI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-guide' -Options @('--quit-after','3000','--script','../tests/p16_guide.gd') -Expect 'P16_GUIDE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-run' -Options @('--quit-after','3000','--script','../tests/p16_run.gd') -Expect 'P16_RUN checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-tour' -Options @('--quit-after','3000','--script','../tests/p16_tour.gd') -Expect 'P16_TOUR checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-sky' -Options @('--quit-after','3000','--script','../tests/p16_sky.gd') -Expect 'P16_SKY checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'awake-inspect' -Options @('--quit-after','3000','--script','../tests/p16_inspect.gd') -Expect 'P16_INSPECT checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-01' -Options @('--quit-after','6000','--script','../tests/p17_01.gd') -Expect 'P17_01 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-02' -Options @('--quit-after','3000','--script','../tests/p17_02.gd') -Expect 'P17_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-03' -Options @('--quit-after','3000','--script','../tests/p17_03.gd') -Expect 'P17_03 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-04' -Options @('--quit-after','3000','--script','../tests/p17_04.gd') -Expect 'P17_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-map' -Options @('--quit-after','3000','--script','../tests/p17_map.gd') -Expect 'P17_MAP checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-bui' -Options @('--quit-after','3000','--script','../tests/p17_bui.gd') -Expect 'P17_BUI checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-bui-art' -Options @('--quit-after','3000','--script','../tests/p17_bui_art.gd') -Expect 'P17_BUI_ART checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-guide' -Options @('--quit-after','3000','--script','../tests/p17_guide.gd') -Expect 'P17_GUIDE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-cast' -Options @('--quit-after','3000','--script','../tests/p17_cast.gd') -Expect 'P17_CAST checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-field' -Options @('--quit-after','3000','--script','../tests/p17_field.gd') -Expect 'P17_FIELD checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rust-route' -Options @('--quit-after','3000','--script','../tests/p17_route.gd') -Expect 'P17_ROUTE checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rare-integration' -Options @('--quit-after','2400','--script','../tests/p18_00.gd') -Expect 'P18_00 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rare-trails' -Options @('--quit-after','2400','--script','../tests/p18_02.gd') -Expect 'P18_02 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rare-performance' -Options @('--quit-after','2400','--script','../tests/p18_03.gd') -Expect 'P18_03 checks=\d+ errors=0 forms=164 ready=164'
    Invoke-HailingCheck -Name 'rare-room' -Options @('--quit-after','2400','--script','../tests/p18_04.gd') -Expect 'P18_04 checks=\d+ errors=0'
    Invoke-HailingCheck -Name 'rare-trip' -Options @('--quit-after','2400','--script','../tests/p18_04_trip.gd') -Expect 'P18_04_TRIP checks=\d+ errors=0'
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
        Test-HailingRelease 'tests/wave_trip.gd' 'release-wave.log' '^WAVE checks=\d+ errors=0'
        Test-HailingRelease 'tests/wave2_01.gd' 'release-wave-art.log' '^Wave2 art: 45 new, 5 existing, [1-9]\d* alpha samples, 0 errors'
        Test-HailingRelease 'tests/wave_02.gd' 'release-wave-gallery.log' '^Wave-02 gallery live=true art=true: \d+ checks, 0 failures' @('--','--live')
        Test-HailingRelease 'tests/wave_03.gd' 'release-wave-rules.log' '^WAVE_03 checks=\d+ failures=0'
        Test-HailingRelease 'tests/wave2_03.gd' 'release-wave2-rules.log' '^WAVE2_03 samples=45 checks=\d+ failures=0'
        Test-HailingRelease 'tests/trial_feedback.gd' 'release-trial-feedback.log' '^TRIAL feedback checks=\d+ errors=0'
        Test-HailingRelease 'tests/movement/test_sliding.gd' 'release-sliding.log' '^Sliding: \d+ checks, 0 failures'
        Test-HailingRelease 'tests/wave_04.gd' 'release-reviews-write.log' '^WAVE_04 checks=\d+ failures=0' @('--','--write',$saveId)
        Test-HailingRelease 'tests/wave_04.gd' 'release-reviews-read.log' '^WAVE_04 checks=\d+ failures=0' @('--','--read',$saveId)
        Test-HailingRelease 'tests/p5_02.gd' 'release-coast-world.log' '^P5-02: \d+ checks, 0 failures'
        Test-HailingRelease 'tests/p5_03.gd' 'release-coast-combat.log' '^P5_03 checks=\d+ failures=0'
        Test-HailingRelease 'tests/p5_04.gd' 'release-coast-save.log' '^P5_04 checks=\d+ failures=0'
        Test-HailingRelease 'tests/p5_adventure.gd' 'release-coast-write.log' '^P5-UI checks=\d+ errors=0' @('--','--write',$saveId)
        Test-HailingRelease 'tests/p5_adventure.gd' 'release-coast-read.log' '^P5-UI checks=\d+ errors=0' @('--','--read',$saveId)
        Test-HailingRelease 'tests/p6_02.gd' 'release-vault-world.log' '^P6-02: \d+ checks, 0 failures'
        Test-HailingRelease 'tests/p6_03.gd' 'release-vault-combat.log' '^P6_03 checks=\d+ failures=0'
        Test-HailingRelease 'tests/p6_04.gd' 'release-vault-save.log' '^P6_04 checks=\d+ failures=0'
        Test-HailingRelease 'tests/p6_04_trip.gd' 'release-vault-menus-write.log' '^P6_04_TRIP checks=\d+ failures=0' @('--','--write',$saveId)
        Test-HailingRelease 'tests/p6_04_trip.gd' 'release-vault-menus-read.log' '^P6_04_TRIP checks=\d+ failures=0' @('--','--read',$saveId)
        Test-HailingRelease 'tests/p6_adventure.gd' 'release-vault-trip-write.log' '^P6-UI checks=\d+ errors=0' @('--','--write',$saveId)
        Test-HailingRelease 'tests/p6_adventure.gd' 'release-vault-trip-read.log' '^P6-UI checks=\d+ errors=0' @('--','--read',$saveId)
        Test-HailingRelease 'tests/p7_02.gd' 'release-wild-turns.log' '^P7-02: \d+ checks, \d+ frames, 0 failures'
        Test-HailingRelease 'tests/p7_03.gd' 'release-skill-ink.log' '^P7_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p7_04.gd' 'release-battle-speed.log' '^P7_04 checks=\d+ failures=0' @('--','--comic')
        Test-HailingRelease 'tests/p7_motion.gd' 'release-motion-room.log' '^P7-UI checks=\d+ errors=0'
        Test-HailingRelease 'tests/p8_coast_moves.gd' 'release-glass-coast_moves.log' '^P8_COAST_MOVES checks=\d+ errors=0 frames=\d+'
        Test-HailingRelease 'tests/p8_crest.gd' 'release-glass-crest.log' '^P8_CREST PASS families=49 frames=\d+ checks=\d+ failures=0'
        Test-HailingRelease 'tests/p8_panels.gd' 'release-glass-panels.log' '^P8 panels checks=\d+ errors=0'
        Test-HailingRelease 'tests/p8_families.gd' 'release-glass-families.log' '^P8-FAMILY families=58 forms=164 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p8_travel.gd' 'release-glass-travel.log' '^P8-TRAVEL checks=\d+ errors=0 frames=1677'
        Test-HailingRelease 'tests/p9_01.gd' 'release-care-01.log' '^P9_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p9_03.gd' 'release-care-03.log' '^P9_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p9_04.gd' 'release-care-04.log' '^P9_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p9_balance.gd' 'release-care-balance.log' '^P9-BALANCE matches=96 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p9_tour.gd' 'release-care-tour.log' '^P9-TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p10_02.gd' 'release-tactics-02.log' '^P10_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p10_03.gd' 'release-tactics-03.log' '^P10_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p10_04.gd' 'release-tactics-04.log' '^P10_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p10_difficulty.gd' 'release-tactics-difficulty.log' '^P10-DIFFICULTY matches=168 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p10_difficulty.gd' 'release-tactics-field.log' '^P10-DIFFICULTY matches=72 checks=\d+ errors=0' @('--','--field')
        Test-HailingRelease 'tests/p10_01.gd' 'release-tactics-01.log' '^P10_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p10_tour.gd' 'release-tactics-tour.log' '^P10-TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_01.gd' 'release-life-01.log' '^P11_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_02.gd' 'release-life-02.log' '^P11_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_03.gd' 'release-life-03.log' '^P11_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_04.gd' 'release-life-04.log' '^P11_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_rooms.gd' 'release-life-rooms.log' '^P11_ROOMS checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_guide.gd' 'release-life-guide.log' '^P11_GUIDE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_hud.gd' 'release-life-hud.log' '^P11_HUD checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_tour.gd' 'release-life-tour.log' '^P11_tour checks=\d+ errors=0'
        Test-HailingRelease 'tests/p11_jobs.gd' 'release-life-jobs.log' '^P11_JOBS checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_01.gd' 'release-habitat-01.log' '^P12_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_02.gd' 'release-habitat-02.log' '^P12_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_03.gd' 'release-habitat-03.log' '^P12_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_04.gd' 'release-habitat-04.log' '^P12_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_guide.gd' 'release-habitat-guide.log' '^P12_GUIDE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_hidden.gd' 'release-habitat-hidden.log' '^P12_HIDDEN checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_collection.gd' 'release-habitat-collection.log' '^P12_COLLECTION checks=\d+ errors=0'
        Test-HailingRelease 'tests/p12_tour.gd' 'release-habitat-tour.log' '^P12_TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_02.gd' 'release-cup-02.log' '^P13_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_03.gd' 'release-cup-03.log' '^P13_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_04.gd' 'release-cup-04.log' '^P13_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_cup.gd' 'release-cup-cup.log' '^P13_CUP matches=48 families=58 relays=15 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_lab.gd' 'release-cup-lab.log' '^P13_LAB checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_filter.gd' 'release-cup-filter.log' '^P13_FILTER checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_ui.gd' 'release-cup-ui.log' '^P13_UI checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_paths.gd' 'release-cup-paths.log' '^P13_PATHS checks=\d+ errors=0'
        Test-HailingRelease 'tests/p13_ladder.gd' 'release-cup-ladder.log' '^P13_LADDER checks=\d+ errors=0 wins=24'
        Test-HailingRelease 'tests/p13_tour.gd' 'release-cup-tour.log' '^P13_TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_02.gd' 'release-isle-02.log' '^P14_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_03.gd' 'release-isle-03.log' '^P14_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_03_balance.gd' 'release-isle-03_balance.log' '^P14_03_BALANCE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_04.gd' 'release-isle-04.log' '^P14_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_atlas.gd' 'release-isle-atlas.log' '^P14_ATLAS checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_bui.gd' 'release-isle-bui.log' '^P14_BUI checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_isle.gd' 'release-isle-isle.log' '^P14_ISLE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_console.gd' 'release-isle-console.log' '^P14_CONSOLE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p14_tour.gd' 'release-isle-tour.log' '^P14_TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_01.gd' 'release-dive-01.log' '^P15_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_02.gd' 'release-dive-02.log' '^P15_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_03.gd' 'release-dive-03.log' '^P15_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_04.gd' 'release-dive-04.log' '^P15_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_chart.gd' 'release-dive-chart.log' '^P15_CHART checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_bui.gd' 'release-dive-bui.log' '^P15_BUI checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_audio.gd' 'release-dive-audio.log' '^P15_AUDIO checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_run.gd' 'release-dive-run.log' '^P15_RUN checks=\d+ errors=0'
        Test-HailingRelease 'tests/p15_tour.gd' 'release-dive-tour.log' '^P15_TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_01.gd' 'release-awake-01.log' '^P16_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_02.gd' 'release-awake-02.log' '^P16_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_03.gd' 'release-awake-03.log' '^P16_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_04.gd' 'release-awake-04.log' '^P16_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_chart.gd' 'release-awake-chart.log' '^P16_CHART checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_bui.gd' 'release-awake-bui.log' '^P16_BUI checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_guide.gd' 'release-awake-guide.log' '^P16_GUIDE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_run.gd' 'release-awake-run.log' '^P16_RUN checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_tour.gd' 'release-awake-tour.log' '^P16_TOUR checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_sky.gd' 'release-awake-sky.log' '^P16_SKY checks=\d+ errors=0'
        Test-HailingRelease 'tests/p16_inspect.gd' 'release-awake-inspect.log' '^P16_INSPECT checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_01.gd' 'release-rust-01.log' '^P17_01 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_02.gd' 'release-rust-02.log' '^P17_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_03.gd' 'release-rust-03.log' '^P17_03 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_04.gd' 'release-rust-04.log' '^P17_04 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_map.gd' 'release-rust-map.log' '^P17_MAP checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_bui.gd' 'release-rust-bui.log' '^P17_BUI checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_bui_art.gd' 'release-rust-bui-art.log' '^P17_BUI_ART checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_guide.gd' 'release-rust-guide.log' '^P17_GUIDE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_cast.gd' 'release-rust-cast.log' '^P17_CAST checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_field.gd' 'release-rust-field.log' '^P17_FIELD checks=\d+ errors=0'
        Test-HailingRelease 'tests/p17_route.gd' 'release-rust-route.log' '^P17_ROUTE checks=\d+ errors=0'
        Test-HailingRelease 'tests/p18_00.gd' 'release-rare-integration.log' '^P18_00 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p18_02.gd' 'release-rare-trails.log' '^P18_02 checks=\d+ errors=0'
        Test-HailingRelease 'tests/p18_03.gd' 'release-rare-performance.log' '^P18_03 checks=\d+ errors=0 forms=164 ready=164'
        Test-HailingRelease 'tests/p18_04.gd' 'release-rare-room.log' '^P18_04 checks=\d+ errors=0'
        $rareId = [DateTime]::UtcNow.Ticks.ToString()
        Test-HailingRelease 'tests/p18_04_trip.gd' 'release-rare-write.log' '^P18_04_TRIP checks=\d+ errors=0' @('--','--write',$rareId)
        Test-HailingRelease 'tests/p18_04_trip.gd' 'release-rare-read.log' '^P18_04_TRIP checks=\d+ errors=0' @('--','--read',$rareId)
        Copy-Item -LiteralPath 'third_party/godot/LICENSE.txt','third_party/godot/COPYRIGHT.txt','PLAY.md' -Destination $release
        Compress-Archive -LiteralPath $release -DestinationPath "$release-Windows.zip" -Force
        Get-FileHash -LiteralPath $exe -Algorithm SHA256 | Format-List
    }
} finally {
    $env:APPDATA = $envBefore
    Pop-Location
}
