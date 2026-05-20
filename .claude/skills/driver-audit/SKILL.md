---
name: driver-audit
description: >
  List all installed device drivers with version, date, and manufacturer.
  Flags outdated drivers (older than 1 year). Use when user says "show my drivers",
  "list drivers", "what drivers do I have", "check driver versions", or "driver audit".
  Works on Windows and macOS.
---

# Driver Audit

List all installed drivers, their versions, dates, and flag anything outdated.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

---

## WINDOWS

```powershell
$cutoff = (Get-Date).AddYears(-1)
$drivers = Get-WmiObject Win32_PnPSignedDriver |
    Where-Object { $_.DeviceName -ne $null -and $_.DeviceName -ne "" } |
    Select-Object DeviceName, DriverVersion, DriverDate, Manufacturer, DeviceClass |
    Sort-Object DeviceClass, DeviceName

$outdated = @()
$healthy = @()

foreach ($d in $drivers) {
    $dateStr = "Unknown"
    $isOld = $false
    if ($d.DriverDate) {
        try {
            $date = [System.Management.ManagementDateTimeConverter]::ToDateTime($d.DriverDate)
            $dateStr = $date.ToString("yyyy-MM-dd")
            if ($date -lt $cutoff) { $isOld = $true }
        } catch {}
    }
    $entry = [PSCustomObject]@{
        Device   = $d.DeviceName
        Class    = $d.DeviceClass
        Version  = $d.DriverVersion
        Date     = $dateStr
        Maker    = $d.Manufacturer
        Old      = $isOld
    }
    if ($isOld) { $outdated += $entry } else { $healthy += $entry }
}

Write-Host "`n=== OUTDATED DRIVERS (older than 1 year) ==="
$outdated | ForEach-Object {
    Write-Host "  [$($_.Class)] $($_.Device) | v$($_.Version) | $($_.Date) | $($_.Maker)"
}

Write-Host "`n=== ALL DRIVERS ($($drivers.Count) total) ==="
$drivers | Group-Object DeviceClass | ForEach-Object {
    Write-Host "`n-- $($_.Name) ($($_.Count)) --"
    $_.Group | ForEach-Object {
        $dateStr = "Unknown"
        if ($_.DriverDate) {
            try { $dateStr = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate).ToString("yyyy-MM-dd") } catch {}
        }
        Write-Host "  $($_.DeviceName) | v$($_.DriverVersion) | $dateStr"
    }
}

Write-Host "`nSummary: $($drivers.Count) drivers total | $($outdated.Count) outdated"
```

---

## MACOS

```bash
echo "=== Installed Drivers / Extensions ==="
system_profiler SPExtensionsDataType 2>/dev/null | grep -E "Name:|Version:|Obtained from:|Last Modified:" | head -60

echo ""
echo "=== USB Devices ==="
system_profiler SPUSBDataType 2>/dev/null | grep -E "^\s{4}[A-Z]|Version:" | head -40

echo ""
echo "=== PCI/Thunderbolt ==="
system_profiler SPPCIDataType 2>/dev/null | grep -E "^\s{4}[A-Z]|Version:" | head -20
```

---

## Output format

```
## Driver Audit — [Windows / macOS]

### Outdated Drivers (older than 1 year)
| Device | Class | Version | Date | Manufacturer |
|--------|-------|---------|------|-------------|
| ...    | ...   | ...     | ...  | ...         |

### Summary
- Total drivers: X
- Outdated: X
- Healthy: X

> Run /driver-update to check for updates on flagged drivers.
```
