@echo off
setlocal
cd /d "%USERPROFILE%\patchwork-road-art" || exit /b 1
set "DEMO=out\Kettle Run - elevenlabs.io"
echo PATCHWORK ROAD  /  elevenlabs.io  /  Free noncommercial demo
echo Use a restricted API key with Text to Speech and User read access.
echo Key entry is hidden. The key is discarded when this window closes.
echo https://elevenlabs.io/app/developers/api-keys
echo.
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $s=Read-Host 'Paste key and press Enter' -AsSecureString; if(!$s.Length){exit 1}; try { $env:ELEVENLABS_API_KEY=[Net.NetworkCredential]::new('',$s).Password.Trim(); node tools/eleven.mjs audition --generate --noncommercial; if($LASTEXITCODE){exit 1}; $env:ELEVENLABS_API_KEY=$null; if(!(Test-Path -LiteralPath ($env:DEMO+'\Pitch voices\dot_77.mp3'))){exit 1}; Write-Host 'Listen to Dot in the game. Close the game to continue.'; Start-Process -FilePath ($env:DEMO+'\PatchworkRoad.exe') -ArgumentList '-- --dot-audition --pitch-voices' -Wait; $env:ELEVENLABS_API_KEY=[Net.NetworkCredential]::new('',$s).Password.Trim(); node tools/eleven.mjs all --generate --noncommercial; exit $LASTEXITCODE } finally { $env:ELEVENLABS_API_KEY=$null; $s.Dispose() }"
if errorlevel 1 goto stop
if not exist "%DEMO%\Pitch voices\wren_132.mp3" goto stop
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $d=$env:DEMO; $rows=Import-Csv 'out\Cast\Recording.tsv' -Delimiter ([char]9); foreach($row in $rows){if(!(Test-Path -LiteralPath ($d+'\Pitch voices\'+$row.File+'.mp3'))){throw 'Incomplete cast'}}; Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip=$HOME+'\Downloads\Patchwork Road - elevenlabs.io '+(Get-Date -Format yyyyMMdd-HHmmss)+'.zip'; [IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path -LiteralPath $d).Path,$zip,[IO.Compression.CompressionLevel]::Fastest,$true); Write-Host $zip"
:stop
echo You can run this again to resume missing takes.
pause
