# ZedBoard integration

Top module: zedboard_doom_top. The programmable logic uses the 100 MHz PL
clock and an MMCM to generate 25.2 MHz for VGA. Clock lock controls reset
release in each domain. The directional buttons are synchronized and
debounced for 20 ms. The center button restarts the current maze.

| Board control | Action |
|---|---|
| Up / Right / Down / Left | Move the marine |
| Center | Restart |
| SW0 | Toggle shortest-path hints |
| SW2:SW1 = 00 | Easy |
| SW2:SW1 = 01 | Medium |
| SW2:SW1 = 10 or 11 | Hard |
| LD7 | Win indicator |

The VGA footer displays the selected level. Connect a VGA monitor to the
board VGA connector. The XDC assumes Vadj is 1.8 V for banks 34 and 35.
Check the board jumper setting before programming. Pin assignments follow
Digilent's ZedBoard master XDC.

The game program is sim/vectors/doom_game.mem. Add it to the design
sources so synthesis can initialize instruction memory. Set the top to
zedboard_doom_top. The batch script tools/vivado/build_zedboard.tcl runs
synthesis and implementation and writes a bitstream when setup timing
passes. Outputs are in build/zedboard.

Physical board programming and VGA output require a connected ZedBoard.
