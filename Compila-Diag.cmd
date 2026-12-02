@echo off
rem Compila la versione DIAGNOSTICA della V33 (stesso codice, in piu' le righe che dividono
rem il tempo del thread degli invii: aggiornamenti delle copie, write watch, ecc.).
rem Non sostituisce il tuo exe: crea giovix96-diag.exe nella cartella del gioco.
rem Va nella cartella del sorgente V33, accanto a Cargo.toml. ASCII only.
setlocal EnableExtensions
cd /d "%~dp0"
if not exist "Cargo.toml" (
  echo Questo file va nella cartella del sorgente, accanto a Cargo.toml.
  pause
  exit /b 1
)
if not defined VICTORY_GAME_DIR set "VICTORY_GAME_DIR=%USERPROFILE%\Desktop\GTA6.Xbox.v1.0.2.1-CYBERLEEK"
if not exist "%VICTORY_GAME_DIR%\game_scarlett_master.exe" (
  echo Non trovo game_scarlett_master.exe in "%VICTORY_GAME_DIR%".
  set /p "VICTORY_GAME_DIR=Incolla il percorso della cartella del gioco e premi Invio: "
)
echo Compilazione diagnostica (profilo diag, qualche minuto)...
cargo build --locked --profile diag -p victory --features diagnostics
if errorlevel 1 (
  echo Compilazione non riuscita: mandami le righe qui sopra.
  pause
  exit /b 1
)
copy /y "target\diag\victory.exe" "%VICTORY_GAME_DIR%\giovix96-diag.exe" >nul
if errorlevel 1 (
  echo Copia non riuscita. Il gioco e' chiuso?
  pause
  exit /b 1
)
echo Installato: "%VICTORY_GAME_DIR%\giovix96-diag.exe"
pause
