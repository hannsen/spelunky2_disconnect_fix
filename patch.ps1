# Makes a separate copy of Spelunky 2 and applies the disconnect fix to that copy.
# The original installation is only read, never changed.
param(
    [string]$GameDir,
    [string]$Destination = (Join-Path $PSScriptRoot 'Spelunky2-patched')
)
$ErrorActionPreference = 'Stop'

$offset = 0x22B8F9CB
$old = '83-FF-7C-BB-7C-00-00-00-0F-42-DF'   # cmp edi,7Ch / mov ebx,7Ch / cmovb ebx,edi
$new = [byte[]](0x83,0xFF,0x78,0xBB,0x78,0x00,0x00,0x00,0x0F,0x42,0xDF)

function Read-Patch([string]$file) {
    $s = [IO.File]::OpenRead($file)
    try {
        if ($s.Length -lt $offset + $new.Length) { return '' }
        [void]$s.Seek($offset, 'Begin')
        $b = New-Object byte[] $new.Length
        [void]$s.Read($b, 0, $b.Length)
        return [BitConverter]::ToString($b)
    } finally { $s.Close() }
}

if (-not $GameDir) {
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if ($steam) {
        $libs = @($steam)
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            $libs += [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"') |
                ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' }
        }
        $GameDir = $libs | ForEach-Object { "$_\steamapps\common\Spelunky 2" } |
            Where-Object { Test-Path -LiteralPath "$_\Spel2.exe" } | Select-Object -First 1
    }
}
if (-not $GameDir -or -not (Test-Path -LiteralPath "$GameDir\Spel2.exe")) {
    throw 'Spelunky 2 not found. Run: patch.bat -GameDir "X:\path\to\Spelunky 2"'
}
if ((Read-Patch "$GameDir\Spel2.exe") -ne $old) {
    throw 'Unsupported game version (or already patched). Nothing was changed.'
}
if (Test-Path -LiteralPath $Destination) { throw "Destination already exists: $Destination" }

Write-Host "Copying `"$GameDir`" to `"$Destination`" (about 600 MB)..."
Copy-Item -LiteralPath $GameDir -Destination $Destination -Recurse
$exe = Join-Path $Destination 'Spel2.exe'
$s = [IO.File]::Open($exe, 'Open', 'ReadWrite')
try {
    [void]$s.Seek($offset, 'Begin')
    $s.Write($new, 0, $new.Length)
} finally { $s.Close() }
if ((Read-Patch $exe) -ne [BitConverter]::ToString($new)) { throw 'Patch verification failed. Do not use this copy.' }

# Stops Steam from starting the original version instead of this copy.
[IO.File]::WriteAllText((Join-Path $Destination 'steam_appid.txt'), '418530')
Write-Host "Done. Keep Steam running and start: $exe"
