$programFilesX86 = [Environment]::GetEnvironmentVariable('ProgramFiles(x86)')
$blenderPython = Join-Path $programFilesX86 'Steam\steamapps\common\Blender\5.3\python\bin\python.exe'
if (-not (Test-Path -LiteralPath $blenderPython -PathType Leaf)) {
    throw "Steam Blender 5.3's bundled Python was not found at $blenderPython."
}

$launcher = Join-Path $PSScriptRoot 'bl.py'
& $blenderPython $launcher @args
exit $LASTEXITCODE
