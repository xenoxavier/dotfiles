---
name: driver-issues
description: >
  Scan Device Manager for broken, missing, conflicting, or erroring drivers.
  Use when user says "driver problem", "device not working", "yellow exclamation",
  "driver error", "device error", "unknown device", "driver conflict", or "fix drivers".
  Works on Windows and macOS.
---

# Driver Issues Scanner

Scan for any devices with driver errors, conflicts, or missing drivers.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

---

## WINDOWS

```powershell
# Error code meanings
$errorCodes = @{
    1  = "Device not configured correctly"
    2  = "Windows cannot load driver"
    3  = "Driver may be corrupted or missing"
    4  = "Driver may be corrupted — registry problem"
    5  = "Driver cannot manage resources"
    6  = "Boot config conflict"
    7  = "Cannot filter"
    8  = "Missing driver file"
    9  = "Invalid registry info"
    10 = "Device cannot start — driver or hardware failure"
    12 = "Cannot find free resources"
    14 = "Needs restart to work properly"
    16 = "Not all resources detected"
    18 = "Reinstall drivers"
    19 = "Registry corrupt"
    21 = "Windows removing device"
    22 = "Device disabled"
    24 = "Device not present or working improperly"
    28 = "Drivers not installed"
    29 = "Disabled — firmware did not provide resources"
    31 = "Not working properly — driver may be bad"
    32 = "Driver service failed to start"
    33 = "Cannot determine resources"
    34 = "Manual resource assignment needed"
    35 = "Firmware does not have resource"
    36 = "IRQ translation failed"
    37 = "Driver returned failure"
    38 = "Previous driver still in memory"
    39 = "Driver is corrupt or missing"
    40 = "Service key info invalid"
    41 = "Device failed — no matching drivers"
    42 = "Duplicate device"
    43 = "Device reported a problem (common for USB)"
    44 = "Application blocked driver"
    45 = "Not present (previously connected)"
    46 = "Windows still initializing"
    47 = "Windows cannot use this hardware"
    48 = "Driver blocked — known bad"
    49 = "System hive too large"
    52 = "Driver not digitally signed"
    54 = "Reboot needed for conflict resolution"
}

$allDevices = Get-WmiObject Win32_PnPEntity
$problems = $allDevices | Where-Object { $_.ConfigManagerErrorCode -ne 0 }
$unknown = $allDevices | Where-Object { $_.Name -match "Unknown" }

Write-Host "=== PROBLEM DEVICES ($($problems.Count) found) ==="
if ($problems.Count -eq 0) {
    Write-Host "No driver issues found. All devices working correctly."
} else {
    $problems | ForEach-Object {
        $code = $_.ConfigManagerErrorCode
        $meaning = if ($errorCodes[$code]) { $errorCodes[$code] } else { "Unknown error" }
        Write-Host ""
        Write-Host "Device : $($_.Name)"
        Write-Host "Status : $($_.Status)"
        Write-Host "Error  : Code $code — $meaning"
        Write-Host "Fix    : $(Get-DriverFix $code)"
    }
}

Write-Host ""
Write-Host "=== UNKNOWN DEVICES ($($unknown.Count) found) ==="
$unknown | ForEach-Object { Write-Host "  $($_.Name) | $($_.DeviceID)" }

Write-Host ""
Write-Host "=== DISABLED DEVICES ==="
$allDevices | Where-Object { $_.ConfigManagerErrorCode -eq 22 } |
    ForEach-Object { Write-Host "  $($_.Name)" }

function Get-DriverFix($code) {
    switch ($code) {
        10 { return "Update or reinstall driver. May also be hardware failure." }
        28 { return "Install missing driver — check manufacturer website." }
        31 { return "Reinstall driver — go to Device Manager > Update Driver." }
        32 { return "Driver service failed — try reinstalling driver." }
        39 { return "Corrupt or missing driver — reinstall from manufacturer." }
        41 { return "No driver found — download from device manufacturer website." }
        43 { return "Device reported problem — unplug, replug, or reinstall driver." }
        48 { return "Driver blocked by Windows — update to signed version." }
        52 { return "Driver not signed — get official signed driver from manufacturer." }
        default { return "Open Device Manager > right-click device > Update Driver." }
    }
}
```

---

## MACOS

```bash
echo "=== System Errors / Problem Extensions ==="
system_profiler SPExtensionsDataType 2>/dev/null | grep -A3 -i "error\|problem\|fail\|not loaded" | head -40

echo ""
echo "=== Kernel Extension Issues ==="
kextstat 2>/dev/null | grep -v "com.apple" | head -30

echo ""
echo "=== Recent Driver/Hardware Errors in System Log ==="
log show --last 1h --predicate 'eventMessage contains "driver" OR eventMessage contains "IOKit" OR eventMessage contains "kext"' 2>/dev/null | grep -i "error\|fail\|fault" | tail -20
```

---

## Output format

```
## Driver Issues Report

### Problem Devices Found: X
| Device | Error Code | Meaning | Fix |
|--------|-----------|---------|-----|
| ...    | Code X    | ...     | ... |

### Unknown Devices: X
### Disabled Devices: X

> Run /driver-update to fix outdated drivers.
> Run /driver-rollback if a recent update caused a problem.
```
