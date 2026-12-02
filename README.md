# giovix96 — build personale di VIctory-NVIDIA

Fork personale di [VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA), basato sulla versione V33 PoolReuse, messo a punto e misurato su un solo PC. Il layer fa girare l'eseguibile x86-64 di un gioco Xbox Series X|S direttamente su Windows: non emula la CPU, traduce le chiamate D3D12.X in D3D12 per PC e gli shader RDNA2 in DXIL.

> **Niente file del gioco.** Questo repository contiene solo testo: niente asset, eseguibili, shader estratti, log di partita o screenshot. Il gioco va preso dal **tuo** dump. La regola del progetto originale ([`docs/asset-policy.md`](docs/asset-policy.md)) vale anche qui, e `cargo xtask policy` la controlla.

## Obiettivo e risultati

L'obiettivo era un frame **stabile di 33 ms** (30 fps) a **DLSS Quality**, uscita 1440p.

| Scena | Frame mediano | Entro 33 ms | Cosa limita |
|---|---|---|---|
| Leggera (~4.400 draw per frame) | ~29 ms | 86% del tempo | niente: obiettivo raggiunto |
| Media | 33-37 ms | in parte | GPU e CPU insieme |
| Pesante (9.000+ draw per frame) | 37-40 ms | raramente | GPU occupata al 96-98% |

Nelle scene pesanti la GPU impiega da sola 34-40 ms per il lavoro del gioco. Il lavoro aggiunto dal traduttore sulla GPU è circa il 10% del totale. Lì il frame segue la scheda, e nessuna modifica lato CPU può farlo scendere.

### PC di prova

| | |
|---|---|
| CPU | AMD Ryzen 7 9800X3D (8 core, 16 thread) |
| GPU | NVIDIA GeForce RTX 4070 SUPER 12 GB, driver 621.47 |
| RAM | 32 GB DDR5-6000 |
| Sistema | Windows 11 Pro 26300 |
| Disco | Samsung 990 PRO 2 TB |
| Monitor | 2560x1440, 280 Hz, HDR |

Profilo Series X, DLSS Quality (rendering interno 1706x960, uscita 2560x1440).

## Differenze rispetto al progetto originale

- **Launcher con le impostazioni predefinite.** `giovix96.cmd` imposta solo DLSS Quality, il limite a 30 fps, il budget VRAM, la scheda e due log spenti. Tutto il resto resta come lo sceglie il programma. Rispetto alla lunga lista di `--set` della V33, misurata nella stessa sessione: frame mediano da 39,2 a 36,2 ms (in una scena più pesante), p90 da 48,9 a 41,8 ms, thread degli invii da 32,3 a 29,5 ms, VRAM di nuovo dentro il budget.
- **`VICTORY_GUARD_OUTSIDE` (V34, spento di default, da non accendere).** Cambia le protezioni della memoria fuori dal lock delle guardie. Ha ridotto l'attesa del lock del 24%, ma dopo circa 10 minuti di gioco ha causato un crash (scrittura su memoria in sola lettura). Il motivo è spiegato in [`docs/findings.md`](docs/findings.md). Il codice resta nel repository, documentato, con il suo test di stress.
- **Test riparati.** Le chiamate a `pool::texture` nei test di `pool.rs` e `book.rs` non avevano il parametro `existing_only` aggiunto dalla PoolReuse, e `cargo test` non compilava.
- **Misure documentate.** In fondo a [`docs/findings.md`](docs/findings.md): cosa ha spostato il frame su questo PC e cosa no.
- **Strumenti per misurare**: il monitor in tempo reale e i launcher delle prove (vedi sotto).

### Provati e scartati

| Interruttore | Risultato |
|---|---|
| `VICTORY_GUARD_OUTSIDE=1` | crash dopo circa 10 minuti |
| `VICTORY_GUARD_HOT=50` / `=200` | sposta il costo dalle protezioni alle copie (fino a 411 MB a frame): frame peggiore |
| `VICTORY_NARROW_BARRIERS=1` | nessun guadagno di tempo GPU a parità di scena |
| `VICTORY_DLSS_PRESET=e` | differenza dentro il rumore, immagine meno nitida |
| Frame generation DLSS 2x | frame base da ~31 a ~46 ms su questa scheda |

## Compilare

Servono Windows 10 o 11, [Rust](https://rustup.rs) (la versione giusta la installa da solo `rust-toolchain.toml`) e Visual Studio Build Tools con "Sviluppo di applicazioni desktop con C++".

Dalla cartella del sorgente:

| Script | Cosa fa |
|---|---|
| `Compila.cmd` | compila e installa `giovix96.exe` nella cartella del gioco (tiene il precedente come `giovix96-backup.exe`) |
| `Compila-Ryzen9000.cmd` | come `Compila.cmd`, ma ottimizzato per Ryzen 9000 (AVX-512); con `diag` come `Compila-Diag.cmd` |
| `Compila-Diag.cmd` | compila la versione diagnostica `giovix96-diag.exe`, con la ripartizione dettagliata dei tempi |
| `Test-Guardie.cmd` | esegue i test delle guardie di memoria (`watch.rs`), compreso il test di stress multithread |

Oppure a mano:

```powershell
cargo build --release --locked -p victory                                  # target\release\victory.exe
cargo build --locked --profile diag -p victory --features diagnostics      # target\diag\victory.exe
cargo test --locked -p victory-gpu --lib watch                             # test delle guardie
```

Di default si compila per `x86-64-v3` (AVX2), che va bene per qualsiasi processore degli ultimi dieci anni, ed è quello che il gioco richiede comunque. `Compila-Ryzen9000.cmd` compila invece per `znver5`, con le istruzioni AVX-512. L'exe così ottenuto funziona **solo** su processori con AVX-512: altrove si chiude subito (`0xC000001D`).

## Giocare

Copia i file della cartella `launcher/` **accanto** a `giovix96.exe` e `game_scarlett_master.exe` (i file, non la cartella), poi:

- **`giovix96.cmd`**: per giocare.
- **`Monitor-giovix96.cmd`**: avvia `giovix96.cmd` e misura la partita.

La prima partita con un exe nuovo, o con un exe rinominato, scatta per un po' finché il driver NVIDIA ricostruisce la sua cache degli shader.

Quello che salva il menu F1 vale più delle opzioni del launcher, tranne le `--set`. La frame generation, per esempio, si accende e si spegne da F1.

## Il monitor

`Monitor-giovix96.ps1` legge il log del gioco mentre viene scritto, interroga `nvidia-smi` e il processo, e ogni 2 secondi mostra:

- il frame: ms, fps, p95, p99, colorato in base all'obiettivo dei 33 ms;
- cosa limita il frame (GPU o thread degli invii);
- i tempi della CPU: thread degli invii, aggiornamenti delle copie, write watch, traduzione dei comandi;
- i tempi della GPU: lavoro del gioco e lavoro del traduttore, quando `VICTORY_CARD_METER=1`;
- memoria: commit, VRAM, RAM del processo;
- avvisi, errori e allarmi gravi del log.

Alla fine della partita scrive un riepilogo, controlla negli eventi di Windows se ci sono stati reset del driver grafico, e mette CSV, riepilogo e log in `giovix96-Monitor-<data>.zip` sul Desktop.

```
Monitor-giovix96.cmd                  avvia giovix96.cmd e lo segue
Monitor-giovix96.cmd solo             aspetta un gioco avviato da te
Monitor-giovix96.cmd log <file.log>   solo il riepilogo di un log già scritto
Monitor-giovix96-diag.cmd <prova>     avvia una Misura-*.cmd con giovix96-diag.exe
```

Il monitor è uno script PowerShell 5.1 in solo ASCII e non ha dipendenze oltre a `nvidia-smi`.

## Misurare bene

Le scene cambiano molto da un punto all'altro: in un minuto il numero di draw per frame può raddoppiare. Due prove sono confrontabili solo se fatte con:

1. lo stesso salvataggio;
2. 2 minuti fermi nello stesso punto, con la stessa inquadratura;
3. 1 minuto in linea retta, sempre nella stessa direzione;
4. una sola differenza fra le due prove.

Quando la zona non può essere la stessa, conviene confrontare il tempo GPU a parità di draw per frame, cioè per fasce, invece del frame medio.

## Licenza e ringraziamenti

GPL-3.0-or-later, come il progetto originale ([`LICENSE`](LICENSE)). Tutto il lavoro di fondo è di [VIctory](https://github.com/trustno1-coder/VIctory-NVIDIA) e dei fork da cui deriva; qui ci sono solo la messa a punto, le misure e gli strumenti di questo PC.

DLSS e Streamline sono di NVIDIA, FidelityFX è di AMD: il programma li scarica dai loro repository ufficiali e non sono inclusi qui. Questo progetto non è affiliato né al produttore del gioco né a Microsoft, NVIDIA o AMD.
