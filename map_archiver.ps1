# --------------------------- ARCHIVE ---------------------------

$archiveUrl = "https://ar.mevl2.duckdns.org/"

# ---------------------------------------------------------------

$GameFolderMap = @{
    "cs16"       = "Half-Life"
    "csgo"       = "Counter-Strike Global Offensive"
    "css"        = "Counter-Strike Source"
    "dod"        = "Day of Defeat Source"
    "ep2"        = "Half-Life 2"
    "garrysmod"  = "GarrysMod"
    "hl1mp"      = "Half-Life"
    "hl2"        = "Half-Life 2"
    "hl2dm"      = "Half-Life 2 Deathmatch"
    "insurgency" = "insurgency2"
    "left4dead"  = "left 4 dead"
    "left4dead2" = "Left 4 Dead 2"
    "tf"         = "Team Fortress 2"
}

Write-Host "Loading map archive index, please wait..."

try {
    $response = Invoke-WebRequest -Uri "${archiveUrl}?raw=1" -UseBasicParsing -ErrorAction Stop
    $dirs = $response.Content -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ }
}
catch {
    Write-Host "Failed to fetch directory list: $_"
    Read-Host "Press Enter to exit"
    return
}

if (-not $dirs) {
    Write-Host "No directories found at $archiveUrl"
    Read-Host "Press Enter to exit"
    return
}

Clear-Host
Write-Host "Select a game directory to process:"

for ($i = 0; $i -lt $dirs.Count; $i++) {
    Write-Host "$($i+1)) $($dirs[$i])"
}

do {
    $selection = Read-Host "Enter a number (1-$($dirs.Count))"
    $index = ($selection -as [int]) - 1
} while ($index -lt 0 -or $index -ge $dirs.Count)

$game = $dirs[$index]

Clear-Host
Write-Host "Loading ${game} map archive, please wait..."

try {
    $remoteMaps = (Invoke-WebRequest "${archiveUrl}${game}/maps/?raw=1" -UseBasicParsing -ErrorAction Stop).Content -split "`n" |
                  ForEach-Object Trim |
                  Where-Object { $_ -and $_.ToLower().EndsWith(".bsp") }
}
catch {
    Write-Host "Failed to download file list: $_"
    Read-Host "Press Enter to exit"
    return
}

$folderName = $GameFolderMap[$game]
$mapsDir = "${env:ProgramFiles(x86)}\Steam\steamapps\common\${folderName}\${game}\download\maps\"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$localBspFiles = Get-ChildItem -Path $scriptDir -File -Filter "*.bsp"

if (-not (Test-Path $mapsDir) -and $localBspFiles.Count -eq 0) {
    Clear-Host
    Write-Host "No .bsp files found in current directory, please select ${game}/download/maps directory"
    
    Add-Type -AssemblyName System.Windows.Forms
    $folderDialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $folderDialog.Description = "Select a folder containing maps"

    if ($folderDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $mapsDir = $folderDialog.SelectedPath
        Write-Host "Selected maps directory: $mapsDir"
    } else {
        Write-Host "No folder selected. Exiting."
        Read-Host "Press Enter to exit"
        exit
    }
}

$archiveMaps = Get-ChildItem -Path $mapsDir -File | Where-Object { $_.Name -NotIn $remoteMaps -and $_.Extension -eq ".bsp" }

if (-not $archiveMaps) {
    Write-Host "No .bsp files found."
    Read-Host "Press Enter to exit"
    return
}

$destDir  = Join-Path $PSScriptRoot "archive/${game}/maps/"
if (-not (Test-Path $destDir)) {
    New-Item $destDir -ItemType Directory | Out-Null
}

Clear-Host
Write-Host "$($archiveMaps.Count) unique map(s) found in ${mapsDir}"
Write-Host "Copying..."
$archiveMaps | Copy-Item -Destination $destDir -Force

Read-Host "Press Enter to exit"