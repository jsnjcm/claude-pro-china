<#
.SYNOPSIS
Proxy exit diagnostic for https://github.com/jsnjcm/claude-pro-china
.EXAMPLE
.\examples\check-proxy-exit.ps1
.\examples\check-proxy-exit.ps1 -Proxy http://127.0.0.1:7890
#>
param(
    [string]$Proxy = $(if ($env:HTTPS_PROXY) { $env:HTTPS_PROXY } else { $env:https_proxy })
)

$ErrorActionPreference = 'Stop'
$TraceUrl = 'https://www.cloudflare.com/cdn-cgi/trace'

$InvokeParams = @{
    Uri = $TraceUrl
    TimeoutSec = 10
    UseBasicParsing = $true
}
if ($Proxy) {
    $InvokeParams['Proxy'] = $Proxy
}

$Raw = (Invoke-RestMethod @InvokeParams) -split "`n"
$Map = @{}
foreach ($Line in $Raw) {
    if ($Line -match '^([^=]+)=(.*)$') {
        $Map[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

$Ip = if ($Map.ContainsKey('ip')) { $Map['ip'] } else { 'unknown' }
$Loc = if ($Map.ContainsKey('loc')) { $Map['loc'] } else { 'unknown' }
$Warp = if ($Map.ContainsKey('warp')) { $Map['warp'] } else { 'unknown' }

Write-Output "ip=$Ip loc=$Loc warp=$Warp"
Write-Output "Recommended exit regions for claude-pro-china: US GB DE FR NL"

if ($Loc -in @('CN', 'HK', 'MO', 'RU', 'unknown', '')) {
    Write-Error "Restricted or unknown exit region ($Loc). Switch to a clean static residential node."
    exit 2
}

if ($Warp -ne 'off') {
    Write-Error "Cloudflare WARP detected (warp=$Warp). Disable WARP to reduce shared-IP risk checks."
    exit 2
}

Write-Output "OK: Clean non-restricted exit ($Loc) with warp=off."
