# Quick Guide: Change Windows Desktop Icon Size

## 🎯 Three Easy Methods

### Method 1: PowerShell Script (Automated) ⚡

I've created a script for you at `change_windows_icon.ps1`

**Run it:**
```powershell
.\change_windows_icon.ps1
```

This will:
- ✅ Use your existing `assets/icon/appicon.png`
- ✅ Create ICO with sizes: 16, 32, 48, 64, 128, 256 pixels
- ✅ Backup old icon automatically
- ✅ Replace `windows/runner/resources/app_icon.ico`

**Then rebuild:**
```powershell
flutter clean
flutter build windows --release
```

---

### Method 2: Online Converter (No Software Needed) 🌐

1. Go to: https://convertio.co/png-ico/
2. Upload: `assets/icon/appicon.png`
3. Select sizes: 16, 32, 48, 64, 128, 256
4. Download the ICO file
5. Replace: `windows\runner\resources\app_icon.ico`
6. Rebuild:
   ```powershell
   flutter clean
   flutter build windows --release
   ```

---

### Method 3: GIMP (Free Software) 🎨

1. Download GIMP: https://www.gimp.org/downloads/
2. Open your PNG image
3. Resize if needed: Image → Scale Image
4. Export: File → Export As → `app_icon.ico`
5. Select all sizes in export dialog
6. Save to: `windows\runner\resources\`
7. Rebuild the app

---

## 📐 Icon Sizes Explained

| Size | Where It's Used |
|------|----------------|
| 16×16 | Taskbar, small lists |
| 32×32 | Desktop shortcuts, dialogs |
| 48×48 | Large desktop icons |
| 64×64 | Extra large icons |
| 128×128 | Jumbo icons |
| 256×256 | High-DPI displays |

**Including all sizes ensures your icon looks great everywhere!**

---

## 🚀 Quick Start (Recommended)

**If you have ImageMagick:**
```powershell
# Install ImageMagick (one-time)
winget install ImageMagick.ImageMagick

# Run the script
.\change_windows_icon.ps1

# Rebuild app
flutter clean
flutter build windows --release
```

**If you don't have ImageMagick:**
Use the online converter (Method 2) - it's the easiest!

---

## 📝 Files Involved

- **Source PNG**: `assets/icon/appicon.png` (your original icon)
- **Windows ICO**: `windows/runner/resources/app_icon.ico` (used by Windows)
- **Script**: `change_windows_icon.ps1` (automated converter)
- **Guide**: `WINDOWS_ICON_GUIDE.md` (detailed instructions)

---

## 💡 Pro Tips

1. **Square Images Work Best**
   - Use 256×256 or 512×512 PNG as source
   - Transparent background recommended

2. **Test at Small Sizes**
   - Your icon will often display at 16×16 or 32×32
   - Make sure it's recognizable when small

3. **High DPI Support**
   - Include 256×256 size for 4K monitors
   - Windows will scale automatically

4. **After Changing Icon**
   - Always run `flutter clean` first
   - Then rebuild with `flutter build windows --release`
   - Icon is embedded at build time

---

## 🔍 Current Icon Location

Your Windows app icon is here:
```
windows/runner/resources/app_icon.ico
```

This file is referenced in:
```
windows/runner/Runner.rc (line 55)
```

---

## ❓ Need Help?

See `WINDOWS_ICON_GUIDE.md` for:
- Detailed troubleshooting
- Icon design tips
- Alternative methods
- Common issues and solutions

---

**Ready to change your icon? Pick a method above and follow the steps!** 🎨
