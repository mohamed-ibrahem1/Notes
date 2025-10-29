# Windows Desktop Icon Customization Guide

## 📱 Current Icon Setup

**Location**: `windows/runner/resources/app_icon.ico`  
**Referenced in**: `windows/runner/Runner.rc`  
**Format**: ICO (Windows Icon Format)

## 🎯 How to Change the Desktop Icon Size

### Option 1: Using Online Tools (Easiest)

1. **Prepare Your Icon Image**
   - Use your existing PNG: `assets/icon/appicon.png` or `assets/icon/icon.png`
   - Recommended: Square image with transparent background
   - Minimum resolution: 256x256 pixels

2. **Convert to ICO Format**
   - Visit: https://convertio.co/png-ico/
   - Or: https://www.icoconverter.com/
   - Upload your PNG image
   - Select desired sizes:
     - ✅ 16x16 (small icons, taskbar)
     - ✅ 32x32 (standard desktop icons)
     - ✅ 48x48 (large desktop icons)
     - ✅ 64x64 (extra large icons)
     - ✅ 128x128 (jumbo icons)
     - ✅ 256x256 (ultra-large icons)
   - Download the ICO file

3. **Replace the Icon**
   - Navigate to: `windows/runner/resources/`
   - Backup current `app_icon.ico`
   - Replace with your new `app_icon.ico`

4. **Rebuild the Windows App**
   ```powershell
   flutter clean
   flutter build windows --release
   ```

### Option 2: Using ImageMagick (Command Line)

1. **Install ImageMagick**
   ```powershell
   winget install ImageMagick.ImageMagick
   ```

2. **Convert Your PNG to ICO with Multiple Sizes**
   ```powershell
   # Navigate to your project
   cd C:\Users\mohamed\AndroidStudioProjects\notes

   # Convert with multiple resolutions
   magick convert assets/icon/appicon.png -define icon:auto-resize=256,128,64,48,32,16 windows/runner/resources/app_icon.ico
   ```

3. **Rebuild**
   ```powershell
   flutter clean
   flutter build windows --release
   ```

### Option 3: Using GIMP (Free Image Editor)

1. **Install GIMP**: https://www.gimp.org/downloads/

2. **Open Your Icon**
   - File → Open → Select `assets/icon/appicon.png`

3. **Resize (if needed)**
   - Image → Scale Image
   - Set Width and Height (e.g., 256x256)
   - Interpolation: Cubic (best quality)
   - Click "Scale"

4. **Export as ICO**
   - File → Export As
   - Name: `app_icon.ico`
   - Location: `windows/runner/resources/`
   - File Type: Microsoft Windows Icon (*.ico)
   - In the export dialog, select all sizes:
     - 256x256, 128x128, 64x64, 48x48, 32x32, 16x16
   - Click "Export"

5. **Rebuild**
   ```powershell
   flutter clean
   flutter build windows --release
   ```

## 📐 Recommended Icon Sizes for Windows

| Size | Usage |
|------|-------|
| 16×16 | Small taskbar icons, list views |
| 32×32 | Standard desktop icons, dialogs |
| 48×48 | Large desktop icons |
| 64×64 | Extra large icons |
| 128×128 | Jumbo icons (Windows 7+) |
| 256×256 | Ultra-large icons (Windows Vista+) |

**Best Practice**: Include all sizes in one ICO file for best display across different Windows versions and DPI settings.

## 🎨 Icon Design Tips for Desktop

1. **Square Aspect Ratio**
   - Always use square images (1:1 ratio)
   - 256x256 or 512x512 source is recommended

2. **Transparent Background**
   - Use PNG with alpha channel as source
   - Transparency will be preserved in ICO

3. **Simplicity**
   - Desktop icons are viewed at small sizes
   - Keep design simple and recognizable
   - Avoid fine details that disappear when scaled down

4. **Test at Multiple Sizes**
   - After creating ICO, view it at different sizes
   - Ensure it looks good at 16x16 (smallest)

## 🔧 Quick PowerShell Script to Change Icon

Save this as `change_windows_icon.ps1`:

```powershell
# change_windows_icon.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$SourceImage,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = "windows/runner/resources/app_icon.ico"
)

Write-Host "🎨 Windows Desktop Icon Changer" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Check if source image exists
if (-not (Test-Path $SourceImage)) {
    Write-Host "❌ Error: Source image not found: $SourceImage" -ForegroundColor Red
    exit 1
}

Write-Host "📁 Source: $SourceImage" -ForegroundColor Yellow
Write-Host "📁 Output: $OutputPath" -ForegroundColor Yellow
Write-Host ""

# Check if ImageMagick is installed
try {
    $magick = Get-Command magick -ErrorAction Stop
    Write-Host "✅ ImageMagick found" -ForegroundColor Green
} catch {
    Write-Host "❌ ImageMagick not installed" -ForegroundColor Red
    Write-Host "Install with: winget install ImageMagick.ImageMagick" -ForegroundColor Yellow
    Write-Host "Or use online converter: https://convertio.co/png-ico/" -ForegroundColor Yellow
    exit 1
}

# Backup existing icon
if (Test-Path $OutputPath) {
    $backupPath = $OutputPath -replace '\.ico$', '_backup.ico'
    Copy-Item $OutputPath $backupPath
    Write-Host "💾 Backed up existing icon to: $backupPath" -ForegroundColor Cyan
}

# Convert to ICO with multiple sizes
Write-Host "🔄 Converting to ICO format with multiple sizes..." -ForegroundColor Cyan
magick convert $SourceImage -define icon:auto-resize=256,128,64,48,32,16 $OutputPath

if (Test-Path $OutputPath) {
    Write-Host "✅ Icon created successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Yellow
    Write-Host "1. flutter clean" -ForegroundColor White
    Write-Host "2. flutter build windows --release" -ForegroundColor White
} else {
    Write-Host "❌ Icon creation failed" -ForegroundColor Red
    exit 1
}
```

**Usage**:
```powershell
# Using your existing PNG
.\change_windows_icon.ps1 -SourceImage "assets\icon\appicon.png"

# Using a different image
.\change_windows_icon.ps1 -SourceImage "C:\path\to\your\image.png"
```

## 🚀 After Changing the Icon

1. **Clean Build**
   ```powershell
   flutter clean
   ```

2. **Rebuild Windows App**
   ```powershell
   flutter build windows --release
   ```

3. **Test the App**
   ```powershell
   # Run from build folder
   .\build\windows\runner\Release\notes.exe
   ```

4. **Verify Icon**
   - Check taskbar icon
   - Check window title bar icon
   - Check file explorer icon (right-click notes.exe)

## 📝 Notes

- **ICO Format**: Windows uses `.ico` files which can contain multiple icon sizes in one file
- **High DPI**: Including 256x256 size ensures crisp display on high-DPI monitors
- **Rebuild Required**: Icon changes only take effect after a complete rebuild
- **Installer**: If you create an installer, you may need to update the installer icon separately

## 🎯 Quick Reference

**Current Icon Path**: 
```
windows/runner/resources/app_icon.ico
```

**Rebuild Command**:
```powershell
flutter clean && flutter build windows --release
```

**Test Without Rebuilding** (for development):
- Not possible - Windows embeds the icon at build time
- Must rebuild to see icon changes

## 🔍 Troubleshooting

### Icon Doesn't Change After Rebuild

1. **Clear Windows Icon Cache**
   ```powershell
   # Stop Windows Explorer
   taskkill /f /im explorer.exe
   
   # Delete icon cache
   del /f /s /q /a "%LocalAppData%\IconCache.db"
   
   # Restart Explorer
   start explorer.exe
   ```

2. **Ensure Clean Build**
   ```powershell
   flutter clean
   rm -r build/
   flutter build windows --release
   ```

3. **Check ICO File**
   - Open `app_icon.ico` in an image viewer
   - Verify it contains multiple sizes
   - Verify it's not corrupted

### Icon Looks Blurry

- **Solution**: Include higher resolution sizes (256x256)
- **Solution**: Use vector-based source (SVG) and convert to high-res PNG first
- **Solution**: Ensure source image is high quality

### Wrong Icon Shows

- **Solution**: Windows may be caching the old icon
- **Solution**: Clear icon cache (see above)
- **Solution**: Reboot Windows

---

**Status**: Ready to customize your Windows desktop icon!

Choose your preferred method above and follow the steps to change the icon size and appearance.
