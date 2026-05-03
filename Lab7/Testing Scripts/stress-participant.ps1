@"
..................  ................................
.............-*#%%%%%#*+-...... -===-...............
...........*%%#+=-  -     ...*%@%##*+=-..............
.........=##*=--+**#####**++- ..=**+++***+=.........
........*#***+*###*=- ... =+#*+ .. ++-  .... .......
.......*#*******= ..=#@@@@@@@@@@@*.. +%@@@@@@@@@#=..
.......#******=+%%@@@@@@@@%...=@@@@.@@@@@@@-..#@@@@.
......=#*****#-=@@@@@@@@@...=+.+@@@@#@@@@@...-. @@@=
.... +********#*- %@@@@@@...@@.*@@@@.@@@@@.. @.*@@@=
...+##**********+--=@@@@@@....*@@@@-.#@@@@@%*-@@@@@.
..*#************#*=-. *@@@@@@@@@@@...----+%@@@@@@+..
. %*************=+##*+- . -+#*=-..-%*-.-*+-.........
.+#******#******=   -==+=- .... +##**#*.. -- .......
.********-**++*##%#*+===--==+*###******%-.**####+...
.#****** ++ -----=+*##%%#####***********#******#% ..
.#********.#****++=----==+***###########*#***++=-+*.
.#*******+.+#-. -=+***++==---=================++++=.
.#*******#* =*=   -  -=++****+++++++++=-    =-......
.+#********#=-+*+- -=- .... ---      .+@%@@+. *+....
..+##*******#*=-+**= .-%%*-.. =+=====-.@@@@@@%.*#...
....*##*******#*=-=*#*++#@@@@* . -==-..@@@@@@@.=%...
......=###******#*+- -+++=--+**......*@@#*+--=## ...
........ +###******#*+- -=+++++*#**+==    -+*-......
........... +####*****#*+=----------=+**####*.......
...............-+*#######%%%%##**#%%%##*= ..........
...................  ------=-=====- ................
         kek ( ͡° ͜ʖ ͡°)

"@

# -----------------------------------------------------------------------------
# Student Stress Script (Windows PowerShell)
# -----------------------------------------------------------------------------
# You only need this file.
#
# 1) Open PowerShell in the folder where this file exists.
# 2) Run:
#      .\stress-participant.ps1
# 3) Enter:
#      - Username
#      - Password
#
# This script:
# - logs in once
# - sends repeated stress write requests in fixed ramp steps
# - prints only progress and final counts
# - does NOT create any log file
#
# Optional (for organizers/admin debugging only):
# - set DEVICE_ID_OVERRIDE to force a specific device id
#   Example: $env:DEVICE_ID_OVERRIDE="device-lab-01"; .\stress-participant.ps1
# -----------------------------------------------------------------------------

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$StepProfile = @(
  @{ DurationSec = 180; IntervalSec = 10.0 },
  @{ DurationSec = 180; IntervalSec = 5.0 },
  @{ DurationSec = 180; IntervalSec = 2.0 },
  @{ DurationSec = 180; IntervalSec = 1.0 },
  @{ DurationSec = 180; IntervalSec = 0.5 }
)
$TestId = "class-stress"
$BaseUrl = "http://117.198.99.29:8787"

function Get-NowMs {
  return [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
}

function Read-PlainPassword {
  $secure = Read-Host "Password" -AsSecureString
  $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  try {
    return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
  } finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
  }
}

$Username = Read-Host "Username"
$Password = Read-PlainPassword

if ([string]::IsNullOrWhiteSpace($Username) -or
    [string]::IsNullOrWhiteSpace($Password)) {
  Write-Error "Username and Password are required."
  exit 1
}

$Username = $Username.Trim()
$DeviceId = if (-not [string]::IsNullOrWhiteSpace($env:DEVICE_ID_OVERRIDE)) {
  $env:DEVICE_ID_OVERRIDE
} else {
  "student-$Username"
}

Write-Host "Logging in..."
$loginHeaders = @{
  "Content-Type" = "application/json"
  "x-device-id" = $DeviceId
}
$loginBody = @{
  username = $Username
  password = $Password
} | ConvertTo-Json -Compress

try {
  $login = Invoke-RestMethod -UseBasicParsing `
    -Method Post `
    -Uri "$BaseUrl/api/auth/login" `
    -Headers $loginHeaders `
    -Body $loginBody
} catch {
  $statusCode = 0
  $errorBody = ""

  if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
    $statusCode = [int]$_.Exception.Response.StatusCode.value__
    try {
      $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
      $errorBody = $reader.ReadToEnd()
    } catch {
      $errorBody = ""
    }
  }

  if ($statusCode -eq 0) {
    Write-Error "Could not reach server. Check URL/network and try again."
    exit 1
  }

  if ($statusCode -eq 403 -and $errorBody -like "*SSO device mismatch*") {
    Write-Error "Login blocked: this username is already bound to another device."
    Write-Error "Ask the organizer to reset device binding for username '$Username' via admin API."
    Write-Error "Then run this script again with the same username/password."
    exit 1
  }

  if ([string]::IsNullOrWhiteSpace($errorBody)) {
    Write-Error "Login failed ($statusCode)."
  } else {
    Write-Error "Login failed ($statusCode): $errorBody"
  }
  exit 1
}

$Token = [string]$login.token
if ([string]::IsNullOrWhiteSpace($Token)) {
  Write-Error "Login response did not contain a token."
  exit 1
}

Write-Host "Login successful."
Write-Host "Starting stress run. This will take about 15 minutes."
Write-Host "Ramp profile: 180:10,180:5,180:2,180:1,180:0.5"

$requestHeaders = @{
  "Content-Type" = "application/json"
  "Authorization" = "Bearer $Token"
}

$requestIndex = 0
$totalOk = 0
$totalFail = 0
$stepNumber = 0

foreach ($step in $StepProfile) {
  $stepNumber += 1
  $duration = [int]$step.DurationSec
  $interval = [double]$step.IntervalSec
  $stepLabel = "step-$stepNumber-every-$interval" + "s"
  $stepEnd = (Get-Date).AddSeconds($duration)
  $stepOk = 0
  $stepFail = 0

  Write-Host "Starting $stepLabel..."

  while ((Get-Date) -lt $stepEnd) {
    $requestIndex += 1
    $nowMs = Get-NowMs
    $clientRunId = "$Username-$stepNumber-$requestIndex-$nowMs"
    if ($clientRunId.Length -gt 120) {
      $clientRunId = $clientRunId.Substring(0, 120)
    }

    $body = @{
      mode = "survival"
      clientRunId = $clientRunId
      events = @(
        @{ type = "READ"; outcome = "COMPLETED"; ts = $nowMs },
        @{ type = "WRITE"; outcome = "COMPLETED"; ts = ($nowMs + 25) },
        @{ type = "SEARCH"; outcome = "COMPLETED"; ts = ($nowMs + 50) }
      )
      metadata = @{
        testId = $TestId
        stepLabel = $stepLabel
        deviceIdHint = $DeviceId
      }
    } | ConvertTo-Json -Compress -Depth 8

    $httpCode = 0
    try {
      $response = Invoke-WebRequest -UseBasicParsing `
        -Method Post `
        -Uri "$BaseUrl/api/stress/transaction" `
        -Headers $requestHeaders `
        -Body $body `
        -TimeoutSec 20
      $httpCode = [int]$response.StatusCode
    } catch {
      if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
        $httpCode = [int]$_.Exception.Response.StatusCode.value__
      } else {
        $httpCode = 0
      }
    }

    if ($httpCode -ge 200 -and $httpCode -le 299) {
      $stepOk += 1
      $totalOk += 1
    } else {
      $stepFail += 1
      $totalFail += 1
    }

    if ($interval -gt 0) {
      Start-Sleep -Milliseconds ([int]($interval * 1000))
    }
  }

  Write-Host "Completed $stepLabel`: ok=$stepOk, failed=$stepFail"
}

Write-Host "Stress run complete."
Write-Host "Total requests: $($totalOk + $totalFail)"
Write-Host "Success: $totalOk"
Write-Host "Failed: $totalFail"
