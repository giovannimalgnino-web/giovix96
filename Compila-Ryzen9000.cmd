@echo off
rem Come Compila.cmd, ma per i Ryzen 9000 (Zen 5): il compilatore usa anche le istruzioni
rem AVX-512 (target-cpu=znver5). L'exe che ne esce funziona SOLO su processori con AVX-512:
rem altrove si chiude subito (0xC000001D). Su qualsiasi altro PC usa Compila.cmd.
rem   Compila-Ryzen9000.cmd        come Compila.cmd   (giovix96.exe)
rem   Compila-Ryzen9000.cmd diag   come Compila-Diag.cmd (giovix96-diag.exe)
rem Va nella cartella del sorgente, accanto a Cargo.toml. ASCII only.
setlocal
cd /d "%~dp0"
set "RUSTFLAGS=-C target-cpu=znver5"
if /i "%~1"=="diag" (
  call "%~dp0Compila-Diag.cmd"
) else (
  call "%~dp0Compila.cmd"
)
exit /b %errorlevel%
