<#
.SYNOPSIS
  Siglent SDS1202X-E ueber LAN (SCPI, roher TCP-Socket) bedienen. Keine VISA-Installation noetig.

.EXAMPLE
  .\sds_scope.ps1 -Ip 192.168.1.50 idn
  .\sds_scope.ps1 -Ip 192.168.1.50 q   'C1:PAVA? PWID'          # Abfrage
  .\sds_scope.ps1 -Ip 192.168.1.50 w   'TDIV 5US'               # Befehl ohne Antwort
  .\sds_scope.ps1 -Ip 192.168.1.50 shot matlab\reports\img\x.bmp # Bildschirmfoto (BMP)
  .\sds_scope.ps1 -Ip 192.168.1.50 wave C1 matlab\reports\data\x.csv
  .\sds_scope.ps1 -Ip 192.168.1.50 pulses C1 matlab\reports\data\x.csv  # jede positive Pulsbreite/Periode
                                                                         # der aktuellen Aufzeichnung (Schwelle Mitte)

.NOTES
  Nur Messgeraet, kein Prueflingszugriff. Port 5025 (Socket); falls das Geraet nicht antwortet:
  Utility -> IO -> LAN pruefen, Firmware-Stand (*IDN?) notieren.
  2026-12-15 getestet: SDS1202X-E, FW 1.3.26, 192.168.1.199. WFSU NP wird von dieser FW ignoriert,
  WF? liefert immer den ganzen Speicher (z. B. 140 kpts). Tastkopf-Faktor (Cx:ATTN) am Geraet pruefen.
  Cx:TRLV wird mit ATTN multipliziert: fuer 1,6 V bei 10X 'C1:TRLV 0.16V' senden, mit 'C1:TRLV?' pruefen.
  Statistik zuruecksetzen: 'PASTAT OFF' dann 'PASTAT ON' (PASTAT RESET wirkt nicht).
  Pulsbreiten-Trigger: 'TRSE GLIT,SR,C1,HT,PL,HV,2.05E-05S' = Puls laenger als 20,5 us (PS = kuerzer).
  pulses: fuer lange Aufzeichnungen 'MSIZ 1.4M' und 'TDIV 1MS' (14 ms, 50 MSa/s bei 2 Kanaelen).
  Skalierung WF? DAT2 (SDS1000X-E Programming Guide): U = code * VDIV/25 - OFST, code vorzeichenbehaftet;
  t(i) = -TRDL - 7 * TDIV + i / SARA  (14 Teilungen horizontal).
#>
param(
  [Parameter(Mandatory = $true)][string]$Ip,
  [Parameter(Mandatory = $true, Position = 0)][ValidateSet('idn', 'q', 'w', 'shot', 'wave', 'pulses', 'diff')][string]$Cmd,
  [Parameter(Position = 1)][string]$Arg1,
  [Parameter(Position = 2)][string]$Arg2,
  [int]$Port = 5025,
  [int]$Points = 0,
  [double]$Thr = 2.0,
  [switch]$Only2,
  [int]$TimeoutMs = 10000
)
$ErrorActionPreference = 'Stop'

function Open-Scope {
  $c = New-Object System.Net.Sockets.TcpClient
  $iar = $c.BeginConnect($Ip, $Port, $null, $null)
  if (-not $iar.AsyncWaitHandle.WaitOne(3000)) { throw "Keine Verbindung zu ${Ip}:$Port" }
  $c.EndConnect($iar)
  $c.ReceiveTimeout = $TimeoutMs; $c.SendTimeout = $TimeoutMs
  return $c
}
function Send-Line($s, [string]$line) {
  $b = [Text.Encoding]::ASCII.GetBytes($line + "`n"); $s.Write($b, 0, $b.Length); $s.Flush()
}
function Read-Text($s) {
  $ms = New-Object IO.MemoryStream
  do { $x = $s.ReadByte(); if ($x -lt 0) { break }; $ms.WriteByte([byte]$x) } while ($x -ne 10)
  return [Text.Encoding]::ASCII.GetString($ms.ToArray()).Trim()
}
function Read-Exact($s, [int]$n) {
  $buf = New-Object byte[] $n; $o = 0
  while ($o -lt $n) { $r = $s.Read($buf, $o, $n - $o); if ($r -le 0) { throw "Verbindung abgebrochen ($o/$n Byte)" }; $o += $r }
  return , $buf
}
function Get-Num($s, [string]$q) {
  Send-Line $s $q; $t = Read-Text $s
  if ($t -match '([-+]?\d+(\.\d+)?([eE][-+]?\d+)?)\s*[A-Za-z/]*$') { return [double]$Matches[1] }
  throw "Antwort auf '$q' nicht lesbar: $t"
}

$c = Open-Scope
try {
  $s = $c.GetStream()
  switch ($Cmd) {
    'idn' { Send-Line $s '*IDN?'; Read-Text $s }
    'q' { Send-Line $s $Arg1; Read-Text $s }
    'w' { Send-Line $s $Arg1; Send-Line $s '*OPC?'; [void](Read-Text $s); "ok: $Arg1" }
    'shot' {
      Send-Line $s 'SCDP'
      $hdr = Read-Exact $s 54                                  # BMP-Kopf, Dateigroesse in Byte 2..5
      if ($hdr[0] -ne 0x42 -or $hdr[1] -ne 0x4D) { throw 'SCDP: keine BMP-Antwort' }
      $size = [BitConverter]::ToInt32($hdr, 2)
      $rest = Read-Exact $s ($size - 54)
      $f = [IO.Path]::GetFullPath($Arg1)
      $fs = [IO.File]::Create($f); $fs.Write($hdr, 0, 54); $fs.Write($rest, 0, $rest.Length); $fs.Close()
      "Bild: $f ($size Byte)"
    }
    'diff' {
      # CH1 - CH2 der aktuellen Aufzeichnung: Max/Min und Abschnitte ueber -Thr (V) als CSV
      $res = @{}
      foreach ($ch in 'C1', 'C2') {
        $vd = Get-Num $s "${ch}:VDIV?"; $of = Get-Num $s "${ch}:OFST?"
        Send-Line $s "WFSU SP,0,NP,0,FP,0"; Send-Line $s "${ch}:WF? DAT2"
        $pre = New-Object Text.StringBuilder
        while ($true) { $x = $s.ReadByte(); if ($x -lt 0) { throw 'WF?: keine Antwort' }; [void]$pre.Append([char]$x); if ($pre.ToString().EndsWith('#9')) { break } }
        $n = [int][Text.Encoding]::ASCII.GetString((Read-Exact $s 9)); $d = Read-Exact $s $n; [void](Read-Exact $s 2)
        $u = New-Object double[] $n; for ($i = 0; $i -lt $n; $i++) { $k = [int]$d[$i]; if ($k -gt 127) { $k -= 256 }; $u[$i] = $k * $vd / 25 - $of }
        $res[$ch] = $u
      }
      $sara = Get-Num $s 'SARA?'; $tdiv = Get-Num $s 'TDIV?'; $trdl = Get-Num $s 'TRDL?'; $t0 = - $trdl - 7 * $tdiv
      $a = $res['C1']; $b = $res['C2']; $n = [Math]::Min($a.Count, $b.Count)
      $mx = -1e9; $mn = 1e9; $imx = 0; $segs = New-Object Collections.Generic.List[string]; $in = $false; $st = 0; $pk = 0
      for ($i = 0; $i -lt $n; $i++) {
        if ($Only2) { $v = $b[$i] } else { $v = $a[$i] - $b[$i] }
        if ($v -gt $mx) { $mx = $v; $imx = $i }; if ($v -lt $mn) { $mn = $v }
        if ($v -gt $Thr) { if (-not $in) { $in = $true; $st = $i; $pk = $v } elseif ($v -gt $pk) { $pk = $v } }
        elseif ($in) { $in = $false; $segs.Add([string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:E6},{1:E3},{2:F2}', ($t0 + $st / $sara), (($i - $st) / $sara), $pk)) }
      }
      $inv = [Globalization.CultureInfo]::InvariantCulture
      if ($Arg2) { $f = [IO.Path]::GetFullPath($Arg2); Set-Content -Path $f -Encoding ASCII -Value (@("# C1-C2 > $Thr V, N=$n, SARA=$sara", 't_start_s,dauer_s,spitze_V') + $segs) }
      $lbl = if ($Only2) { 'C2' } else { 'C1-C2' }
      $lbl + [string]::Format($inv, ': N={0}, max {1:F2} V (t={2:E3} s), min {3:F2} V, Abschnitte > {4} V: {5}', $n, $mx, ($t0 + $imx / $sara), $mn, $Thr, $segs.Count)
    }
    'pulses' {
      $ch = $Arg1.ToUpper()
      $sara = Get-Num $s 'SARA?'
      Send-Line $s "WFSU SP,0,NP,0,FP,0"
      Send-Line $s "${ch}:WF? DAT2"
      $pre = New-Object Text.StringBuilder
      while ($true) { $x = $s.ReadByte(); if ($x -lt 0) { throw 'WF?: keine Antwort' }; [void]$pre.Append([char]$x); if ($pre.ToString().EndsWith('#9')) { break } }
      $n = [int][Text.Encoding]::ASCII.GetString((Read-Exact $s 9))
      $d = Read-Exact $s $n; [void](Read-Exact $s 2)
      $v = New-Object int[] $n; $lo = 127; $hi = -128
      for ($i = 0; $i -lt $n; $i++) { $k = [int]$d[$i]; if ($k -gt 127) { $k -= 256 }; $v[$i] = $k; if ($k -lt $lo) { $lo = $k }; if ($k -gt $hi) { $hi = $k } }
      $thr = ($lo + $hi) / 2.0; $hyst = ($hi - $lo) / 10.0
      $rises = New-Object Collections.Generic.List[int]; $falls = New-Object Collections.Generic.List[int]
      $state = $v[0] -gt $thr
      for ($i = 1; $i -lt $n; $i++) {
        if (-not $state -and $v[$i] -gt $thr + $hyst) { $state = $true; $rises.Add($i) }
        elseif ($state -and $v[$i] -lt $thr - $hyst) { $state = $false; $falls.Add($i) }
      }
      $inv = [Globalization.CultureInfo]::InvariantCulture
      $f = [IO.Path]::GetFullPath($Arg2)
      $sw = New-Object IO.StreamWriter($f, $false, [Text.Encoding]::ASCII)
      $sw.WriteLine("# SDS1202X-E $ch pulses SARA=$sara N=$n codes $lo..$hi")
      $sw.WriteLine('t_rise_s,width_s,period_s')
      $w = New-Object Collections.Generic.List[double]; $fi = 0
      for ($r = 0; $r -lt $rises.Count - 1; $r++) {
        while ($fi -lt $falls.Count -and $falls[$fi] -le $rises[$r]) { $fi++ }
        if ($fi -ge $falls.Count) { break }
        $wd = ($falls[$fi] - $rises[$r]) / $sara; $pd = ($rises[$r + 1] - $rises[$r]) / $sara
        $w.Add($wd)
        $sw.WriteLine([string]::Format($inv, '{0:E6},{1:E4},{2:E4}', $rises[$r] / $sara, $wd, $pd))
      }
      $sw.Close()
      $ws = $w | Sort-Object
      if ($ws.Count -gt 0) {
        $m = ($ws | Measure-Object -Average).Average
        $p = { param($q) $ws[[Math]::Min($ws.Count - 1, [int][Math]::Floor($q * $ws.Count))] }
        [string]::Format($inv, 'Pulse: {0} Breite min {1:F2} us, mittel {2:F2} us, P50 {3:F2}, P95 {4:F2}, P99 {5:F2}, max {6:F2} us, > 25 us: {7}',
          $ws.Count, $ws[0] * 1e6, $m * 1e6, (& $p 0.5) * 1e6, (& $p 0.95) * 1e6, (& $p 0.99) * 1e6, $ws[-1] * 1e6, ($ws | ? { $_ -gt 25e-6 }).Count)
      }
      "Datei: $f"
    }
    'wave' {
      $ch = $Arg1.ToUpper()
      $vdiv = Get-Num $s "${ch}:VDIV?"; $ofst = Get-Num $s "${ch}:OFST?"
      $tdiv = Get-Num $s 'TDIV?'; $sara = Get-Num $s 'SARA?'; $trdl = Get-Num $s 'TRDL?'
      Send-Line $s "WFSU SP,0,NP,$Points,FP,0"
      Send-Line $s "${ch}:WF? DAT2"
      # Antwort: "C1:WF DAT2,#9000001400<daten>\n\n"
      $pre = New-Object Text.StringBuilder
      while ($true) { $x = $s.ReadByte(); if ($x -lt 0) { throw 'WF?: keine Antwort' }; [void]$pre.Append([char]$x); if ($pre.ToString().EndsWith('#9')) { break } }
      $n = [int][Text.Encoding]::ASCII.GetString((Read-Exact $s 9))
      $d = Read-Exact $s $n; [void](Read-Exact $s 2)
      $f = [IO.Path]::GetFullPath($Arg2)
      $sw = New-Object IO.StreamWriter($f, $false, [Text.Encoding]::ASCII)
      $inv = [Globalization.CultureInfo]::InvariantCulture
      $sw.WriteLine("# SDS1202X-E $ch VDIV=$vdiv OFST=$ofst TDIV=$tdiv SARA=$sara TRDL=$trdl N=$n")
      $sw.WriteLine('t_s,u_V')
      $t0 = - $trdl - 7 * $tdiv
      for ($i = 0; $i -lt $n; $i++) {
        $k = [int]$d[$i]; if ($k -gt 127) { $k -= 256 }
        $sw.WriteLine(([string]::Format($inv, '{0:E6},{1:G6}', ($t0 + $i / $sara), ($k * $vdiv / 25 - $ofst))))
      }
      $sw.Close()
      "Kurve: $f ($n Punkte, $ch, $tdiv s/div, $sara Sa/s)"
    }
  }
}
finally { $c.Close() }
