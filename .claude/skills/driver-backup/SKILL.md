---
name: driver-backup
description: >
  Back up all currently installed drivers to a folder before updating or making changes.
  Use when user says "backup drivers", "save drivers", "export drivers",
  "backup before update", or "save current drivers". Windows only (macOS manages drivers via OS).
---

# Driver Backup

Export all currently installed drivers to a dated backup folder.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

If macOS: inform the user that macOS manages drivers through System Updates and there is nothing to back up manually. Suggest running `softwareupdate --list` to see what's current.

---

## WINDOWS

### Step 1: Create backup folder
```powershell
$date = Get-Date -Format "yyyy-MM-dd"
$backupPath = "$env:USERPROFILE\Desktop\Drivers-Backup-$date"
New-Item -ItemType Directory -Path $backupPath -Force | Out-Null
Write-Host "Backup folder: $backupPath"
```

### Step 2: Export all drivers using pnputil
```powershell
Write-Host "Exporting all drivers... (this may take 1-2 minutes)"
$result = pnputil /export-driver * $backupPath 2>&1
Write-Host $result
```

### Step 3: List what was backed up
```powershell
$backed = Get-ChildItem $backupPath -Directory
Write-Host "`n=== Backed up $($backed.Count) driver packages ==="
$backed | ForEach-Object { Write-Host "  $($_.Name)" }

$size = (Get-ChildItem $backupPath -Recurse | Measure-Object Length -Sum).Sum
Write-Host "`nTotal backup size: $([math]::Round($size/1MB, 1)) MB"
Write-Host "Location: $backupPath"
```

### Step 4: Also log current driver versions for reference
```powershell
$logPath = "$backupPath\driver-versions.txt"
"Driver version snapshot — $date" | Out-File $logPath
"" | Out-File $logPath -Append
Get-WmiObject Win32_PnPSignedDriver |
    Where-Object { $_.DeviceName -ne $null } |
    Sort-Object DeviceClass |
    ForEach-Object {
        $dateStr = "Unknown"
        if ($_.DriverDate) {
            try { $dateStr = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate).ToString("yyyy-MM-dd") } catch {}
        }
        "$($_.DeviceClass) | $($_.DeviceName) | v$($_.DriverVersion) | $dateStr" | Out-File $logPath -Append
    }
Write-Host "Version log saved: $logPath"
```

---

## Output format

```
## Driver Backup Complete

- Backup location: Desktop\Drivers-Backup-YYYY-MM-DD\
- Packages backed up: X
- Total size: X MB
- Version log: driver-versions.txt

> To restore a driver: open Device Manager > right-click device
> > Update Driver > Browse my computer > point to backup folder.
> Or run /driver-rollback to roll back a specific driver.
```
