param(
    [Parameter(Mandatory = $true)]
    [string]$CustomizationDirectory
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $CustomizationDirectory -PathType Container)) {
    throw "Customization directory does not exist: $CustomizationDirectory"
}

Add-Type -AssemblyName System.Drawing

$iconDirectory = Join-Path $CustomizationDirectory "bitmaps\\bmp\\commands\\H871"
New-Item -ItemType Directory -Path $iconDirectory -Force | Out-Null

# Keep the resource name aligned with the H871 Available Command icon path:
# H871/part_mass_calculator
$iconPath = Join-Path $iconDirectory "part_mass_calculator.bmp"

$bitmap = [System.Drawing.Bitmap]::new(
    32,
    32,
    [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.Clear([System.Drawing.Color]::FromArgb(22, 48, 76))

$cyan = [System.Drawing.SolidBrush]::new(
    [System.Drawing.Color]::FromArgb(53, 190, 205)
)
$white = [System.Drawing.SolidBrush]::new(
    [System.Drawing.Color]::FromArgb(238, 245, 250)
)
$pen = [System.Drawing.Pen]::new(
    [System.Drawing.Color]::FromArgb(238, 245, 250),
    2.0
)
$cyanPen = [System.Drawing.Pen]::new(
    [System.Drawing.Color]::FromArgb(53, 190, 205),
    2.0
)

# H871 identity mark on the left.
$graphics.FillRectangle($cyan, 3, 5, 3, 22)
$graphics.FillRectangle($cyan, 12, 5, 3, 22)
$graphics.FillRectangle($cyan, 3, 14, 12, 3)

# Compact weighing-scale symbol on the right:
# top beam, central support, weighing pan and base.
$graphics.DrawLine($pen, 18, 8, 29, 8)
$graphics.DrawLine($pen, 23.5, 8, 23.5, 22)
$graphics.DrawLine($cyanPen, 18, 9, 18, 14)
$graphics.DrawLine($cyanPen, 29, 9, 29, 14)
$graphics.DrawLine($cyanPen, 16, 14, 20, 14)
$graphics.DrawLine($cyanPen, 27, 14, 31, 14)
$graphics.DrawLine($pen, 20, 23, 27, 23)
$graphics.DrawLine($pen, 18, 27, 29, 27)
$graphics.FillRectangle($white, 22, 20, 3, 3)

try {
    $bitmap.Save($iconPath, [System.Drawing.Imaging.ImageFormat]::Bmp)
}
finally {
    $cyanPen.Dispose()
    $pen.Dispose()
    $white.Dispose()
    $cyan.Dispose()
    $graphics.Dispose()
    $bitmap.Dispose()
}

Write-Host "H871 Mass Calculator icon created: $iconPath"
