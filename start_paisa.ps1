$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$url = "http://127.0.0.1:8765"
$healthUrl = "$url/api/categories"
$serverProcess = $null

function Test-PaisaServer {
    try {
        $response = Invoke-WebRequest -Uri $healthUrl -TimeoutSec 2 -UseBasicParsing
        return $response.StatusCode -eq 200 -and $response.Content.TrimStart().StartsWith("[")
    } catch {
        return $false
    }
}

if (-not (Test-PaisaServer)) {
    $pyLauncher = Get-Command py -ErrorAction SilentlyContinue
    if ($pyLauncher) {
        & $pyLauncher.Source -3.11 --version *> $null
        if ($LASTEXITCODE -eq 0) {
            $serverProcess = Start-Process -FilePath $pyLauncher.Source -ArgumentList @("-3.11", "server.py") -WorkingDirectory $projectRoot -WindowStyle Minimized -PassThru
        }
    }

    if (-not $serverProcess) {
        $pythonLauncher = Get-Command python -ErrorAction SilentlyContinue
        if ($pythonLauncher) {
            & $pythonLauncher.Source -c "import sys; raise SystemExit(sys.version_info < (3, 11))" *> $null
            if ($LASTEXITCODE -eq 0) {
                $serverProcess = Start-Process -FilePath $pythonLauncher.Source -ArgumentList "server.py" -WorkingDirectory $projectRoot -WindowStyle Minimized -PassThru
            }
        }
    }

    if (-not $serverProcess) {
        Write-Host "Python 3.11 or newer is required to run Paisa." -ForegroundColor Red
        Write-Host "Install Python, then try again."
        exit 1
    }

    $ready = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        if (Test-PaisaServer) {
            $ready = $true
            break
        }
        if ($serverProcess.HasExited) { break }
        Start-Sleep -Seconds 1
    }

    if (-not $ready) {
        Write-Host "Paisa did not start successfully. Check the minimized server window for details." -ForegroundColor Red
        exit 1
    }
}

Start-Process $url
Write-Host "Paisa opened in your browser. Its server will stop automatically after the last Paisa tab closes."
