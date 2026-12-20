# Salin rekaman kamera (SD) ke folder media Home Assistant dengan nama kronologis
# (YYYYMMDD/HHmmss.mp4 supaya timeline galeri & media browser urut waktu),
# lalu bersihkan rekaman lama. Jalankan via Task Scheduler tiap 10 menit.
#
# KONFIGURASI: sesuaikan nilai di bagian bawah (atau set environment variable
# YI_CAMERA_HOST / YI_CAMERA_KEY / YI_HA_KEY). Jangan menaruh IP/kunci asli
# ke repo publik.
$ErrorActionPreference = "Continue"

# ---------------- Konfigurasi ----------------
$CameraHost = if ($env:YI_CAMERA_HOST) { $env:YI_CAMERA_HOST } else { "192.168.1.50" }   # IP kamera (contoh)
$CameraPort = 2222
$CamKey     = if ($env:YI_CAMERA_KEY)  { $env:YI_CAMERA_KEY }  else { "$env:USERPROFILE\.ssh\yi_dome_max" }

$HaHost     = "127.0.0.1"                  # HAOS host (SSH host/VM)
$HaPort     = 22222
$HaKey      = if ($env:YI_HA_KEY)      { $env:YI_HA_KEY }      else { "$env:USERPROFILE\.ssh\haos" }

$MediaDir   = "/mnt/data/supervisor/media/yi-rekaman"
$KeepDays   = 7
$LogFile    = Join-Path $PSScriptRoot "sync-recordings.log"

# Opsi SSH: keep-alive + tanpa known_hosts (kamera membuat ulang host key tiap boot)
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

# Ubah path kamera (2026Y12M18D00H/46M50S10.mp4) jadi nama kronologis (20261218/004650.mp4).
function Convert-PathKronologis($path) {
    $parts = $path -split "/"
    $folder = $parts[-2]; $fname = $parts[-1]
    if ($folder -notmatch '^(\d{4})Y(\d{2})M(\d{2})D(\d{2})H$') { return $null }
    $day = "$($Matches[1])$($Matches[2])$($Matches[3])"; $hh = [int]$Matches[4]
    if ($fname -notmatch '^(\d{2})M(\d{2})S(\d{2})\.mp4$') { return $null }
    $total = [TimeSpan]::FromMinutes([int]$Matches[1]) + [TimeSpan]::FromSeconds([int]$Matches[2]) + [TimeSpan]::FromMilliseconds([int]$Matches[3] * 10)
    $time = [TimeSpan]::FromHours($hh) + $total
    return "$day/{0:D2}{1:D2}{2:D2}.mp4" -f [int][math]::Floor($time.TotalHours), $time.Minutes, $time.Seconds
}

# 1. Daftar file di kamera
$remoteList = & ssh -i $CamKey -p $CameraPort @SshOptions "root@$CameraHost" "find /tmp/sd/record -type f -name '*.mp4'" 2>$null
if (-not $remoteList) { Log "kamera tidak terjangkau / tidak ada file"; exit 1 }
$remoteFiles = @($remoteList | Where-Object { $_ -match "\.mp4$" })

# 2. Daftar file yang sudah ada di media HA
$localList = & ssh -i $HaKey -p $HaPort @SshOptions "root@$HaHost" "find $MediaDir -type f 2>/dev/null" 2>$null
$localSet = @{}
foreach ($f in $localList) { if ($f -match "\.mp4$") { $localSet[$f.Replace($MediaDir + "/", "")] = $true } }

$copied = 0; $skipped = 0
foreach ($rf in $remoteFiles) {
    $rel = Convert-PathKronologis $rf
    if (-not $rel) { Log "LEWATI (nama tidak dikenal): $rf"; continue }
    if ($localSet.ContainsKey($rel)) { $skipped++; continue }
    $dest = "$MediaDir/$rel"
    $destDir = $dest -replace "/[^/]+$", ""
    # pipa byte-aman via cmd.exe: kamera -> HAOS (kamera tidak punya scp/sftp)
    $pipe = "ssh -i `"$CamKey`" -p $CameraPort $SshOptionsText root@$CameraHost `"cat $rf`" | ssh -i `"$HaKey`" -p $HaPort $SshOptionsText root@$HaHost `"mkdir -p $destDir && cat > $dest`""
    cmd /c $pipe
    if ($LASTEXITCODE -eq 0) {
        $copied++; $localSet[$rel] = $true; Log "salin: $rel"
    } else {
        Log "GAGAL: $rel"
    }
}

# 3. Hapus rekaman lama (folder per hari yang lebih tua dari $KeepDays)
[void](& ssh -i $HaKey -p $HaPort @SshOptions "root@$HaHost" "find $MediaDir -mindepth 1 -maxdepth 1 -type d -mtime +$KeepDays -exec rm -rf {} + 2>/dev/null; echo done" 2>$null)
Log "selesai: $copied disalin, $skipped sudah ada (total kamera $($remoteFiles.Count))"
