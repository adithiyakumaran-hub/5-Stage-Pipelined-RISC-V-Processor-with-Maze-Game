# MMIO address map

All accesses are aligned 32-bit words. Data RAM is 1 KiB at 0x00010000?0x000103FF.
MMIO reads return the value sampled at the rising edge. Writes take effect at that edge.
Unmapped and misaligned reads return zero. Such writes are ignored.

| Address | Access | Meaning |
|---|---|---|
| 0x40000000 | R | Logical buttons, low 5 bits |
| 0x40000004 | R | Switches, low 8 bits |
| 0x40000008 | R/W | LEDs, low 8 bits |
| 0x4000000C | R | CPU cycles |
| 0x40000010 | R | Load-stall cycles |
| 0x40000014 | R | Forwarded operand selections |
| 0x40000018 | R | Frame count |
| 0x4000001C | R | Retired instructions |
| 0x40000020 | W | BFS start command |
| 0x40000024 | R | BFS status |
| 0x40000028 | R | Redirect/flush count |
| 0x4000002C | R | BFS hint |
| 0x40000030 | R/W | Player position |
| 0x40000034 | R | Frames counted in the last one-second window |
| 0x40000038 | R/W | Goal position |
| 0x40000100–0x400003FC | W | Grid wall bits |

See bfs_interface.md for BFS control and status. Buttons and switches must be
synchronized and buttons debounced before connection to physical pins. Frame ticks must
be safely transferred into the CPU clock domain if the renderer uses another clock.


## Level indicator

| Address | Access | Meaning |
|---|---|---|
| 0x40000040 | R/W | Level code, low 2 bits. 0 hidden, 1 Easy, 2 Medium, 3 Hard |
