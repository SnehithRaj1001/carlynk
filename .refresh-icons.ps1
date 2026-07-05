Set-Location "i:\.College stuff\Sem 2\AMP\Autonova\carlynk"
Add-Type -AssemblyName System.Drawing

$srcPath = (Resolve-Path 'assets/app_icon.png').Path

function Resize-Png {
    param(
        [string]$InputPath,
        [string]$OutputPath,
        [int]$Width,
        [int]$Height
    )

    $input = [System.Drawing.Image]::FromFile($InputPath)
    $bitmap = New-Object System.Drawing.Bitmap $Width, $Height
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)

    try {
        $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
        $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.DrawImage($input, 0, 0, $Width, $Height)
        $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    finally {
        $graphics.Dispose()
        $bitmap.Dispose()
        $input.Dispose()
    }
}

$androidSizes = @{
    'mdpi' = 48
    'hdpi' = 72
    'xhdpi' = 96
    'xxhdpi' = 144
    'xxxhdpi' = 192
}

foreach ($density in $androidSizes.Keys) {
    $target = Join-Path "android/app/src/main/res/mipmap-$density/ic_launcher.png"
    Resize-Png -InputPath $srcPath -OutputPath $target -Width $androidSizes[$density] -Height $androidSizes[$density]
}

$androidSplashPaths = Get-ChildItem 'android/app/src/main/res' -Filter 'splash.png' -Recurse
foreach ($item in $androidSplashPaths) {
    Copy-Item -Path $srcPath -Destination $item.FullName -Force
}

$iosDir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
Get-ChildItem $iosDir -Filter '*.png' | ForEach-Object {
    if ($_.Name -eq 'Icon-App-1024x1024@1x.png') {
        Resize-Png -InputPath $srcPath -OutputPath $_.FullName -Width 1024 -Height 1024
    }
    elseif ($_.Name -match 'Icon-App-(?<size>[0-9.]+)x[0-9.]+@(?<scale>[0-9]+)x\.png') {
        $baseSize = [double]$Matches.size
        $scale = [int]$Matches.scale
        $targetSize = [math]::Round($baseSize * $scale)
        Resize-Png -InputPath $srcPath -OutputPath $_.FullName -Width $targetSize -Height $targetSize
    }
}

Write-Host 'Launcher, splash, and iOS icon PNGs refreshed from assets/app_icon.png.'
