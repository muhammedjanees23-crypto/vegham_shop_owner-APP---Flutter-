# Run from the extracted project directory on Windows.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!(Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter is not on PATH. Install Flutter 3.38.x (or use FVM) and reopen the terminal.'
}

# Create an isolated template so that Flutter never overwrites our source code.
$Temp = Join-Path ([System.IO.Path]::GetTempPath()) ('vegham_' + [guid]::NewGuid().ToString('N'))
try {
    & flutter create --no-pub --platforms=android,ios --org com.vegham --project-name vegham_shop_owner --android-language kotlin --ios-language swift $Temp
    if ($LASTEXITCODE -ne 0) { throw 'flutter create failed.' }
    foreach ($Item in @('android', 'ios', '.metadata')) {
        if (!(Test-Path $Item)) {
            Copy-Item -LiteralPath (Join-Path $Temp $Item) -Destination $Item -Recurse
        }
    }

    $Manifest = 'android/app/src/main/AndroidManifest.xml'
    $Text = [System.IO.File]::ReadAllText((Join-Path $PWD $Manifest))
    foreach ($Permission in @('android.permission.INTERNET', 'android.permission.ACCESS_FINE_LOCATION', 'android.permission.ACCESS_COARSE_LOCATION')) {
        if ($Text -notmatch [regex]::Escape($Permission)) {
            $Text = $Text -replace '<application', ("<uses-permission android:name=`"$Permission`" />`n    <application")
        }
    }
    $Text = $Text -replace 'android:label="[^"]*"', 'android:label="Vegham Shop Owner"'
    [System.IO.File]::WriteAllText((Join-Path $PWD $Manifest), $Text)

    foreach ($Gradle in @('android/app/build.gradle.kts', 'android/app/build.gradle')) {
        if (Test-Path $Gradle) {
            $Text = [System.IO.File]::ReadAllText((Join-Path $PWD $Gradle))
            $Text = $Text -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 24'
            $Text = $Text -replace 'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 24'
            [System.IO.File]::WriteAllText((Join-Path $PWD $Gradle), $Text)
        }
    }

    $Plist = Join-Path $PWD 'ios/Runner/Info.plist'
    $Text = [System.IO.File]::ReadAllText($Plist)
    $Entries = [ordered]@{
        NSCameraUsageDescription = 'Take photos of your shop and products.'
        NSPhotoLibraryUsageDescription = 'Choose photos of your shop and products.'
        NSLocationWhenInUseUsageDescription = 'Capture the GPS location of your shop during registration.'
    }
    foreach ($Name in $Entries.Keys) {
        if ($Text -notmatch [regex]::Escape("<key>$Name</key>")) {
            $Entry = "<key>$Name</key>`n    <string>$($Entries[$Name])</string>`n    "
            $Text = $Text -replace '</dict>\s*</plist>', ($Entry + "</dict>`n</plist>")
        }
    }
    $Text = $Text -replace '(?s)<key>CFBundleDisplayName</key>\s*<string>[^<]*</string>', '<key>CFBundleDisplayName</key><string>Vegham Shop Owner</string>'
    [System.IO.File]::WriteAllText($Plist, $Text)
    & flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
    Write-Host 'Setup complete. Configure your public Supabase key and follow README.md.' -ForegroundColor Green
}
finally {
    if (Test-Path $Temp) { Remove-Item -LiteralPath $Temp -Recurse -Force }
}
