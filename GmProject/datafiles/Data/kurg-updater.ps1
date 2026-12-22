# Mine-imator KURG updater. Started by the app (Install update), which then closes.
# Waits for the app to close, backs up the files the update replaces, unpacks it, and reopens the app.
# On any error the backed-up files are put back and a message is shown.
param([string]$Zip, [string]$Dir)
$ErrorActionPreference = 'Stop'
$Dir = [IO.Path]::GetFullPath($Dir).TrimEnd('\') + '\'
$log = Join-Path $Dir 'Data\update-log.txt'
function Write-UpdateLog($m) { Add-Content -Path $log -Value ((Get-Date -Format s) + ' ' + $m) }

# The app that started this script
$appId = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
$app = Get-Process -Id $appId -ErrorAction SilentlyContinue
$exe = if ($app -and $app.Path) { $app.Path } else { Join-Path $Dir 'Mine-imator-KURG.exe' }
$backup = Join-Path $Dir 'Data\UpdateBackup'
$replaced = @()
try {
    if ($app) { if (-not $app.WaitForExit(60000)) { throw 'Mine-imator did not close.' } }
    Start-Sleep -Milliseconds 500
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (Test-Path $backup) { Remove-Item $backup -Recurse -Force }
    $z = [IO.Compression.ZipFile]::OpenRead($Zip)
    try {
        foreach ($e in $z.Entries) {
            if ($e.FullName.EndsWith('/')) { continue }
            $target = [IO.Path]::GetFullPath((Join-Path $Dir $e.FullName))
            if (-not $target.StartsWith($Dir, [StringComparison]::OrdinalIgnoreCase)) { throw "Unsafe path in update: $($e.FullName)" }
            New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
            if (Test-Path $target) {
                $b = Join-Path $backup $e.FullName
                New-Item -ItemType Directory -Force -Path (Split-Path $b) | Out-Null
                Copy-Item -LiteralPath $target -Destination $b -Force
            }
            $replaced += $e.FullName
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
        }
    } finally { $z.Dispose() }
    Remove-Item -LiteralPath $Zip -Force -ErrorAction SilentlyContinue
    Write-UpdateLog "Installed $($replaced.Count) files"
} catch {
    $err = $_.Exception.Message
    Write-UpdateLog "Update failed: $err"
    if (Test-Path $backup) { Copy-Item -Path (Join-Path $backup '*') -Destination $Dir -Recurse -Force -ErrorAction SilentlyContinue }
    Add-Type -AssemblyName PresentationFramework
    [Windows.MessageBox]::Show("The update could not be installed:`n$err`n`nYour previous version was kept.", 'Mine-imator KURG') | Out-Null
}
Start-Process -FilePath $exe -WorkingDirectory $Dir
