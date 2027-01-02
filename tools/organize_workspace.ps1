$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$output = Join-Path $PSScriptRoot 'workspace_inventory.csv'

function Get-WorkspaceCategory([string]$relative) {
    $parts = $relative -split '/'
    switch ($parts[0]) {
        'src' { return 'Runtime source' }
        'myrobloxgame' { return 'Design documentation' }
        'assets' {
            if ($parts.Length -gt 2) { return "Assets / $($parts[1])" }
            return 'Assets / root'
        }
        'tools' { return 'Tools and reports' }
        { $_ -in '.agents', '.github', '.obsidian' } { return 'Workspace configuration' }
        default {
            if ($_ -like 'FishnettPilotTest*') { return 'Pilot place' }
            return 'Project root'
        }
    }
}

$rows = Get-ChildItem -LiteralPath $root -Recurse -Force -File | ForEach-Object {
    $relative = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
    if ($relative -notmatch '(^|/)(\.git|__pycache__)(/|$)' -and $_.FullName -ne $output -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        [PSCustomObject]@{ category = Get-WorkspaceCategory $relative; path = $relative; extension = $_.Extension.ToLowerInvariant(); bytes = $_.Length }
    }
}
$rows | Sort-Object category, path | Export-Csv -LiteralPath $output -Encoding utf8
Write-Output "Indexed $($rows.Count) files in $output"
