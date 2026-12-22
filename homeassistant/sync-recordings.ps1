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
# Limit how many files are copied per run so CPU/IO load stays light.
# Override with the YI_SYNC_MAX_FILES environment variable.
$MaxFiles    = if ($env:YI_SYNC_MAX_FILES) { [int]$env:YI_SYNC_MAX_FILES } else { 10 }
if ($MaxFiles -lt 1) { $MaxFiles = 1 }
$LogFile    = Join-Path $PSScriptRoot "sync-recordings.log"

# SSH options: keep-alive + no known_hosts (the camera regenerates its host key on every boot)
$SshOptions = @(
    "-o", "BatchMode=yes",
    "-o", "ConnectTimeout=8",
    "-o", "ConnectionAttempts=1",
    "-o", "ServerAliveInterval=10",
    "-o", "ServerAliveCountMax=2",
    "-o", "StrictHostKeyChecking=no",
    "-o", "UserKnownHostsFile=NUL",
    "-o", "LogLevel=ERROR"
)
$SshOptionsText = $SshOptions -join " "

function Log($m) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m" | Tee-Object -FilePath $LogFile -Append
}

# Run ssh with a timeout and automatic retries. Without this, a single wedged SSH
# connection (e.g. while HAOS is very busy) can hang the task until its time limit.
function Invoke-SshCapture {
    param(
        [string]$Key,
        [int]$Port,
        [string]$Target,
        [string]$RemoteCommand,
        [int]$TimeoutSec = 30,
        [int]$Retries = 2
    )
    $sshExe = Join-Path $env:WINDIR "System32\OpenSSH\ssh.exe"
    if (-not (Test-Path -LiteralPath $sshExe)) { $sshExe = "ssh" }
    for ($attempt = 1; $attempt -le $Retries; $attempt++) {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $sshExe
        $psi.Arguments = "-i `"$Key`" -p $Port $SshOptionsText $Target `"$RemoteCommand`""
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        try { $proc.StandardInput.Close() } catch {}
        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()
        if ($proc.WaitForExit($TimeoutSec * 1000)) {
            $code = $proc.ExitCode
            $outText = $outTask.GetAwaiter().GetResult()
            $errText = $errTask.GetAwaiter().GetResult()
        } else {
            & taskkill.exe /PID $proc.Id /T /F 2>$null | Out-Null
            $proc.WaitForExit(5000) | Out-Null
            $code = -1
            $outText = ""
            $errText = "timeout"
        }
        $lines = @()
        if ($outText) { $lines = @($outText -split "`r?`n" | Where-Object { $_ -ne "" }) }
        if ($code -eq 0) { return [pscustomobject]@{ Success = $true; Lines = $lines } }
        Log "warning: SSH to $Target failed (attempt $attempt/$Retries, code $code, $($errText.Trim()))"
    }
    return [pscustomobject]@{ Success = $false; Lines = @() }
}

# Run the copy pipe (camera -> HAOS) through cmd.exe with a timeout.
function Invoke-CopyPipe {
    param([string]$CommandLine, [int]$TimeoutSec = 60)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = "/c $CommandLine"
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    try { $proc.StandardInput.Close() } catch {}
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    if ($proc.WaitForExit($TimeoutSec * 1000)) {
        $code = $proc.ExitCode
    } else {
        & taskkill.exe /PID $proc.Id /T /F 2>$null | Out-Null
        $proc.WaitForExit(5000) | Out-Null
        $code = -1
    }
    return $code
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
$remoteRes = Invoke-SshCapture -Key $CamKey -Port $CameraPort -Target "root@$CameraHost" -RemoteCommand "find /tmp/sd/record -type f -name '*.mp4'" -TimeoutSec 90 -Retries 2
if (-not $remoteRes.Success -or -not $remoteRes.Lines) { Log "camera unreachable / no files"; exit 1 }
$remoteFiles = @($remoteRes.Lines | Where-Object { $_ -match "\.mp4$" })

# 2. Make sure HAOS is reachable first; if the VM is down, do not try to copy each file
$haCheck = Invoke-SshCapture -Key $HaKey -Port $HaPort -Target "root@$HaHost" -RemoteCommand "echo ok" -TimeoutSec 20 -Retries 2
if (-not $haCheck.Success -or (($haCheck.Lines -join "").Trim() -ne "ok")) { Log "HAOS unreachable (VM down?) - sync skipped"; exit 1 }

# 3. List files already in HA media
$localRes = Invoke-SshCapture -Key $HaKey -Port $HaPort -Target "root@$HaHost" -RemoteCommand "find $MediaDir -type f 2>/dev/null" -TimeoutSec 30 -Retries 2
if (-not $localRes.Success) { Log "failed to read HA media list - sync skipped"; exit 1 }
$localSet = @{}
foreach ($f in $localRes.Lines) { if ($f -match "\.mp4$") { $localSet[$f.Replace($MediaDir + "/", "")] = $true } }

$skipped = 0; $failed = 0
# Build the list of missing files, newest first, then take at most $MaxFiles.
$todo = @()
foreach ($rf in $remoteFiles) {
    $rel = Convert-CameraPath $rf
    if (-not $rel) { Log "SKIP (unrecognized name): $rf"; continue }
    if ($localSet.ContainsKey($rel)) { $skipped++; continue }
    $todo += [pscustomobject]@{ Remote = $rf; Rel = $rel }
}
$missing = $todo.Count
$batch = @($todo | Sort-Object Rel -Descending | Select-Object -First $MaxFiles)
if ($missing -gt 0) { Log "queue: $missing missing, processing $($batch.Count) files (max $MaxFiles/run)" }

$copied = 0
foreach ($item in $batch) {
    $rf = $item.Remote
    $rel = $item.Rel
    $dest = "$MediaDir/$rel"
    $destDir = $dest -replace "/[^/]+$", ""
    # byte-safe pipe via cmd.exe: camera -> HAOS (the camera has no scp/sftp)
    $pipe = "ssh -i `"$CamKey`" -p $CameraPort $SshOptionsText root@$CameraHost `"cat $rf`" | ssh -i `"$HaKey`" -p $HaPort $SshOptionsText root@$HaHost `"mkdir -p $destDir && cat > $dest`""
    $code = Invoke-CopyPipe -CommandLine $pipe -TimeoutSec 60
    if ($code -eq 0) {
        $copied++; $localSet[$rel] = $true; Log "copied: $rel"
    } else {
        $failed++; Log "FAILED: $rel"
    }
}

# 4. Delete old recordings (per-day folders older than $KeepDays)
[void](Invoke-SshCapture -Key $HaKey -Port $HaPort -Target "root@$HaHost" -RemoteCommand "find $MediaDir -mindepth 1 -maxdepth 1 -type d -mtime +$KeepDays -exec rm -rf {} + 2>/dev/null; echo done" -TimeoutSec 30 -Retries 1)
$remaining = $missing - $copied - $failed
Log "done: $copied copied, $skipped already present, $failed failed, $remaining remaining (camera total $($remoteFiles.Count))"
