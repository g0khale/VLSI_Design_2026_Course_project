* ===========================================================================
* cla_cells.inc : shared subcircuits for Part-I pre-layout (identical topology
* and sizing to 2C_cla_registered_full.cir). Every P1_*.cir file includes this.
* TSMC 180nm, VDD = 1.8V, lambda = 0.09um, L = 2*lambda = 0.18um
* ===========================================================================
.include 'TSMC_180nm.txt'
.param L_min=0.18u Wn_pg=0.54u Wp_pg=1.08u Wn_cla=0.54u Wp_cla=1.08u
.param Wn_sum=0.45u Wp_sum=0.90u Wn_ff=0.54u Wp_ff=1.08u Wn_buf=0.72u Wp_buf=1.44u
.param Wn_load=0.90u Wp_load=1.80u

.subckt TSPC_DFF d clk q qm vdd vss
Mp1 n_p1 d   vdd  vdd CMOSP W={Wp_ff} L={L_min}
Mp2 x    clk n_p1 vdd CMOSP W={Wp_ff} L={L_min}
Mn1 x    d   vss  vss CMOSN W={Wn_ff} L={L_min}
Mp3 y    clk vdd  vdd CMOSP W={Wp_ff} L={L_min}
Mn2 y    clk n_n2 vss CMOSN W={Wn_ff} L={L_min}
Mn3 n_n2 x   vss  vss CMOSN W={Wn_ff} L={L_min}
Mp4 qm   y   vdd  vdd CMOSP W={Wp_ff} L={L_min}
Mn4 qm   clk n_n3 vss CMOSN W={Wn_ff} L={L_min}
Mn5 n_n3 y   vss  vss CMOSN W={Wn_ff} L={L_min}
Mp5 q    qm  vdd  vdd CMOSP W={Wp_buf} L={L_min}
Mn6 q    qm  vss  vss CMOSN W={Wn_buf} L={L_min}
.ends

.subckt PG_CELL a b p g vdd vss
Mp_inv_a ab a vdd vdd CMOSP W={Wp_pg} L={L_min}
Mn_inv_a ab a vss vss CMOSN W={Wn_pg} L={L_min}
Mp_inv_b bb b vdd vdd CMOSP W={Wp_pg} L={L_min}
Mn_inv_b bb b vss vss CMOSN W={Wn_pg} L={L_min}
Mp_xor1 n_p1 ab vdd  vdd CMOSP W={Wp_pg} L={L_min}
Mp_xor2 p    b  n_p1 vdd CMOSP W={Wp_pg} L={L_min}
Mp_xor3 n_p2 a  vdd  vdd CMOSP W={Wp_pg} L={L_min}
Mp_xor4 p    bb n_p2 vdd CMOSP W={Wp_pg} L={L_min}
Mn_xor1 p    a  n_n1 vss CMOSN W={Wn_pg} L={L_min}
Mn_xor2 n_n1 b  vss  vss CMOSN W={Wn_pg} L={L_min}
Mn_xor3 p    ab n_n2 vss CMOSN W={Wn_pg} L={L_min}
Mn_xor4 n_n2 bb vss  vss CMOSN W={Wn_pg} L={L_min}
Mp_nand1 gb   a vdd  vdd CMOSP W={Wp_pg} L={L_min}
Mp_nand2 gb   b vdd  vdd CMOSP W={Wp_pg} L={L_min}
Mn_nand1 gb   a n_g1 vss CMOSN W={Wn_pg} L={L_min}
Mn_nand2 n_g1 b vss  vss CMOSN W={Wn_pg} L={L_min}
Mp_inv_g g gb vdd vdd CMOSP W={Wp_pg} L={L_min}
Mn_inv_g g gb vss vss CMOSN W={Wn_pg} L={L_min}
.ends

.subckt CLA_BLOCK p0 p1 p2 p3 g0 g1 g2 g3 c0 c1 c2 c3 c4 vdd vss
Mp_c1_1 n_c1_p1 p0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c1_2 n_c1_p1 c0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c1_3 c1b     g0 n_c1_p1 vdd CMOSP W={Wp_cla} L={L_min}
Mn_c1_1 c1b     g0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c1_2 c1b     p0 n_c1_n1 vss CMOSN W={Wn_cla} L={L_min}
Mn_c1_3 n_c1_n1 c0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mp_inv_c1 c1 c1b vdd vdd CMOSP W={Wp_cla} L={L_min}
Mn_inv_c1 c1 c1b vss vss CMOSN W={Wn_cla} L={L_min}
Mp_c2_1 n_c2_p1 p0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c2_2 n_c2_p1 c0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c2_3 n_c2_p2 g0 n_c2_p1 vdd CMOSP W={Wp_cla} L={L_min}
Mp_c2_4 n_c2_p2 p1 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c2_5 c2b     g1 n_c2_p2 vdd CMOSP W={Wp_cla} L={L_min}
Mn_c2_1 c2b     g1 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c2_2 c2b     p1 n_c2_n1 vss CMOSN W={Wn_cla} L={L_min}
Mn_c2_3 n_c2_n1 g0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c2_4 n_c2_n1 p0 n_c2_n2 vss CMOSN W={Wn_cla} L={L_min}
Mn_c2_5 n_c2_n2 c0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mp_inv_c2 c2 c2b vdd vdd CMOSP W={Wp_cla} L={L_min}
Mn_inv_c2 c2 c2b vss vss CMOSN W={Wn_cla} L={L_min}
Mp_c3_1 n_c3_p1 p0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c3_2 n_c3_p1 c0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c3_3 n_c3_p2 g0 n_c3_p1 vdd CMOSP W={Wp_cla} L={L_min}
Mp_c3_4 n_c3_p2 p1 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c3_5 n_c3_p3 g1 n_c3_p2 vdd CMOSP W={Wp_cla} L={L_min}
Mp_c3_6 n_c3_p3 p2 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c3_7 c3b     g2 n_c3_p3 vdd CMOSP W={Wp_cla} L={L_min}
Mn_c3_1 c3b     g2 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c3_2 c3b     p2 n_c3_n1 vss CMOSN W={Wn_cla} L={L_min}
Mn_c3_3 n_c3_n1 g1 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c3_4 n_c3_n1 p1 n_c3_n2 vss CMOSN W={Wn_cla} L={L_min}
Mn_c3_5 n_c3_n2 g0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c3_6 n_c3_n2 p0 n_c3_n3 vss CMOSN W={Wn_cla} L={L_min}
Mn_c3_7 n_c3_n3 c0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mp_inv_c3 c3 c3b vdd vdd CMOSP W={Wp_cla} L={L_min}
Mn_inv_c3 c3 c3b vss vss CMOSN W={Wn_cla} L={L_min}
Mp_c4_1 n_c4_p1 p0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_2 n_c4_p1 c0 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_3 n_c4_p2 g0 n_c4_p1 vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_4 n_c4_p2 p1 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_5 n_c4_p3 g1 n_c4_p2 vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_6 n_c4_p3 p2 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_7 n_c4_p4 g2 n_c4_p3 vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_8 n_c4_p4 p3 vdd     vdd CMOSP W={Wp_cla} L={L_min}
Mp_c4_9 c4b     g3 n_c4_p4 vdd CMOSP W={Wp_cla} L={L_min}
Mn_c4_1 c4b     g3 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_2 c4b     p3 n_c4_n1 vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_3 n_c4_n1 g2 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_4 n_c4_n1 p2 n_c4_n2 vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_5 n_c4_n2 g1 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_6 n_c4_n2 p1 n_c4_n3 vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_7 n_c4_n3 g0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_8 n_c4_n3 p0 n_c4_n4 vss CMOSN W={Wn_cla} L={L_min}
Mn_c4_9 n_c4_n4 c0 vss     vss CMOSN W={Wn_cla} L={L_min}
Mp_inv_c4 c4 c4b vdd vdd CMOSP W={Wp_cla} L={L_min}
Mn_inv_c4 c4 c4b vss vss CMOSN W={Wn_cla} L={L_min}
.ends

.subckt SUM_CELL p c s vdd vss
Mp_inv_p pb p vdd vdd CMOSP W={Wp_sum} L={L_min}
Mn_inv_p pb p vss vss CMOSN W={Wn_sum} L={L_min}
Mp_inv_c cb c vdd vdd CMOSP W={Wp_sum} L={L_min}
Mn_inv_c cb c vss vss CMOSN W={Wn_sum} L={L_min}
Mp_xor1 n_p1 pb vdd  vdd CMOSP W={Wp_sum} L={L_min}
Mp_xor2 s    c  n_p1 vdd CMOSP W={Wp_sum} L={L_min}
Mp_xor3 n_p2 p  vdd  vdd CMOSP W={Wp_sum} L={L_min}
Mp_xor4 s    cb n_p2 vdd CMOSP W={Wp_sum} L={L_min}
Mn_xor1 s    p  n_n1 vss CMOSN W={Wn_sum} L={L_min}
Mn_xor2 n_n1 c  vss  vss CMOSN W={Wn_sum} L={L_min}
Mn_xor3 s    pb n_n2 vss CMOSN W={Wn_sum} L={L_min}
Mn_xor4 n_n2 cb vss  vss CMOSN W={Wn_sum} L={L_min}
.ends

.subckt DUMMY_LOAD in out vdd vss
Mp_ld out in vdd vdd CMOSP W={Wp_load} L={L_min}
Mn_ld out in vss vss CMOSN W={Wn_load} L={L_min}
.ends

* Complete combinational 4-bit CLA core (4x PG_CELL + CLA_BLOCK + 4x SUM_CELL)
.subckt CORE a0 a1 a2 a3 b0 b1 b2 b3 c0 s0 s1 s2 s3 c4 vdd
XPG0 a0 b0 p0 g0 vdd 0 PG_CELL
XPG1 a1 b1 p1 g1 vdd 0 PG_CELL
XPG2 a2 b2 p2 g2 vdd 0 PG_CELL
XPG3 a3 b3 p3 g3 vdd 0 PG_CELL
XCLA p0 p1 p2 p3 g0 g1 g2 g3 c0 c1 c2 c3 c4 vdd 0 CLA_BLOCK
XSUM0 p0 c0 s0 vdd 0 SUM_CELL
XSUM1 p1 c1 s1 vdd 0 SUM_CELL
XSUM2 p2 c2 s2 vdd 0 SUM_CELL
XSUM3 p3 c3 s3 vdd 0 SUM_CELL
.ends
