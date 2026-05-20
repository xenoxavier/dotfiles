---
name: driver-gpu
description: >
  Check GPU driver version, detect if it's outdated, and provide direct update instructions.
  Use when user says "GPU driver", "graphics driver", "update GPU", "NVIDIA driver",
  "AMD driver", "Intel graphics driver", "display driver", "screen driver",
  "graphics card driver update", or "check GPU driver". Works on Windows and macOS.
---

# GPU Driver Checker

Detect GPU brand, check driver version and age, and guide the user to update.

## Step 0: Detect OS
```bash
uname -s 2>/dev/null || echo "Windows"
```

---

## WINDOWS

### Step 1: Detect all GPUs
```powershell
$gpus = Get-WmiObject Win32_VideoController
foreach ($gpu in $gpus) {
    $driverDate = "Unknown"
    $ageMonths = $null
    if ($gpu.DriverDate) {
        try {
            $date = [System.Management.ManagementDateTimeConverter]::ToDateTime($gpu.DriverDate)
            $driverDate = $date.ToString("yyyy-MM-dd")
            $ageMonths = [math]::Round(((Get-Date) - $date).TotalDays / 30, 0)
        } catch {}
    }

    Write-Host "GPU Name      : $($gpu.Name)"
    Write-Host "Driver Version: $($gpu.DriverVersion)"
    Write-Host "Driver Date   : $driverDate"
    if ($ageMonths) { Write-Host "Driver Age    : $ageMonths months" }
    Write-Host "Video RAM     : $([math]::Round($gpu.AdapterRAM / 1GB, 1)) GB"
    Write-Host "Status        : $($gpu.Status)"
    Write-Host "Resolution    : $($gpu.CurrentHorizontalResolution) x $($gpu.CurrentVerticalResolution)"
    Write-Host ""
}
```

### Step 2: NVIDIA-specific check
```powershell
$gpuName = ($gpus | Select-Object -First 1).Name
if ($gpuName -match "NVIDIA") {
    Write-Host "=== NVIDIA Detected ==="
    # Try nvidia-smi
    $smi = nvidia-smi --query-gpu=name,driver_version,temperature.gpu,utilization.gpu --format=csv,noheader 2>$null
    if ($smi) {
        Write-Host "nvidia-smi output: $smi"
    }
    # Check if GeForce Experience is installed
    $gfe = Get-ItemProperty "HKLM:\SOFTWARE\NVIDIA Corporation\Global\GFExperience" -ErrorAction SilentlyContinue
    if ($gfe) {
        Write-Host "GeForce Experience: Installed"
        Write-Host "Update via: Open GeForce Experience > Drivers tab > Check for Updates"
    } else {
        Write-Host "GeForce Experience: Not installed"
        Write-Host "Download latest driver: https://www.nvidia.com/Download/index.aspx"
        Write-Host "Select your GPU model and OS to find the correct driver"
    }
}
```

### Step 3: AMD-specific check
```powershell
if ($gpuName -match "AMD|Radeon") {
    Write-Host "=== AMD Detected ==="
    $amd = Get-ItemProperty "HKLM:\SOFTWARE\AMD\CN" -ErrorAction SilentlyContinue
    if ($amd) {
        Write-Host "AMD Software: Installed"
        Write-Host "Update via: Open AMD Software > Home > Check for Updates"
    } else {
        Write-Host "AMD Software: Not installed"
        Write-Host "Download latest driver: https://www.amd.com/en/support"
    }
}
```

### Step 4: Intel-specific check
```powershell
if ($gpuName -match "Intel") {
    Write-Host "=== Intel Graphics Detected ==="
    Write-Host "Update options:"
    Write-Host "1. Windows Update (Settings > Windows Update > Check for updates)"
    Write-Host "2. Intel Driver & Support Assistant: https://www.intel.com/content/www/us/en/support/detect.html"
    Write-Host "3. Manual download: https://downloadcenter.intel.com"
}
```

### Step 5: Assess driver health
```powershell
# Re-check age and give verdict
$gpus | ForEach-Object {
    if ($_.DriverDate) {
        try {
            $date = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.DriverDate)
            $ageMonths = [math]::Round(((Get-Date) - $date).TotalDays / 30, 0)
            Write-Host ""
            Write-Host "=== Verdict for $($_.Name) ==="
            if ($ageMonths -gt 12) {
                Write-Host "STATUS: OUTDATED ($ageMonths months old) — update recommended. Old GPU drivers cause FPS drops, crashes, and display issues."
            } elseif ($ageMonths -gt 6) {
                Write-Host "STATUS: AGING ($ageMonths months old) — consider updating for best performance and bug fixes."
            } else {
                Write-Host "STATUS: RECENT ($ageMonths months old) — driver is reasonably up to date."
            }
        } catch {}
    }
}
```

---

## MACOS

```bash
echo "=== GPU Info ==="
system_profiler SPDisplaysDataType | grep -E "Chipset Model|VRAM|Metal|Vendor|Device ID|Revision ID|Driver Version"

arch=$(uname -m)
if [[ "$arch" == "arm64" ]]; then
    echo ""
    echo "Apple Silicon GPU: drivers are built into macOS and update automatically with system updates."
    echo "Run: softwareupdate -l to check for pending updates."
else
    echo ""
    echo "Intel Mac GPU: drivers update via macOS System Updates."
    echo "Run: softwareupdate -l to check for pending updates."
fi
```

---

## Output format

```
## GPU Driver Report

### GPU: [Full GPU Name]
| Property | Value |
|----------|-------|
| Driver version | X.X.X.X |
| Driver date | YYYY-MM-DD |
| Driver age | X months |
| Video RAM | X GB |
| Status | OK |

### Verdict
[OUTDATED / AGING / RECENT] — plain-English explanation of impact

### How to Update
[Brand-specific step-by-step instructions]
```
