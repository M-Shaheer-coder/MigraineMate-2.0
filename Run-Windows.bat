@echo off
setlocal
cd /d "%~dp0"
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter is missing from PATH. Install Flutter or open a Flutter terminal.
  pause
  exit /b 1
)
call flutter pub get
if errorlevel 1 goto fail
if /i "%~1"=="test" (
  call flutter test
) else if /i "%~1"=="chrome" (
  call flutter run -d chrome
) else (
  call flutter run
)
if errorlevel 1 goto fail
exit /b 0
:fail
echo Check the message above. Run flutter doctor for environment details.
pause
exit /b 1
