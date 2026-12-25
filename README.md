# 5-Stage Pipelined RISC-V Processor with Maze Game
![Architecture](https://img.shields.io/badge/Architecture-RV32I-blue)
![Pipeline](https://img.shields.io/badge/Pipeline-5--Stage-orange)
![FPGA](https://img.shields.io/badge/Platform-ZedBoard-green)
![HDL](https://img.shields.io/badge/HDL-Verilog-blue)
![BFS](https://img.shields.io/badge/Hardware-BFS%20Accelerator-purple)
![Timing](https://img.shields.io/badge/Timing-Passed-brightgreen)

## DOOM Maze on ZedBoard

A DOOM-inspired maze game running in programmable logic on a Digilent ZedBoard. A five-stage pipelined RV32I processor executes the game program, a hardware breadth-first search engine provides route hints, and a VGA renderer draws the maze on a monitor.

![Physical ZedBoard demo showing the Medium level](output/images/zedboard-demo-medium.jpg)

The photos above and below show the real board output. The source RTL, simulation material, constraints, Vivado project files, saved implementation run, and PPA reports are included in this repository.

![Physical ZedBoard demo showing the Easy level](output/images/zedboard-demo-easy.jpg)

## Project motivation

The project explores how a small processor and custom digital hardware can work together in an FPGA. The processor handles game control and memory-mapped registers, while dedicated hardware handles maze search and pixel rendering. This makes a practical, visible demo of computer architecture, FPGA design, and hardware/software interfaces.

## What the game does

- Displays a DOOM-themed maze, title, player, exit, and current difficulty over VGA.
- Provides Easy, Medium, and Hard levels.
- Moves the player with debounced board buttons and prevents movement through walls.
- Shows an optional cyan shortest-path hint.
- Signals a win when the player reaches the exit.


## Architecture

```mermaid
flowchart TD
    A[Board Buttons and Switches] --> B[Input Synchronization and Debouncing]
    B --> C[Five-Stage RV32I Pipeline]

    subgraph CPU[RV32I Processor]
        D[Instruction Fetch] --> E[Instruction Decode]
        E --> F[Execute]
        F --> G[Memory Access]
        G --> H[Write Back]
    end

    I[Instruction and Data BRAM] <--> D
    CPU <--> J[Memory-Mapped I/O]

    J <--> K[Game Control Registers]
    K <--> L[Hardware BFS Accelerator]

    K --> M[Tile RAM and DOOM Tile Shader]
    L --> M
    M --> N[VGA Renderer]
    N --> O[VGA Monitor]
```

The CPU has the standard five pipeline stages: instruction fetch, decode, execute, memory access, and write-back. It runs the game program stored in BRAM and accesses game controls through memory-mapped I/O (MMIO), which lets software read and write hardware registers using addresses. A clock-domain crossing (CDC) synchronizer transfers game state safely between the 100 MHz CPU clock and 25.2 MHz VGA clock.

## BFS hint algorithm

Breadth-first search (BFS) finds a shortest route in a maze where each move has equal cost:

1. Add the player's current tile to a FIFO queue and mark it visited.
2. Remove the oldest queued tile and examine its open neighbors.
3. Mark each newly found neighbor visited, record how it was reached, and add it to the queue.
4. Stop when the exit is found or the queue is empty.
5. Trace the recorded predecessors back from the exit to identify the next move for the hint.

The search runs in hardware. Moving the player or restarting cancels an active search so hints stay tied to the current game state.

## ZedBoard controls

| Input | Action |
| --- | --- |
| Up, right, down, left buttons | Move |
| Center button | Restart the current level |
| SW0 | Toggle the cyan BFS route hint |
| SW2:SW1 = `00` | Easy |
| SW2:SW1 = `01` | Medium |
| SW2:SW1 = `10` or `11` | Hard |
| LD7 | Lights after winning |
| VGA connector | Monitor output |

The XDC assumes Vadj is set to 1.8 V for the relevant I/O banks. Check the board jumper setting before programming.

## Repository layout

```text
5-Stage-Pipelined-RISC-V-Processor-with-Maze-Game/
├── README.md
├── rtl/                         # Processor, game, BFS, memory and VGA modules
├── tb/                          # SystemVerilog testbenches and memory vectors
├── constraints/                 # ZedBoard pin and clock constraints
├── vivado/                      # .xpr, saved Vivado project folders and scripts
│   └── scripts/
└── output/
    ├── images/                  # Physical board output photos and previews
    ├── ppa/                     # Timing, utilization, power and DRC reports
    └── bitstream/               # Generated locally by the Vivado build script
```
**Note:** The generated `.bit` file is not committed to this repository.
Run the Vivado build script to generate it locally after successful timing checks.

## Simulation

Self-checking testbenches are in [`tb/testbenches`](tb/testbenches), with their input vectors and game memory image in [`tb/vectors`](tb/vectors). The project’s completed regression covered the ALU, register file, decoder, processor pipeline, BRAM, MMIO, BFS, video output, levels, hints, and board input conditioning. Each testbench prints a `PASS` summary and finishes when its checks pass.

### Testbench inventory

| Testbench | Verification focus |
|---|---|
| `tb_alu.sv` | Arithmetic and logic unit |
| `tb_register_file.sv` | Register file |
| `tb_instruction_decoder.sv` | Instruction decoding |
| `tb_pipelined_cpu.sv` | Processor pipeline |
| `tb_sync_bram.sv` | Synchronous BRAM |
| `tb_cpu_bram.sv` | CPU and BRAM integration |
| `tb_data_bus.sv` | Data bus |
| `tb_cpu_mmio.sv` | CPU and MMIO integration |
| `tb_bfs_engine.sv` | BFS search engine |
| `tb_bfs_mmio.sv` | BFS and MMIO integration |
| `tb_doom_game.sv` | Game logic |
| `tb_doom_hints.sv` | Route hint functionality |
| `tb_cpu_video.sv` | CPU and video integration |
| `tb_vga_renderer.sv` | VGA rendering |
| `tb_level_label.sv` | Level display |
| `tb_board_inputs.sv` | Board input conditioning |


## Vivado project and bitstream

Open [`vivado/maze_rv32i_zedboard.xpr`](vivado/maze_rv32i_zedboard.xpr) in Vivado 2025.2. The project uses the Zynq-7000 part `xc7z020clg484-1` and has top module `zedboard_doom_top`. Its saved Vivado folders and completed implementation run are included under `vivado/`.

To rebuild from the repository root:

```powershell
vivado -mode batch -source vivado/scripts/build_zedboard.tcl
```

The script runs synthesis and implementation, creates PPA reports in `output/ppa/`, and writes a bitstream to `output/bitstream/zedboard_doom.bit` when setup and hold timing pass. Temporary fresh-run data goes to `output/vivado-build/`.

## PPA results

The included reports are from the implemented ZedBoard design. Timing passed with zero failing setup or hold endpoints.

| Metric | Result |
| --- | ---: |
| Device | Zynq-7000 `xc7z020clg484-1` |
| Slice LUTs | 2,274 |
| Slice registers | 2,184 |
| BRAM tiles | 2.5 |
| Setup WNS | +0.221 ns |
| Hold WHS | +0.079 ns |
| Failing setup/hold endpoints | 0 / 0 |
| Estimated on-chip power | 0.265 W |


### Detailed implementation reports

| Report | File |
|---|---|
| Implementation timing | [implemented_timing.rpt](output/ppa/implemented_timing.rpt) |
| Resource utilization | [implemented_utilization.rpt](output/ppa/implemented_utilization.rpt) |
| Power estimation | [implemented_power.rpt](output/ppa/implemented_power.rpt) |
| Design Rule Check | [implemented_drc.rpt](output/ppa/implemented_drc.rpt) |
| BFS synthesis timing | [bfs_synthesis_timing.rpt](output/ppa/bfs_synthesis_timing.rpt) |
| BFS synthesis utilization | [bfs_synthesis_utilization.rpt](output/ppa/bfs_synthesis_utilization.rpt) |


See [`output/ppa`](output/ppa) for timing, utilization, power, and DRC reports. These are implementation estimates and reports for the configured Vivado design.

## Scope

This is an educational implementation of the project’s RV32I instruction subset. It uses aligned word accesses and programmable logic on the ZedBoard; it does not require a Zynq processing-system block.


