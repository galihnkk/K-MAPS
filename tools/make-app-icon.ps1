# Membuat ikon aplikasi K-Maps 1024x1024 (PNG, opaque) memakai System.Drawing (Windows PowerShell).
# Konsep: latar malam biru dengan pendar aurora halus + huruf "K" geometris minimalis
# (garis vertikal & kaki bawah putih, kaki atas bergradien mint-biru seperti rute).
param(
    [string]$Out = (Join-Path $PSScriptRoot "..\ios\KMaps\Assets.xcassets\AppIcon.appiconset\AppIcon-1024.png")
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

function New-Color([int]$r, [int]$g, [int]$b, [int]$a = 255) {
    return [System.Drawing.Color]::FromArgb($a, $r, $g, $b)
}

function Add-SoftGlow($g, [float]$cx, [float]$cy, [float]$radius, [int]$r, [int]$gr, [int]$b, [double]$strength = 0.72, [int]$layers = 160) {
    # Lingkaran konsentris berlapis dengan alpha kecil -> pendar radial halus tanpa cincin.
    $alphaPerLayer = 1.0 - [Math]::Pow(1.0 - $strength, 1.0 / $layers)
    $a = [int][Math]::Round(255 * $alphaPerLayer)
    $brush = New-Object System.Drawing.SolidBrush((New-Color $r $gr $b $a))
    for ($i = 0; $i -lt $layers; $i++) {
        $rad = $radius * (1.0 - $i / $layers)
        $g.FillEllipse($brush, $cx - $rad, $cy - $rad, $rad * 2, $rad * 2)
    }
    $brush.Dispose()
}

function New-RoundPen([System.Drawing.Brush]$brush, [float]$width) {
    $pen = New-Object System.Drawing.Pen($brush, $width)
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    return $pen
}

$size = 1024
$bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

# 1) Latar: malam biru tua (kiri atas) -> biru samudra (kanan bawah)
$rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, (New-Color 5 10 22), (New-Color 9 28 56), 52.0)
$g.FillRectangle($bg, $rect)
$bg.Dispose()

# 2) Pendar aurora: mint di kanan atas, biru di kiri bawah
Add-SoftGlow $g 840 140 440 45 212 191 0.30
Add-SoftGlow $g 140 900 470 56 132 255 0.32

# 3) Huruf K geometris:
#    - batang vertikal (putih)
#    - kaki bawah (putih)
#    - kaki atas (gradien mint -> biru langit)
$whiteRect = New-Object System.Drawing.Rectangle(250, 200, 320, 640)
$whiteBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($whiteRect, (New-Color 255 255 255), (New-Color 214 248 242), 90.0)

$stemPen = New-RoundPen $whiteBrush 96
$g.DrawLine($stemPen, 352, 300, 352, 724)
$stemPen.Dispose()

$lowerPen = New-RoundPen $whiteBrush 96
$g.DrawLine($lowerPen, 352, 518, 676, 748)
$lowerPen.Dispose()

$armRect = New-Object System.Drawing.Rectangle(340, 250, 390, 300)
$armBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($armRect, (New-Color 94 234 212), (New-Color 56 189 248), 45.0)
$upperPen = New-RoundPen $armBrush 96
$g.DrawLine($upperPen, 352, 506, 668, 280)
$upperPen.Dispose()
$armBrush.Dispose()
$whiteBrush.Dispose()

$g.Dispose()
$outPath = [System.IO.Path]::GetFullPath($Out)
$dir = [System.IO.Path]::GetDirectoryName($outPath)
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output ("Ikon K-Maps ditulis: " + $outPath + " (" + (Get-Item $outPath).Length + " byte)")
