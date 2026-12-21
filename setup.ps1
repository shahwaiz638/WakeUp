# Wakey setup for Windows.
# Run once from inside this folder:
#   powershell -ExecutionPolicy Bypass -File .\setup.ps1

Set-Location $PSScriptRoot

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "Flutter is not installed (or not on PATH). Install it first: https://docs.flutter.dev/get-started/install/windows"
    exit 1
}

# 1. Create the Android and iOS project files around the app code.
flutter create --org com.shahwaiz --project-name wakey --platforms android,ios .
if ($LASTEXITCODE -ne 0) { Write-Host "flutter create failed."; exit 1 }

# 2. Put the app code in place.
#    A real firebase_options.dart (made by "flutterfire configure") is kept.
$optionsPath = Join-Path $PSScriptRoot "lib\firebase_options.dart"
$realOptions = $null
if ((Test-Path $optionsPath) -and -not (Select-String -Path $optionsPath -Pattern "PLACEHOLDER" -Quiet)) {
    $realOptions = [System.IO.File]::ReadAllText($optionsPath)
}
Copy-Item -Path (Join-Path $PSScriptRoot "app_src\lib\*") -Destination (Join-Path $PSScriptRoot "lib") -Recurse -Force
if ($realOptions) { [System.IO.File]::WriteAllText($optionsPath, $realOptions) }
$sampleTest = Join-Path $PSScriptRoot "test\widget_test.dart"
if (Test-Path $sampleTest) { Remove-Item $sampleTest }

# 3. Add the packages the app uses.
flutter pub add alarm sensors_plus shared_preferences permission_handler firebase_core firebase_auth cloud_firestore firebase_messaging
if ($LASTEXITCODE -ne 0) { Write-Host "flutter pub add failed."; exit 1 }

# 4. Add the Android permissions an alarm app needs.
$manifestPath = Join-Path $PSScriptRoot "android\app\src\main\AndroidManifest.xml"
$manifest = [System.IO.File]::ReadAllText($manifestPath)
if ($manifest -notmatch "USE_FULL_SCREEN_INTENT") {
    $nl = "`r`n"
    $permissions = @(
        "RECEIVE_BOOT_COMPLETED", "WAKE_LOCK", "VIBRATE", "USE_FULL_SCREEN_INTENT",
        "FOREGROUND_SERVICE", "ACCESS_NOTIFICATION_POLICY", "POST_NOTIFICATIONS",
        "FOREGROUND_SERVICE_MEDIA_PLAYBACK", "USE_EXACT_ALARM", "SCHEDULE_EXACT_ALARM"
    ) | ForEach-Object { '    <uses-permission android:name="android.permission.' + $_ + '"/>' }
    $permissionBlock = ($permissions -join $nl) + $nl + "    <application"
    $manifest = ([regex]"<application").Replace($manifest, $permissionBlock, 1)

    $service = '        <service android:name="com.gdelataillade.alarm.services.NotificationOnKillService" />'
    $manifest = ([regex]"(?s)(<application.*?>)").Replace($manifest, ('$1' + $nl + $service), 1)

    [System.IO.File]::WriteAllText($manifestPath, $manifest)
    Write-Host "Android permissions added."
}

Write-Host ""
Write-Host "Done. Plug in an Android phone (USB debugging on) or start an emulator, then run:  flutter run"
