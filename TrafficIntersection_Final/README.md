# Smart Traffic Intersection Controller

A four-way traffic intersection controller built on **two DMC8 microcomputers**,
written entirely in DMC8 Assembly and simulated in the **DEEDS** digital circuit
simulator.

Saliha KAPO — Student ID 25040102005
Microprocessor-Based Systems Design — Final Project

---

## What the project does

The intersection is controlled by two independent controllers rather than one:

| Processor | Role | Owns |
|---|---|---|
| DMC8 #1 | Main Road Controller (North–South) | NS vehicle sensor, NS and pedestrian lamps, phase timing |
| DMC8 #2 | Side Road Controller (East–West) | EW vehicle sensor, pedestrian button, EW and pedestrian lamps |

Each controller runs its own three-state phase machine — **RED → GREEN → YELLOW → RED** —
reading its own inputs and driving its own lamps. They never share a program, a
memory space or a timing variable.

The safety rule of the intersection is that the two directions must never display
green at the same time. Two mechanisms guard this:

1. **Software interlock** (`PH_RED` routine): before entering green, a controller
   checks the peer's green flag and waits if the peer is green.
2. **Hardware interlock**: each controller raises a "I am green" flag on its `OB`
   port; that signal passes through a NOT gate into an AND gate on the *opposite*
   controller's green lamp, so the lamp cannot light while the peer is green.

---

## Repository contents

```
TrafficIntersection/
├── asm/
│   ├── main_road.asm          Assembly source, DMC8 #1 (North–South)
│   └── side_road.asm          Assembly source, DMC8 #2 (East–West)
├── deeds/
│   ├── main_road.pbs          Circuit page: both processors, lamps, gates
│   ├── main_road.mc8          DMC8 #1 emulator project (compiled program)
│   └── side_road.mc8          DMC8 #2 emulator project (compiled program)
├── report/
│   └── Traffic_Intersection_Report.docx
├── images/                    Simulation screenshots used in the report
└── README.md
```

---

## How to run the project

Requirements: **DEEDS Digital Circuit Simulator**
(https://www.digitalelectronicsdeeds.com), any recent version.

1. Open DEEDS and load `deeds/main_road.pbs`. Both DMC8 blocks are on this page.
2. Select each Microcomputer block and confirm its configuration:

   | Setting | Value |
   |---|---|
   | CPU | DMC8 |
   | Clock | 10 MHz |
   | ROM | 16 kB |
   | RAM | 32 kB |
   | Input ports | IA 00h, IB 01h, IC 02h, ID 07h |
   | Output ports | OA 03h, OB 04h, OC 05h, OD 06h |

3. Load the compiled programs: `<Current instruction>` on the left block →
   `Load Project` → `main_road.mc8`; same on the right block → `side_road.mc8`.

   To rebuild from source instead: open the Code Editor of each block, paste the
   contents of the matching `.asm` file, press **Assemble**, then
   **Save As** into the `deeds/` folder.

4. Run the simulation: `Simulation > Run`, then **Enable**. Set the clock speed
   to **2 Hz** (the speed selector on the status bar).

5. Observe the lamps. The correct sequence is:

   - `NS_RED` on, `EW_RED` on — both directions stopped
   - `NS_GREEN` on, `EW_RED` still on — main road running
   - `NS_YELLOW` on, then back to `NS_RED`
   - `EW_GREEN` on, `NS_RED` still on — side road running
   - `EW_YELLOW`, then back to `EW_RED`

   **`NS_GREEN` and `EW_GREEN` are never lit in the same frame.** This is the
   safety property the whole design exists to guarantee.

---

## Port map

Both processors use the same port numbers; their memories are independent, so
there is no collision.

| Port | Direction | Main Road signal | Side Road signal |
|---|---|---|---|
| 00h | Input | vehicle sensor, emergency button | vehicle sensor, pedestrian button |
| 01h | Input | peer request line | peer request line |
| 02h | Input | hour (heavy-hour test) | hour |
| 03h | Output | RED / YELLOW / GREEN (NS) | RED / YELLOW / GREEN (EW) |
| 04h | Output | pedestrian lamps + interlock flag (bit 7) | pedestrian lamps + interlock flag (bit 7) |
| 05h | Output | interlock packet bus | interlock packet bus |
| 06h | Output | interlock strobe | interlock strobe |

---

## Assembly structure

Both programs use the same functional blocks:

| Routine | Purpose |
|---|---|
| `MAIN` | calls `READ_SENSOR` and `RUN_PHASE` in a fixed order |
| `INIT` | sets the stack pointer, clears state variables, lights red |
| `READ_SENSOR` | polling routine; updates the green interval |
| `RUN_PHASE` | dispatches to `PH_RED`, `PH_GREEN` or `PH_YELLOW` |
| `PH_RED` / `PH_GREEN` / `PH_YELLOW` | one phase each, including the transition |
| `REQ_PERMISSION` / `RELEASE_PERMISSION` | interlock packet exchange |
| `LIGHT_RED` / `LIGHT_GREEN` / `LIGHT_YELLOW` | drive the lamp output ports |

Phase intervals are held in variables (`GREEN_NORMAL`, `GREEN_HEAVY`,
`YELLOW_TIME`, `RED_MIN`) so the mode logic can lengthen or shorten them without
touching the state machine itself.

---

## Known limitation

The interlock protocol was originally written as a packet exchange over ports
`OC`/`OD`, with the peer's reply read back from an input port. **DEEDS does not
allow input port lines to be declared in this version**, so an `IN A,(01h)`
instruction halts the simulation with
`instruction tried to read undefined input lines`.

The delivered simulation therefore uses the hardware interlock (the `OB` bit 7
flag through NOT/AND gates) together with phase timing, and the packet-based
routine remains in the source as the reference implementation of the protocol.
The interrupt facility of the DMC8 was not used: the design deliberately keeps
the main loop free of blocking waits.

---

## References

[1] G. Donzellini, A. M. Garavagno, L. Oneto, *Introduction to Microprocessor-Based
and Systems Design*. Course textbook; Chapter 4 supplied the example systems and
exercises used as reference material.

[2] Digital Electronics DEEDS — https://www.digitalelectronicsdeeds.com
