---
name: driver-clean
description: >
  Remove old, duplicate, and leftover driver packages to free up disk space.
  Use when user says "clean drivers", "remove old drivers", "driver cleanup",
  "free up space from drivers", "delete duplicate drivers", or "driver store cleanup".
  Windows only.
---

# Driver Cleaner

Remove stale and duplicate driver packages from the Windows Driver Store.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

If macOS: inform the user that macOS does not have a driver store to clean — drivers are part of the OS and managed automatically.

---

## WINDOWS

### Step 1: Audit the driver store
```powershell
Write-Host "=== Current Driver Store ==="
$allDrivers = pnputil /enum-drivers 2>$null
Write-Host $allDrivers

# Count and size of driver store
$driverStorePath = "$env:SystemRoot\System32\DriverStore\FileRepository"
$size = (Get-ChildItem $driverStorePath -Recurse -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
$count = (Get-ChildItem $driverStorePath -Directory -ErrorAction SilentlyContinue).Count
Write-Host "`nDriver store: $count packages | $([math]::Round($size/1MB,0)) MB total"
```

### Step 2: Find duplicate/old driver packages
```powershell
Write-Host "`n=== Duplicate Driver Packages (same device, multiple versions) ==="

$drivers = pnputil /enum-drivers 2>$null | Select-String "Published Name|Original Name|Provider Name|Class:|Driver Version" |
    ForEach-Object { $_.Line.Trim() }

# Group by class and find duplicates
$parsed = @()
$current = @{}
foreach ($line in $drivers) {
    if ($line -match "Published Name\s*:\s*(.+)") { $current = @{ INF = $Matches[1].Trim() } }
    elseif ($line -match "Original Name\s*:\s*(.+)") { $current["Original"] = $Matches[1].Trim() }
    elseif ($line -match "Provider Name\s*:\s*(.+)") { $current["Provider"] = $Matches[1].Trim() }
    elseif ($line -match "Class\s*:\s*(.+)") { $current["Class"] = $Matches[1].Trim() }
    elseif ($line -match "Driver Version\s*:\s*(.+)") {
        $current["Version"] = $Matches[1].Trim()
        if ($current["INF"]) { $parsed += [PSCustomObject]$current; $current = @{} }
    }
}

$grouped = $parsed | Group-Object Original | Where-Object { $_.Count -gt 1 }
if ($grouped) {
    $grouped | ForEach-Object {
        Write-Host "`nDuplicate: $($_.Name) ($($_.Count) versions)"
        $_.Group | Sort-Object Version | ForEach-Object {
            Write-Host "  $($_.INF) | v$($_.Version) | $($_.Provider)"
        }
    }
} else {
    Write-Host "No duplicate driver packages found."
}
```

### Step 3: Remove old third-party driver packages (safe ones only)
```powershell
Write-Host "`n=== Removable Old Driver Packages ==="
# Only remove oem*.inf packages that are NOT currently in use by any device
$oemDrivers = pnputil /enum-drivers 2>$null | Select-String "Published Name\s*:\s*(oem\d+\.inf)" |
    ForEach-Object { $Matches[1] }

$inUse = Get-WmiObject Win32_PnPSignedDriver | Select-Object -ExpandProperty InfName

$removable = $oemDrivers | Where-Object { $_ -notin $inUse }
Write-Host "$($removable.Count) unused OEM driver package(s) found"
$removable | ForEach-Object { Write-Host "  $_" }

if ($removable.Count -gt 0) {
    Write-Host "`nRemoving unused driver packages..."
    foreach ($inf in $removable) {
        $result = pnputil /delete-driver $inf 2>&1
        Write-Host "  $inf : $result"
    }
}
```

### Step 4: NVIDIA old driver cleanup (if applicable)
```powershell
$nvCleanPaths = @(
    "C:\NVIDIA\DisplayDriver",
    "$env:TEMP\NVIDIA"
)
$nvFreed = 0
foreach ($path in $nvCleanPaths) {
    if (Test-Path $path) {
        $size = (Get-ChildItem $path -Recurse -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        $nvFreed += $size
        Remove-Item $path -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "NVIDIA install cache cleared: $path ($([math]::Round($size/1MB,0)) MB)"
    }
}
```

### Step 5: Final space report
```powershell
$sizeAfter = (Get-ChildItem "$env:SystemRoot\System32\DriverStore\FileRepository" -Recurse -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
Write-Host "`nDriver store now: $([math]::Round($sizeAfter/1MB,0)) MB"
```

---

## Output format

```
## Driver Cleanup Complete

| Action | Result |
|--------|--------|
| Driver store size before | X MB |
| Duplicate packages found | X |
| Unused OEM packages removed | X |
| NVIDIA install cache | X MB freed |
| Driver store size after | X MB |
| Total freed | ~X MB |

> Run /driver-backup before major cleanup sessions to save a restore point.
```
