---
name: driver-rollback
description: >
  Roll back a recently updated driver to its previous version.
  Use when user says "rollback driver", "undo driver update", "revert driver",
  "driver broke after update", "GPU driver caused problems", "audio stopped working after update",
  "roll back GPU", or "restore previous driver". Works on Windows.
---

# Driver Rollback

Roll back a specific driver to its previously installed version.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

If macOS: inform user that macOS does not support manual driver rollback — drivers are bundled with the OS. Suggest rolling back a macOS update via System Settings > General > Software Update, or using Time Machine.

---

## WINDOWS

### Step 1: List recently updated drivers (last 30 days)
```powershell
$cutoff = (Get-Date).AddDays(-30)
Write-Host "=== Drivers updated in the last 30 days ==="

$recent = Get-WmiObject Win32_PnPSignedDriver |
    Where-Object { $_.DeviceName -ne $null -and $_.DriverDate -ne $null } |
    ForEach-Object {
        try {
            $date = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate)
            if ($date -gt $cutoff) {
                [PSCustomObject]@{
                    Name    = $_.DeviceName
                    Class   = $_.DeviceClass
                    Version = $_.DriverVersion
                    Date    = $date.ToString("yyyy-MM-dd")
                    InfName = $_.InfName
                }
            }
        } catch {}
    } | Sort-Object Date -Descending

if ($recent.Count -eq 0) {
    Write-Host "No drivers updated in the last 30 days."
} else {
    $i = 1
    $recent | ForEach-Object {
        Write-Host "[$i] [$($_.Class)] $($_.Name) | v$($_.Version) | Updated: $($_.Date)"
        $i++
    }
}
```

### Step 2: Ask which driver to roll back
Ask the user: "Which device do you want to roll back? (enter the number or device name)"

### Step 3: Attempt rollback via Device Manager command
```powershell
# Get the device instance ID for the selected device
$deviceName = "<user's chosen device name>"
$device = Get-WmiObject Win32_PnPEntity | Where-Object { $_.Name -eq $deviceName } | Select-Object -First 1

if ($device) {
    Write-Host "Attempting rollback for: $($device.Name)"
    Write-Host "Device ID: $($device.DeviceID)"

    # Check if rollback is available
    $rollbackAvail = Get-WmiObject Win32_PnPSignedDriver |
        Where-Object { $_.DeviceName -eq $deviceName }

    Write-Host "`nTo roll back this driver:"
    Write-Host "1. Press Win+X > Device Manager"
    Write-Host "2. Find: $deviceName"
    Write-Host "3. Right-click > Properties > Driver tab"
    Write-Host "4. Click 'Roll Back Driver'"
    Write-Host ""
    Write-Host "If 'Roll Back Driver' is greyed out, no previous version is saved."
    Write-Host "In that case, use /driver-backup restore or download the old version manually."
}
```

### Step 4: If rollback not available — guide to manual reinstall
```powershell
Write-Host "`n=== If Roll Back is not available ==="
Write-Host "Option 1: Restore from backup"
Write-Host "  - Open Device Manager > right-click device > Update Driver"
Write-Host "  - Choose 'Browse my computer' > point to your Drivers-Backup folder"
Write-Host ""
Write-Host "Option 2: Use System Restore"
Write-Host "  - Press Win+S > search 'Create a restore point'"
Write-Host "  - Click 'System Restore' and pick a date before the driver update"
Write-Host ""
Write-Host "Option 3: Download previous driver version"
Write-Host "  - For NVIDIA: nvidia.com/drivers — check 'Beta and Older Drivers'"
Write-Host "  - For AMD: amd.com/en/support — scroll down for previous versions"
Write-Host "  - For Intel: downloadcenter.intel.com"
```

---

## Output format

```
## Driver Rollback

### Recently Updated Drivers
[numbered list]

### Selected: [Device Name]
- Current version: X.X.X (updated YYYY-MM-DD)
- Rollback available: Yes / No

### Instructions
[step-by-step for this specific device]
```
