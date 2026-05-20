---
name: driver-report
description: >
  Full driver health report — combines audit, issue detection, GPU check, and update advice
  into one comprehensive report saved to Desktop. Use when user says "driver report",
  "full driver check", "check all my drivers", "driver health", "driver diagnosis",
  "what's wrong with my drivers", or just wants a complete picture of driver status.
  Works on Windows and macOS.
---

# Driver Report

Run a full driver health check: audit all drivers, detect issues, check GPU, identify
what needs updating. Save a complete report to the Desktop.

This skill combines the output of all individual driver skills into one pass.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

---

## WINDOWS — Run all sections in sequence

### R1: System info
```powershell
$model = (Get-CimInstance Win32_ComputerSystem).Model
$mfr = (Get-CimInstance Win32_ComputerSystem).Manufacturer
$os = (Get-CimInstance Win32_OperatingSystem).Caption
Write-Host "System : $mfr $model"
Write-Host "OS     : $os"
Write-Host "Date   : $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
```

### R2: GPU driver check
```powershell
$gpus = Get-CimInstance Win32_VideoController
foreach ($gpu in $gpus) {
    $driverDate = "Unknown"; $ageMonths = $null
    if ($gpu.DriverDate) {
        try {
            $date = $gpu.DriverDate
            $driverDate = $date.ToString("yyyy-MM-dd")
            $ageMonths = [math]::Round(((Get-Date) - $date).TotalDays / 30, 0)
        } catch {}
    }
    Write-Host "GPU: $($gpu.Name) | Driver: $($gpu.DriverVersion) | Date: $driverDate | Age: $ageMonths months"
    if ($ageMonths -gt 12) { Write-Host "  STATUS: OUTDATED — update recommended" }
    elseif ($ageMonths -gt 6) { Write-Host "  STATUS: AGING — consider updating" }
    else { Write-Host "  STATUS: OK" }
}
```

### R3: Problem devices
```powershell
$problems = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 }
Write-Host "`n=== Problem Devices: $($problems.Count) ==="
$problems | ForEach-Object {
    Write-Host "  ERROR $($_.ConfigManagerErrorCode): $($_.Name)"
}
if ($problems.Count -eq 0) { Write-Host "  None — all devices working" }
```

### R4: Outdated drivers (older than 6 months)
```powershell
$cutoff = (Get-Date).AddMonths(-6)
$critical = @("Display","Net","AudioEndpoint","Media","Bluetooth","USB","HDC","System","Processor")
$outdated = @()

Get-WmiObject Win32_PnPSignedDriver |
    Where-Object { $_.DeviceName -ne $null -and $_.DeviceClass -in $critical } |
    ForEach-Object {
        if ($_.DriverDate) {
            try {
                $date = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate)
                $age = [math]::Round(((Get-Date) - $date).TotalDays / 30, 0)
                if ($date -lt $cutoff) {
                    $outdated += "[$($_.DeviceClass)] $($_.DeviceName) | v$($_.DriverVersion) | $($date.ToString('yyyy-MM-dd')) ($age mo)"
                }
            } catch {}
        }
    }

Write-Host "`n=== Outdated Critical Drivers: $($outdated.Count) ==="
$outdated | ForEach-Object { Write-Host "  $_" }
```

### R5: Driver store size
```powershell
$storePath = "$env:SystemRoot\System32\DriverStore\FileRepository"
$storeSize = (Get-ChildItem $storePath -Recurse -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
$storeCount = (Get-ChildItem $storePath -Directory -ErrorAction SilentlyContinue).Count
Write-Host "`n=== Driver Store: $storeCount packages | $([math]::Round($storeSize/1MB,0)) MB ==="
```

### R6: Windows Update driver check
```powershell
try {
    $session = New-Object -ComObject Microsoft.Update.Session
    $searcher = $session.CreateUpdateSearcher()
    $result = $searcher.Search("IsInstalled=0 and Type='Driver'")
    Write-Host "Windows Update drivers pending: $($result.Updates.Count)"
    $result.Updates | ForEach-Object { Write-Host "  - $($_.Title)" }
} catch {
    Write-Host "Windows Update driver check: unavailable"
}
```

### R7: Save report to Desktop

After collecting all output from R1–R6, save the complete report. Use `Tee-Object` or capture output from each section into a variable, then write it all to file.

```powershell
$reportPath = "$env:USERPROFILE\Desktop\driver-report-$(Get-Date -Format 'yyyy-MM-dd').txt"

# Collect all section outputs into a single report string
$report = @()
$report += "Driver Health Report — $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
$report += "System: $mfr $model"
$report += "OS: $os"
$report += ""

# GPU section (re-run R2 capturing output)
$report += "=== GPU Drivers ==="
Get-CimInstance Win32_VideoController | ForEach-Object {
    $date = if ($_.DriverDate) { $_.DriverDate.ToString("yyyy-MM-dd") } else { "Unknown" }
    $age = if ($_.DriverDate) { [math]::Round(((Get-Date) - $_.DriverDate).TotalDays / 30, 0) } else { $null }
    $report += "  $($_.Name) | Driver: $($_.DriverVersion) | Date: $date | Age: $age months"
}

# Problem devices (re-run R3)
$report += ""
$report += "=== Problem Devices ==="
$problems = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 }
if ($problems.Count -eq 0) { $report += "  None — all devices working" }
else { $problems | ForEach-Object { $report += "  ERROR $($_.ConfigManagerErrorCode): $($_.Name)" } }

# Outdated drivers (re-run R4)
$report += ""
$report += "=== Outdated Critical Drivers ==="
$cutoff = (Get-Date).AddMonths(-6)
$critical = @("Display","Net","AudioEndpoint","Media","Bluetooth","USB","HDC","System","Processor")
Get-CimInstance Win32_PnPSignedDriver |
    Where-Object { $_.DeviceName -ne $null -and $_.DeviceClass -in $critical -and $_.DriverDate -and $_.DriverDate -lt $cutoff } |
    ForEach-Object {
        $age = [math]::Round(((Get-Date) - $_.DriverDate).TotalDays / 30, 0)
        $report += "  [$($_.DeviceClass)] $($_.DeviceName) | v$($_.DriverVersion) | $($_.DriverDate.ToString('yyyy-MM-dd')) ($age mo)"
    }

# Driver store (re-run R5)
$report += ""
$storePath = "$env:SystemRoot\System32\DriverStore\FileRepository"
$storeSize = (Get-ChildItem $storePath -Recurse -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
$storeCount = (Get-ChildItem $storePath -Directory -ErrorAction SilentlyContinue).Count
$report += "=== Driver Store: $storeCount packages | $([math]::Round($storeSize/1MB,0)) MB ==="

# Write to file
$report | Out-File $reportPath -Encoding utf8
Write-Host "`nFull report saved: $reportPath"
```

---

## MACOS

### M1: GPU / Display
```bash
echo "=== GPU / Display ==="
system_profiler SPDisplaysDataType | grep -E "Chipset|VRAM|Metal|Driver|Vendor|Model"
```

### M2: Kernel Extensions (third-party) and System Extensions
```bash
echo ""
echo "=== System Extensions (modern drivers) ==="
systemextensionsctl list 2>/dev/null || echo "systemextensionsctl not available"

echo ""
echo "=== Loaded Kernel Extensions (third-party) ==="
# kmutil is the modern replacement for kextstat
kmutil showloaded --list-only 2>/dev/null | grep -v "com.apple" | head -20 || \
    kextstat 2>/dev/null | grep -v "com.apple" | awk 'NR>1 {print $6, $7}' | head -20

echo ""
echo "=== Kernel Extension Issues ==="
kmutil showloaded --list-only 2>/dev/null | grep -i "not loaded\|invalid\|error" | head -20 || true
```

### M3: Extension Issues
```bash
echo ""
echo "=== Extension Details ==="
system_profiler SPExtensionsDataType 2>/dev/null | grep -B2 -i "not loaded\|error\|fail" | head -30
```

### M4: Pending System Updates
```bash
echo ""
echo "=== Pending System Updates (includes drivers) ==="
softwareupdate -l 2>/dev/null
```

### M5: USB / Thunderbolt Devices
```bash
echo ""
echo "=== USB / Thunderbolt Devices ==="
system_profiler SPUSBDataType SPThunderboltDataType 2>/dev/null | grep -E "^\s{4}[A-Z]|Version:|Speed:" | head -40
```

### M6: Audio and Bluetooth drivers
```bash
echo ""
echo "=== Audio Devices ==="
system_profiler SPAudioDataType 2>/dev/null | grep -E "^\s{4}[A-Z]|Manufacturer|Driver" | head -20

echo ""
echo "=== Bluetooth ==="
system_profiler SPBluetoothDataType 2>/dev/null | grep -E "Firmware|Chipset|Transport|Address" | head -10
```

---

## Output format

Present a comprehensive report with an executive summary at the top:

```
## Driver Health Report — [Windows 11 / macOS Sonoma]
Generated: YYYY-MM-DD

### Executive Summary
| Area | Status | Action |
|------|--------|--------|
| GPU Driver | OUTDATED (14 months) | Update via GeForce Experience |
| Problem Devices | 2 errors found | See details below |
| Outdated Drivers | 3 critical drivers | Update via Windows Update |
| Driver Store | 1.2 GB, 87 packages | Run /driver-clean to free space |
| Windows Update | 1 driver pending | Run Windows Update |

### GPU Details
[full GPU driver info + update instructions]

### Problem Devices
[list with error codes and plain-English fix instructions]

### Outdated Drivers
[list by category]

### Recommendations
[prioritized action list: 1. most urgent, 2. next, etc.]

> Report saved to Desktop/driver-report-YYYY-MM-DD.txt
> Related skills: /driver-update /driver-issues /driver-backup /driver-clean
```

Always end with a prioritized action list telling the user exactly what to do first.
