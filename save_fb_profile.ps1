param(
    [string]$ProfileDir = ".fb-profile",
    [string]$StartUrl = "https://www.facebook.com"
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ScriptDir

$RobotExe = Join-Path $ScriptDir ".venv\Scripts\robot.exe"
if (-not (Test-Path $RobotExe)) {
    throw "Virtual environment not found. Create it and install requirements.txt first (see README.md)."
}

$AbsProfile = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir $ProfileDir))
New-Item -ItemType Directory -Force -Path $AbsProfile | Out-Null
$AbsProfilePosix = $AbsProfile.Replace('\', '/')

$TempSuite = Join-Path $env:TEMP "amoz_fb_login_helper.robot"
@"
*** Settings ***
Library    Browser

*** Test Cases ***
Login Facebook And Save Persistent Profile
    Set Browser Timeout    30m
    New Persistent Context    userDataDir=${AbsProfilePosix}    browser=chromium    headless=False
    Go To    ${StartUrl}
    Log To Console    \n[INFO] Hay dang nhap tai khoan Facebook ca nhan trong trinh duyet vua mo.
    Log To Console    [INFO] Khi da dang nhap xong, quay lai terminal nhan ENTER de luu va dong trinh duyet: ${AbsProfilePosix}
    Evaluate    __import__('builtins').input('')
    Close Context
"@ | Set-Content -Path $TempSuite -Encoding UTF8

try {
    & $RobotExe --output NONE --log NONE --report NONE $TempSuite
} finally {
    Remove-Item $TempSuite -ErrorAction SilentlyContinue
}
