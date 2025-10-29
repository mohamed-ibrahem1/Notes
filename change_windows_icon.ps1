# Windows Desktop Icon Changer
# Usage: .\change_windows_icon.ps1 -SourceImage "assets\icon\appicon.png"

param(
    [Parameter(Mandatory=$false)]
    [string]$SourceImage = "assets\icon\appicon.png",
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = "windows\runner\resources\app_icon.ico",
    
    [Parameter(Mandatory=$false)]
    [string]$Sizes = "256,128,64,48,32,16"
)

Write-Host ""
Write-Host "🎨 Windows Desktop Icon Changer" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check if source image exists
if (-not (Test-Path $SourceImage)) {
    Write-Host "❌ Error: Source image not found: $SourceImage" -ForegroundColor Red
    Write-Host ""
    Write-Host "Available images in assets/icon/:" -ForegroundColor Yellow
    if (Test-Path "assets\icon") {
        Get-ChildItem "assets\icon" -Filter *.png | ForEach-Object {
            Write-Host "  - $($_.Name)" -ForegroundColor White
        }
    }
    Write-Host ""
    Write-Host "Usage: .\change_windows_icon.ps1 -SourceImage ""path\to\image.png""" -ForegroundColor Yellow
    exit 1
}

Write-Host "📁 Source: $SourceImage" -ForegroundColor Yellow
Write-Host "📁 Output: $OutputPath" -ForegroundColor Yellow
Write-Host "📐 Sizes: $Sizes" -ForegroundColor Yellow
Write-Host ""

# Check if ImageMagick is installed
try {
    $null = Get-Command magick -ErrorAction Stop
    Write-Host "✅ ImageMagick found" -ForegroundColor Green
} catch {
    Write-Host "❌ ImageMagick not installed" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install ImageMagick:" -ForegroundColor Yellow
    Write-Host "  Option 1: winget install ImageMagick.ImageMagick" -ForegroundColor White
    Write-Host "  Option 2: Download from https://imagemagick.org/script/download.php" -ForegroundColor White
    Write-Host ""
    Write-Host "Alternative: Use online converter" -ForegroundColor Yellow
    Write-Host "  1. Go to https://convertio.co/png-ico/" -ForegroundColor White
    Write-Host "  2. Upload: $SourceImage" -ForegroundColor White
    Write-Host "  3. Download and save to: $OutputPath" -ForegroundColor White
    Write-Host ""
    exit 1
}

# Backup existing icon
if (Test-Path $OutputPath) {
    $backupPath = $OutputPath -replace '\.ico$', '_backup_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.ico'
    Copy-Item $OutputPath $backupPath -Force
    Write-Host "💾 Backed up existing icon to:" -ForegroundColor Cyan
    Write-Host "   $backupPath" -ForegroundColor White
    Write-Host ""
}

# Convert to ICO with multiple sizes
Write-Host "🔄 Converting to ICO format..." -ForegroundColor Cyan
Write-Host "   Including sizes: $Sizes pixels" -ForegroundColor Gray

try {
    $command = "magick convert `"$SourceImage`" -define icon:auto-resize=$Sizes `"$OutputPath`""
    Invoke-Expression $command
    
    if (Test-Path $OutputPath) {
        $fileSize = (Get-Item $OutputPath).Length
        $fileSizeKB = [math]::Round($fileSize / 1KB, 2)
        
        Write-Host ""
        Write-Host "✅ Icon created successfully!" -ForegroundColor Green
        Write-Host "   File size: $fileSizeKB KB" -ForegroundColor Gray
        Write-Host "   Location: $OutputPath" -ForegroundColor Gray
        Write-Host ""
        Write-Host "📋 Next steps:" -ForegroundColor Yellow
        Write-Host "   1. flutter clean" -ForegroundColor White
        Write-Host "   2. flutter build windows --release" -ForegroundColor White
        Write-Host ""
        Write-Host "💡 Tip: Run 'flutter run -d windows' to test the new icon" -ForegroundColor Cyan
    } else {
        Write-Host ""
        Write-Host "❌ Icon creation failed - output file not found" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error during conversion: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host ""
