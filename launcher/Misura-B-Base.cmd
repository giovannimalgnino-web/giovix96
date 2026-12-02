@echo off
rem Prova B: misura con giovix96-diag.exe e impostazioni PREDEFINITE, nessun limite fps,
rem misura del tempo GPU accesa. Il confronto: nessuna modifica.
rem Va nella cartella del gioco. Stesso salvataggio e stesso punto per B, N e P:
rem 2 minuti fermo, stessa inquadratura, poi 1 minuto in linea retta. ASCII only.
setlocal
cd /d "%~dp0"
if not exist "giovix96-diag.exe" (
  echo Non trovo giovix96-diag.exe in "%~dp0"
  pause
  exit /b 1
)
"%~dp0giovix96-diag.exe" play "%~dp0game_scarlett_master.exe" --res 1080to1440 --dlss quality --fg-type auto --fps 1000 ^
 --set VICTORY_DLSS_MODE=quality ^
 --set VICTORY_FRAME_INTERVAL_US=1000 ^
 --set VICTORY_VRAM_BUDGET_MB=10240 ^
 --set "VICTORY_ADAPTER=RTX 4070 SUPER" ^
 --set VICTORY_CARD_METER=1 ^
 --set VICTORY_TEXTURE_ROOM_LOG=0 ^
 --set VICTORY_TEXTURE_POOL_FIT_LOG=0
exit /b %errorlevel%
