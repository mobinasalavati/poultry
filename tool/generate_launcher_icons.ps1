param(
    [string]$SourcePath = (Join-Path $PSScriptRoot '../assets/branding/joojeh-icon.png')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$repositoryRoot = Split-Path $PSScriptRoot -Parent
$resourceRoot = Join-Path $repositoryRoot 'android/app/src/main/res'
$sourceImage = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $SourcePath).Path)

try {
    if ($sourceImage.Width -ne $sourceImage.Height) {
        throw 'Launcher artwork must be square.'
    }

    $outputs = [ordered]@{
        'mipmap-mdpi/ic_launcher.png' = 48
        'mipmap-hdpi/ic_launcher.png' = 72
        'mipmap-xhdpi/ic_launcher.png' = 96
        'mipmap-xxhdpi/ic_launcher.png' = 144
        'mipmap-xxxhdpi/ic_launcher.png' = 192
        'drawable-nodpi/ic_launcher_foreground.png' = 432
    }

    foreach ($entry in $outputs.GetEnumerator()) {
        $destination = Join-Path $resourceRoot $entry.Key
        New-Item -ItemType Directory -Force -Path (Split-Path $destination -Parent) | Out-Null
        $size = [int]$entry.Value
        $bitmap = [System.Drawing.Bitmap]::new($size, $size)
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        $attributes = [System.Drawing.Imaging.ImageAttributes]::new()

        try {
            $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
            $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
            $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $attributes.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
            $graphics.DrawImage(
                $sourceImage,
                [System.Drawing.Rectangle]::new(0, 0, $size, $size),
                0, 0, $sourceImage.Width, $sourceImage.Height,
                [System.Drawing.GraphicsUnit]::Pixel,
                $attributes
            )
            $bitmap.Save($destination, [System.Drawing.Imaging.ImageFormat]::Png)
            Write-Output "$($entry.Key): ${size}x${size}"
        }
        finally {
            $attributes.Dispose()
            $graphics.Dispose()
            $bitmap.Dispose()
        }
    }
}
finally {
    $sourceImage.Dispose()
}
