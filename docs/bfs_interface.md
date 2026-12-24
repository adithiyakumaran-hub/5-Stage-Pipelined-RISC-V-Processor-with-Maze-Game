# BFS hint engine interface

The grid is 16 columns by 12 rows. Tile index = y * 16 + x, from 0 to 191.
Write one word per tile at 0x40000100 + 4 * index. Bit 0 is 1 for a wall
and 0 for a walkable tile. Grid writes are ignored while the engine is busy.
The map is initialized to walls at FPGA configuration and is retained on CPU reset.

| Address | Access | Meaning |
|---|---|---|
| 0x40000020 | W | Write bit 0 = 1 to start a search |
| 0x40000024 | R | Bit 0 busy, bit 1 done, bit 2 found, bit 3 has next step |
| 0x4000002C | R | Bit 8 valid, bits 1:0 direction |
| 0x40000030 | R/W | Player tile index, low 8 bits |
| 0x40000038 | R/W | Goal tile index, low 8 bits |
| 0x40000100–0x400003FC | W | Grid wall bits, one word per tile |

Directions are 0 up, 1 right, 2 down, 3 left. Ties use that order.
Switch 0 enables hints. Turning it off cancels a search and clears status.
The CPU writes the map and endpoints, starts the search, polls done, then reads
the hint when bit 8 is set. A start on the goal gives found=1 and has_step=0.
Invalid or blocked endpoints and unreachable goals give done=1, found=0.
Changing the map or endpoints while idle invalidates the previous result.
Writes to endpoints and grid while busy are ignored.

## Search cancellation

Writing bit 1 at 0x40000020 cancels the current search and clears status.
Cancellation takes priority if both command bits are set. The map and
endpoints are retained. The game cancels before changing the map or player.
