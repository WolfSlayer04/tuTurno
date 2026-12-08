# Genera el logo en uso y los iconos de lanzamiento (Android + iOS) a
# partir de la imagen maestra en `img/`.
#
#   powershell -ExecutionPolicy Bypass -File tools\gen_icons.ps1
#
# Imagen maestra: img/Minimalist_app_logo_Tu_Turno_6a4845dd_2K.jpg (2048²)
# Salidas:
#   assets/img/logo.png                     → logo dentro de la app
#   android/.../mipmap-*/ic_launcher.png    → icono en el escritorio Android
#   ios/Runner/Assets.xcassets/AppIcon...   → icono en iOS
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$source = Get-ChildItem (Join-Path $root 'img') -Filter '*.jpg' -File |
    Sort-Object Length -Descending | Select-Object -First 1
if (-not $source) { throw "No encontré la imagen maestra en $root\img" }

$master = [System.Drawing.Image]::FromFile($source.FullName)
Write-Output "Origen: $($source.Name) ($($master.Width)x$($master.Height))"

function New-SizedImage([int]$size, [string]$path) {
    $dest = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($dest)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.Clear([System.Drawing.Color]::White)
    $g.DrawImage($script:master, 0, 0, $size, $size)
    $g.Dispose()
    $dest.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $dest.Dispose()
    Write-Output "  → $path"
}

# --------------------------------------------------------------- logo app --
$assets = Join-Path $root 'assets\img'
New-Item -ItemType Directory -Force -Path $assets | Out-Null
New-SizedImage 512 (Join-Path $assets 'logo.png')

# ------------------------------------------------------------ Android mip --
$androidSizes = @{
    'mipmap-mdpi'    = 48
    'mipmap-hdpi'    = 72
    'mipmap-xhdpi'   = 96
    'mipmap-xxhdpi'  = 144
    'mipmap-xxxhdpi' = 192
}
foreach ($dir in $androidSizes.Keys) {
    $path = Join-Path $root "android\app\src\main\res\$dir\ic_launcher.png"
    New-SizedImage $androidSizes[$dir] $path
}

# ---------------------------------------------------------------- iOS icon --
$iosDir = Join-Path $root 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
$iosSizes = @{
    'Icon-App-20x20@1x.png'        = 20
    'Icon-App-20x20@2x.png'        = 40
    'Icon-App-20x20@3x.png'        = 60
    'Icon-App-29x29@1x.png'        = 29
    'Icon-App-29x29@2x.png'        = 58
    'Icon-App-29x29@3x.png'        = 87
    'Icon-App-40x40@1x.png'        = 40
    'Icon-App-40x40@2x.png'        = 80
    'Icon-App-40x40@3x.png'        = 120
    'Icon-App-60x60@2x.png'        = 120
    'Icon-App-60x60@3x.png'        = 180
    'Icon-App-76x76@1x.png'        = 76
    'Icon-App-76x76@2x.png'        = 152
    'Icon-App-83.5x83.5@2x.png'    = 167
    'Icon-App-1024x1024@1x.png'    = 1024
}
foreach ($name in $iosSizes.Keys) {
    New-SizedImage $iosSizes[$name] (Join-Path $iosDir $name)
}

$master.Dispose()
Write-Output 'Listo.'
