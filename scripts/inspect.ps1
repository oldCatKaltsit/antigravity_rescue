# PowerShell 7. Read only. Never emit command lines, remote destinations or log text.
param([string]$LauncherDir = (Join-Path $PWD.Path 'AgyStart'))
$ErrorActionPreference = 'Stop'
$LauncherDir = [IO.Path]::GetFullPath($LauncherDir, $PWD.Path)
$state = [ordered]@{}
function Inspect-Section([string]$Name, [scriptblock]$Read) {
    try { $state[$Name] = & $Read } catch { $state[$Name] = 'unknown' }
}
Inspect-Section SystemProxy {
    $s=Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    @{Enabled=[bool]$s.ProxyEnable; PAC=[bool]$s.AutoConfigURL
      LoopbackPort=[regex]::Match([string]$s.ProxyServer,'(?:127\.0\.0\.1|localhost):(\d+)').Groups[1].Value}
}
Inspect-Section ActiveTunAdapters {
    @(Get-NetAdapter | Where-Object {$_.Status -eq 'Up' -and $_.InterfaceDescription -match 'Meta Tunnel|Wintun|TAP-Windows'} | Select-Object -ExpandProperty InterfaceDescription)
}
Inspect-Section LocalPaths {
    $processes=Get-CimInstance Win32_Process -Filter "Name='verge-mihomo.exe' OR Name='mihomo.exe' OR Name='verge-mihomo-alpha.exe' OR Name='language_server.exe' OR Name='Antigravity.exe'"
    $tcp=Get-NetTCPConnection
    $apps=@($processes | Where-Object Name -in 'Antigravity.exe','language_server.exe')
    $cores=foreach($core in ($processes | Where-Object Name -like '*mihomo*')){
        $ports=@($tcp | Where-Object {$_.State -eq 'Listen' -and $_.OwningProcess -eq $core.ProcessId} | Select-Object -ExpandProperty LocalPort)
        $links=@($tcp | Where-Object {$_.State -eq 'Established' -and $_.RemoteAddress -in '127.0.0.1','::1' -and $_.RemotePort -in $ports -and $_.OwningProcess -in $apps.ProcessId})
        @{Launcher=if($core.CommandLine){$core.CommandLine.Contains($LauncherDir,[StringComparison]::OrdinalIgnoreCase)}else{'unknown'}
          Ports=$ports
          ClientConnections=@($links | Group-Object OwningProcess,RemotePort | ForEach-Object {
              $x=$_.Group[0]
              @{App=($apps | Where-Object ProcessId -eq $x.OwningProcess).Name;Port=$x.RemotePort;Count=$_.Count}
          })}
    }
    @{DesktopProcesses=@($apps | Where-Object Name -eq 'Antigravity.exe').Count;Cores=@($cores)}
}
Inspect-Section LastAttempt {
    $f=Get-Item -LiteralPath (Join-Path $LauncherDir 'status.log')
    $lines=@(Get-Content -LiteralPath $f.FullName -Encoding utf8 -Tail 300)
    $i=$lines.Count-1
    while($i -ge 0 -and $lines[$i] -notmatch '本轮最多检测'){ $i-- }
    if($i -lt 0){return 'unknown'}
    $block=$lines[$i..($lines.Count-1)] -join "`n"
    @{Updated=$f.LastWriteTime.ToString('s'); CliReply=$block -match 'CLI 真实回复 AGY_OK'
      BackendApi=$block -match 'language_server\.exe → 独立代理 → Google API 已核对'
      AllFailed=$block -match '本轮候选均未通过';DesktopExited=$block -match '桌面端已退出'
      CleanedAfterDesktop=$block -match '(?s)桌面端已退出.*独立代理已清理'}
}
Inspect-Section BackendLog {
    $f=Get-Item -LiteralPath (Join-Path $env:APPDATA 'Antigravity/logs/language_server.log')
    $tail=(Get-Content -LiteralPath $f.FullName -Tail 250 -Encoding utf8) -join ' '
    $signals=@{Region='user location is not supported|location not eligible';Login='unauthenticated|invalid_grant|login required'
        Eligibility='account (is )?not eligible|verify your account';Quota='resource_exhausted|quota exceeded|rate limit exceeded'
        Network='dial tcp|proxyconnect|no such host|TLS handshake timeout|connectex';Denied='permission_denied'}
    @{Updated=$f.LastWriteTime.ToString('s');Signals=@($signals.Keys | Where-Object {$tail -match $signals[$_]})}
}
$state | ConvertTo-Json -Depth 8
