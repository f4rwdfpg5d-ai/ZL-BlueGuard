#requires -Version 5.1
<#
ZL BlueGuard V6.0 ULTIMATE
Portable, read-only Windows security posture and evidence collector.
No Defender dependency. No network calls. No cleanup, deletion, quarantine, or policy changes.
Run from an administrator PowerShell session for the most complete evidence.
#>
[CmdletBinding()]
param(
    [switch]$OpenReport
)
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$RunId = Get-Date -Format 'yyyyMMdd_HHmmss'
$HostName = $env:COMPUTERNAME
$OutRoot = Join-Path $PSScriptRoot 'Reports'
$OutDir = Join-Path $OutRoot ("{0}_{1}" -f $HostName,$RunId)
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$LogPath = Join-Path $OutDir 'ZL_BlueGuard_Evidence.txt'
$script:Findings = New-Object System.Collections.Generic.List[object]
$script:Sections = [ordered]@{}
$script:Start = Get-Date
try { Start-Transcript -Path $LogPath -Force | Out-Null } catch {}

function Add-Finding {
    param([string]$Severity,[string]$Category,[string]$Title,[string]$Detail,[string]$Recommendation)
    $script:Findings.Add([pscustomobject]@{
        Severity=$Severity; Category=$Category; Title=$Title; Detail=$Detail; Recommendation=$Recommendation
    })
}
function Save-Section {
    param([string]$Name,[object]$Data)
    $script:Sections[$Name] = @($Data)
}
function Safe-Run {
    param([string]$Name,[scriptblock]$Block)
    try {
        $r = & $Block
        Save-Section -Name $Name -Data $r
        return $r
    } catch {
        $e = [pscustomobject]@{ Error=$_.Exception.Message }
        Save-Section -Name $Name -Data @($e)
        Add-Finding 'INFO' $Name 'Evidence collection incomplete' $_.Exception.Message 'Review the raw transcript; missing data is UNKNOWN, not CLEAN.'
        return @($e)
    }
}
function Get-Prop {
    param($Object,[string]$Name,$Default='Unknown')
    if ($null -ne $Object -and $Object.PSObject.Properties.Name -contains $Name -and $null -ne $Object.$Name) { return $Object.$Name }
    return $Default
}
function Html {
    param($Value)
    return [System.Net.WebUtility]::HtmlEncode([string]$Value)
}
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$IsAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Write-Host "`nZL BLUEGUARD V6.0 ULTIMATE - READ-ONLY SECURITY AUDIT" -ForegroundColor Cyan
Write-Host "Host: $HostName | Administrator: $IsAdmin | Output: $OutDir" -ForegroundColor Gray

# 1. Platform and boot integrity
$os = Safe-Run 'System' {
    Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture,LastBootUpTime,InstallDate
}
$cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
$bios = Safe-Run 'Firmware' { Get-CimInstance Win32_BIOS | Select-Object Manufacturer,SMBIOSBIOSVersion,ReleaseDate,SerialNumber }
$tpm = Safe-Run 'TPM' {
    if (Get-Command Get-Tpm -ErrorAction SilentlyContinue) { Get-Tpm | Select-Object TpmPresent,TpmReady,TpmEnabled,TpmActivated,ManufacturerIdTxt,ManufacturerVersion }
    else { [pscustomobject]@{Status='Get-Tpm cmdlet unavailable'} }
}
$secureBoot = 'UNKNOWN'
try { $sb = Confirm-SecureBootUEFI -ErrorAction Stop; $secureBoot = if($sb){'ENABLED'}else{'DISABLED'} }
catch { $secureBoot = 'UNKNOWN'; Add-Finding 'INFO' 'Boot' 'Secure Boot state unavailable' $_.Exception.Message 'Check UEFI firmware settings manually.' }
if ($secureBoot -eq 'DISABLED') { Add-Finding 'MEDIUM' 'Boot' 'Secure Boot disabled' 'UEFI reports Secure Boot disabled.' 'If supported, enable Secure Boot in UEFI after confirming Windows boots in UEFI mode.' }
Save-Section 'Boot Security' @([pscustomobject]@{SecureBoot=$secureBoot;Admin=$IsAdmin})

# 2. Firewall, network profile and listeners
$fw = Safe-Run 'Firewall Profiles' {
    Get-NetFirewallProfile -ErrorAction Stop | Select-Object Name,Enabled,DefaultInboundAction,DefaultOutboundAction,NotifyOnListen,LogBlocked,LogAllowed,LogFileName
}
foreach($p in $fw) { if ($p.Enabled -ne $true) { Add-Finding 'HIGH' 'Firewall' ("Firewall profile not enabled: "+$p.Name) 'The profile is not enabled.' 'Enable Windows Firewall for all active profiles after reviewing policy.' } }
$netProfiles = Safe-Run 'Network Profiles' {
    Get-NetConnectionProfile -ErrorAction Stop | Select-Object Name,InterfaceAlias,NetworkCategory,IPv4Connectivity,IPv6Connectivity
}
$adapters = Safe-Run 'Network Adapters' {
    Get-NetAdapter -ErrorAction Stop | Where-Object Status -eq 'Up' | Select-Object Name,InterfaceDescription,MacAddress,LinkSpeed,Status
}
$listeners = Safe-Run 'Listening TCP Ports' {
    Get-NetTCPConnection -State Listen -ErrorAction Stop | ForEach-Object {
        $proc = Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
        [pscustomobject]@{LocalAddress=$_.LocalAddress;LocalPort=$_.LocalPort;PID=$_.OwningProcess;Process=$proc.ProcessName}
    } | Sort-Object LocalPort,Process -Unique
}
$rdp = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -ErrorAction SilentlyContinue
$rdpEnabled = ($null -ne $rdp -and $rdp.fDenyTSConnections -eq 0)
Save-Section 'Remote Access' @([pscustomobject]@{RDPEnabled=$rdpEnabled})
if($rdpEnabled){ Add-Finding 'MEDIUM' 'Remote Access' 'Remote Desktop enabled' 'RDP connections are allowed by the local setting.' 'Disable RDP if you do not need remote access; review firewall scope and account access.' }

# 3. Local identities and privilege
$admins = Safe-Run 'Local Administrators' {
    Get-LocalGroupMember -Group 'Administrators' -ErrorAction Stop | Select-Object Name,ObjectClass,PrincipalSource
}
$users = Safe-Run 'Local User Accounts' {
    Get-LocalUser -ErrorAction Stop | Select-Object Name,Enabled,LastLogon,PasswordRequired,PasswordLastSet,PasswordExpires
}
foreach($a in $admins){ if($a.Name -match '\\\\|^' -and $a.Name -notmatch '^(.*\\)?(Administrator|SYSTEM)$'){ } }
# 4. Startup, scheduled tasks, services - inventory only
$runKeys = Safe-Run 'Startup Run Keys' {
    $paths=@('HKLM:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce','HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce')
    foreach($path in $paths){ if(Test-Path $path){ $k=Get-ItemProperty $path -ErrorAction SilentlyContinue; foreach($prop in $k.PSObject.Properties){ if($prop.Name -notmatch '^PS'){ [pscustomobject]@{RegistryPath=$path;Name=$prop.Name;Command=[string]$prop.Value} } } } }
}
$tasks = Safe-Run 'Non-Microsoft Scheduled Tasks' {
    Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.TaskPath -notlike '\Microsoft\*' } | ForEach-Object {
        [pscustomobject]@{TaskName=$_.TaskName;TaskPath=$_.TaskPath;State=$_.State;Actions=(($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' | ')}
    }
}
$services = Safe-Run 'Auto Start Services' {
    Get-CimInstance Win32_Service -ErrorAction Stop | Where-Object {$_.StartMode -eq 'Auto' -and $_.State -eq 'Running'} | Select-Object Name,DisplayName,StartName,PathName,ProcessId
}
# 5. Security configuration and system protections
$uac = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction SilentlyContinue
$uacEnabled = ($null -ne $uac -and $uac.EnableLUA -eq 1)
$uacLevel = Get-Prop $uac 'ConsentPromptBehaviorAdmin'
$smb = $null
$smb1 = Safe-Run 'SMB1 Feature' {
    if(Get-Command Get-WindowsOptionalFeature -ErrorAction SilentlyContinue){
        Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -ErrorAction Stop | Select-Object FeatureName,State
    } else { [pscustomobject]@{State='Query unavailable'} }
}
$shares = Safe-Run 'SMB Shares' {
    Get-SmbShare -ErrorAction Stop | Where-Object {$_.Name -notmatch '^(ADMIN\$|C\$|IPC\$)$'} | Select-Object Name,Path,Description,Special
}
$bitlocker = Safe-Run 'Drive Encryption' {
    if(Get-Command Get-BitLockerVolume -ErrorAction SilentlyContinue){
        Get-BitLockerVolume | Select-Object MountPoint,VolumeStatus,ProtectionStatus,EncryptionPercentage,EncryptionMethod
    } else {
        $mb = Join-Path $env:windir 'System32\manage-bde.exe'
        if(Test-Path $mb){ & $mb -status 2>&1 | Out-String } else { [pscustomobject]@{Status='UNKNOWN';Reason='BitLocker cmdlet and manage-bde unavailable'} }
    }
}
Save-Section 'Core Protections' @([pscustomobject]@{UACEnabled=$uacEnabled;UACAdminPromptSetting=$uacLevel;SecureBoot=$secureBoot})
if(-not $uacEnabled){ Add-Finding 'HIGH' 'Hardening' 'UAC appears disabled' 'EnableLUA is not 1 or could not be read.' 'Review UAC configuration; enable it unless there is a documented reason not to.' }

# 6. Host/proxy/DNS and USB autorun hygiene
$hostsFile = Join-Path $env:windir 'System32\drivers\etc\hosts'
$hostsLines = Safe-Run 'Hosts File' {
    Get-Content $hostsFile -ErrorAction Stop | Where-Object { $_ -notmatch '^\s*#' -and $_.Trim() -ne '' } | ForEach-Object { [pscustomobject]@{Entry=$_} }
}
$proxy = Safe-Run 'Proxy Settings' {
    Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction Stop | Select-Object ProxyEnable,ProxyServer,AutoConfigURL
}
$dns = Safe-Run 'DNS Client Configuration' {
    Get-DnsClientServerAddress -ErrorAction Stop | Where-Object {$_.ServerAddresses.Count -gt 0} | Select-Object InterfaceAlias,AddressFamily,ServerAddresses
}
$usb = Safe-Run 'Connected USB Storage' {
    Get-CimInstance Win32_DiskDrive -ErrorAction Stop | Where-Object {$_.InterfaceType -eq 'USB'} | Select-Object Model,Size,Status,PNPDeviceID
}
$autorun = @()
foreach($drive in (Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2' -ErrorAction SilentlyContinue)){
    $ar = Join-Path $drive.DeviceID 'autorun.inf'
    if(Test-Path $ar){ $autorun += [pscustomobject]@{Drive=$drive.DeviceID;Path=$ar;Content=(Get-Content $ar -ErrorAction SilentlyContinue | Select-Object -First 30) -join ' | '} }
}
Save-Section 'USB Autorun Files' $autorun
if($autorun.Count){ Add-Finding 'MEDIUM' 'USB Hygiene' 'autorun.inf found on removable drive' 'A removable drive contains autorun.inf. Presence is not proof of malware.' 'Do not open unknown shortcuts/files; inspect the autorun contents and scan the drive with trusted security software.' }

# 7. Recent system errors and installed apps
$recentErrors = Safe-Run 'Recent System Errors (24h)' {
    Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2;StartTime=(Get-Date).AddHours(-24)} -MaxEvents 80 -ErrorAction Stop |
    Select-Object TimeCreated,Id,ProviderName,LevelDisplayName,Message
}
$apps = Safe-Run 'Installed Applications' {
    $un=@('HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*')
    foreach($u in $un){ Get-ItemProperty $u -ErrorAction SilentlyContinue | Where-Object DisplayName | Select-Object DisplayName,DisplayVersion,Publisher,InstallDate }
}
# Heuristic notes only: do not label startup/tasks as malware automatically.
foreach($r in $runKeys){
    if($r.Command -match '\\Users\\[^\\]+\\AppData\\(Roaming|Local|Temp)\\'){
        Add-Finding 'INFO' 'Startup Review' ("User-writable startup entry: "+$r.Name) $r.Command 'Verify publisher/signature and whether you intentionally installed the application.'
    }
}
foreach($t in $tasks){
    if($t.Actions -match '\\Users\\[^\\]+\\AppData\\(Roaming|Local|Temp)\\'){
        Add-Finding 'INFO' 'Scheduled Task Review' ("User-writable task action: "+$t.TaskName) $t.Actions 'Verify task owner, executable signature, and whether you recognize this task.'
    }
}
if(-not $IsAdmin){ Add-Finding 'MEDIUM' 'Collection' 'Not running as Administrator' 'Some evidence may be incomplete.' 'Right-click the launcher and choose Run as administrator.' }
if($script:Findings.Count -eq 0){ Add-Finding 'INFO' 'Summary' 'No heuristic flags raised' 'Basic checks did not raise findings; this is not a clean bill of health.' 'Keep Windows and applications updated and review the evidence.' }

# Export evidence files
$findingsPath=Join-Path $OutDir 'Findings.csv'
$script:Findings | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $findingsPath
foreach($key in $script:Sections.Keys){
    $safeName=($key -replace '[^A-Za-z0-9_-]','_')
    try { $script:Sections[$key] | Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $OutDir ($safeName+'.csv')) } catch {}
}
$summary=[ordered]@{
    Product='ZL BlueGuard V6.0 ULTIMATE';Host=$HostName;User="$env:USERDOMAIN\$env:USERNAME";Started=$script:Start.ToString('o')
    Finished=(Get-Date).ToString('o');Administrator=$IsAdmin;SecureBoot=$secureBoot
    FindingCounts=@{High=@($script:Findings|Where-Object Severity -eq 'HIGH').Count;Medium=@($script:Findings|Where-Object Severity -eq 'MEDIUM').Count;Info=@($script:Findings|Where-Object Severity -eq 'INFO').Count}
    Findings=$script:Findings;Sections=$script:Sections
}
$jsonPath=Join-Path $OutDir 'ZL_BlueGuard_Evidence.json'
$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $jsonPath -Encoding UTF8
try { Stop-Transcript | Out-Null } catch {}

# HTML dashboard
$high=@($script:Findings|Where-Object Severity -eq 'HIGH').Count
$medium=@($script:Findings|Where-Object Severity -eq 'MEDIUM').Count
$info=@($script:Findings|Where-Object Severity -eq 'INFO').Count
$findHtml = foreach($f in $script:Findings){
    $sev=$f.Severity.ToLowerInvariant()
    "<article class='finding $sev'><div class='fhead'><span class='tag'>$($f.Severity)</span><b>$(Html $f.Title)</b><span class='cat'>$(Html $f.Category)</span></div><p>$(Html $f.Detail)</p><small>RECOMMENDATION · $(Html $f.Recommendation)</small></article>"
}
$tables = foreach($key in $script:Sections.Keys){
    $rows=@($script:Sections[$key])
    $tableRows = foreach($row in ($rows | Select-Object -First 100)){
        $cells = foreach($prop in $row.PSObject.Properties){ "<td>$(Html ($prop.Value -join ', '))</td>" }
        "<tr>$($cells -join '')</tr>"
    }
    $headers = if($rows.Count -gt 0){ ($rows[0].PSObject.Properties.Name | ForEach-Object {"<th>$(Html $_)</th>"}) -join '' } else { '<th>Status</th>' }
    "<details class='data'><summary>$(Html $key) <span>$($rows.Count) record(s)</span></summary><div class='tablewrap'><table><thead><tr>$headers</tr></thead><tbody>$($tableRows -join '')</tbody></table></div></details>"
}
$startedText=Html $script:Start.ToString('yyyy-MM-dd HH:mm:ss')
$finishedText=Html (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
$hostText=Html $HostName
$userText=Html "$env:USERDOMAIN\$env:USERNAME"
$report = @"
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="color-scheme" content="dark"><title>ZL BlueGuard V6 Ultimate</title>
<style>
:root{--bg:#070b14;--panel:#101a2b;--line:#263752;--txt:#edf4ff;--muted:#93a6c5;--cyan:#51dcff;--blue:#778bff;--green:#46e0a2;--amber:#ffca70;--red:#ff6d86}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse at 15% 0%,#16365a 0,transparent 34%),radial-gradient(ellipse at 100% 20%,#18264b 0,transparent 32%),var(--bg);color:var(--txt);font:15px/1.55 "Segoe UI",Arial,sans-serif}body:before{content:"";position:fixed;inset:0;pointer-events:none;opacity:.12;background-image:linear-gradient(#6684aa22 1px,transparent 1px),linear-gradient(90deg,#6684aa22 1px,transparent 1px);background-size:36px 36px}.wrap{width:min(1200px,93vw);margin:auto;position:relative}.top{padding:24px 0;border-bottom:1px solid #ffffff18;display:flex;justify-content:space-between;align-items:center}.brand{display:flex;gap:12px;align-items:center}.logo{width:46px;height:46px;border-radius:14px;display:grid;place-items:center;background:linear-gradient(135deg,var(--cyan),var(--blue));color:#06111e;font-weight:900;font-size:22px;box-shadow:0 0 30px #51dcff55}.brand b{letter-spacing:2px}.brand small{display:block;color:var(--muted);font-size:10px;letter-spacing:2px}.live{font-size:11px;color:var(--green);letter-spacing:2px}.live:before{content:"";display:inline-block;width:7px;height:7px;border-radius:50%;background:var(--green);margin-right:9px;box-shadow:0 0 12px var(--green);animation:pulse 1.4s infinite}.hero{padding:48px 0 30px;display:grid;grid-template-columns:1fr 210px;gap:24px;align-items:center}.eyebrow{color:var(--cyan);letter-spacing:3px;font-size:11px}.hero h1{font-size:clamp(34px,5vw,58px);line-height:1.02;margin:12px 0;letter-spacing:-2px}.hero h1 span{background:linear-gradient(90deg,#fff,var(--cyan),#a7aaff);background-clip:text;color:transparent}.muted{color:var(--muted)}.meta{display:flex;gap:8px;flex-wrap:wrap;margin-top:20px}.chip{border:1px solid var(--line);border-radius:99px;padding:7px 11px;color:#bdcce4;font-size:11px;background:#111c30}.orb{width:185px;height:185px;border-radius:50%;display:grid;place-items:center;margin:auto;background:conic-gradient(var(--cyan),var(--blue),#a47cff,var(--cyan));animation:spin 14s linear infinite;box-shadow:0 0 65px #51dcff22}.orb:before{content:"";position:absolute;width:161px;height:161px;border-radius:50%;background:#0b1425}.orb b{position:relative;font-size:30px;animation:back 14s linear infinite}.stats{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}.stat,.panel,.finding,.data{background:linear-gradient(145deg,#14223aee,#0d1627ee);border:1px solid var(--line);border-radius:16px}.stat{padding:17px;animation:rise .6s both}.stat small{color:var(--muted);letter-spacing:1px}.stat strong{display:block;font-size:30px;margin-top:4px}.red{color:var(--red)}.yellow{color:var(--amber)}.cyan{color:var(--cyan)}.green{color:var(--green)}.section{margin:32px 0 14px;display:flex;justify-content:space-between;align-items:end}.section h2{font-size:20px;margin:0}.section small{color:var(--muted)}.findings{display:grid;gap:11px}.finding{padding:17px;animation:rise .5s both}.fhead{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.tag{border:1px solid currentColor;border-radius:99px;padding:3px 9px;font-size:10px;letter-spacing:1px}.finding.high{border-left:3px solid var(--red)}.finding.high .tag{color:var(--red)}.finding.medium{border-left:3px solid var(--amber)}.finding.medium .tag{color:var(--amber)}.finding.info{border-left:3px solid var(--cyan)}.finding.info .tag{color:var(--cyan)}.cat{margin-left:auto;color:var(--muted);font-size:11px}.finding p{color:#c4d1e7;margin:10px 0}.finding small{color:#92a6c8}.panel{padding:20px;margin:16px 0}.warning{border-left:3px solid var(--amber);padding:12px 15px;background:#ffca7010;color:#d6e0f0;border-radius:0 10px 10px 0}.data{margin:10px 0;padding:0;overflow:hidden}.data summary{padding:14px 16px;cursor:pointer;font-weight:650}.data summary span{float:right;color:var(--muted);font-size:11px;font-weight:400}.tablewrap{overflow:auto;max-height:380px}table{border-collapse:collapse;width:100%;font-size:12px}th,td{text-align:left;vertical-align:top;padding:9px 11px;border-top:1px solid #263752;max-width:380px;overflow-wrap:anywhere}th{color:var(--cyan);position:sticky;top:0;background:#111d31}td{color:#c3d0e6}.actions{display:flex;gap:10px;flex-wrap:wrap}.btn{background:#172842;border:1px solid #3a5278;color:var(--txt);border-radius:10px;padding:10px 14px;cursor:pointer;font-weight:600}.btn:hover{border-color:var(--cyan);box-shadow:0 0 18px #51dcff22}.footer{text-align:center;color:#7084a5;padding:30px 0 45px;font-size:11px}@keyframes spin{to{transform:rotate(360deg)}}@keyframes back{to{transform:rotate(-360deg)}}@keyframes pulse{50%{opacity:.25}}@keyframes rise{from{opacity:0;transform:translateY(14px)}to{opacity:1;transform:translateY(0)}}@media(max-width:760px){.hero{grid-template-columns:1fr}.orb{width:140px;height:140px}.orb:before{width:120px;height:120px}.stats{grid-template-columns:repeat(2,1fr)}.cat{margin-left:0}}@media(prefers-reduced-motion:reduce){*,*:before,*:after{animation:none!important;transition:none!important}}
</style></head><body><div class="wrap">
<header class="top"><div class="brand"><div class="logo">ZL</div><div><b>BLUEGUARD</b><small>ULTIMATE ENDPOINT AUDIT · V6.0</small></div></div><div class="live">LOCAL REPORT READY</div></header>
<section class="hero"><div><div class="eyebrow">PORTABLE SECURITY INSPECTION</div><h1>Inspect deeply.<br><span>Stay in control.</span></h1><p class="muted">Read-only security posture and forensic evidence collection. No Defender dependency, no network calls, no automatic cleanup.</p><div class="meta"><span class="chip">HOST · $hostText</span><span class="chip">USER · $userText</span><span class="chip">START · $startedText</span><span class="chip">END · $finishedText</span></div></div><div class="orb"><b>V6.0</b></div></section>
<div class="stats"><div class="stat"><small>HIGH FLAGS</small><strong class="red">$high</strong></div><div class="stat"><small>MEDIUM FLAGS</small><strong class="yellow">$medium</strong></div><div class="stat"><small>INFO / REVIEW</small><strong class="cyan">$info</strong></div><div class="stat"><small>ADMIN MODE</small><strong class="$(if($IsAdmin){'green'}else{'yellow'})">$(if($IsAdmin){'YES'}else{'NO'})</strong></div></div>
<div class="section"><h2>Analyst findings</h2><small>Heuristics require human validation</small></div><div class="findings">$($findHtml -join "`n")</div>
<section class="panel"><h2>Important scope & limitations</h2><div class="warning"><b>This is not an “unhackable” guarantee or a malware-free certificate.</b> No single USB tool can prove that a laptop is free of malware, firmware compromise, hardware implants, or unknown vulnerabilities. This tool inventories security settings and evidence; it does not exploit, bypass, or attack systems.</div><p class="muted">Defender checks are intentionally omitted as requested. Missing evidence is marked unknown. No passwords, browser cookies, Wi-Fi keys, or private documents are collected.</p><div class="actions"><button class="btn" onclick="window.print()">Print / Save PDF</button><button class="btn" onclick="document.querySelectorAll('details.data').forEach(x=>x.open=!x.open)">Expand / collapse evidence</button></div></section>
<div class="section"><h2>Collected evidence</h2><small>Open each section to inspect records</small></div>$($tables -join "`n")
<footer class="footer">ZL BlueGuard V6.0 ULTIMATE · Generated locally · Offline HTML · $finishedText</footer></div></body></html>
"@
$htmlPath=Join-Path $OutDir 'ZL_BlueGuard_ULTIMATE_Report.html'
Set-Content -LiteralPath $htmlPath -Value $report -Encoding UTF8
Write-Host "`nAUDIT COMPLETE" -ForegroundColor Green
Write-Host "HTML REPORT: $htmlPath" -ForegroundColor Cyan
Write-Host "EVIDENCE JSON: $jsonPath" -ForegroundColor Cyan
Write-Host "FINDINGS CSV: $findingsPath" -ForegroundColor Cyan
if($OpenReport){ Start-Process $htmlPath }
Write-Host "`nThis tool does not guarantee a device is unhackable or malware-free." -ForegroundColor Yellow
