# 用旧版和新版真实程序在同一隔离目录连续启动。先写第四阶段存档，再迁移和复查。
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$scriptPath = Join-Path $root 'tests/p4_journey.gd'
$previous = $env:APPDATA
$runId = [DateTime]::UtcNow.Ticks.ToString()
$versions = @('0.1.7','0.1.8','0.1.8')
try {
    $env:APPDATA = (New-Item -ItemType Directory -Force -Path (Join-Path $root '.tools/verify-p5')).FullName
    $oldHash = $null
    foreach ($step in 0..2) {
        $version = $versions[$step]
        $game = Join-Path $root "build/Hailing-v$version/Hailing.exe"
        $log = Join-Path $root "build/verify-p5-$step.log"
        $mode = if ($step -eq 0) { '--write' } else { '--read' }
        $options = @('--headless','--fixed-fps','60','--quit-after','1200','--script',("`"$scriptPath`""),'--log-file',("`"$log`""),'--',$mode,$runId,'--keep')
        $process = Start-Process -FilePath $game -ArgumentList $options -PassThru -WindowStyle Hidden -Wait
        $content = Get-Content -LiteralPath $log -Raw -Encoding UTF8
        if ($process.ExitCode -ne 0 -or $content -match 'ERROR:' -or $content -notmatch 'P4-UI checks=\d+ errors=0') {
            throw "跨版本验证失败 $version $log"
        }
        $save = Join-Path $env:APPDATA "Godot/app_userdata/海铃镇 Demo V0.1/p4-integration-$runId.json"
        $data = Get-Content -LiteralPath $save -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($step -eq 0) {
            if ($data.version -ne 2) { throw '旧版未写出 v2 存档' }
            $oldHash = (Get-FileHash -LiteralPath $save).Hash
            $oldTeam = ConvertTo-Json -InputObject $data.party -Depth 8 -Compress
        } else {
            if ($data.version -ne 3 -or $data.zone -ne 'meadow' -or $data.trainer_won -or !$data.boss_won) { throw '首胜或地图迁移失败' }
            if ((Get-FileHash -LiteralPath "$save.p4.bak").Hash -ne $oldHash) { throw '旧档备份与原件不一致' }
            if ((ConvertTo-Json -InputObject $data.party -Depth 8 -Compress) -ne $oldTeam) { throw '旧队伍属性或配招发生变化' }
        }
        Write-Output "[$step] $version  v$($data.version)  $mode  OK"
    }
} finally {
    $env:APPDATA = $previous
}
