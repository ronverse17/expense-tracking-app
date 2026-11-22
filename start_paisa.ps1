$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$url = "http://127.0.0.1:8765"
$healthUrl = "$url/api/categories"
$serverProcess = $null
$dataPath = Join-Path $projectRoot "data"
$stdoutLog = Join-Path $dataPath "server.stdout.log"
$stderrLog = Join-Path $dataPath "server.stderr.log"
$launcherLog = Join-Path $dataPath "launcher.log"

if (-not (Test-Path $dataPath)) {
    New-Item -ItemType Directory -Path $dataPath -Force | Out-Null
}

function Write-PaisaLauncherLog($message) {
    Add-Content -LiteralPath $launcherLog -Value "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $message"
}

function Test-PaisaServer {
    try {
        $response = Invoke-WebRequest -Uri $healthUrl -TimeoutSec 2 -UseBasicParsing
        return $response.StatusCode -eq 200 -and $response.Content.TrimStart().StartsWith("[")
    } catch {
        return $false
    }
}

if (-not (Test-PaisaServer)) {
    function Test-PaisaPythonRuntime($executable, $prefixArguments) {
        $previousErrorActionPreference = $ErrorActionPreference
        $hasNativePreference = Test-Path Variable:PSNativeCommandUseErrorActionPreference
        if ($hasNativePreference) {
            $previousNativePreference = $PSNativeCommandUseErrorActionPreference
        }

        try {
            # A missing Python runtime can write to stderr. Treat that as a failed
            # candidate so the launcher can continue to the next Python command.
            $ErrorActionPreference = "Continue"
            if ($hasNativePreference) {
                $PSNativeCommandUseErrorActionPreference = $false
            }
            & $executable @prefixArguments -c "import sys; raise SystemExit(sys.version_info < (3, 11))" *> $null
            return $LASTEXITCODE -eq 0
        } catch {
            return $false
        } finally {
            $ErrorActionPreference = $previousErrorActionPreference
            if ($hasNativePreference) {
                $PSNativeCommandUseErrorActionPreference = $previousNativePreference
            }
        }
    }

    # Prefer the same `python` command commonly used from Command Prompt, then
    # fall back to the Windows Python launcher and its default Python 3 runtime.
    $pythonLauncher = Get-Command python -ErrorAction SilentlyContinue
    if ($pythonLauncher -and (Test-PaisaPythonRuntime $pythonLauncher.Source @())) {
        $serverExecutable = $pythonLauncher.Source
        $windowlessPython = Join-Path (Split-Path -Parent $serverExecutable) "pythonw.exe"
        if (Test-Path $windowlessPython) {
            $serverExecutable = $windowlessPython
        }
        $serverProcess = Start-Process -FilePath $serverExecutable -ArgumentList "server.py" -WorkingDirectory $projectRoot -WindowStyle Hidden -RedirectStandardOutput $stdoutLog -RedirectStandardError $stderrLog -PassThru
    }

    if (-not $serverProcess) {
        $pyLauncher = Get-Command py -ErrorAction SilentlyContinue
        if ($pyLauncher -and (Test-PaisaPythonRuntime $pyLauncher.Source @("-3"))) {
            $serverExecutable = $pyLauncher.Source
            $windowlessPy = Get-Command pyw -ErrorAction SilentlyContinue
            if ($windowlessPy) {
                $serverExecutable = $windowlessPy.Source
            }
            $serverProcess = Start-Process -FilePath $serverExecutable -ArgumentList @("-3", "server.py") -WorkingDirectory $projectRoot -WindowStyle Hidden -RedirectStandardOutput $stdoutLog -RedirectStandardError $stderrLog -PassThru
        }
    }

    if (-not $serverProcess) {
        Write-PaisaLauncherLog "Startup failed: Python 3.11 or newer was not found."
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
        Write-PaisaLauncherLog "Startup failed: the server did not become ready. See server.stderr.log for details."
        exit 1
    }
}

Start-Process $url
