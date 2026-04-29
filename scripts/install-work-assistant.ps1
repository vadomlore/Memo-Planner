$ErrorActionPreference = 'Stop'

param(
    [string]$ConfigPath = '',
    [switch]$Overwrite
)

$packageRoot = Split-Path -Path $PSScriptRoot -Parent
$githubRoot = Join-Path $packageRoot '.github'
$templatesRoot = Join-Path $packageRoot 'templates'
$scriptRoot = Join-Path $packageRoot 'scripts'
$toolsRoot = Join-Path $packageRoot 'tools'

function New-DirectoryIfMissing {
    param([string]$Path)

    if (-not (Test-Path -Path $Path)) {
        New-Item -ItemType Directory -Force -Path $Path | Out-Null
    }
}

function Copy-IfNeeded {
    param(
        [string]$Source,
        [string]$Destination,
        [switch]$Force
    )

    if (-not (Test-Path -Path $Source)) {
        throw "Source file not found: $Source"
    }

    if ((Test-Path -Path $Destination) -and -not $Force) {
        Write-Host "Skip existing: $Destination"
        return
    }

    Copy-Item -Path $Source -Destination $Destination -Force
    Write-Host "Copied: $Destination"
}

  function Copy-DirectoryIfNeeded {
    param(
      [string]$Source,
      [string]$Destination,
      [switch]$Force
    )

    if (-not (Test-Path -Path $Source)) {
      throw "Source directory not found: $Source"
    }

    if ((Test-Path -Path $Destination) -and -not $Force) {
      Write-Host "Skip existing: $Destination"
      return
    }

    if (Test-Path -Path $Destination) {
      Remove-Item -Recurse -Force $Destination
    }

    Copy-Item -Path $Source -Destination $Destination -Recurse -Force
    Write-Host "Copied directory: $Destination"
  }

function New-HookJson {
    param(
        [string]$ArchiveScriptPath,
        [string]$DebugScriptPath,
    [bool]$IncludeDebugHook,
    [string]$ArchiveRootDir
    )

    $archivePath = $ArchiveScriptPath.Replace('\', '\\')
    $debugPath = $DebugScriptPath.Replace('\', '\\')
  $archiveRoot = $ArchiveRootDir.Replace('\', '\\')

    if ($IncludeDebugHook) {
        return @"
{
  "hooks": {
    "SessionStart": [
      {
        "type": "command",
        "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $debugPath -ArchiveRootDir \"$archiveRoot\"",
        "timeout": 10
      }
    ],
    "UserPromptSubmit": [
      {
        "type": "command",
        "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $debugPath -ArchiveRootDir \"$archiveRoot\"",
        "timeout": 10
      },
      {
        "type": "command",
        "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $archivePath -ArchiveRootDir \"$archiveRoot\"",
        "timeout": 10
      }
    ]
  }
}
"@
    }

    return @"
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "type": "command",
        "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $archivePath -ArchiveRootDir \"$archiveRoot\"",
        "timeout": 10
      }
    ]
  }
}
"@
}

$settings = @{
    includeDebugHook = $false
  archiveRootDir = (Join-Path $env:USERPROFILE '.memo-planner\chat-log')
    workspacePaths = @()
}

if ($ConfigPath) {
    if (-not (Test-Path -Path $ConfigPath)) {
        throw "Config file not found: $ConfigPath"
    }

    $loaded = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json -Depth 20
    if ($null -ne $loaded.includeDebugHook) {
        $settings.includeDebugHook = [bool]$loaded.includeDebugHook
    }
    if ($loaded.archiveRootDir) {
      $settings.archiveRootDir = [string]$loaded.archiveRootDir
    }
    if ($loaded.workspacePaths) {
        $settings.workspacePaths = @($loaded.workspacePaths)
    }
}

if (-not $settings.workspacePaths -or $settings.workspacePaths.Count -eq 0) {
    throw 'No workspacePaths configured. Pass -ConfigPath or add workspace paths to the config file.'
}

foreach ($workspacePath in $settings.workspacePaths) {
    if (-not (Test-Path -Path $workspacePath)) {
        Write-Warning "Workspace not found, skip: $workspacePath"
        continue
    }

    $workspaceRoot = (Resolve-Path $workspacePath).Path
    $workspaceGithub = Join-Path $workspaceRoot '.github'
    $workspaceScripts = Join-Path $workspaceRoot 'scripts'
    $workspaceTools = Join-Path $workspaceRoot 'tools'

    New-DirectoryIfMissing -Path $workspaceGithub
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'agents')
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'hooks')
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'instructions')
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'prompts')
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'skills')
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'skills\track')
    New-DirectoryIfMissing -Path (Join-Path $workspaceGithub 'templates')
    New-DirectoryIfMissing -Path $workspaceScripts
    New-DirectoryIfMissing -Path $workspaceTools

    Copy-IfNeeded -Source (Join-Path $githubRoot 'instructions\daily-state.instructions.md') -Destination (Join-Path $workspaceGithub 'instructions\daily-state.instructions.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $githubRoot 'instructions\chat-archive.instructions.md') -Destination (Join-Path $workspaceGithub 'instructions\chat-archive.instructions.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $githubRoot 'agents\chat-log-archiver.agent.md') -Destination (Join-Path $workspaceGithub 'agents\chat-log-archiver.agent.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $githubRoot 'prompts\weekly-review.prompt.md') -Destination (Join-Path $workspaceGithub 'prompts\weekly-review.prompt.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $githubRoot 'hooks\README.md') -Destination (Join-Path $workspaceGithub 'hooks\README.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $githubRoot 'skills\track\SKILL.md') -Destination (Join-Path $workspaceGithub 'skills\track\SKILL.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $githubRoot 'templates\state-memory-template.md') -Destination (Join-Path $workspaceGithub 'templates\state-memory-template.md') -Force:$Overwrite

    Copy-IfNeeded -Source (Join-Path $scriptRoot 'archive-chat-event.ps1') -Destination (Join-Path $workspaceScripts 'archive-chat-event.ps1') -Force:$Overwrite

    $targetDebugScript = Join-Path $workspaceScripts 'debug-chat-hook.ps1'
    if ($settings.includeDebugHook) {
        Copy-IfNeeded -Source (Join-Path $scriptRoot 'debug-chat-hook.ps1') -Destination $targetDebugScript -Force:$Overwrite
    }

    $hookJson = New-HookJson -ArchiveScriptPath (Join-Path $workspaceScripts 'archive-chat-event.ps1') -DebugScriptPath $targetDebugScript -IncludeDebugHook $settings.includeDebugHook -ArchiveRootDir $settings.archiveRootDir
    Set-Content -Path (Join-Path $workspaceGithub 'hooks\chat-log-archive.json') -Value $hookJson -Encoding UTF8
    Write-Host "Wrote: $(Join-Path $workspaceGithub 'hooks\chat-log-archive.json')"

    $workspaceTemplates = Join-Path $workspaceRoot 'templates'
    New-DirectoryIfMissing -Path $workspaceTemplates
    Copy-IfNeeded -Source (Join-Path $templatesRoot 'work-log-template.md') -Destination (Join-Path $workspaceTemplates 'work-log-template.md') -Force:$Overwrite
    Copy-IfNeeded -Source (Join-Path $templatesRoot 'state-memory-template.md') -Destination (Join-Path $workspaceTemplates 'state-memory-template.md') -Force:$Overwrite

    Copy-DirectoryIfNeeded -Source (Join-Path $toolsRoot 'daily-life-environment-data-collection') -Destination (Join-Path $workspaceTools 'daily-life-environment-data-collection') -Force:$Overwrite
}

Write-Host ''
Write-Host 'Done. Reopen target workspaces or open a new chat session so the hook and .github assets are reloaded.'