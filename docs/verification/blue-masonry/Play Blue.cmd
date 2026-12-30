@echo off
setlocal
pushd "%~dp0..\..\.." || exit /b 1
set "ENGINE=%CD%\..\Godot48Evaluation\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe"
if not exist "%ENGINE%" (
  echo Cannot find the integrated Godot 4.8 Mono installation.
  pause
  exit /b 1
)
set "BLUE_TRIAL_DIR=%TEMP%\Threadbound-Blue-%RANDOM%-%RANDOM%"
mkdir "%BLUE_TRIAL_DIR%" || exit /b 1
echo Blue review only>"%BLUE_TRIAL_DIR%\blue-trial.marker"
set "APPDATA=%BLUE_TRIAL_DIR%"
set "LOCALAPPDATA=%BLUE_TRIAL_DIR%"
if /i "%~1"=="--wing-test" (
  echo %BLUE_TRIAL_DIR%
  start "Wing smoke test" /wait "%ENGINE%" --path "%CD%" --windowed --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 3200 --log-file "%BLUE_TRIAL_DIR%\trial.log" --script res://docs/verification/blue-masonry/wing_review.gd -- --no-debug-feedback --wing-test
  if errorlevel 1 exit /b 1
  findstr /c:"WING inside 2 true" "%BLUE_TRIAL_DIR%\trial.log" >nul || exit /b 1
  exit /b 0
)
if /i "%~1"=="--capture" (
  echo %BLUE_TRIAL_DIR%
  start "Blue smoke test" /wait "%ENGINE%" --path "%CD%" --windowed --audio-driver Dummy --disable-vsync --fixed-fps 60 --quit-after 2850 --log-file "%BLUE_TRIAL_DIR%\trial.log" --script res://tools/environment/blue_masonry_trial.gd -- --no-debug-feedback --capture
  findstr /c:"BLUE RETRY true" "%BLUE_TRIAL_DIR%\trial.log" >nul || exit /b 1
  exit /b 0
)
set "STOP="
if /i "%~1"=="--red" set "STOP=--red"
if /i "%~1"=="--yellow" set "STOP=--yellow"
if /i "%~1"=="--triune" set "STOP=--triune"
if /i "%~1"=="--hall" set "STOP=--hall"
if /i "%~1"=="--gate" set "STOP=--gate"
start "Threadbound Chamber" "%ENGINE%" --path "%CD%" --windowed --script res://tools/environment/blue_masonry_trial.gd -- --no-debug-feedback %STOP%
popd
endlocal
