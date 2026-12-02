* ===========================================================================
* PART-II pre-layout cells (needs cla_cells.inc included BEFORE this file)
* ===========================================================================
* CARRY_GATE : carry-gating cell between CLA0 and CLA1
*   co = ci AND (NOT mode)  =  NOR( ci_bar , mode )
*   mode = SIMD_MODE. mode = 0 -> co = ci (carry passes, 8-bit adder)
*                     mode = 1 -> co = 0  (carry blocked, two 4-bit adders)
*   static CMOS: inverter (ci -> ci_bar) + 2-input NOR. 6 transistors,
*   same 12λ/6λ sizing as the rest of the CLA logic.
.subckt CARRY_GATE ci mode co vdd vss
Mp1 cib ci   vdd vdd CMOSP W={Wp_cla} L={L_min}
Mn1 cib ci   vss vss CMOSN W={Wn_cla} L={L_min}
Mp2 nx  cib  vdd vdd CMOSP W={Wp_cla} L={L_min}
Mp3 co  mode nx  vdd CMOSP W={Wp_cla} L={L_min}
Mn2 co  cib  vss vss CMOSN W={Wn_cla} L={L_min}
Mn3 co  mode vss vss CMOSN W={Wn_cla} L={L_min}
.ends

* SIMD-reconfigurable 8-bit adder: CLA0 (bits 3..0) -> CARRY_GATE -> CLA1 (bits 7..4)
.subckt SIMD_ADDER8 a0 a1 a2 a3 a4 a5 a6 a7 b0 b1 b2 b3 b4 b5 b6 b7 cin mode
+ s0 s1 s2 s3 s4 s5 s6 s7 c4 c8 vdd
XCLA0 a0 a1 a2 a3 b0 b1 b2 b3 cin s0 s1 s2 s3 c4 vdd CORE
XGATE c4 mode cm vdd 0 CARRY_GATE
XCLA1 a4 a5 a6 a7 b4 b5 b6 b7 cm  s4 s5 s6 s7 c8 vdd CORE
.ends

* Baseline direct 8-bit adder: CLA0 cout wired straight to CLA1 cin
.subckt BASE_ADDER8 a0 a1 a2 a3 a4 a5 a6 a7 b0 b1 b2 b3 b4 b5 b6 b7 cin
+ s0 s1 s2 s3 s4 s5 s6 s7 c4 c8 vdd
XCLA0 a0 a1 a2 a3 b0 b1 b2 b3 cin s0 s1 s2 s3 c4 vdd CORE
XCLA1 a4 a5 a6 a7 b4 b5 b6 b7 c4  s4 s5 s6 s7 c8 vdd CORE
.ends
