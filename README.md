# Registered 4-bit CLA Adder and SIMD-Reconfigurable 8-bit Adder

Course project for **VLSI Design (Monsoon 2026), IIIT Hyderabad**: transistor-level design, layout and post-layout characterisation of a registered 4-bit carry look-ahead adder, its extension to a SIMD-reconfigurable 8-bit adder, and a Verilog / FPGA implementation of both.

**Author:** Aditya Mandar Gokhale (2025102108)

---

## Project Overview

- **Technology:** TSMC 180 nm (BSIM3 models `CMOSN` / `CMOSP`), **V<sub>DD</sub> = 1.8 V**
- **Channel length:** L = 2λ = 0.18 µm (λ = 0.09 µm)
- **Output load:** every output drives an inverter with W<sub>p</sub>/W<sub>n</sub> = 20λ/10λ
- **Logic style:** static CMOS with a fully flattened look-ahead (every carry is a single AOI gate plus an inverter)
- **Registers:** 11-transistor true single-phase clock (TSPC) flip-flops on the inputs and outputs
- **Device sizing (W<sub>p</sub>/W<sub>n</sub>):** PG / CLA / DFF 12λ/6λ, sum cell 10λ/5λ, DFF output buffer 16λ/8λ

---

## Architecture and Modules

```
         clk                                                        clk
          |                                                          |
  A[3:0] -+-> [ 9x TSPC DFF ] --> [ 4x PG cell ] --> [ CLA block ] --> [ 4x SUM cell ] --> [ 5x TSPC DFF ] --> S[3:0], Cout
  B[3:0]      (input register)     p_i = a_i ^ b_i    c1..c4 (AOI)      s_i = p_i ^ c_i     (output register)
  Cin                              g_i = a_i . b_i

  SIMD 8-bit:   [A,B 3:0] -> CLA0 --C4--> [ carry gate: c_mid = NOR(~C4, MODE) ] --> CLA1 <- [A,B 7:4]
                MODE = 0 : one 8-bit adder        MODE = 1 : two independent 4-bit adders
```

**Part I: Registered 4-bit CLA (Q1–Q11)**
- Boolean equations and block diagram, transistor schematics (330 transistors), block-level simulation
- TSPC flip-flop clock-to-Q, setup and hold time
- MAGIC layouts of every block, stick diagrams, schematic vs extracted comparison
- Pre-layout worst-case delay and maximum clock frequency
- Floor plan, complete flat layout (DRC clean, LVS matched), post-layout simulation
- Post-layout critical path, f<sub>max</sub>, power and power-delay product

**Part II: SIMD 8-bit adder (Q1–Q4)**
- Two CLA blocks joined by a 6-transistor carry gate controlled by `SIMD_MODE`
- Carry-gate design and layout, worst-case delay in both modes
- Delay, power and EDP penalties against a baseline 8-bit adder (no gate)

**Part III: Verilog and FPGA (Q1–Q2)**
- Behavioural Verilog for both designs with self-checking testbenches (Icarus Verilog, GTKWave)
- Implementation on a RealDigital Boolean board (Spartan-7): switch / LED tests, and oscilloscope tests using a switch-controlled 100 MHz clock enable and the servo header pins

---

## Repository Directory Structure

```
.
├── Aditya Mandar Gokhale 2025102108.pdf   # project report
├── Course_project_vlsid2026_Due1Dec2026.pdf
├── Part1_CLA4/
│   ├── Q02_Transistor_Schematics/        # cell netlists (cla_cells.inc) and schematics
│   ├── Q03_Block_Simulations/            # PG, sum, CLA block and full-adder functional sims
│   ├── Q04_DFF_Timing/                   # TSPC clock-to-Q, setup and hold
│   ├── Q05_Block_Layouts/
│   │   ├── layouts/                      # .mag files and extracted .spice
│   │   ├── stick_diagrams/
│   │   ├── magic_screenshots/
│   │   └── pre_vs_post_sims/             # schematic vs extracted block delays
│   ├── Q06_Full_Adder_Prelayout/         # worst-case delay and fmax (pre-layout)
│   ├── Q07_Floorplan/
│   ├── Q08_Full_Layout_Postlayout/
│   │   ├── layout/                       # CLA4_FULL.mag, extracted and probe netlists
│   │   ├── magic_screenshots/
│   │   └── sims/
│   ├── Q09_Critical_Path_Delay/
│   └── Q10_Q11_fmax_Power_PDP/
├── Part2_SIMD/
│   ├── Q1_SIMD_Adder8/                   # layout, MAGIC screenshots, functional sims
│   ├── Q2_Carry_Gate/
│   ├── Q3_Delay_Both_Modes/
│   └── Q4_Penalties_EDP/                 # includes the baseline 8-bit adder layout
└── Part3_Verilog_FPGA/
    ├── Q1_Behavioural_Simulation/
    │   ├── rtl/  tb/  gtkwave/  results/
    └── Q2_FPGA_Implementation/
        ├── CLA4_LED_Tests/   SIMD8_LED_Tests/
        ├── CLA4_DSO_Tests/   SIMD8_DSO_Tests/
        └── vivado_screenshots/
```

Each simulation folder holds the NGSPICE deck, its console output and the plots it produces. Every deck includes its model and cell files with relative paths, so it runs directly with `ngspice <file>.cir`.

---

## Toolchain

| Tool | Use |
|---|---|
| **NGSPICE** | transient, DC and `.measure` simulations (pre- and post-layout) |
| **MAGIC** (`SCN6M_DEEP.09.tech27`) | layout, DRC, extraction (`extract all`, `ext2spice cthresh 0`) |
| **Icarus Verilog + GTKWave** | behavioural simulation and waveform viewing |
| **Xilinx Vivado** | synthesis, implementation, timing and bitstream for the xc7s50csga324-1 |
| **RealDigital Boolean board + oscilloscope** | LED tests and on-board delay measurements |

---

## Key Simulation Guidelines

- **Plot titles** follow `name-rollno-question-description`, e.g. `Aditya_Gokhale-2025102108-P1-Q6-reg_adder_registered_outputs`.
- **Delay** is measured from the 50 % point of the switching input to the *last* 50 % crossing of the output (`CROSS=LAST`), so glitching outputs are timed until they settle.
- **Setup and hold** are found where clock-to-Q degrades by 10 %.
- **Maximum frequency:** f<sub>max</sub> = 1 / (t<sub>pcq</sub> + t<sub>pd,max</sub> + t<sub>setup</sub>), confirmed by a clock-period sweep (wrong bits and glitching outputs counted per period).
- **Power:** P<sub>avg</sub> = (V<sub>DD</sub>/T) ∫ i<sub>DD</sub> dt, PDP = P<sub>avg</sub> · t<sub>pd</sub>, EDP = P<sub>avg</sub> · t<sub>pd</sub><sup>2</sup>.
- **Penalties (Part II):** Penalty (%) = (X<sub>SIMD</sub> − X<sub>base</sub>) / X<sub>base</sub> × 100, each adder powered from its own V<sub>DD</sub> source.
- **Post-layout** runs use extracted netlists with every junction area and wiring capacitance; internal nodes are reached through a probe-port copy of the netlist.

---

## Key Results

| Quantity | Pre-layout | Post-layout |
|---|---|---|
| TSPC t<sub>cq</sub> (Q 1→0) / t<sub>setup</sub> / t<sub>hold</sub> | 100.0 / 34 / 26 ps | 145.8 / 66 / 38 ps |
| 4-bit CLA worst-case t<sub>pd</sub> | 521.5 ps | 1114.4 ps |
| Registered adder f<sub>max</sub> (simulated) | 1.5625 GHz | 655.7 MHz |
| Average power at f<sub>max</sub> / PDP | 1227.76 µW / 640.2 fJ | 1039.95 µW / 1158.95 fJ |
| SIMD worst-case delay, mode 0 / mode 1 / baseline | 1052.5 / 533.8 / 993.8 ps | 2224.6 / 1163.2 / 2137.1 ps |
| SIMD penalty: delay / power / EDP | +24.9 / +2.8 / +60.4 % | +26.4 / +3.0 / +64.6 % |
| 4-bit CLA on FPGA (Vivado, 100 MHz) | | WNS +4.47 ns, WHS +0.151 ns, 0.109 W |

Full method, plots and discussion for every question are in the project report: [`Aditya Mandar Gokhale 2025102108.pdf`](./Aditya%20Mandar%20Gokhale%202025102108.pdf).
