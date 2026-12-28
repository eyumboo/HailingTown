#requires -Version 7.0
# 以项目原尺寸组装大厅。路径与本脚本保持相对，底图不带任何交互人物、台面和灯位。
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
$base = [Drawing.Bitmap]::FromFile((Join-Path $PSScriptRoot '大厅原图.png'))
if ($base.Width -ne 1536 -or $base.Height -ne 1024) { throw '1536 x 1024 required' }
$map = $base.Clone()

# 把南侧两束花顶部从通行多边形内收回墙上。补底取正上方同一列的两行空砖。
foreach ($start in @(367,1011)) {
    $blank = if ($start -lt 768) { 204 } else { 1171 }
    for ($y=839; $y -lt 910; $y++) {
        $sample = 839+[int][math]::Floor(($y-860)*71/50)
        $a=158; $b=-1
        for ($d=0;$d -lt 158;$d++) {
            $x=$start+$d
            if ($y -lt 884) { $map.SetPixel($x,$y,$base.GetPixel($x,$y-78)) }
            else { $map.SetPixel($x,$y,$base.GetPixel($blank+$d,$y)) }
            if ($sample -lt 840) {continue}
            $v=$base.GetPixel($x,$sample)
            if (($sample -lt 884 -and ($v.R -lt 147 -or $v.B -lt 129)) -or ($v.R -lt 78 -and $v.G -lt 135 -and $v.B -lt 100) -or ($v.G -gt $v.R+8 -and $v.B -lt $v.R+5)) {
                $a=[math]::Min($a,$d); $b=[math]::Max($b,$d)
            }
        }
        for ($d=$a-1; $d -le $b+1; $d++) {
            $x=$start+$d
            $map.SetPixel($x,$y,$base.GetPixel($x,$sample))
        }
    }
}
# 报名员面部背后用同张地毯的素色部分，保留两侧波纹及南端贝壳。
for ($y=389; $y -le 426; $y++) {
    $half = if ($y -lt 420) { 70 } else { 27 }
    for ($x=768-$half; $x -lt 768+$half; $x++) {
        $map.SetPixel($x,$y,$base.GetPixel($x,$y+124))
    }
}


# 黄铜柱、编绳和阴影全部留在通行区以外，观众所在一段敞开。
$g=[Drawing.Graphics]::FromImage($map)
$palette=@{
    a='421F28'; b='71342A'; c='AD541B'; d='E78D1F'; e='FFCB56'; f='FFEE9F'; g='FFFFE5'
    h='113542'; i='0F5967'; j='118486'; k='4BC4B3'; m='B6F0D0'
}
$pens=@{}
foreach($symbol in $palette.Keys) {
    $pens[$symbol]=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#'+$palette[$symbol]))
}
$shade=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(61,85,51,52))
$post=@(
    '......bbbb......'
    '....bcdeedcb....'
    '...bdfffeeecb...'
    '...ceggfeedcb...'
    '..bcfgfeeedcba..'
    '..bdeeeeddccba..'
    '...bdddcccbba...'
    '....bccbbcca....'
    '.....bfedca.....'
    '..bbbcffffcbbb..'
    '.bcfeefeeeeedba.'
    '.acdeeddddddcca.'
    '..bbccbbbbccba..'
    '....beeeddca....'
    '....akijihha....'
    '....akijihha....'
    '....akijihha....'
    '....akijihha....'
    '....akijihha....'
    '....akijihha....'
    '....akijihha....'
    '....akijihha....'
    '....bededcca....'
    '...bcfeeeedca...'
    '...acceeddcba...'
    '....bhkjiihb....'
    '...bdfeeeeddc...'
    '..bcfffeeedddb..'
    '.bdeddddddcccca.'
    '.acefdddddddcca.'
    '.abbccbbbbbbbba.'
    '...aaaaaaaaaa...'
)
function Draw-Post([int]$x,[int]$y) {
    $g.FillRectangle($shade,($x-10),($y-4),20,5)
    $g.FillRectangle($shade,($x-8),($y-2),17,5)
    for($j=0;$j -lt $post.Length;$j++){
        $row=$post[$j]
        for($i=0;$i -lt $row.Length;$i++) {
            $mark=[string]$row[$i]
            if ($mark -ne '.') {
                $g.FillRectangle($pens[$mark],($x-8+$i),($y-$post.Length+$j),1,1)
            }
        }
    }
}

function Draw-Cord([int]$x,[int]$y,[int]$u,[int]$v) {
    $vertical=($x -eq $u)
    $steps=[math]::Max([math]::Abs($u-$x),[math]::Abs($v-$y))
    for($i=0;$i -le $steps;$i++){
        $t=$i/$steps
        $bend=4*$t*(1-$t)
        $px=[int]($x+($u-$x)*$t)
        $py=[int]($y+($v-$y)*$t)
        $g.FillRectangle($shade,($px-1),($py-2),2,2)
        if ($vertical) {
            $py-=22
            $px+=[int]([math]::Sign(768-$px)*-4*$bend)
        } else {
            $py+=[int](9*$bend)-22
        }
        $rope = if ($i%9 -in 0,1) { 'hcfeedbh' } else { 'hjmkjihi' }
        for($s=0;$s -lt $rope.Length;$s++){
            $ox=if ($vertical) {$s-4} else {0}
            $oy=if ($vertical) {0} else {$s-4}
            $g.FillRectangle($pens[[string]$rope[$s]],($px+$ox),($py+$oy),1,1)
        }
    }
}
foreach ($flip in 0,1) {
    foreach ($run in @(
        @(202,575, 202,513, 268,455, 348,455, 415,455),
        @(497,455, 559,455, 620,455),
        @(276,646, 276,742, 193,766)
    )){
        $points=$run.Clone()
        if ($flip) { for ($j=0;$j -lt $points.Length;$j+=2) { $points[$j]=1536-$points[$j] } }
        for($j=2;$j -lt $points.Length;$j+=2) {
            Draw-Cord $points[$j-2] $points[$j-1] $points[$j] $points[$j+1]
        }
        for($j=0;$j -lt $points.Length;$j+=2) { Draw-Post $points[$j] $points[$j+1] }
    }
}
$shade.Dispose()
foreach ($brush in $pens.Values) { $brush.Dispose() }
$g.Dispose()

# 对照本版本的脚本坐标核对绳栏、玩家脚点和后景人物的落点。
$source = Get-Content -LiteralPath (Join-Path $root 'game/world/cup_hall.gd') -Encoding utf8 -Raw
$floorBlock = [regex]::Match($source,'(?s)const FLOOR := \[(.*?)\]').Groups[1].Value
[Drawing.Point[]]$points = foreach ($pair in [regex]::Matches($floorBlock,'(\d+),\s*(\d+)')) {
    [Drawing.Point]::new([int]$pair.Groups[1].Value, [int]$pair.Groups[2].Value)
}
$floor = [Drawing.Drawing2D.GraphicsPath]::new()
$floor.AddPolygon($points)
foreach ($name in 'PINS','FEET') {
    $block = [regex]::Match($source, ('(?s)const '+$name+' := \{(.*?)\}')).Groups[1].Value
    $positions = [regex]::Matches($block,'Vector2\((\d+),\s*(\d+)\)')
    $expected = if ($name -eq 'PINS') { 6 } else { 5 }
    if ($positions.Count -ne $expected) { throw "请检查 $name 点位数量" }
    foreach ($p in $positions) {
        $inside = $floor.IsVisible([int]$p.Groups[1].Value, [int]$p.Groups[2].Value)
        if ($inside -ne ($name -eq 'PINS')) { throw "$name $($p.Value) 与通行区冲突" }
    }
    Write-Output "$name=$($positions.Count)"
}
$railPixels = 0
$blocked = 0
for ($y=420; $y -lt 775; $y++) {
    for ($x=170; $x -lt 1366; $x++) {
        if ($x -eq 636) { $x=900 }
        if ($map.GetPixel($x,$y).ToArgb() -eq $base.GetPixel($x,$y).ToArgb()) { continue }
        $railPixels++
        if ($floor.IsVisible([single]($x+0.5), [single]($y+0.5))) { $blocked++ }
    }
}
$base.Dispose()
$floor.Dispose()
Write-Output "rail_pixels=$railPixels blocked=$blocked"
if ($blocked -gt 0 -or $railPixels -eq 0) { throw '绳栏与通行区域不匹配' }

# 缩至 112 × 84 后门心约 32 × 53 像素，透明开口一直通到底端。
$trim = [Drawing.Bitmap]::FromFile((Join-Path $PSScriptRoot '门饰原图.png'))
$alpha = 0
for ($y=400; $y -lt $trim.Height; $y++) {
    for ($x=520; $x -lt 928; $x++) {
        $alpha = [math]::Max([int]$trim.GetPixel($x,$y).A, $alpha)
    }
}
$trim.Dispose()
Write-Output "door_alpha_max=$alpha"
if ($alpha -gt 5) { throw '门洞被遮挡' }
$map.Save((Join-Path $PSScriptRoot '分区效果.png'),[Drawing.Imaging.ImageFormat]::Png)
$map.Dispose()
