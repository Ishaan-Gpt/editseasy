# editseasy desktop installer for AI agents (served as https://editseasy.com/install.ps1).
# Downloads the latest signed release, checks its SHA-512, installs it for this user only (no admin rights, no policy
# changes), opens the app. On first start the app connects itself to the AI apps on this PC (Claude Code, Codex,
# Cursor, Antigravity, Claude Desktop). Run:  & ([scriptblock]::Create((irm https://editseasy.com/install.ps1)))
# Testing with a local build:  .\install.ps1 -Installer path\to\editseasy-Setup-x.y.z.exe
param([string]$Installer, [string]$Feed)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

if (-not [Environment]::Is64BitOperatingSystem -or [Environment]::OSVersion.Version.Major -lt 10) {
  Write-Output 'editseasy needs Windows 10 or 11, 64-bit. Nothing was installed.'; exit 1
}

# release files come as bytes (application/octet-stream): read them as text through a file
function Get-Text([string]$u) { $f = [IO.Path]::GetTempFileName(); try { Invoke-WebRequest $u -OutFile $f -UseBasicParsing; [IO.File]::ReadAllText($f) } finally { Remove-Item $f -Force -ErrorAction SilentlyContinue } }

if (-not $Installer) {
  $dir = Join-Path $env:TEMP 'editseasy-setup'
  New-Item -ItemType Directory -Force $dir | Out-Null
  # where the release lives: a folder URL with latest.yml beside the installer (-Feed), else the public GitHub releases
  try {
    if ($Feed) {
      $Feed = $Feed.TrimEnd('/')
      $ymlText = Get-Text "$Feed/latest.yml"
      $name = ([regex]'(?m)^path:\s*(\S+)').Match($ymlText).Groups[1].Value
      if ($name -notlike 'editseasy-Setup-*.exe') { Write-Output 'No Windows installer in the latest release yet. Nothing was installed.'; exit 1 }
      $url = "$Feed/$name"; $tag = ([regex]'(?m)^version:\s*(\S+)').Match($ymlText).Groups[1].Value; $size = 0
    } else {
      $rel = Invoke-RestMethod 'https://api.github.com/repos/Ishaan-Gpt/editseasy/releases/latest' -Headers @{ 'User-Agent' = 'editseasy-installer' }
      $asset = $rel.assets | Where-Object { $_.name -like 'editseasy-Setup-*.exe' } | Select-Object -First 1
      $yml = $rel.assets | Where-Object { $_.name -eq 'latest.yml' } | Select-Object -First 1
      if (-not $asset -or -not $yml) { Write-Output 'No Windows installer in the latest release yet. Nothing was installed.'; exit 1 }
      $name = $asset.name; $url = $asset.browser_download_url; $tag = $rel.tag_name; $size = $asset.size
      $ymlText = Get-Text $yml.browser_download_url
    }
  } catch {
    if ("$($_.Exception.Message)" -match '404') { Write-Output 'No editseasy release is published yet. Nothing was installed.'; exit 1 }
    Write-Output "Could not reach the editseasy download server ($($_.Exception.Message)). If a sandbox blocks the network, ask the user to allow network access for this command."; exit 1
  }
  $Installer = Join-Path $dir $name
  Write-Output "Downloading editseasy $tag$(if ($size) { " ($([math]::Round($size / 1MB)) MB)" })..."
  Invoke-WebRequest $url -OutFile $Installer -UseBasicParsing
  # latest.yml carries the installer's SHA-512: a damaged or swapped file is refused, and so is a release without one
  $want = ([regex]'sha512:\s*(\S+)').Match($ymlText).Groups[1].Value
  $sha = [Security.Cryptography.SHA512]::Create()
  $got = [Convert]::ToBase64String($sha.ComputeHash([IO.File]::ReadAllBytes($Installer)))
  if (-not $want -or $want -ne $got) { Remove-Item $Installer -Force; Write-Output 'The download could not be verified (checksum mismatch). Nothing was installed. Run the line again.'; exit 1 }
}

Write-Output 'Installing editseasy for this user (no admin needed)...'
try {
  $p = Start-Process -FilePath $Installer -ArgumentList '/S' -PassThru -Wait
} catch {
  Write-Output "Windows did not let the installer run: $($_.Exception.Message)"
  Write-Output "Tell the user to open $Installer themselves; if Windows warns, click More info, then Run anyway."; exit 1
}
if ($p.ExitCode -ne 0) { Write-Output "The installer stopped (code $($p.ExitCode)). Tell the user to open $Installer themselves."; exit 1 }

$exe = Join-Path $env:LOCALAPPDATA 'Programs\editseasy\editseasy.exe'
if (-not (Test-Path $exe)) { Write-Output "Installed, but editseasy.exe was not found at $exe. Tell the user to open editseasy from the Start menu."; exit 1 }
Start-Process -FilePath $exe
Write-Output 'EDITSEASY DESKTOP READY'
Write-Output 'The editseasy app is open and has a desktop icon. On its first start it connects itself to the AI apps on this PC.'
Write-Output 'Tell the user: sign in in the browser tab the app opens, then drop a video into the app, or start a NEW chat here and say "edit my video with editseasy".'
