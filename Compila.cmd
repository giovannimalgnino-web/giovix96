@echo off
rem Doppio clic: compila VIctory da questa cartella e mette il nuovo exe nella cartella
rem del gioco al posto di giovix96.exe (il primo exe trovato resta come
rem giovix96-backup.exe). ASCII only.
setlocal EnableExtensions
cd /d "%~dp0"

rem Il nome che giovix96.cmd e il monitor si aspettano.
set "NOME=giovix96.exe"
set "BACKUP=giovix96-backup.exe"

if exist "Cargo.toml" goto sorgente_ok
echo Questo file va nella cartella del sorgente estratto, accanto a Cargo.toml.
pause
exit /b 1
:sorgente_ok

where cargo >nul 2>nul
if not errorlevel 1 goto rust_ok
echo Rust non trovato. Installalo da https://rustup.rs e poi riapri questo file.
pause
exit /b 1
:rust_ok

rem La cartella del gioco: quella di sempre, oppure chiesta.
if not defined VICTORY_GAME_DIR set "VICTORY_GAME_DIR=%USERPROFILE%\Desktop\GTA6.Xbox.v1.0.2.1-CYBERLEEK"
:cartella
if not defined VICTORY_GAME_DIR goto chiedi
set "VICTORY_GAME_DIR=%VICTORY_GAME_DIR:"=%"
if not defined VICTORY_GAME_DIR goto chiedi
if exist "%VICTORY_GAME_DIR%\game_scarlett_master.exe" goto trovata
echo Non trovo game_scarlett_master.exe in "%VICTORY_GAME_DIR%".
:chiedi
set "VICTORY_GAME_DIR="
set /p "VICTORY_GAME_DIR=Incolla il percorso della cartella del gioco e premi Invio: "
goto cartella
:trovata
echo Cartella del gioco: "%VICTORY_GAME_DIR%"

echo.
echo [1/3] Compilazione (qualche minuto; la prima volta Rust scarica anche la versione giusta)...
cargo build --release --locked -p victory
if errorlevel 1 goto errore_build
if not exist "target\release\victory.exe" goto errore_build

echo.
choice /c SN /t 15 /d N /m "[2/3] Eseguire anche i test? Piu' lento (fra 15 secondi: N)"
if errorlevel 2 goto copia
echo Test in corso: la prima volta 10-20 minuti, quasi tutti per compilarli.
echo Le righe scorrono qui e vanno anche in target\test-output.txt.
rem (In target: la verifica dei file del sorgente non lo guarda.)
cargo test --workspace --locked --no-fail-fast 2>&1 | powershell -NoProfile -Command "$w = New-Object IO.StreamWriter 'target\test-output.txt'; foreach ($l in $input) { $l; $w.WriteLine($l); $w.Flush() }; $w.Close()"
if not exist "target\test-output.txt" goto errore_test
findstr /c:"test result: FAILED" /c:"target failed" /c:"targets failed" /c:"could not compile" "target\test-output.txt" >nul
if not errorlevel 1 goto errore_test
echo Test: tutti passati.

:copia
echo.
echo [3/3] Copia nella cartella del gioco...
:aperto
tasklist /fi "imagename eq %NOME%" 2>nul | find /i "%NOME%" >nul
if errorlevel 1 goto chiuso
echo Il gioco e' ancora aperto: chiudilo, poi premi un tasto.
pause >nul
goto aperto
:chiuso
if not exist "%VICTORY_GAME_DIR%\%NOME%" goto nuovo
if exist "%VICTORY_GAME_DIR%\%BACKUP%" goto nuovo
copy /y "%VICTORY_GAME_DIR%\%NOME%" "%VICTORY_GAME_DIR%\%BACKUP%" >nul
if errorlevel 1 goto errore_copia
echo Il vecchio exe e' salvato come %BACKUP%.
:nuovo
copy /y "target\release\victory.exe" "%VICTORY_GAME_DIR%\%NOME%" >nul
if errorlevel 1 goto errore_copia
echo Installato: "%VICTORY_GAME_DIR%\%NOME%"
echo Al primo avvio prepara gli shader: lascialo finire, poi F1, PRELOAD SHADERS.

echo.
if not exist "%VICTORY_GAME_DIR%\giovix96.cmd" goto fine
choice /c SN /m "Avviare il gioco adesso"
if errorlevel 2 goto fine
start "" /d "%VICTORY_GAME_DIR%" cmd /c giovix96.cmd
:fine
echo.
echo Fatto.
pause
exit /b 0

:errore_build
echo.
echo Compilazione non riuscita: l'errore e' nelle righe qui sopra.
echo Se parla di link.exe o del linker: installa Visual Studio Build Tools con
echo "Sviluppo di applicazioni desktop con C++", poi riapri questo file.
pause
exit /b 1

:errore_test
echo.
echo Alcuni test non sono passati: l'exe NON e' stato copiato. Ecco quali:
findstr /c:"FAILED" /c:"panicked at" /c:"test result" /c:"error" target\test-output.txt
echo.
echo L'output completo e' in "%~dp0target\test-output.txt": mandamelo.
pause
exit /b 1

:errore_copia
echo.
echo Copia non riuscita in "%VICTORY_GAME_DIR%". Il gioco e' chiuso? La cartella si puo' scrivere?
pause
exit /b 1
