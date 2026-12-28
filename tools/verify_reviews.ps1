# 可选的跨版本联测，需要本机有三个发行版。每个程序使用同一个隔离目录。
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$scriptPath = Join-Path $root 'tests/review_history.gd'
$previous = $env:APPDATA
$versions = @('0.1.5','0.1.6','0.1.7','0.1.6','0.1.5','0.1.7')
$runId = [DateTime]::UtcNow.Ticks.ToString()
try {
    $env:APPDATA = (New-Item -ItemType Directory -Force -Path (Join-Path $root '.tools/verify-reviews')).FullName
    for ($step=0; $step -lt $versions.Count; $step++) {
        $version = $versions[$step]
        $game = Join-Path $root "build/Hailing-v$version/Hailing.exe"
        $log = Join-Path $root "build/verify-reviews-$step.log"
        $options = @('--headless','--fixed-fps','60','--quit-after','300','--script',("`"$scriptPath`""),'--log-file',("`"$log`""),'--',"$step",$runId)
        $process = Start-Process -FilePath $game -ArgumentList $options -PassThru -WindowStyle Hidden -Wait
        $content = Get-Content -LiteralPath $log -Raw -Encoding UTF8
        if ($process.ExitCode -ne 0 -or $content -match 'ERROR:' -or $content -notmatch "REVIEW step=$step checked=50 errors=0") {
            throw "验收标记回归失败 $version $log"
        }
        Write-Output "[$step] $version  50/50"
    }
} finally {
    $env:APPDATA = $previous
}
