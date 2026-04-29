param(
    [string]$TaskPrefix = "DailyWorkJournal"
)

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot

$userId = if ($env:USERDOMAIN) {
    "$($env:USERDOMAIN)\$($env:USERNAME)"
} else {
    $env:USERNAME
}

$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -MultipleInstances IgnoreNew

$principal = New-ScheduledTaskPrincipal `
    -UserId $userId `
    -LogonType Interactive `
    -RunLevel Highest

$tasks = @(
    @{
        Name = "$TaskPrefix-Startup"
        Script = (Join-Path $PSScriptRoot "run_startup.bat")
        Trigger = (New-ScheduledTaskTrigger -AtStartup)
    },
    @{
        Name = "$TaskPrefix-Morning"
        Script = (Join-Path $PSScriptRoot "run_morning.bat")
        Trigger = (New-ScheduledTaskTrigger -Daily -At 09:30)
    },
    @{
        Name = "$TaskPrefix-Noon"
        Script = (Join-Path $PSScriptRoot "run_noon.bat")
        Trigger = (New-ScheduledTaskTrigger -Daily -At 12:00)
    },
    @{
        Name = "$TaskPrefix-Evening"
        Script = (Join-Path $PSScriptRoot "run_evening.bat")
        Trigger = (New-ScheduledTaskTrigger -Daily -At 17:00)
    },
    @{
        Name = "$TaskPrefix-Night"
        Script = (Join-Path $PSScriptRoot "run_night.bat")
        Trigger = (New-ScheduledTaskTrigger -Daily -At 21:00)
    }
)

foreach ($task in $tasks) {
    if (-not (Test-Path $task.Script)) {
        throw "Run script not found: $($task.Script)"
    }

    $action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument "/c `"$($task.Script)`""

    Register-ScheduledTask `
        -TaskName $task.Name `
        -Action $action `
        -Trigger $task.Trigger `
        -Settings $settings `
        -Principal $principal `
        -Force | Out-Null

    Write-Host "Registered task: $($task.Name)"
}

Write-Host "Task registration complete."
Write-Host "Project root: $projectRoot"
