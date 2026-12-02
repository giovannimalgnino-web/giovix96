@echo off
rem Monitor in tempo reale di giovix96 + registro della partita (Monitor-giovix96.ps1).
rem Va nella cartella del gioco, accanto a giovix96.cmd. ASCII only.
rem   Monitor-giovix96.cmd           avvia il gioco (giovix96.cmd) e lo segue
rem   Monitor-giovix96.cmd solo      non avvia niente: aspetta che lo avvii tu (anche una Misura-*.cmd)
rem   Monitor-giovix96.cmd log X.log solo il riepilogo di un log gia' scritto
setlocal
cd /d "%~dp0"
set "PS1=%~dp0Monitor-giovix96.ps1"
if not exist "%PS1%" (
  echo Non trovo %PS1%
  pause
  exit /b 1
)
if /i "%~1"=="solo" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%"
) else if /i "%~1"=="log" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" -Log "%~2"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" -Avvia
)
echo.
pause
