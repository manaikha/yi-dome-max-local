# Copy camera SD recordings to the Home Assistant media folder with chronological
# names (YYYYMMDD/HHmmss.mp4, so the gallery timeline and media browser are time-ordered),
# then clean up old recordings. Run via Task Scheduler every 10 minutes.
#
# CONFIGURATION: adjust the values below (or set the environment variables
# YI_CAMERA_HOST / YI_CAMERA_KEY / YI_HA_KEY). Never put real IPs/keys
# into a public repo.
$ErrorActionPreference = "Continue"

# ---------------- Configuration ----------------
$CameraHost = if ($env:YI_CAMERA_HOST) { $env:YI_CAMERA_HOST } else { "192.168.1.50" }   # camera IP (example)
$CameraPort = 2222
$CamKey     = if ($env:YI_CAMERA_KEY)  { $env:YI_CAMERA_KEY }  else { "$env:USERPROFILE\.ssh\yi_dome_max" }

$HaHost     = "127.0.0.1"                  # HAOS host (SSH host/VM)
$HaPort     = 22222
$HaKey      = if ($env:YI_HA_KEY)      { $env:YI_HA_KEY }      else { "$env:USERPROFILE\.ssh\haos" }

$MediaDir   = "/mnt/data/supervisor/media/yi-recordings"
$KeepDays   = 7
$LogFile    = Join-Path $PSScriptRoot "sync-recordings.log"

# SSH options: keep-alive + no known_hosts (the camera regenerates its host key on every boot)
$SshOptions = @(
    "-o", "BatchMode=yes",
    "-o", "ConnectTimeout=8",
    "-o", "ConnectionAttempts=1",
    "-o", "ServerAliveInterval=10",
    "-o", "ServerAliveCountMax=2",
    "-o", "StrictHostKeyChecking=no",
    "-o", "UserKnownHostsFile=NUL"
)
$SshOptionsText = $SshOptions -join " "

function Log($m) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m" | Tee-Object -FilePath $LogFile -Append
}

# Convert a camera path (2026Y12M18D00H/46M50S10.mp4) to a chronological name (20261218/004650.mp4).
function Convert-CameraPath($path) {
    $parts = $path -split "/"
    $folder = $parts[-2]; $fname = $parts[-1]
    if ($folder -notmatch '^(\d{4})Y(\d{2})M(\d{2})D(\d{2})H$') { return $null }
    $day = "$($Matches[1])$($Matches[2])$($Matches[3])"; $hh = [int]$Matches[4]
    if ($fname -notmatch '^(\d{2})M(\d{2})S(\d{2})\.mp4$') { return $null }
    $total = [TimeSpan]::FromMinutes([int]$Matches[1]) + [TimeSpan]::FromSeconds([int]$Matches[2]) + [TimeSpan]::FromMilliseconds([int]$Matches[3] * 10)
    $time = [TimeSpan]::FromHours($hh) + $total
    return "$day/{0:D2}{1:D2}{2:D2}.mp4" -f [int][math]::Floor($time.TotalHours), $time.Minutes, $time.Seconds
}

# 1. List files on the camera
$remoteList = & ssh -i $CamKey -p $CameraPort @SshOptions "root@$CameraHost" "find /tmp/sd/record -type f -name '*.mp4'" 2>$null
if (-not $remoteList) { Log "camera unreachable / no files"; exit 1 }
$remoteFiles = @($remoteList | Where-Object { $_ -match "\.mp4$" })

# 2. List files already in HA media
$localList = & ssh -i $HaKey -p $HaPort @SshOptions "root@$HaHost" "find $MediaDir -type f 2>/dev/null" 2>$null
$localSet = @{}
foreach ($f in $localList) { if ($f -match "\.mp4$") { $localSet[$f.Replace($MediaDir + "/", "")] = $true } }

$copied = 0; $skipped = 0
foreach ($rf in $remoteFiles) {
    $rel = Convert-CameraPath $rf
    if (-not $rel) { Log "SKIP (unrecognized name): $rf"; continue }
    if ($localSet.ContainsKey($rel)) { $skipped++; continue }
    $dest = "$MediaDir/$rel"
    $destDir = $dest -replace "/[^/]+$", ""
    # byte-safe pipe via cmd.exe: camera -> HAOS (the camera has no scp/sftp)
    $pipe = "ssh -i `"$CamKey`" -p $CameraPort $SshOptionsText root@$CameraHost `"cat $rf`" | ssh -i `"$HaKey`" -p $HaPort $SshOptionsText root@$HaHost `"mkdir -p $destDir && cat > $dest`""
    cmd /c $pipe
    if ($LASTEXITCODE -eq 0) {
        $copied++; $localSet[$rel] = $true; Log "copied: $rel"
    } else {
        Log "FAILED: $rel"
    }
}

# 3. Delete old recordings (per-day folders older than $KeepDays)
[void](& ssh -i $HaKey -p $HaPort @SshOptions "root@$HaHost" "find $MediaDir -mindepth 1 -maxdepth 1 -type d -mtime +$KeepDays -exec rm -rf {} + 2>/dev/null; echo done" 2>$null)
Log "done: $copied copied, $skipped already present (camera total $($remoteFiles.Count))"
