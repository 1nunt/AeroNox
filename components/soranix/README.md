# Soranix — AeroNox music component

[Back to AeroNox](../../README.md) · [Upstream Soranix](https://github.com/mixooo/Soranix) · [MilkDrop preset archive](./AeroNox-MilkDrop-1510.zip) · [Exact source manifest](./preset-manifest.json)

## What's included

- Soranix 1.0.348 for Windows, downloaded directly from the developer's pinned release (MSI with SHA-256 validation).
- **All 1,510 JSON visualizer presets** from the reference desktop, packed into a 2.16 MiB ZIP. Every file maps to the public MIT-labelled Butterchurn catalog, and its SHA-256 matches the catalog's content-hash identifier. The ZIP contains the license and artist/source credits; the manifest lists complete checksums.
- **Twilight a Lain Skin**, by DarkSama. The installer retrieves the exact original WSZ from the Winamp Skin Museum and checks its SHA-256. The skin is not re-hosted here because its redistribution license has not been established.
- Upstream built-in skins, visualizer engine, and other player features provided by the official installer.

## Setup

Download the AeroNox repository as ZIP, extract it, inspect `Install-Soranix.ps1`, and run `Install-Soranix.cmd` from this directory. Alternatively run these commands in Windows PowerShell:

```powershell
# Full player and 1510-preset collection + Twilight skin
.\Install-Soranix.ps1

# Existing Soranix installation; only add assets
.\Install-Soranix.ps1 -AssetsOnly

# Player without the additional collection
.\Install-Soranix.ps1 -PlayerOnly

# Inspect what would be installed without changes
.\Install-Soranix.ps1 -WhatIf
```

Close Soranix before importing assets. If the MSI launches Soranix, close it and rerun with `-AssetsOnly`. Use the installer as your normal Windows user; allow the official MSI to request elevation if required. The script does not change machine-wide PowerShell execution policy. If Windows blocks an unsigned script, review its source and choose whether to unblock that specific downloaded file.

Existing assets are not overwritten. Reopen Soranix and choose Twilight from its skin menu and a preset from the MilkDrop visualizer.

### Bring your own collection

```powershell
.\Install-Soranix.ps1 -AssetsOnly -AssetArchive 'C:\path\your-assets.zip'
```

Expected archive layout: `Presets/*.json` and `Skins/*.wsz`. Optional root-level `LICENSE.txt` and `CREDITS.txt` are ignored during import.

## Paths and rollback

The installer writes only asset files to `%APPDATA%\Soranix\Presets` and `%APPDATA%\Soranix\Skins`, plus a download cache under `%LOCALAPPDATA%\AeroNox\Downloads`. Remove individual assets using the player's UI or delete the specific files after closing it. Uninstall the player through Windows Installed Apps if desired. Do not delete the whole Soranix profile if you want to retain your settings and library.

No account credentials, cookies, playlists, music, listening history, or machine-specific Soranix settings are included.

## Credits

- [mixooo/Soranix](https://github.com/mixooo/Soranix)
- [Jordan Berg / Butterchurn presets](https://github.com/jberg/butterchurn-presets), MIT
- MilkDrop community artists; preserved in the manifest and ZIP credits.
- [Tracklist public preset catalog](https://music.blackpearl.gg/visualizers)
- DarkSama / [Winamp Skin Museum](https://skins.webamp.org/), Twilight skin; original rights remain with their owners.

Soranix is an unofficial player. Service accounts and any subscriptions are the user's responsibility. No music service credentials or bypass tools are supplied.

**Validation:** reference asset counts and checksums verified, and exact skin download tested. A full clean-machine installation has not yet been validated; treat this component as a preview.
