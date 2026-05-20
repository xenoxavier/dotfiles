---
name: driver-update
description: >
  Check which drivers have updates available and guide the user to update them.
  Use when user says "update drivers", "update my GPU driver", "check for driver updates",
  "drivers out of date", "need latest drivers". Identifies GPU brand and gives direct
  download links and instructions. Works on Windows and macOS.
---

# Driver Update Checker

Identify outdated drivers and guide the user through updating them.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

---

## WINDOWS

### Step 1: Detect GPU and current driver
```powershell
# GPU info
$gpus = Get-WmiObject Win32_VideoController
foreach ($gpu in $gpus) {
    Write-Host "GPU     : $($gpu.Name)"
    Write-Host "Driver  : $($gpu.DriverVersion)"
    Write-Host "Date    : $($gpu.DriverDate)"
    Write-Host "Status  : $($gpu.Status)"
    Write-Host ""
}

# Detect brand
$gpuName = ($gpus | Select-Object -First 1).Name
if ($gpuName -match "NVIDIA") {
    Write-Host "Brand: NVIDIA"
    # Check if nvidia-smi available
    $smi = nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>$null
    if ($smi) { Write-Host "NVIDIA Driver (smi): $smi" }
} elseif ($gpuName -match "AMD|Radeon") {
    Write-Host "Brand: AMD"
} elseif ($gpuName -match "Intel") {
    Write-Host "Brand: Intel"
}
```

### Step 2: Check critical driver categories for updates
```powershell
$cutoff = (Get-Date).AddMonths(-6)
$critical = @("Display", "Net", "AudioEndpoint", "Media", "Bluetooth", "USB", "HDC")

Get-WmiObject Win32_PnPSignedDriver |
    Where-Object { $_.DeviceClass -in $critical -and $_.DeviceName -ne $null } |
    ForEach-Object {
        if ($_.DriverDate) {
            try {
                $date = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate)
                $age = [math]::Round(((Get-Date) - $date).TotalDays / 30, 0)
                if ($date -lt $cutoff) {
                    Write-Host "OUTDATED [$($_.DeviceClass)] $($_.DeviceName) | v$($_.DriverVersion) | $($date.ToString('yyyy-MM-dd')) ($age months old)"
                }
            } catch {}
        }
    }
```

### Step 3: Windows Update driver check
```powershell
Write-Host "`n=== Checking Windows Update for driver updates ==="
$updateSession = New-Object -ComObject Microsoft.Update.Session -ErrorAction SilentlyContinue
if ($updateSession) {
    $searcher = $updateSession.CreateUpdateSearcher()
    try {
        $result = $searcher.Search("IsInstalled=0 and Type='Driver'")
        if ($result.Updates.Count -gt 0) {
            Write-Host "$($result.Updates.Count) driver update(s) available via Windows Update:"
            $result.Updates | ForEach-Object { Write-Host "  - $($_.Title)" }
        } else {
            Write-Host "No driver updates found via Windows Update."
        }
    } catch { Write-Host "Could not query Windows Update." }
}
```

---

## MACOS

```bash
echo "=== macOS Software Updates (includes drivers) ==="
softwareupdate -l 2>/dev/null

echo ""
echo "=== Third-party Kernel Extensions ==="
kextstat 2>/dev/null | grep -v "com.apple" | awk '{print $6}' | head -20
echo "(Check each vendor's website for updates to third-party extensions)"

echo ""
echo "=== GPU / Display Driver ==="
system_profiler SPDisplaysDataType 2>/dev/null | grep -E "Chipset|VRAM|Metal|Driver"
echo "(macOS GPU drivers update automatically via System Updates)"
```

---

## Output format — always include update instructions per GPU brand

After running, provide:

```
## Driver Update Report

### GPU: [NVIDIA RTX / AMD Radeon / Intel UHD]
- Current driver version: X.X.X
- Driver date: YYYY-MM-DD
- Status: [Up to date / Outdated — X months old]

**How to update:**
[NVIDIA] Open GeForce Experience > Drivers tab > Check for updates
  OR download directly from: nvidia.com/Download/index.aspx
[AMD] Open AMD Software: Adrenalin Edition > Home > Check for Updates
  OR download from: amd.com/en/support
[Intel] Download Intel Driver & Support Assistant from: intel.com/DSA

### Other Outdated Drivers
| Device | Class | Current Version | Age |
|--------|-------|----------------|-----|
| ...    | ...   | ...            | ... |

### Windows Update
[X driver updates available / Up to date]

> Run /driver-backup before updating to save current working drivers.
```
