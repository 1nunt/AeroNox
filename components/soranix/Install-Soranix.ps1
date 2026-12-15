# AeroNox optional music component.
[CmdletBinding()]
param(
    [string]$AssetArchive,
    [switch]$AssetsOnly,
    [switch]$WhatIf
)
$ErrorActionPreference = 'Stop'
$version = '1.0.348'
$url = 'https://github.com/mixooo/Soranix/releases/download/v1.0.348/Soranix-1.0.348.msi'
$sha = 'E79FEBAFB94AD5E8022B103EE57B6C5FC77233BE060AAD00A3F5126E73F704AF'
if ($env:OS -ne 'Windows_NT') { throw 'Windows required.' }
if ($WhatIf) {
    Write-Host "Soranix $version : $url"
    Write-Host "Destination: $env:APPDATA\Soranix\{Skins,Presets}"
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
if (!$AssetArchive) {
    $candidate = Join-Path $PSScriptRoot 'AeroNox-Soranix-assets.zip'
    if (Test-Path -LiteralPath $candidate) { $AssetArchive = $candidate }
}
if (!$AssetArchive) {
    Write-Host 'Soranix installation complete. Built-in skins and visualizers come from upstream.'
    Write-Host 'For an additional skin/preset collection, run again with -AssetsOnly -AssetArchive <zip>.'
    return
}
if (Get-Process Soranix -ErrorAction SilentlyContinue) { throw 'Close Soranix before importing assets.' }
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
