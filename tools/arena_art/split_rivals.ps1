#requires -Version 7.0
# Windows，切出角色的原始 RGBA 像素，统一对齐胸像底边，不缩放。
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$source = Join-Path $root '策划/竞技场026/人物'
$target = Join-Path $root 'game/art/arena'
$null = New-Item -ItemType Directory -Force -Path $target

# 按透明带实测分界。第二、三张的右下衣角越过几何中线。
$plates = @(
    @{Name='00-03'; Start=0; X=620; Y=618}
    @{Name='04-07'; Start=4; X=600; Y=610}
    @{Name='08-11'; Start=8; X=610; Y=624}
)
$side = 656
$bottom = 12
$argb = [Drawing.Imaging.PixelFormat]::Format32bppArgb
$mode = [Drawing.Imaging.ImageLockMode]
$marshal = [Runtime.InteropServices.Marshal]

foreach ($plate in $plates) {
    $sheet = [Drawing.Bitmap]::FromFile((Join-Path $source ($plate.Name + '.png')))
    try {
        $width = $sheet.Width
        $height = $sheet.Height
        if ($width -ne 1254 -or $height -ne 1254 -or $sheet.PixelFormat -ne $argb) {
            throw "Unexpected atlas format: $($plate.Name)"
        }
        $src = $sheet.LockBits([Drawing.Rectangle]::new(0,0,$width,$height),$mode::ReadOnly,$argb)
        try {
            $stride = $src.Stride
            $pixels = [byte[]]::new($stride * $height)
            $marshal::Copy($src.Scan0,$pixels,0,$pixels.Length)
        } finally { $sheet.UnlockBits($src) }
    } finally { $sheet.Dispose() }

    for ($q=0; $q -lt 4; $q++) {
        $name = 'rival{0:D2}.png' -f ($plate.Start + $q)
        $x0, $x1 = if ($q % 2) { $plate.X, $width } else { 0, $plate.X }
        $y0, $y1 = if ($q -ge 2) { $plate.Y, $height } else { 0, $plate.Y }
        $left = $width; $right = -1; $top = $height; $base = -1
        $solid = 0
        for ($y=$y0; $y -lt $y1; $y++) {
            $p = $y * $stride + 4 * $x0 + 3
            for ($x=$x0; $x -lt $x1; $x++) {
                # 透明外缘有轻微色雾，仅去掉近透明噪点，保留人物的半透明边缘。
                if ($pixels[$p] -le 12) {
                    $pixels[$p] = 0
                } else {
                    if ($x -lt $left) { $left = $x }
                    if ($x -gt $right) { $right = $x }
                    if ($y -lt $top) { $top = $y }
                    if ($y -gt $base) { $base = $y }
                    if ($pixels[$p] -ge 224) { $solid++ }
                }
                $p += 4
            }
        }
        if (($x0 -gt 0 -and $left -le $x0) -or ($x1 -lt $width -and $right -ge $x1-1) -or
            ($y0 -gt 0 -and $top -le $y0) -or ($y1 -lt $height -and $base -ge $y1-1)) {
            throw "Nontransparent cut on $name. Check the gutter."
        }
        $w = $right - $left + 1
        $h = $base - $top + 1
        $dx = [int][math]::Floor(($side-$w)/2)
        $dy = $side - $bottom - $h
        if ($solid -lt 90000 -or $dx -lt 6 -or $dy -lt 6) { throw "Invalid bounds for $name" }
        $out = [Drawing.Bitmap]::new($side,$side,$argb)
        try {
            $dst = $out.LockBits([Drawing.Rectangle]::new(0,0,$side,$side),$mode::WriteOnly,$argb)
            try {
                $bytes = [byte[]]::new($dst.Stride * $side)
                for ($i=0; $i -lt $h; $i++) {
                    [Array]::Copy($pixels,($top+$i)*$stride+4*$left,$bytes,($dy+$i)*$dst.Stride+4*$dx,$w*4)
                }
                $marshal::Copy($bytes,0,$dst.Scan0,$bytes.Length)
            } finally { $out.UnlockBits($dst) }
            $out.Save((Join-Path $target $name),[Drawing.Imaging.ImageFormat]::Png)
        } finally { $out.Dispose() }
        "$name  source=($left,$top,$w,$h) output=($dx,$dy) solid=$solid"
    }
}
