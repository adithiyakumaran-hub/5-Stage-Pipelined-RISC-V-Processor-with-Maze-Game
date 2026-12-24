## Repository layout

```text
doom-maze-rv32i-zedboard/
├── README.md                  # Description, motivation, architecture, BFS, controls and demo
├── rtl/                       # CPU, game logic, BFS, memories, video and board top
├── tb/                        # Testbenches, vectors and reference generators
├── constraints/               # ZedBoard pin and clock constraints
├── vivado/                    # Project file, saved project/run/simulation files and scripts
├── output/
│   ├── images/                # Physical VGA output photos and level previews
│   ├── ppa/                   # Timing, utilization, power and DRC reports
│   └── bitstream/             # Fresh bitstream output from the build script
└── docs/                      # Additional MMIO, BFS, video and board notes
```
