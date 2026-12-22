@echo off
setlocal
cd /d "%~dp0"
if not exist "pubspec.yaml" (
  echo Extract the whole project first.
  pause
  exit /b 1
)
where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter is missing from PATH. Open the folder in your Flutter terminal.
  pause
  exit /b 1
)
echo Resolving packages...
call flutter pub get
if errorlevel 1 goto failed
echo Building the release APK with one Gradle worker. Leave this window open.
powershell.exe -NoProfile -Command "& flutter.bat build apk --release 2>&1 | Tee-Object -FilePath 'apk-build.log'; exit $LASTEXITCODE"
if errorlevel 1 goto failed
if not exist "build\app\outputs\flutter-apk\app-release.apk" goto failed
echo APK ready. Opening Explorer.
explorer /select,"%CD%\build\app\outputs\flutter-apk\app-release.apk"
pause
exit /b 0
:failed
echo Build unsuccessful. Check the first failure above.
powershell.exe -NoProfile -Command "$log=Get-ChildItem -Path '.\android\hs_err_pid*.log','.\hs_err_pid*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($log) { Write-Host $log.FullName; Get-Content -LiteralPath $log.FullName -TotalCount 35 | Tee-Object -FilePath 'jvm-summary.txt' } else { Write-Host 'No JVM crash report in this project. See apk-build.log if available.' }"
pause
exit /b 1
