# 1. Check for Admin Privileges
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "Please run this script as Administrator."
    return
}

# Helper function to refresh Path variable in the current session
function Refresh-Env {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
    Write-Host "==> Environment variables refreshed." -ForegroundColor Gray
}

# 2. Ensure WinGet is installed
if (!(Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "====> WinGet not found. Installing latest release..." -ForegroundColor Cyan
    $wingetUrl = "https://api.github.com/repos/microsoft/winget-cli/releases/latest"
    $downloadUrl = (Invoke-RestMethod -Uri $wingetUrl).assets | 
                   Where-Object { $_.browser_download_url -match '.msixbundle' } | 
                   Select-Object -ExpandProperty browser_download_url
    
    Invoke-WebRequest -Uri $downloadUrl -OutFile "Setup.msixbundle" -UseBasicParsing
    Add-AppxPackage -Path "Setup.msixbundle"
    Remove-Item "Setup.msixbundle"
    Refresh-Env
}

# 3. Enable WSL & Virtual Machine Platform (Modern Method)
Write-Host "====> Configuring WSL and Virtualization..." -ForegroundColor Cyan
wsl --install --no-distribution

# 4. Install Chocolatey
if (!(Get-Command choco -ErrorAction SilentlyContinue)) {
    Write-Host "====> Installing Chocolatey..." -ForegroundColor Cyan
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
    Refresh-Env
}

# 5. Install Scoop
if (!(Get-Command scoop -ErrorAction SilentlyContinue)) {
    Write-Host "====> Installing Scoop..." -ForegroundColor Cyan
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
    $env:SCOOP = "$env:USERPROFILE\scoop"
    [Environment]::SetEnvironmentVariable('SCOOP', $env:SCOOP, 'User')
    Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
    Refresh-Env
}

# 6. Install Applications
$wingetApps = @(
    "Microsoft.VisualStudio.Community",
    "Microsoft.VisualStudioCode",
    "Microsoft.DotNet.SDK.10",
    "Microsoft.DotNet.Framework.DeveloperPack_4 -v 4.6.2",
    "Microsoft.DotNet.Framework.DeveloperPack_4 -v 4.7.2",
    "Microsoft.DotNet.Framework.DeveloperPack_4",
    "astral-sh.uv",
    "Microsoft.PowerToys",
    "Docker.DockerDesktop"
)
$chocoApps = @("vscredist140","llvm","nodejs --version=`"24.14.1`"", "git", "curl", "powershell-core", "microsoft-windows-terminal","ffmpeg","k-litecodecpackfull","audacity","obs-studio","7zip","libreoffice-fresh")
$scoopApps = @("luajit", "luarocks", "fd", "ripgrep", "neovim")

# --- INSTALLATION PHASE ---

Write-Host "====> Installing WinGet apps..." -ForegroundColor Cyan
foreach ($app in $wingetApps) {
    # --accept-source-agreements prevents the one-time prompt for the MS Store source
    winget install --id $app --silent --accept-package-agreements --accept-source-agreements
}

Write-Host "====> Installing Choco apps..." -ForegroundColor Cyan
foreach ($app in $chocoApps) {
    choco install $app -y --no-progress
}

Write-Host "====> Installing Scoop apps..." -ForegroundColor Cyan
scoop install $scoopApps

# --- FINISH ---
Write-Host "`n[DONE] System configured successfully." -ForegroundColor Green
Write-Host "[!] MANDATORY REBOOT REQUIRED to finalize WSL and system features." -ForegroundColor Yellow
$confirm = Read-Host "Reboot now? (Y/N)"
if ($confirm -eq "Y") { Restart-Computer }
