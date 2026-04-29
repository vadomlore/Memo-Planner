$ErrorActionPreference = 'SilentlyContinue'

param(
    [string]$ArchiveRootDir = ''
)

$rawInput = [Console]::In.ReadToEnd()
$now = Get-Date

if (-not $ArchiveRootDir) {
    $ArchiveRootDir = Join-Path $env:USERPROFILE '.memo-planner\chat-log'
}

$outDir = $ArchiveRootDir
$outFile = Join-Path $outDir 'hook-debug.log'

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$snippet = $rawInput
if ($snippet.Length -gt 1000) {
    $snippet = $snippet.Substring(0, 1000)
}

$line = "[{0}] hook invoked | cwd={1} | payload={2}" -f $now.ToString('yyyy-MM-dd HH:mm:ss'), (Get-Location), $snippet.Replace("`r", ' ').Replace("`n", ' ')
Add-Content -Path $outFile -Value $line -Encoding UTF8

@{
    continue = $true
} | ConvertTo-Json -Compress