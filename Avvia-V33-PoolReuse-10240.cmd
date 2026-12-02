@echo off
rem Avvia GTA VI con la V33 Texture Diag (victory-v33-pool-reuse.exe compilato da Sorgente-V33-Texture-Diag).
rem Le tue impostazioni di Avvia-V32-Gioco.cmd. Gli shader leggeri
rem (VICTORY_HOST_FLOAT=23, VICTORY_SHADER_OPT=511) e la spedizione separata
rem (VICTORY_SUBMIT_SPLIT=1, VICTORY_OFF_LINE=1) ora sono gia' accesi dal
rem programma: per spegnerne uno aggiungi in fondo, per esempio,
rem   --set VICTORY_SUBMIT_SPLIT=0
rem Va nella cartella del gioco, accanto a victory-v33-pool-reuse.exe e game_scarlett_master.exe.
rem ASCII only.
setlocal
cd /d "%~dp0"
if exist "victory-v33-pool-reuse.exe" goto exe_ok
echo Non trovo victory-v33-pool-reuse.exe in questa cartella: "%~dp0"
pause
exit /b 1
:exe_ok
if exist "game_scarlett_master.exe" goto gioco_ok
echo Non trovo game_scarlett_master.exe in questa cartella: "%~dp0"
pause
exit /b 1
:gioco_ok

"%~dp0victory-v33-pool-reuse.exe" play "%~dp0game_scarlett_master.exe" --res 1080to1440 --dlss quality --fg-type auto --fps 1000 ^
 --set VICTORY_FRAME_INTERVAL_US=1000 ^
 --set VICTORY_VRAM_BUDGET_MB=10240 ^
 --set VICTORY_THIN_THREADS=10 ^
 --set VICTORY_SUBMIT_CORE_ALONE=1 ^
 --set VICTORY_THIN_COALESCE=1 ^
 --set VICTORY_UPLOAD_POOL_MB=256 ^
 --set VICTORY_ALLOCATOR_TRIM_S=20 ^
 --set VICTORY_SAMPLED_EVICT=0 ^
 --set VICTORY_SLOT_EVICT=1 ^
 --set VICTORY_CARD_STEPS_JOIN=512 ^
 --set VICTORY_RELAY=2 ^
 --set VICTORY_JOIN_PARTS=16 ^
 --set VICTORY_JOIN_LISTS=96 ^
 --set VICTORY_INDIRECT_BATCH=2 ^
 --set VICTORY_QUIET_WAITS=1 ^
 --set VICTORY_CUT_WAITING=1 ^
 --set VICTORY_CARD_METER=0 ^
 --set VICTORY_CARD_METER_PIPELINES=0 ^
 --set VICTORY_SYNC_FINE=0 ^
 --set VICTORY_LARGE_TEXTURE_FIRST=0 ^
 --set VICTORY_WIDE_THREADS=7 ^
 --set VICTORY_WIDE_CHUNK=4 ^
 --set VICTORY_NEW_BATCH=0 ^
 --set VICTORY_TEXBACK_SAME=1 ^
 --set VICTORY_UAV_FOLD=1 ^
 --set VICTORY_WAIT_SPIN=50 ^
 --set VICTORY_WAIT_SHARE=1 ^
 --set "VICTORY_ADAPTER=RTX 4070 SUPER" ^
 --set VICTORY_GPU_DETILE=1 ^
 --set VICTORY_LAZY_COMPARE_MB=0 ^
 --set VICTORY_LAZY_NARROW=0 ^
 --set VICTORY_TEXTURE_ROOM_LOG=1 ^
 --set VICTORY_CARD_ROOM_FOR_TARGETS_MB=3072 ^
 --set VICTORY_TEXTURE_POOL_FIT_LOG=1 ^
 --set VICTORY_TEXTURE_POOL_REUSE=1
exit /b %errorlevel%
