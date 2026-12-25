param(
    [ValidateSet("local", "prod")]
    [string]$Env = "local",
    [string]$Suite = "tests",
    [string]$ConfigFile = "",
    [string]$WebsiteUrl = "",
    [switch]$Parallel,
    [switch]$Headless
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ScriptDir

$RobotExe = Join-Path $ScriptDir ".venv\Scripts\robot.exe"
if (-not (Test-Path $RobotExe)) {
    throw "Virtual environment not found. Create it and install requirements.txt first (see README.md)."
}

if ([string]::IsNullOrWhiteSpace($ConfigFile)) {
    $Candidate = "config/env.$Env.yaml"
    if (Test-Path $Candidate) {
        $ConfigFile = $Candidate
    } elseif (Test-Path "config/env.yaml") {
        $ConfigFile = "config/env.yaml"
    } else {
        throw "Config file '$Candidate' not found. Copy config/env.$Env.example.yaml to $Candidate and fill in your URLs/credentials."
    }
} elseif (-not (Test-Path $ConfigFile)) {
    throw "Config file '$ConfigFile' not found."
}

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BaseOutputDir = Join-Path $ScriptDir "results\$Timestamp"
$BaseVideoDir = Join-Path $ScriptDir "videos\$Timestamp"

New-Item -ItemType Directory -Force -Path $BaseOutputDir | Out-Null
New-Item -ItemType Directory -Force -Path $BaseVideoDir | Out-Null

function Build-RobotArgs {
    param(
        [string]$TargetSuite,
        [string]$OutDir,
        [string]$VidDir
    )
    $ArgsList = @(
        "--outputdir", $OutDir,
        "--variablefile", $ConfigFile,
        "--variable", "VIDEO_DIR:$VidDir"
    )
    if ($Headless) {
        $ArgsList += @("--variable", "HEADLESS_OVERRIDE:True")
    }
    if (-not [string]::IsNullOrWhiteSpace($WebsiteUrl)) {
        $ArgsList += @("--variable", "WEBSITE_URL_OVERRIDE:$WebsiteUrl")
    }
    $ArgsList += $TargetSuite
    return $ArgsList
}

if ($Parallel) {
    if ($Env -eq "local") {
        Write-Warning "Local mode typically shares port 3003 for one website at a time. Consider running suites sequentially without -Parallel."
    }

    $SuiteFiles = @()
    if (Test-Path $Suite -PathType Container) {
        $SuiteFiles = Get-ChildItem -Path $Suite -Filter "*.robot" | Sort-Object Name | ForEach-Object { $_.FullName }
    } else {
        $SuiteFiles = $Suite -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
    }

    if ($SuiteFiles.Count -lt 2) {
        Write-Warning "Fewer than 2 suites resolved for -Parallel; running normally."
    } else {
        Write-Host "Running $($SuiteFiles.Count) Robot Framework suites in PARALLEL..." -ForegroundColor Cyan
        Write-Host "  Env:    $Env"
        Write-Host "  Config: $ConfigFile"
        Write-Host "  Videos: $BaseVideoDir"
        Write-Host "  Logs:   $BaseOutputDir"

        $Jobs = @()
        foreach ($SuitePath in $SuiteFiles) {
            $SuiteName = [System.IO.Path]::GetFileNameWithoutExtension($SuitePath)
            $SuiteOut = Join-Path $BaseOutputDir $SuiteName
            $SuiteVid = Join-Path $BaseVideoDir $SuiteName
            New-Item -ItemType Directory -Force -Path $SuiteOut | Out-Null
            New-Item -ItemType Directory -Force -Path $SuiteVid | Out-Null

            $SuiteArgs = Build-RobotArgs -TargetSuite $SuitePath -OutDir $SuiteOut -VidDir $SuiteVid
            $StdOutLog = Join-Path $SuiteOut "stdout.log"
            $StdErrLog = Join-Path $SuiteOut "stderr.log"

            Write-Host "  -> Starting $SuiteName" -ForegroundColor Yellow
            $Proc = Start-Process -FilePath $RobotExe -ArgumentList $SuiteArgs -NoNewWindow -PassThru -RedirectStandardOutput $StdOutLog -RedirectStandardError $StdErrLog
            $Jobs += [PSCustomObject]@{
                Name = $SuiteName
                Process = $Proc
                OutDir = $SuiteOut
                VidDir = $SuiteVid
            }
        }

        $Failed = $false
        foreach ($Job in $Jobs) {
            $Job.Process.WaitForExit()
            $Code = $Job.Process.ExitCode
            if ($Code -eq 0) {
                Write-Host "  [PASS] $($Job.Name) -> $($Job.OutDir)\report.html" -ForegroundColor Green
            } else {
                Write-Host "  [FAIL] $($Job.Name) (exit $Code) -> $($Job.OutDir)\report.html" -ForegroundColor Red
                $Failed = $true
            }
        }

        if ($Failed) { exit 1 }
        exit 0
    }
}

$RobotArgs = Build-RobotArgs -TargetSuite $Suite -OutDir $BaseOutputDir -VidDir $BaseVideoDir

Write-Host "Running Robot Framework demo..." -ForegroundColor Cyan
Write-Host "  Env:    $Env"
Write-Host "  Suite:  $Suite"
Write-Host "  Config: $ConfigFile"
Write-Host "  Video:  $BaseVideoDir"
Write-Host "  Report: $BaseOutputDir\report.html"

& $RobotExe @RobotArgs
exit $LASTEXITCODE
