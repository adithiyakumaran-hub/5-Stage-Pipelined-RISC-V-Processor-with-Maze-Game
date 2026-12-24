# Project status

## Final outcome

The DOOM-themed maze game was built for the ZedBoard and verified on a VGA monitor. The game displays Easy, Medium, and Hard levels and supports directional movement, restart, win indication, and an optional cyan BFS route hint.

## Verified simulations

- ALU: 288 reference vectors passed.
- Register file: 256 vectors passed.
- Instruction decoder: 344 vectors passed.
- CPU and hazard integration: commit trace matched the reference, including stalls, forwarding, and redirects.
- Synchronous BRAM: 128 reference vectors passed.
- CPU with BRAM and MMIO: commit/data-memory checks passed.
- BFS: reference maps, hint path, and search cancellation checks passed.
- VGA: full-frame sync, color samples, tile updates, and clock-domain transfer checks passed.
- Doom game: Easy, Medium, and Hard maps passed collision, movement, and win checks.
- Board inputs: synchronization and debounce checks passed.
- Physical ZedBoard: programmed bitstream and confirmed VGA output; see [`images/doom-maze-zedboard-medium.jpg`](images/doom-maze-zedboard-medium.jpg).

## Implemented design reports

- Setup WNS: +0.221 ns; hold WHS: +0.079 ns.
- Zero failing setup and hold endpoints; configured timing constraints met.
- 2,274 LUTs, 2,184 slice registers, and 2.5 BRAM tiles reported.

See `build/zedboard/` for local Vivado reports and implementation outputs after running the build script. Generated files are excluded from version control.
