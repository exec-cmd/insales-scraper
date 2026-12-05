$ErrorActionPreference = 'Stop'

$Repo = 'exec-cmd/insales-scraper'
$PkgName = 'insales-scraper'
$BinName = 'inscrap'
$GitUrl = "git+https://github.com/$Repo.git"
$ApiUrl = "https://api.github.com/repos/$Repo/releases/latest"

$IsInteractive = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected

function Read-Choice {
    param(
        [string]$Prompt,
        [string]$Default
    )
    if ($IsInteractive) {
        $reply = Read-Host -Prompt $Prompt
        if ([string]::IsNullOrWhiteSpace($reply)) { return $Default }
        return $reply.Trim()
    }
    return $Default
}

function Find-Uv {
    $cmd = Get-Command uv -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidates = @(
        (Join-Path $env:USERPROFILE '.local\bin\uv.exe'),
        (Join-Path $env:USERPROFILE '.cargo\bin\uv.exe')
    )
    foreach ($path in $candidates) {
        if (Test-Path $path) { return $path }
    }
    return $null
}

function Get-LatestWheelUrl {
    try {
        $headers = @{ 'User-Agent' = "$PkgName-installer" }
        $release = Invoke-RestMethod -Uri $ApiUrl -Headers $headers -UseBasicParsing
        $wheel = $release.assets | Where-Object { $_.name -like '*.whl' } | Select-Object -First 1
        if ($wheel) { return $wheel.browser_download_url }
    } catch {
        return $null
    }
    return $null
}

Write-Host "=== Installing $PkgName ($BinName) ==="

$UvBin = Find-Uv
if (-not $UvBin) {
    Write-Host "uv is required to install $PkgName as an isolated CLI tool."
    $installUv = Read-Choice -Prompt 'Install uv now from https://astral.sh/uv/install.ps1? [Y/n]' -Default 'y'
    if ($installUv -match '^(y|yes)$') {
        Invoke-RestMethod 'https://astral.sh/uv/install.ps1' | Invoke-Expression
        $UvBin = Find-Uv
        if (-not $UvBin) {
            throw 'uv was installed, but could not be found in PATH or ~/.local/bin.'
        }
    } else {
        throw 'Aborted. Install uv first (https://docs.astral.sh/uv/) and re-run this script.'
    }
}

Write-Host ''
Write-Host 'Choose installation source:'
Write-Host '  1) Latest release wheel from GitHub Releases (recommended)'
Write-Host '  2) Latest main branch from GitHub'
$choice = Read-Choice -Prompt 'Selection [1]' -Default '1'

switch ($choice) {
    '1' {
        Write-Host "Checking latest release for $Repo..."
        $Target = Get-LatestWheelUrl
        if (-not $Target) {
            Write-Host "No wheel found in latest release; falling back to $GitUrl"
            $Target = $GitUrl
        }
    }
    '2' {
        $Target = $GitUrl
    }
    default {
        throw "Invalid selection: $choice"
    }
}

Write-Host "Installing via: $UvBin tool install --force $Target"
& $UvBin tool install --force $Target
if ($LASTEXITCODE -ne 0) {
    throw "uv tool install failed with exit code $LASTEXITCODE"
}

$ToolBinDir = (& $UvBin tool dir --bin 2>$null)
if ([string]::IsNullOrWhiteSpace($ToolBinDir)) {
    $ToolBinDir = Join-Path $env:USERPROFILE '.local\bin'
} else {
    $ToolBinDir = $ToolBinDir.Trim()
}

$UserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$PathEntries = @()
if ($UserPath) {
    $PathEntries = $UserPath -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
}
if ($PathEntries -notcontains $ToolBinDir) {
    $NewPath = if ($UserPath) { "$UserPath;$ToolBinDir" } else { $ToolBinDir }
    [Environment]::SetEnvironmentVariable('Path', $NewPath, 'User')
    if (($env:Path -split ';') -notcontains $ToolBinDir) {
        $env:Path = "$env:Path;$ToolBinDir"
    }
    Write-Host "Added $ToolBinDir to your User PATH."
}

Write-Host ''
Write-Host "Done! $BinName has been installed."
Write-Host 'Next steps:'
Write-Host "  $BinName --help"
Write-Host "  $BinName run https://shop.example.com -o products.xlsx"
