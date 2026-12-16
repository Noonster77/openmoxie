param(
    [ValidateRange(0, 600)]
    [int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host 'Docker was not found. Install Docker Desktop, then run the launcher again.'
    exit 1
}

# Desktop can expose the CLI before its engine is ready after an update.
# Bound each probe as well as the overall wait so a stuck CLI cannot hang setup.
$deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
$announced = $false
do {
    $probe = New-Object System.Diagnostics.Process
    $probe.StartInfo.FileName = (Get-Command docker).Source
    $probe.StartInfo.Arguments = 'info --format {{.ServerVersion}}'
    $probe.StartInfo.UseShellExecute = $false
    $probe.StartInfo.CreateNoWindow = $true
    $probe.StartInfo.RedirectStandardOutput = $true
    $probe.StartInfo.RedirectStandardError = $true
    try {
        $null = $probe.Start()
        if ($probe.WaitForExit(5000)) {
            if ($probe.ExitCode -eq 0) {
                Write-Host 'Docker engine is ready.'
                exit 0
            }
        } else {
            $probe.Kill()
            $probe.WaitForExit()
        }
    } finally {
        $probe.Dispose()
    }
    if (-not $announced) {
        Write-Host 'Waiting for Docker. Open Docker Desktop if it is not already running.'
        $announced = $true
    }
    if ([DateTime]::UtcNow -ge $deadline) { break }
    Start-Sleep -Seconds 2
} while ([DateTime]::UtcNow -lt $deadline)

Write-Host 'Docker engine did not become ready. Open Docker Desktop and check its engine status, then retry.'
Write-Host 'Your OpenMoxie data has been left in local/work.'
exit 1
