Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

$bmp = New-Object System.Drawing.Bitmap 200, 200
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::White)

$blue = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::DodgerBlue)
$g.FillRectangle($blue, 10, 30, 120, 140)

$font = New-Object System.Drawing.Font "Segoe UI", 72, ([System.Drawing.FontStyle]::Bold)
$g.DrawString("7", $font, [System.Drawing.Brushes]::Black, 138, 45)
$g.Dispose()

$out = Join-Path $PSScriptRoot "seven.png"
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
Write-Host "saved: $out"

[System.Windows.Forms.Clipboard]::SetImage($bmp)
Write-Host ("clipboard has image: " + [System.Windows.Forms.Clipboard]::ContainsImage())
$bmp.Dispose()
