# App Icons Directory

This folder should contain app icon files:

## Required files:

1. `app_icon.png` - Main app icon (1024x1024 px)
2. `app_icon_foreground.png` - Foreground for adaptive icon (1024x1024 with padding)

## Generate Icons:

After adding `app_icon.png`, run:

```bash
flutter pub run flutter_launcher_icons
```

This will generate all required icon sizes for Android.

## Icon Design Tips:
- Use a simple, recognizable design
- Match the app's primary gradient theme (#667eea to #764ba2)
- Consider a tasbih/prayer beads icon
- Ensure it looks good at small sizes (48x48)

## Tools:
- Figma (free)
- Android Asset Studio (https://romannurik.github.io/AndroidAssetStudio/icons-launcher.html)
