# scrcpy Installer

Automated installer for `scrcpy` (screen copy) to mirror and control Android devices from your PC.

## Installation

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/Dxrmy/scrcpy-installer/main/install.ps1 | iex
```

### macOS & Linux
```bash
curl -sL https://raw.githubusercontent.com/Dxrmy/scrcpy-installer/main/install.sh | bash
```

## Usage

1. Connect your Android device with **USB Debugging** enabled.
2. Run:
```bash
scrcpy
```

## Uninstalling

Run the installation command again and select the **Uninstall** option (`2`) from the menu.
