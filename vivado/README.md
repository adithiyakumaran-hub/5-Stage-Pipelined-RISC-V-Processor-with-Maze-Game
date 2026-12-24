# Vivado project and build

Open `maze_rv32i_zedboard.xpr` from this directory in Vivado. The project references `../rtl`, `../tb`, and `../constraints`; the saved `.runs`, `.sim`, `.srcs`, `.hw`, and `.ip_user_files` folders are included with the project snapshot.

To create a fresh implementation from the repository root, run:

```powershell
vivado -mode batch -source vivado/scripts/build_zedboard.tcl
```

Fresh reports are written to `output/ppa/`, the bitstream to `output/bitstream/`, and temporary implementation data to the ignored `output/vivado-build/` directory.
