# 先用旧版打赢青岚，随后让新版两个独立进程分别迁移、续玩。仅使用测试存档。
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$previous = $env:APPDATA
$runId = [DateTime]::UtcNow.Ticks.ToString()
try {
    $env:APPDATA = (New-Item -ItemType Directory -Force -Path (Join-Path $root '.tools/verify-p6')).FullName
    $save = Join-Path $env:APPDATA "Godot/app_userdata/海铃镇 Demo V0.1/coast-test-$runId.json"
    foreach ($step in 0..2) {
        $version = @('0.1.8','0.1.9','0.1.9')[$step]
        $game = Join-Path $root "build/Hailing-v$version/Hailing.exe"
        $log = Join-Path $root "build/verify-p6-$step.log"
        $scriptName = if ($step -eq 0) { 'p5_adventure' } else { 'p6_upgrade' }
        $scriptPath = Join-Path $root "tests/$scriptName.gd"
        $mode = @('--write','--migrate','--read')[$step]
        $options = @('--headless','--fixed-fps','60','--quit-after','1200','--script',('"' + $scriptPath + '"'),'--log-file',('"' + $log + '"'),'--',$mode,$runId)
        $process = Start-Process -FilePath $game -ArgumentList $options -PassThru -WindowStyle Hidden -Wait
        $content = Get-Content -LiteralPath $log -Raw -Encoding UTF8
        $expected = if ($step -eq 0) { 'P5-UI checks=\d+ errors=0' } else { 'P6-UPGRADE first=\w+ errors=0' }
        if ($process.ExitCode -ne 0 -or $content -match 'ERROR:' -or $content -notmatch $expected) {
            throw "跨版本验证失败 $version $log"
        }
        if ($step -eq 0) {
            $oldHash = (Get-FileHash -LiteralPath $save).Hash
        } elseif ((Get-FileHash -LiteralPath "$save.p5.bak").Hash -ne $oldHash) {
            throw '第五阶段备份与原文件不符'
        }
        Write-Output "[$step] $version $mode OK"
    }
} finally {
    $env:APPDATA = $previous
}
