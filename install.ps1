$ErrorActionPreference = "Stop"

function Show-CatHeader {
    Clear-Host
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $b64 = "ICDilbF844CBICAgICAgIG1lb3cuCijLmsuOIOOAgjcgICAgIC8KIHzjgIHLnOOAtSAgICAgICAgICAKIOOBmOOBl8uNLCnjg44="
    $cat = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64))
    Write-Host ""
    Write-Host $cat -ForegroundColor Magenta
    Write-Host ""
    Write-Host " Universal SCRCPY Manager" -ForegroundColor Cyan
    Write-Host ""
}

function Invoke-FastDownload {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Uri,
        [Parameter(Mandatory=$true)]
        [string]$OutFile
    )
    
    try {
        $request = [System.Net.WebRequest]::Create($Uri)
        $response = $request.GetResponse()
        $totalLength = $response.ContentLength
        $responseStream = $response.GetResponseStream()
        $targetStream = [System.IO.File]::Create($OutFile)
        $buffer = New-Object byte[] 262144
        $count = 0
        $downloaded = 0
        $lastPercent = -1
        
        do {
            $count = $responseStream.Read($buffer, 0, $buffer.Length)
            if ($count -gt 0) {
                $targetStream.Write($buffer, 0, $count)
                $downloaded += $count
                if ($totalLength -gt 0) {
                    $percent = [math]::Floor(($downloaded / $totalLength) * 100)
                    if ($percent -ne $lastPercent) {
                        Write-Progress -Activity "Downloading SCRCPY" -Status "$percent% Complete" -PercentComplete $percent -Id 1
                        $lastPercent = $percent
                    }
                }
            }
        } while ($count -gt 0)
        
        Write-Progress -Activity "Downloading SCRCPY" -Completed -Id 1
    } finally {
        if ($targetStream) { $targetStream.Dispose() }
        if ($responseStream) { $responseStream.Dispose() }
        if ($response) { $response.Dispose() }
    }
}

function Install-Scrcpy {
    $installDir = Join-Path $HOME ".scrcpy"
    
    if ($IsMacOS) {
        Write-Host " [*] Installing scrcpy via Homebrew..." -ForegroundColor Yellow
        bash -c "brew install scrcpy"
        Write-Host " [v] Successfully installed SCRCPY!" -ForegroundColor Green
        return
    } elseif ($IsLinux) {
        Write-Host " [*] Installing scrcpy via APT..." -ForegroundColor Yellow
        bash -c "sudo apt-get update && sudo apt-get install -y scrcpy"
        Write-Host " [v] Successfully installed SCRCPY!" -ForegroundColor Green
        return
    } else {
        $url = "https://github.com/Genymobile/scrcpy/releases/download/v2.4/scrcpy-win64-v2.4.zip"
        $expectedHash = "9dc56f21bfa455352ec0c58b40feaf2fb02d67372910a4235e298ece286ff3a9"
        try {
            $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/Genymobile/scrcpy/releases/latest" -Headers @{ "User-Agent" = "scrcpy-installer" } -UseBasicParsing -TimeoutSec 10
            $winAsset = $rel.assets | Where-Object { $_.name -match '^scrcpy-win64-v.*\.zip$' } | Select-Object -First 1
            if ($winAsset) {
                $url = $winAsset.browser_download_url
                $expectedHash = $null
                $sumsAsset = $rel.assets | Where-Object { $_.name -eq "SHA256SUMS.txt" } | Select-Object -First 1
                if ($sumsAsset) {
                    $sumsText = Invoke-RestMethod -Uri $sumsAsset.browser_download_url -UseBasicParsing -TimeoutSec 10
                    foreach ($line in ($sumsText -split "`n")) {
                        if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+)$' -and $Matches[2].Trim() -eq $winAsset.name) {
                            $expectedHash = $Matches[1].ToUpperInvariant()
                            break
                        }
                    }
                }
            }
        } catch {}
    }
    
    $zipPath = Join-Path $HOME "scrcpy.zip"

    Write-Host " [*] Preparing installation directory..." -ForegroundColor Yellow
    if (Test-Path $installDir) { Remove-Item -Path $installDir -Recurse -Force }
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null

    Write-Host " [*] Downloading SCRCPY from GitHub..." -ForegroundColor Yellow
    Invoke-FastDownload -Uri $url -OutFile $zipPath

    if ($expectedHash) {
        Write-Host " [*] Verifying file integrity..." -ForegroundColor Yellow
        $actualHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash
        if ($actualHash -ne $expectedHash) {
            Write-Host " [x] Error: Checksum verification failed!" -ForegroundColor Red
            Remove-Item -Path $zipPath -Force
            exit 1
        }
    }

    Write-Host " [*] Extracting files..." -ForegroundColor Yellow
    try { Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue } catch {}

    $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    $resolvedInstallDir = [System.IO.Path]::GetFullPath($installDir)
    $normalizedInstallDir = $resolvedInstallDir
    if (-not $normalizedInstallDir.EndsWith([System.IO.Path]::DirectorySeparatorChar)) {
        $normalizedInstallDir += [System.IO.Path]::DirectorySeparatorChar
    }

    foreach ($entry in $zip.Entries) {
        $destinationPath = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($resolvedInstallDir, $entry.FullName))
        if ($destinationPath.StartsWith($normalizedInstallDir, [System.StringComparison]::OrdinalIgnoreCase)) {
            $dir = [System.IO.Path]::GetDirectoryName($destinationPath)
            if (-not (Test-Path $dir)) {
                New-Item -ItemType Directory -Path $dir -Force | Out-Null
            }
            if ($entry.Name -ne "") {
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $destinationPath, $true)
            }
        } else {
            Write-Warning "Skipping Zip Slip attempt: $($entry.FullName)"
        }
    }
    $zip.Dispose()

    Write-Host " [*] Cleaning up..." -ForegroundColor Yellow
    Remove-Item -Path $zipPath -Force

    $exe = Get-ChildItem -Path $installDir -Recurse -Filter "scrcpy.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    $binDir = if ($exe) { $exe.DirectoryName } else { $installDir }

    Write-Host " [*] Adding to system PATH..." -ForegroundColor Yellow
    $userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    if ($userPath -notmatch [regex]::Escape($binDir)) {
        [Environment]::SetEnvironmentVariable("PATH", "$userPath;$binDir", "User")
    }

    Write-Host " [v] Successfully installed SCRCPY!" -ForegroundColor Green
    Write-Host "     Please restart your terminal to use 'scrcpy'." -ForegroundColor Gray
}

function Uninstall-Scrcpy {
    if ($IsMacOS) {
        Write-Host " [*] Uninstalling scrcpy via Homebrew..." -ForegroundColor Yellow
        bash -c "brew uninstall scrcpy"
        return
    } elseif ($IsLinux) {
        Write-Host " [*] Uninstalling scrcpy via APT..." -ForegroundColor Yellow
        bash -c "sudo apt-get remove -y scrcpy"
        return
    }

    $installDir = Join-Path $HOME ".scrcpy"

    Write-Host " [*] Removing SCRCPY files..." -ForegroundColor Yellow
    if (Test-Path $installDir) { Remove-Item -Path $installDir -Recurse -Force }

    Write-Host " [*] Removing from system PATH..." -ForegroundColor Yellow
    $userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    if ($userPath) {
        $newPath = (($userPath -split ';').Where({ $_ -notlike "$installDir*" -and $_ -ne "" })) -join ';'
        [Environment]::SetEnvironmentVariable("PATH", $newPath, "User")
    }

    Write-Host " [v] Successfully uninstalled SCRCPY!" -ForegroundColor Green
}

Show-CatHeader

Write-Host " 1. Install SCRCPY" -ForegroundColor White
Write-Host " 2. Uninstall SCRCPY" -ForegroundColor White
Write-Host ""
$choice = Read-Host " Select an option (1/2)"

Write-Host ""
if ($choice -eq '1') {
    Install-Scrcpy
} elseif ($choice -eq '2') {
    Uninstall-Scrcpy
} else {
    Write-Host " [x] Invalid option selected." -ForegroundColor Red
}
