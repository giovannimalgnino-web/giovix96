@echo off
rem Monitor in tempo reale per l'exe DIAGNOSTICO (giovix96-diag.exe): avvia la prova indicata
rem e la segue; alla fine fa lo zip sul Desktop. Va nella cartella del gioco. ASCII only.
rem   Monitor-giovix96-diag.cmd                          prova D (Misura-D-Diag.cmd)
rem   Monitor-giovix96-diag.cmd Misura-F-GuardHot50.cmd  la prova F, e cosi' via
setlocal
cd /d "%~dp0"
set "PROVA=%~1"
if "%PROVA%"=="" set "PROVA=Misura-D-Diag.cmd"
if not exist "%~dp0Monitor-giovix96.ps1" (
  echo Non trovo Monitor-giovix96.ps1 in "%~dp0"
  pause
  exit /b 1
)
if not exist "%~dp0%PROVA%" (
  echo Non trovo %PROVA% in "%~dp0"
  pause
  exit /b 1
)
if not exist "%~dp0giovix96-diag.exe" (
  echo Non trovo giovix96-diag.exe in "%~dp0"
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Monitor-giovix96.ps1" -Avvia -Avvio "%PROVA%"
echo.
pause
