# Monitor-giovix96.ps1 - monitor in tempo reale di giovix96 (VIctory V33) e registro della partita.
# Legge il log del gioco mentre si scrive, la GPU (nvidia-smi) e il processo, e mostra ogni 2 secondi:
# frame, dove va il tempo (GPU / thread degli invii), memoria, avvisi. Alla fine scrive un riepilogo
# e mette tutto in uno zip sul Desktop, pronto da mandare.
# Uso (di solito tramite Monitor-giovix96.cmd):
#   .\Monitor-giovix96.ps1            aspetta che il gioco parta (avvialo tu) e lo segue
#   .\Monitor-giovix96.ps1 -Avvia     avvia anche giovix96.cmd dalla stessa cartella
#   .\Monitor-giovix96.ps1 -Avvia -Avvio Misura-D-Diag.cmd   avvia quel launcher (giovix96-diag.exe)
#   .\Monitor-giovix96.ps1 -Log <file.log>   solo il riepilogo di un log gia' scritto
# Ctrl+C chiude il monitor (il gioco no) e scrive comunque il riepilogo. ASCII only.

param(
    [switch]$Avvia,
    [string]$Avvio = 'giovix96.cmd',
    [string]$Log = '',
    [int]$Secondi = 2
)

$ErrorActionPreference = 'Stop'
$Inv = [Globalization.CultureInfo]::InvariantCulture
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$ExeNames = @('giovix96', 'giovix96-diag', 'victory-v33-pool-reuse', 'victory-v33-diag', 'victory')

# ---------- dove stanno i log ----------
function Get-VictoryHome {
    if ($env:VICTORY_HOME -and (Test-Path $env:VICTORY_HOME)) { return $env:VICTORY_HOME }
    return (Join-Path $env:LOCALAPPDATA 'victory')
}
$VHome = Get-VictoryHome
$LogDir = Join-Path $VHome 'logs'
$OutDir = Join-Path $VHome 'monitor'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$CsvPath = Join-Path $OutDir "monitor-$Stamp.csv"
$SumPath = Join-Path $OutDir "riepilogo-$Stamp.txt"

# ---------- numeri ----------
function Num([string]$s) { return [double]::Parse($s, $Inv) }
function Median($v) {
    $a = @($v | Sort-Object)
    if ($a.Count -eq 0) { return [double]::NaN }
    $m = [int][math]::Floor($a.Count / 2)
    if ($a.Count % 2) { return [double]$a[$m] }
    return ([double]$a[$m - 1] + [double]$a[$m]) / 2
}
function Pct($v, [double]$p) {
    $a = @($v | Sort-Object)
    if ($a.Count -eq 0) { return [double]::NaN }
    $i = [int][math]::Min($a.Count - 1, [math]::Floor($a.Count * $p))
    return [double]$a[$i]
}
function F([double]$x, [int]$d = 1) {
    if ([double]::IsNaN($x)) { return '-' }
    return $x.ToString("F$d", $Inv)
}

# ---------- lettura delle righe del log ----------
$RxFrame = [regex]'victory_gpu::host: ([\d.]+) fps, ([\d.]+) ms/frame \(([\d.]+) preparing: copies ([\d.]+) ms ([\d.]+) MB, textures ([\d.]+) ms ([\d.]+) MB; ([\d.]+) on the GPU; ([\d.]+) copying back ([\d.]+) MB\), (\d+) draws/frame'
$RxTimes = [regex]'frame times: (\d+) frames, median ([\d.]+) ms, p95 ([\d.]+), p99 ([\d.]+), longest ([\d.]+)'
$RxCard = [regex]"([\d.]+) ms in the title's (\d+) lists.*?, ([\d.]+) ms in \d+ of our lists that bring.*?, ([\d.]+) ms in \d+ of our compare"
$RxSubmit = [regex]'that thread worked ([\d.]+) ms'
$RxPrep = [regex]"submitting thread: ([\d.]+) ms in its submissions: ([\d.]+) asking the write watch.*?([\d.]+) in the lists' steps \(refreshes ([\d.]+) in"
$RxBusy = [regex]'the card about ([\d.]+)% busy'
$RxMem = [regex]"memory now: committed (\d+) MB, the card's own (\d+) MB in use of a budget of (\d+) MB"
$RxTexLock = [regex]"texture queue's lock in the last 5 seconds: taken \d+ times .*?waited for (\d+) ms"
$RxThin = [regex]'VICTORY_THIN\): (\d+) in ([\d.]+) ms'
$RxAlarm = [regex]'0x8007000E|DEVICE_REMOVED|device removed|did not close|panicked|host memory pressure|out of memory|0x887A0005|0x887A0006'

$S = [ordered]@{
    fps = [double]::NaN; ms = [double]::NaN; prep = [double]::NaN; gpuwait = [double]::NaN; back = [double]::NaN; draws = 0
    p95 = [double]::NaN; p99 = [double]::NaN; longest = [double]::NaN
    gGame = [double]::NaN; gSync = [double]::NaN; gComp = [double]::NaN
    submit = [double]::NaN; refresh = [double]::NaN; watch = [double]::NaN; busy = [double]::NaN
    commit = 0; vram = 0; budget = 0; texlock = [double]::NaN; thin = [double]::NaN
    warn = 0; err = 0; lastAlarm = ''; lines = 0
}
$Hist = New-Object System.Collections.Generic.List[object]   # frame lines in gioco
$CardH = New-Object System.Collections.Generic.List[object]
$SubH = New-Object System.Collections.Generic.List[double]
$Alarms = New-Object System.Collections.Generic.List[string]

function Read-Line([string]$l) {
    $S.lines++
    if ($l.Contains(' WARN ')) { $S.warn++ }
    if ($l.Contains(' ERROR ')) { $S.err++ }
    $m = $RxFrame.Match($l)
    if ($m.Success) {
        $S.fps = Num $m.Groups[1].Value; $S.ms = Num $m.Groups[2].Value; $S.prep = Num $m.Groups[3].Value
        $S.gpuwait = Num $m.Groups[8].Value; $S.back = Num $m.Groups[9].Value; $S.draws = [int]$m.Groups[11].Value
        if ($S.draws -gt 1000) {
            $Hist.Add([pscustomobject]@{ t = (Get-Date); ms = $S.ms; prep = $S.prep; gpu = $S.gpuwait; back = $S.back; draws = $S.draws })
        }
        return
    }
    $m = $RxTimes.Match($l)
    if ($m.Success) { $S.p95 = Num $m.Groups[3].Value; $S.p99 = Num $m.Groups[4].Value; $S.longest = Num $m.Groups[5].Value; return }
    $m = $RxCard.Match($l)
    if ($m.Success) {
        $S.gGame = Num $m.Groups[1].Value; $S.gSync = Num $m.Groups[3].Value; $S.gComp = Num $m.Groups[4].Value
        if ([int]$m.Groups[2].Value -gt 50) { $CardH.Add([pscustomobject]@{ game = $S.gGame; sync = $S.gSync; comp = $S.gComp }) }
        return
    }
    $m = $RxSubmit.Match($l)
    if ($m.Success) { $S.submit = Num $m.Groups[1].Value; if ($S.draws -gt 1000) { $SubH.Add($S.submit) }; return }
    $m = $RxPrep.Match($l)
    if ($m.Success) { $S.watch = Num $m.Groups[2].Value; $S.refresh = Num $m.Groups[4].Value }
    $m = $RxBusy.Match($l)
    if ($m.Success) { $S.busy = Num $m.Groups[1].Value; return }
    $m = $RxMem.Match($l)
    if ($m.Success) { $S.commit = [int]$m.Groups[1].Value; $S.vram = [int]$m.Groups[2].Value; $S.budget = [int]$m.Groups[3].Value; return }
    $m = $RxTexLock.Match($l)
    if ($m.Success) { $S.texlock = Num $m.Groups[1].Value; return }
    $m = $RxThin.Match($l)
    if ($m.Success) { $S.thin = Num $m.Groups[2].Value; return }
    if ($l.Contains(' ERROR ') -or $RxAlarm.IsMatch($l)) {
        $short = $l
        if ($short.Length -gt 160) { $short = $short.Substring(0, 160) }
        $S.lastAlarm = $short
        if ($Alarms.Count -lt 200) { $Alarms.Add($short) }
    }
}

# ---------- riepilogo ----------
function Write-Summary([string]$logPath, [datetime]$from) {
    $o = New-Object System.Collections.Generic.List[string]
    $o.Add("Riepilogo giovix96 - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    if ($logPath) { $o.Add("Log: $logPath") }
    $o.Add('')
    if ($Hist.Count -gt 0) {
        $ms = $Hist | ForEach-Object { $_.ms }
        $o.Add("Intervalli in gioco (5 s, oltre 1000 draw): $($Hist.Count)")
        $o.Add("Frame:          mediana $(F (Median $ms)) ms   p90 $(F (Pct $ms 0.9)) ms   peggiore $(F (($ms | Measure-Object -Maximum).Maximum)) ms   (~$(F (1000 / (Median $ms)) 0) fps)")
        $o.Add("Preparazione:   mediana $(F (Median ($Hist | ForEach-Object { $_.prep }))) ms")
        $o.Add("Attesa GPU:     mediana $(F (Median ($Hist | ForEach-Object { $_.gpu }))) ms")
        $o.Add("Copia indietro: mediana $(F (Median ($Hist | ForEach-Object { $_.back }))) ms")
        $o.Add("Draw/frame:     mediana $(F (Median ($Hist | ForEach-Object { $_.draws })) 0)")
        $u25 = @($ms | Where-Object { $_ -le 25 }).Count
        $u33 = @($ms | Where-Object { $_ -le 33.4 }).Count
        $o.Add("Intervalli entro 25 ms: $u25 di $($Hist.Count);  entro 33 ms: $u33 di $($Hist.Count)")
    } else {
        $o.Add('Nessun intervallo in gioco trovato (oltre 1000 draw per frame).')
    }
    if ($SubH.Count -gt 0) { $o.Add("Thread degli invii: mediana $(F (Median $SubH)) ms a frame, p90 $(F (Pct $SubH 0.9))") }
    if ($CardH.Count -gt 0) {
        $g = $CardH | ForEach-Object { $_.game }; $y = $CardH | ForEach-Object { $_.sync }; $c = $CardH | ForEach-Object { $_.comp }
        $o.Add("GPU per frame (misura attiva): gioco $(F (Median $g)) ms, aggiornamento copie $(F (Median $y)) ms, confronti $(F (Median $c)) ms")
    } else {
        $o.Add('GPU per frame: misura spenta (VICTORY_CARD_METER=0).')
    }
    $o.Add("Avvisi nel log: $($S.warn)   errori: $($S.err)")
    if ($Alarms.Count -gt 0) {
        $o.Add('Allarmi (primi 20):')
        $Alarms | Select-Object -First 20 | ForEach-Object { $o.Add("  $_") }
    }
    try {
        $ev = Get-WinEvent -FilterHashtable @{ LogName = 'System'; StartTime = $from } -ErrorAction SilentlyContinue |
            Where-Object { ($_.ProviderName -eq 'nvlddmkm' -and $_.Id -in 13, 14, 153) -or ($_.ProviderName -eq 'Display' -and $_.Id -eq 4101) }
        if ($ev) {
            $o.Add("ATTENZIONE: $(@($ev).Count) eventi del driver grafico (reset/timeout della GPU) durante la partita:")
            $ev | Select-Object -First 10 | ForEach-Object { $o.Add("  $($_.TimeCreated.ToString('HH:mm:ss')) $($_.ProviderName) $($_.Id)") }
        } else {
            $o.Add('Driver grafico: nessun reset o timeout durante la partita.')
        }
    } catch { $o.Add('Driver grafico: eventi di Windows non leggibili.') }
    $o | Set-Content -Path $SumPath -Encoding ASCII
    return $o
}

# ---------- modalita' solo log ----------
if ($Log) {
    if (-not (Test-Path $Log)) { Write-Host "Non trovo $Log"; exit 1 }
    $from = (Get-Item $Log).CreationTime
    foreach ($l in [IO.File]::ReadLines((Resolve-Path $Log).Path)) { Read-Line $l }
    Write-Summary (Resolve-Path $Log).Path $from | ForEach-Object { Write-Host $_ }
    Write-Host ''
    Write-Host "Riepilogo salvato: $SumPath"
    exit 0
}

# ---------- avvio ----------
$Started = Get-Date
if ($Avvia) {
    $launcher = Join-Path $Here $Avvio
    if (-not (Test-Path $launcher)) { Write-Host "Non trovo $launcher"; exit 1 }
    Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "`"$launcher`"" -WorkingDirectory $Here | Out-Null
}
Write-Host 'Monitor giovix96: aspetto il gioco (giovix96.exe)... Ctrl+C per uscire.'
$proc = $null
while (-not $proc) {
    $proc = Get-Process -Name $ExeNames -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
    if (-not $proc) { Start-Sleep -Seconds 1 }
}
$procStart = $proc.StartTime
Write-Host "Trovato: $($proc.ProcessName) (pid $($proc.Id)). Cerco il suo log in $LogDir ..."

# Il log della partita: il piu' recente nato dopo l'avvio del processo (attende fino a 60 s).
$logPath = $null
for ($i = 0; $i -lt 60 -and -not $logPath; $i++) {
    $f = Get-ChildItem -Path $LogDir -Filter 'victory-nvidia-*.log' -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -ge $procStart.AddSeconds(-5) } | Sort-Object CreationTime -Descending | Select-Object -First 1
    if ($f) { $logPath = $f.FullName } else { Start-Sleep -Seconds 1 }
}
if (-not $logPath) { Write-Host "Nessun log nuovo in ${LogDir}: continuo con GPU e processo soltanto." }

$fs = $null; $reader = $null
if ($logPath) {
    $fs = New-Object IO.FileStream($logPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
    $reader = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)
}
$partial = ''

$smi = $null
foreach ($p in @("$env:SystemRoot\System32\nvidia-smi.exe", 'nvidia-smi.exe')) {
    $c = Get-Command $p -ErrorAction SilentlyContinue
    if ($c) { $smi = $c.Source; break }
}
$cores = [Environment]::ProcessorCount
$lastCpu = $proc.TotalProcessorTime; $lastT = Get-Date
'utc,frame_ms,fps,preparing_ms,gpu_wait_ms,copyback_ms,draws,submit_thread_ms,refreshes_ms,card_busy_pct,gpu_game_ms,gpu_sync_ms,gpu_compare_ms,gpu_util_pct,vram_used_mib,gpu_temp_c,gpu_power_w,proc_cpu_pct,proc_ws_mib,proc_private_mib,committed_mb' |
    Set-Content -Path $CsvPath -Encoding ASCII

function Color-Ms([double]$x) {
    if ([double]::IsNaN($x)) { return 'Gray' }
    if ($x -le 25) { return 'Green' }
    if ($x -le 33.4) { return 'Yellow' }
    return 'Red'
}
function Out-Row([string]$text, [string]$color = 'Gray') {
    $w = [math]::Max(40, [Console]::WindowWidth - 1)
    if ($text.Length -gt $w) { $text = $text.Substring(0, $w) }
    Write-Host $text.PadRight($w) -ForegroundColor $color
}

Clear-Host
try {
    while ($true) {
        # nuove righe del log
        if ($reader) {
            $chunk = $reader.ReadToEnd()
            if ($chunk.Length -gt 0) {
                $text = $partial + $chunk
                $parts = $text -split "`n"
                $partial = $parts[-1]
                for ($k = 0; $k -lt $parts.Count - 1; $k++) { Read-Line ($parts[$k].TrimEnd("`r")) }
            }
        }
        # GPU
        $gu = [double]::NaN; $gv = [double]::NaN; $gt = [double]::NaN; $gp = [double]::NaN; $gc = [double]::NaN
        if ($smi) {
            try {
                $q = & $smi '--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,clocks.gr' '--format=csv,noheader,nounits' 2>$null | Select-Object -First 1
                $v = $q -split ','
                $gu = Num $v[0].Trim(); $gv = Num $v[1].Trim(); $gt = Num $v[3].Trim(); $gp = Num $v[4].Trim(); $gc = Num $v[5].Trim()
                $gtot = Num $v[2].Trim()
            } catch {}
        }
        # processo
        $alive = $true
        try { $proc.Refresh(); if ($proc.HasExited) { $alive = $false } } catch { $alive = $false }
        $cpu = [double]::NaN; $ws = 0; $pv = 0
        if ($alive) {
            $now = Get-Date
            $cpuNow = $proc.TotalProcessorTime
            $dt = ($now - $lastT).TotalSeconds
            if ($dt -gt 0) { $cpu = 100 * ($cpuNow - $lastCpu).TotalSeconds / ($dt * $cores) }
            $lastCpu = $cpuNow; $lastT = $now
            $ws = [int]($proc.WorkingSet64 / 1MB); $pv = [int]($proc.PrivateMemorySize64 / 1MB)
        }
        # chi limita il frame
        $who = 'in attesa del gioco'
        if ($S.draws -gt 1000 -and -not [double]::IsNaN($S.ms)) {
            if (-not [double]::IsNaN($S.busy) -and $S.busy -ge 90) { $who = 'GPU (occupata ' + (F $S.busy 0) + '%)' }
            elseif (-not [double]::IsNaN($S.submit) -and $S.submit -ge 0.8 * $S.ms) { $who = 'thread degli invii (CPU)' }
            else { $who = 'misto / attese' }
        } elseif ($S.draws -gt 0) { $who = 'menu o caricamento' }

        # schermo
        [Console]::SetCursorPosition(0, 0)
        Out-Row ("giovix96 - monitor in tempo reale   " + (Get-Date -Format 'HH:mm:ss') + "   processo: " + $(if ($alive) { "$($proc.ProcessName) pid $($proc.Id)" } else { 'CHIUSO' })) 'Cyan'
        Out-Row ('Log: ' + $(if ($logPath) { Split-Path -Leaf $logPath } else { '(nessuno)' }) + "   righe lette: $($S.lines)") 'DarkGray'
        Out-Row ''
        Out-Row ("FRAME      " + (F $S.ms) + ' ms  (' + (F $S.fps) + ' fps)   obiettivo 25 ms   draw/frame ' + $S.draws) (Color-Ms $S.ms)
        Out-Row ("  ultimi 5 s: p95 " + (F $S.p95) + ' ms   p99 ' + (F $S.p99) + ' ms   il piu'' lungo ' + (F $S.longest) + ' ms') (Color-Ms $S.p95)
        Out-Row ("  limita il frame: " + $who) 'White'
        Out-Row ''
        Out-Row ("CPU  thread degli invii " + (F $S.submit) + ' ms   preparazione ' + (F $S.prep) + ' ms   aggiornamenti copie ' + (F $S.refresh) + ' ms   write watch ' + (F $S.watch) + ' ms')
        Out-Row ("     traduzione comandi (tutti i thread) " + (F $S.thin 0) + ' ms/frame   lock coda texture ' + (F $S.texlock 0) + ' ms/5s   processo ' + (F $cpu 0) + '% della CPU')
        Out-Row ("GPU  occupata " + (F $S.busy 0) + '%   gioco ' + (F $S.gGame) + ' ms   nostre copie ' + (F $S.gSync) + ' ms   confronti ' + (F $S.gComp) + ' ms   attesa ' + (F $S.gpuwait) + ' ms')
        Out-Row ("     nvidia-smi: uso " + (F $gu 0) + '%   VRAM ' + (F $gv 0) + ' MiB   ' + (F $gt 0) + ' C   ' + (F $gp 0) + ' W   ' + (F $gc 0) + ' MHz')
        $memColor = 'Gray'
        if ($S.commit -gt 30000) { $memColor = 'Yellow' }
        Out-Row ("MEM  commit " + $S.commit + ' MB   VRAM gioco ' + $S.vram + ' di ' + $S.budget + ' MB   processo ' + $ws + ' MiB in RAM, ' + $pv + ' MiB privati') $memColor
        Out-Row ''
        if ($Hist.Count -gt 0) {
            $ms = $Hist | ForEach-Object { $_.ms }
            Out-Row ("PARTITA  " + $Hist.Count + ' intervalli in gioco   mediana ' + (F (Median $ms)) + ' ms   p90 ' + (F (Pct $ms 0.9)) + ' ms   entro 25 ms: ' + @($ms | Where-Object { $_ -le 25 }).Count) (Color-Ms (Median $ms))
        } else { Out-Row 'PARTITA  ancora nessun intervallo in gioco' }
        $ac = 'Gray'; if ($S.err -gt 0 -or $Alarms.Count -gt 0) { $ac = 'Red' } elseif ($S.warn -gt 500) { $ac = 'Yellow' }
        Out-Row ("AVVISI  " + $S.warn + ' warn   ' + $S.err + ' errori   allarmi ' + $Alarms.Count) $ac
        Out-Row ('  ultimo: ' + $S.lastAlarm) 'DarkGray'
        Out-Row ''
        Out-Row ("Registro: $CsvPath") 'DarkGray'
        Out-Row 'Ctrl+C chiude il monitor (non il gioco).' 'DarkGray'

        $row = @(
            (Get-Date).ToUniversalTime().ToString('o'), (F $S.ms), (F $S.fps), (F $S.prep), (F $S.gpuwait), (F $S.back), $S.draws,
            (F $S.submit), (F $S.refresh), (F $S.busy 0), (F $S.gGame), (F $S.gSync), (F $S.gComp),
            (F $gu 0), (F $gv 0), (F $gt 0), (F $gp 1), (F $cpu 1), $ws, $pv, $S.commit
        ) -join ','
        try { Add-Content -Path $CsvPath -Value $row -Encoding ASCII } catch {}

        if (-not $alive) {
            # le ultime righe scritte alla chiusura
            Start-Sleep -Seconds 2
            if ($reader) {
                $chunk = $reader.ReadToEnd()
                foreach ($l in (($partial + $chunk) -split "`n")) { if ($l) { Read-Line ($l.TrimEnd("`r")) } }
                $partial = ''
            }
            break
        }
        Start-Sleep -Seconds $Secondi
    }
} finally {
    if ($reader) { $reader.Dispose() }
    if ($fs) { $fs.Dispose() }
    Clear-Host
    Write-Summary $logPath $Started | ForEach-Object { Write-Host $_ }
    # tutto in uno zip sul Desktop
    try {
        $zip = Join-Path ([Environment]::GetFolderPath('Desktop')) "giovix96-Monitor-$Stamp.zip"
        $items = @($CsvPath, $SumPath)
        if ($logPath -and (Test-Path $logPath)) {
            $copy = Join-Path $OutDir (Split-Path -Leaf $logPath)
            Copy-Item -Path $logPath -Destination $copy -Force
            $items += $copy
        }
        Compress-Archive -Path $items -DestinationPath $zip -Force
        Write-Host ''
        Write-Host "Tutto in: $zip  (mandami questo file)" -ForegroundColor Cyan
    } catch {
        Write-Host "Zip non riuscito: i file sono in $OutDir" -ForegroundColor Yellow
    }
}
