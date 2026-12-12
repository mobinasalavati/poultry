param(
    [string]$SourcePath = (Join-Path $PSScriptRoot '../assets/branding/joojeh-icon.png')
)

# Writes every AppIcon.appiconset PNG the iOS project lists. iOS rejects icons
# with an alpha channel, so each one is flattened onto an opaque background.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$repositoryRoot = Split-Path $PSScriptRoot -Parent
$iconSet = Join-Path $repositoryRoot 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
$sourceImage = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $SourcePath).Path)

try {
    if ($sourceImage.Width -ne $sourceImage.Height) {
        throw 'Icon artwork must be square.'
    }

    $corner = ([System.Drawing.Bitmap]$sourceImage).GetPixel(0, 0)
    $background = if ($corner.A -eq 255) { $corner } else { [System.Drawing.Color]::White }

    $contents = Get-Content -Raw -LiteralPath (Join-Path $iconSet 'Contents.json') | ConvertFrom-Json
    foreach ($image in $contents.images) {
        $baseSize = [double]($image.size -split 'x')[0]
        $scale = [int]($image.scale -replace 'x', '')
        $pixels = [int][math]::Round($baseSize * $scale)

        $bitmap = [System.Drawing.Bitmap]::new($pixels, $pixels, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        try {
            $graphics.Clear($background)
            $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
            $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $graphics.DrawImage($sourceImage, 0, 0, $pixels, $pixels)
            $bitmap.Save((Join-Path $iconSet $image.filename), [System.Drawing.Imaging.ImageFormat]::Png)
            Write-Output "$($image.filename): ${pixels}x${pixels}"
        }
        finally {
            $graphics.Dispose()
            $bitmap.Dispose()
        }
    }
}
finally {
    $sourceImage.Dispose()
}
