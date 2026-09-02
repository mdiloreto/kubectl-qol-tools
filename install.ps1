Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Ensure-Profile {
  if (-not (Test-Path $PROFILE)) {
    New-Item -Path $PROFILE -ItemType File -Force | Out-Null
  }
}

function Add-LineOnce($Line, $File) {
  if (-not (Select-String -Path $File -SimpleMatch $Line -Quiet)) {
    Add-Content -Path $File -Value $Line
  }
}

# Alias k=kubectl (persistent) + kubecolor proxy
Ensure-Profile
Add-LineOnce "# kubectl QoL" $PROFILE
Add-LineOnce "Set-Alias k kubectl" $PROFILE

# Install kubectx
if (Get-Command winget -ErrorAction SilentlyContinue) {
  winget install --id ahmetb.kubectx -e --silent
} else {
  Write-Host "[!] winget not found. Install winget or install kubectx manually."
}

# Install kubens
try {
  Invoke-Expression (Invoke-WebRequest -UseBasicParsing https://webi.ms/kubens).Content
} catch {
  Write-Host "[!] Could not install kubens via webi."
}

# Install kubecolor + make kubectl => kubecolor
if (Get-Command winget -ErrorAction SilentlyContinue) {
  winget install --id Kubecolor.kubecolor -e --silent
  Add-LineOnce "Set-Alias -Name kubectl -Value kubecolor" $PROFILE
} else {
  Write-Host "[!] winget not found. Install kubecolor manually."
}

# Install kind
if (Get-Command kind -ErrorAction SilentlyContinue) {
  Write-Host "[*] kind is already installed."
}
elseif (Get-Command winget -ErrorAction SilentlyContinue) {
  Write-Host "[*] Installing kind with winget..."
  winget install --id Kubernetes.kind -e --silent
}
else {
  Write-Host "[!] winget not found. Install kind manually from https://kind.sigs.k8s.io/docs/user/quick-start/#installing-on-windows"
}

# Install Krew (robust + idempotent)
function Ensure-UserPathContains([string]$Dir) {
  if ($env:PATH -notlike "*$Dir*") {
    [Environment]::SetEnvironmentVariable(
      "PATH",
      ($env:PATH.TrimEnd(';') + ";" + $Dir),
      "User"
    )
    $env:PATH = $env:PATH.TrimEnd(';') + ";" + $Dir
  }
}

function Install-Krew {
  if (kubectl krew version 2>$null) {
    Write-Host "[*] Krew already installed."
    return
  }

  Write-Host "[*] Installing Krew..."
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

  $tmp = New-Item -ItemType Directory -Path ([IO.Path]::Combine([IO.Path]::GetTempPath(),"krew")) -Force
  $zip = Join-Path $tmp.FullName "krew.zip"

  # Detect OS/Arch for asset name
  $arch = switch ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture) {
    "Arm64" { "arm64" }
    "X64"   { "amd64" }
    default { "amd64" }  # Fallback
  }

  $base = "https://github.com/kubernetes-sigs/krew/releases/latest/download"
  $asset = "krew-windows_$arch.zip"
  $primaryUrl = "$base/$asset"

  $downloaded = $false
  try {
    Invoke-WebRequest -UseBasicParsing -Uri $primaryUrl -OutFile $zip
    $downloaded = $true
  } catch {
    # Fallback to other arch if a 404 happened (some environments misreport arch)
    if ($arch -eq "amd64") { $fallbackArch = "arm64" } else { $fallbackArch = "amd64" }
    $fallbackUrl = "$base/krew-windows_$fallbackArch.zip"
    Write-Host "[!] Download failed for $asset. Trying $fallbackArch..."
    Invoke-WebRequest -UseBasicParsing -Uri $fallbackUrl -OutFile $zip
    $arch = $fallbackArch
    $downloaded = $true
  }

  if (-not $downloaded) { throw "Could not download Krew archive." }

  Expand-Archive $zip -DestinationPath $tmp.FullName -Force
  $exe = Join-Path $tmp.FullName ("krew-windows_{0}.exe" -f $arch)
  if (-not (Test-Path $exe)) {
    throw "Krew executable not found: $exe"
  }

  & $exe install krew
}

$krewBin = "$env:USERPROFILE\.krew\bin"
try {
  Install-Krew
  Ensure-UserPathContains $krewBin
} catch {
  Write-Host "[!] Failed to install Krew automatically: $($_.Exception.Message)"
}

# Install kubectl-ai via krew
try {
  kubectl krew update | Out-Null
  kubectl krew install ai
} catch {
  Write-Host "[!] kubectl-ai install failed. After krew works, run: kubectl krew install ai"
}

Write-Host "`n[✓] Done. Reload your profile now:"
Write-Host ". $PROFILE"
Write-Host "Then set your LLM API key (e.g. `$env:GEMINI_API_KEY='...')."
