@echo off
rem giovix96: GTA VI con giovix96.exe, DLSS Quality, obiettivo 33 ms stabili.
rem Impostazioni PREDEFINITE del programma (prova E del 2/12: frame mediano 36,2 ms contro 39,2
rem con la vecchia messa a punto, thread degli invii 29,5 contro 32,3 ms, in una scena piu' pesante).
rem Solo queste sono fissate qui:
rem   DLSS Quality, limite a 30 fps (VICTORY_FRAME_INTERVAL_US=33333), budget VRAM 10240 MB,
rem   la scheda RTX 4070 SUPER, misura GPU spenta, log diagnostici delle texture spenti.
rem La vecchia versione con tutte le --set e' Avvia-V33-PoolReuse-10240.cmd (nel sorgente).
rem Quello che il menu F1 salva vale piu' delle opzioni di questo file, tranne le --set.
rem Va nella cartella del gioco, accanto a giovix96.exe e game_scarlett_master.exe. ASCII only.
setlocal
cd /d "%~dp0"
if exist "giovix96.exe" goto exe_ok
echo Non trovo giovix96.exe in questa cartella: "%~dp0"
pause
exit /b 1
:exe_ok
if exist "game_scarlett_master.exe" goto gioco_ok
echo Non trovo game_scarlett_master.exe in questa cartella: "%~dp0"
pause
exit /b 1
:gioco_ok
"%~dp0giovix96.exe" play "%~dp0game_scarlett_master.exe" --res 1080to1440 --dlss quality --fg-type auto --fps 1000 ^
 --set VICTORY_DLSS_MODE=quality ^
 --set VICTORY_FRAME_INTERVAL_US=33333 ^
 --set VICTORY_VRAM_BUDGET_MB=10240 ^
 --set "VICTORY_ADAPTER=RTX 4070 SUPER" ^
 --set VICTORY_CARD_METER=0 ^
 --set VICTORY_TEXTURE_ROOM_LOG=0 ^
 --set VICTORY_TEXTURE_POOL_FIT_LOG=0
exit /b %errorlevel%
