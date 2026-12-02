@echo off
rem Test delle guardie di memoria (watch.rs), compresa la modifica V34 VICTORY_GUARD_OUTSIDE:
rem 8 thread scrivono e chiedono insieme e nessuna scrittura deve andare persa.
rem Va nella cartella del sorgente, accanto a Cargo.toml. Qualche minuto la prima volta. ASCII only.
setlocal
cd /d "%~dp0"
if not exist "Cargo.toml" (
  echo Questo file va nella cartella del sorgente, accanto a Cargo.toml.
  pause
  exit /b 1
)
echo Compilo ed eseguo i test delle guardie...
cargo test --locked -p victory-gpu --lib watch 2>&1 | powershell -NoProfile -Command "$w = New-Object IO.StreamWriter 'test-guardie.txt'; foreach ($l in $input) { $l; $w.WriteLine($l); $w.Flush() }; $w.Close()"
findstr /L /c:"test result: FAILED" /c:"could not compile" /c:"error[" "test-guardie.txt" >nul
if not errorlevel 1 (
  echo.
  echo QUALCOSA NON VA: mandami il file test-guardie.txt di questa cartella.
  pause
  exit /b 1
)
findstr /L /c:"no_write_is_lost_when_protections_are_changed_outside_the_lock ... ok" "test-guardie.txt" >nul
if errorlevel 1 (
  echo.
  echo Il test nuovo non risulta eseguito: mandami test-guardie.txt.
  pause
  exit /b 1
)
echo.
echo Tutti i test delle guardie passati, compreso quello nuovo.
pause
