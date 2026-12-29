param([Parameter(Mandatory)][string]$Server,[string]$IdentityFile = (Join-Path $env:USERPROFILE '.ssh\id_rsa'))
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$key = $IdentityFile
$folder = '/home/ubuntu/touchwall'
ssh -i $key $server "mkdir -p $folder"
if($LASTEXITCODE){throw 'Remote setup failed'}
scp -i $key -r .\ios\TouchWallCamera "${server}:$folder/"
if($LASTEXITCODE){throw 'Upload failed'}
ssh -i $key $server 'set -e; source ~/.local/share/swiftly/env.sh; export PATH="$HOME/.local/bin:$PATH"; cd /home/ubuntu/touchwall/TouchWallCamera; swift --version; xtool --version; swiftc Sources/Geometry/*.swift Sources/ContactDetection/*.swift Sources/Gestures/*.swift Tests/main.swift -o .checks; ./.checks; xtool dev build --configuration release --ipa; ls -lh xtool/*.ipa'
if($LASTEXITCODE){throw 'Tests or build failed'}
$dest = Join-Path $env:USERPROFILE 'Desktop\TouchWall.ipa'
scp -i $key "${server}:$folder/TouchWallCamera/xtool/TouchWallCamera.ipa" $dest
if($LASTEXITCODE){throw 'Check the IPA name on the build server'}
New-Item -ItemType Directory -Force releases | Out-Null
Copy-Item -LiteralPath $dest -Destination releases/TouchWall.ipa
Get-FileHash $dest
