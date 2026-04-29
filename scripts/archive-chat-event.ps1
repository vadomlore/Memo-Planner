$ErrorActionPreference = 'SilentlyContinue'

param(
    [string]$ArchiveRootDir = ''
)

$rawInput = [Console]::In.ReadToEnd()
$now = Get-Date

if (-not $ArchiveRootDir) {
    $ArchiveRootDir = Join-Path $env:USERPROFILE '.memo-planner\chat-log'
}

$outDir = Join-Path $ArchiveRootDir 'inbox'

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Get-NestedValue {
    param(
        [Parameter(Mandatory = $false)]$InputObject,
        [Parameter(Mandatory = $true)][string[]]$Candidates
    )

    foreach ($candidate in $Candidates) {
        try {
            $parts = $candidate -split '\.'
            $value = $InputObject
            foreach ($part in $parts) {
                if ($null -eq $value) {
                    break
                }
                $value = $value.$part
            }
            if ($null -ne $value -and "$value".Trim() -ne '') {
                return "$value"
            }
        }
        catch {
        }
    }

    return $null
}

$payload = $null
if ($rawInput.Trim()) {
    try {
        $payload = $rawInput | ConvertFrom-Json -Depth 50
    }
    catch {
        $payload = $null
    }
}

$promptText = Get-NestedValue -InputObject $payload -Candidates @(
    'prompt',
    'message',
    'input',
    'text',
    'userPrompt',
    'session.userPrompt'
)

$workspace = Get-NestedValue -InputObject $payload -Candidates @(
    'workspace',
    'workspacePath',
    'cwd',
    'session.cwd'
)

$sessionId = Get-NestedValue -InputObject $payload -Candidates @(
    'sessionId',
    'session.id',
    'chatSessionId',
    'request.session.id'
)

$requestId = Get-NestedValue -InputObject $payload -Candidates @(
    'requestId',
    'request.id',
    'session.requestId'
)

$activeFile = Get-NestedValue -InputObject $payload -Candidates @(
    'activeFile',
    'filePath',
    'editor.filePath',
    'session.activeFile'
)

$hookEvent = Get-NestedValue -InputObject $payload -Candidates @(
    'hookEventName',
    'eventName',
    'event'
)

if ($promptText -and $promptText.Length -gt 500) {
    $promptText = $promptText.Substring(0, 500)
}

$payloadSnippet = $rawInput
if ($payloadSnippet.Length -gt 1000) {
    $payloadSnippet = $payloadSnippet.Substring(0, 1000)
}

$record = [ordered]@{
    capturedAt = $now.ToString('yyyy-MM-dd HH:mm:ss')
    date = $now.ToString('yyyy-MM-dd')
    weekday = $now.ToString('dddd')
    hookEvent = $(if ($hookEvent) { $hookEvent } else { 'UserPromptSubmit' })
    workspace = $workspace
    sessionId = $sessionId
    requestId = $requestId
    activeFile = $activeFile
    promptPreview = $promptText
    payloadSnippet = $payloadSnippet
}

$jsonLine = $record | ConvertTo-Json -Compress -Depth 10
$outFile = Join-Path $outDir ($now.ToString('yyyy-MM-dd') + '.jsonl')
Add-Content -Path $outFile -Value $jsonLine -Encoding UTF8

@{
    continue = $true
} | ConvertTo-Json -Compress