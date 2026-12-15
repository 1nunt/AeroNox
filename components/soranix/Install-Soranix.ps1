# AeroNox optional music component.
[CmdletBinding()]
param(
    [string]$AssetArchive,
    [switch]$AssetsOnly,
    [switch]$PlayerOnly,
    [switch]$WhatIf
)
$ErrorActionPreference = 'Stop'
$version = '1.0.348'
$url = 'https://github.com/mixooo/Soranix/releases/download/v1.0.348/Soranix-1.0.348.msi'
$sha = 'E79FEBAFB94AD5E8022B103EE57B6C5FC77233BE060AAD00A3F5126E73F704AF'
if ($AssetsOnly -and $PlayerOnly) { throw 'Choose AssetsOnly or PlayerOnly, not both.' }
if ($env:OS -ne 'Windows_NT') { throw 'Windows required.' }
if ($WhatIf) {
    Write-Host "Soranix $version : $url"
    Write-Host "Destination: $env:APPDATA\Soranix\{Skins,Presets}"
    Write-Host 'Default: import all 1510 presets and the exact Twilight skin. Use -PlayerOnly to omit assets.'
    Write-Host 'Existing files will not be overwritten.'
    return
}
if (!$AssetsOnly) {
    $cache = Join-Path $env:LOCALAPPDATA 'AeroNox\Downloads'
    New-Item -ItemType Directory -Force $cache | Out-Null
    $msi = Join-Path $cache "Soranix-$version.msi"
    if (!(Test-Path -LiteralPath $msi) -or (Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash -ne $sha) {
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $msi
    }
    if ((Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash -ne $sha) { throw 'Installer SHA256 mismatch.' }
    $p = Start-Process msiexec.exe -ArgumentList ('/i "' + $msi + '" /norestart') -Wait -PassThru
    if ($p.ExitCode -notin 0,3010) { throw "MSI installation failed or was cancelled: $($p.ExitCode)" }
    if ($p.ExitCode -eq 3010) { Write-Warning 'Installer requests a reboot.' }
}
if ($PlayerOnly) { Write-Host 'Soranix player installed. Additional assets skipped.'; return }
if (Get-Process Soranix -ErrorAction SilentlyContinue) { throw 'Close Soranix, then run this script with -AssetsOnly to import the full collection.' }

function Get-VerifiedFile([string]$Uri,[string]$Path,[string]$Expected) {
    if (Test-Path -LiteralPath $Path) {
        if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -eq $Expected) { return }
        throw "Existing file does not match expected SHA256: $Path"
    }
    $tmp = $Path + '.partial'
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $Uri -OutFile $tmp
        if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $Expected) { throw "SHA256 mismatch: $Uri" }
        Move-Item -LiteralPath $tmp -Destination $Path
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
}
$importTwilight = !$AssetArchive
if (!$AssetArchive) {
    $cache = Join-Path $env:LOCALAPPDATA 'AeroNox\Downloads'
    New-Item -ItemType Directory -Force $cache | Out-Null
    $expected = 'C7C0AD872FB6E99FFE287EF06E5331B178AA7D998D9DEE93637950DBFB4D0A6C'
    $bundled = Join-Path $PSScriptRoot 'AeroNox-MilkDrop-1510.zip'
    if (Test-Path -LiteralPath $bundled) {
        if ((Get-FileHash -LiteralPath $bundled -Algorithm SHA256).Hash -ne $expected) { throw 'Bundled preset archive checksum mismatch.' }
        $AssetArchive = $bundled
    } else {
        $AssetArchive = Join-Path $cache 'AeroNox-MilkDrop-1510.zip'
        Get-VerifiedFile 'https://raw.githubusercontent.com/1nunt/AeroNox/1948f534a2ca8fb85a151946b55699b715320b1e/components/soranix/AeroNox-MilkDrop-1510.zip' $AssetArchive $expected
    }
}
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archivePath = (Resolve-Path -LiteralPath $AssetArchive).Path
$zip = [IO.Compression.ZipFile]::OpenRead($archivePath)
$base = Join-Path $env:APPDATA 'Soranix'
$count = 0; $skip = 0
try {
    if ($zip.Entries.Count -gt 30000) { throw 'Too many archive entries.' }
    if (($zip.Entries | Measure-Object Length -Sum).Sum -gt 536870912) { throw 'Archive exceeds 512 MB expanded limit.' }
    foreach ($e in $zip.Entries) {
        if (!$e.Name) { continue }
        if ($e.FullName -in 'LICENSE.txt','CREDITS.txt') { continue }
        $parts = $e.FullName.Replace('\','/').Split('/')
        if ($parts.Count -ne 2 -or $parts[0] -notin 'Skins','Presets') { throw "Unexpected archive path: $($e.FullName)" }
        $name = $parts[1]
        if (!$name -or $name -in '.','..' -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name.EndsWith('.') -or $name.EndsWith(' ')) { throw 'Invalid asset filename.' }
        if ($name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)') { throw 'Reserved filename.' }
        if (($parts[0] -eq 'Skins' -and [IO.Path]::GetExtension($name) -ne '.wsz') -or ($parts[0] -eq 'Presets' -and [IO.Path]::GetExtension($name) -ne '.json')) { throw 'Only WSZ skins and JSON presets allowed.' }
        if ($e.Length -gt 16777216) { throw 'Individual asset exceeds 16 MB.' }
        $folder = Join-Path $base $parts[0]
        New-Item -ItemType Directory -Force $folder | Out-Null
        $target = Join-Path $folder $name
        if (Test-Path -LiteralPath $target) { $skip++; continue }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e,$target,$false)
        $count++
    }
} finally { $zip.Dispose() }
Write-Host "Imported $count assets; kept $skip existing files. Reopen Soranix and select a skin or visualizer preset."

if ($importTwilight) {
    $skinDir = Join-Path $base 'Skins'
    New-Item -ItemType Directory -Force $skinDir | Out-Null
    $skinPath = Join-Path $skinDir 'Twilight_a_Lain_Skin.wsz'
    $skinHash = '8130C29AE3FCF2D6A6B3EC1115A33FF6122B1E9EBD7DE418602165AE45222D9C'
    if (Test-Path -LiteralPath $skinPath) {
        if ((Get-FileHash -LiteralPath $skinPath -Algorithm SHA256).Hash -ne $skinHash) {
            Write-Warning 'A different file with the Twilight name already exists; preserving it.'
        } else { Write-Host 'Exact Twilight skin already present.' }
    } else {
        Get-VerifiedFile 'https://r2.webampskins.org/skins/b2a45ec6829c60d8ccb66cfce2b6e9c7.wsz' $skinPath $skinHash
        Write-Host 'Exact Twilight skin downloaded.'
    }
}
