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
green at the same time. Two independent mechanisms guard this:

1. **Firmware interlock** (`PH_RED` routine): before entering green, a controller
   raises a request packet and waits a bounded number of steps for the peer's
   answer. The peer grants only if it is in red.
2. **Hardware interlock**: each controller raises an "I am green" flag on its `OB`
   port; that signal passes through a NOT gate into an AND gate on the *opposite*
   controller's green lamp, so the lamp cannot light while the peer is green.

---

## Repository contents

```
TrafficIntersection_Final/
├── asm/
│   ├── main_road.asm                Assembly source, DMC8 #1 (North–South)
│   └── side_road.asm                Assembly source, DMC8 #2 (East–West)
├── deeds/
│   ├── main_road.pbs                Circuit page: both processors, lamps, gates
│   ├── main_road_hw.mc8             DMC8 #1 emulator project (compiled program)
│   └── side_road_hw.mc8             DMC8 #2 emulator project (compiled program)
├── images/                          Simulation screenshots used in the report
├── README.md
└── Traffic_Intersection_Report.pdf  Project report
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
   `Load Project` → `main_road_hw.mc8`; same on the right block →
   `side_road_hw.mc8`.

   To rebuild from source instead: open the Code Editor of each block, paste the
   contents of the matching `.asm` file, press **Assemble**, then **Save As** into
   the `deeds/` folder.

4. Run the simulation: `Simulation > Run`, then **Enable**. Set the clock speed to
   **2 Hz** (the speed selector on the status bar).

5. Observe the lamps. The correct sequence is:

   - `NS_RED` on, `EW_GREEN` on — the two directions are in opposite phases
   - `EW_GREEN` off, `EW_YELLOW` on, `EW_PED_GREEN` off
   - `EW_RED` on, `NS_GREEN` on, `NS_PED_GREEN` on
   - `NS_GREEN` off, `NS_YELLOW` on, `NS_PED_GREEN` off
   - `NS_RED` on, `EW_GREEN` on — the cycle repeats

   **`NS_GREEN` and `EW_GREEN` are never lit in the same frame.** This is the safety
   property the whole design exists to guarantee.

---

## Port map

Both processors use the same port numbers; their memories are independent, so there
is no collision.

| Port | Direction | Main Road signal | Side Road signal |
|---|---|---|---|
| 00h | Input | vehicle sensor, emergency button | vehicle sensor, pedestrian button |
| 01h | Input | permission request line from the peer | permission request line from the peer |
| 02h | Input | current hour (heavy-hour test) | current hour |
| 03h | Output | RED / YELLOW / GREEN (NS) | RED / YELLOW / GREEN (EW) |
| 04h | Output | pedestrian lamps + interlock flag (bit 7) | pedestrian lamps + interlock flag (bit 7) |
| 05h | Output | interlock packet bus | interlock packet bus |
| 06h | Output | request strobe | request strobe |

---

## Assembly structure

Both programs use the same functional blocks:

| Routine | Purpose |
|---|---|
| `MAIN` | calls `READ_SENSOR` and `RUN_PHASE` in a fixed order |
| `INIT` | sets the stack pointer, clears state variables, lights the starting phase |
| `READ_SENSOR` | polling routine; manages the green interval |
| `RUN_PHASE` | dispatches to `PH_RED`, `PH_GREEN` or `PH_YELLOW` |
| `PH_RED` / `PH_GREEN` / `PH_YELLOW` | one phase each, including the transition |
| `REQ_PERMISSION` / `RELEASE_PERMISSION` | interlock packet exchange (reference implementation) |
| `LIGHT_RED` / `LIGHT_GREEN` / `LIGHT_YELLOW` | drive the lamp ports and the interlock flag |

Phase intervals are held in variables (`GREEN_NORMAL`, `GREEN_HEAVY`,
`YELLOW_TIME`, `RED_MIN`) so the mode logic can lengthen or shorten them without
touching the state machine itself.

The two controllers start in opposite phases: the Main Road begins in RED, the Side
Road in GREEN. Because they run at the same rate half a cycle apart, one is green
exactly while the other is red.

---

## Known limitation

The firmware interlock was written as a packet exchange over ports `OC`/`OD`, with
the peer's reply read back from an input port. **This DEEDS version does not allow
input port lines to be declared** — the Port Setting dialogue assigns addresses
only and offers no control for selecting which bits are inputs. An `IN A,(01h)`
instruction therefore halts the simulation with
`instruction tried to read undefined input lines`; the sensor and clock inputs are
affected by the same limitation.

The delivered simulation therefore demonstrates the **hardware interlock** (the
`OB` bit 7 flag through the NOT/AND gates together with phase timing), which needs
no input port at all. The complete packet protocol — format, checksum, grant and
release commands, bounded wait — is retained in the source as the hardware-ready
implementation. `READ_SENSOR` remains the polling routine, called on every pass of
the main loop.

The DMC8 interrupt facility was not used: the design deliberately keeps the main
loop free of blocking waits.

---

## References

[1] G. Donzellini, A. M. Garavagno, L. Oneto, *Introduction to Microprocessor-Based
and Systems Design*. Course textbook; Chapter 4 supplied the example systems and
exercises used as reference material.

[2] Digital Electronics DEEDS — https://www.digitalelectronicsdeeds.com
