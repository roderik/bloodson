# Starts the packaged demo, checks that it stays open and saves a picture of the screen in dist/.
$ErrorActionPreference = 'Stop'
$exe = Get-ChildItem dist -Recurse -Filter Bloodson.exe | Select-Object -First 1
$app = Start-Process $exe.FullName -ArgumentList '--demo', 'now', 'dark' -PassThru
Start-Sleep 12
if ($app.HasExited) { throw "The demo closed with code $($app.ExitCode)." }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$picture = New-Object System.Drawing.Bitmap $area.Width, $area.Height
[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
$picture.Save("$PWD\dist\windows-demo.png")
Stop-Process $app
