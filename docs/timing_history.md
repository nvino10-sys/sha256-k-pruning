# Design Iteration History
### SHA-256 K-Constant Pruning ASIC — RTL to Timing Closure
**Astropelion Labs — Nicholas Corvino — 2026**

---

## Overview

This document records the design iterations from initial implementation through final timing closure on SKY130 130nm at 40MHz. Each iteration documents the problem identified, analysis performed, solution applied, and result observed.

```
Tool:    OpenLane 2 / OpenROAD / Yosys
Process: SKY130 130nm
Target:  Timing closure with positive setup slack across all corners
```

---

## V1 — Initial Implementation

**Architecture:** Combinatorial W expansion, single core, rolled implementation
**Clock target:** 4.3MHz

**Result:** Timing closure achieved. Proof of concept confirmed.

**Observation:** Combinatorial W expansion produced a 48ns critical path from the W[16] dependency chain. Acceptable at 4.3MHz. Not scalable to higher frequencies.

---

## V2 – V4 — Regional W Register Experiments

**Architecture:** Attempted regional placement constraints on W registers

**Problem:** OpenLane placement constraint directives not respected by global placer. Cells placed by congestion and timing analysis regardless of specified regions.

**Result:** No improvement. Placement constraints abandoned as unreliable in this flow.

**Finding:** Wire distribution to W registers was the root bottleneck. Regional constraints were the wrong tool — architectural pipelining was required.

---

## V5 — Dual Scheduler Introduction

**Architecture:** Two message schedule instances, unstructured W expansion
**Clock target:** 70MHz

**Problem:** Routing congestion failure. WNS: -195ns.

**Analysis:** Unstructured W expansion created high-fanout combinatorial paths. Two scheduler instances increased wire count without reducing critical path depth.

---

## V6 — Pipelined Message Schedule, 4-Stage Groups

**Architecture:** 4-stage pipelined W expansion, dual schedulers
**Clock target:** 70MHz

**Progress:** WNS improved from -195ns to -10.21ns.

**Problem:** Critical path endpoint in scheduler stage 4, W[39][30].

**Analysis:** Stage 4 was computing W[33] through W[39] — a group of 7 values. The odd/even interleaving of the W expansion dependency chain created a 4-hop combinatorial path:

```
W[33] → W[35] → W[37] → W[39]  =  4 hops × ~2ns/hop = ~8ns
```

Exceeding the 14.28ns budget after clock tree insertion delay.

**Finding:** Group size determines maximum hop count. Groups of 6+ values create 3–4 hop chains due to odd/even interleaving. Groups of exactly 4 guarantee a maximum 2-hop chain at all positions throughout the 48-value expansion.

---

## V7 — T1 Pipeline Split + Corrected Scheduler (Partial)

**Architecture:** T1 computation split across two half-stages, scheduler partially corrected
**Clock target:** 70MHz

**Progress:** WNS improved to -3.767ns at 2700×2700µm die.

**Problem:** Stages 7, 8, 9 of the message schedule incorrectly implemented with 8-value groups:

```
Stage 7: W[40-47]  = 8 values → 4-hop chain  ❌
Stage 8: W[48-55]  = 8 values → 4-hop chain  ❌
Stage 9: W[56-63]  = 8 values → 4-hop chain  ❌
```

**Additional finding:** SDC constraints file retained 14.28ns clock period (70MHz) across all runs. OpenLane uses constraints.sdc as the authoritative clock definition — config.json clock period is superseded by SDC when both are present. All prior clock period adjustments via config.json had no effect.

**Diagnostic:** WNS invariance to nominal clock period changes is diagnostic of SDC override.

---

## V8 — 12-Stage Scheduler + SDC Correction

**Architecture:** 12-stage pipelined W expansion (4 values per stage throughout), T1 split, corrected SDC
**Clock target:** 40MHz (25ns period)

**Scheduler — all 12 stages at exactly 4 W values:**

```
Stage 1:  W[16-19]    Stage 5:  W[32-35]    Stage 9:  W[48-51]
Stage 2:  W[20-23]    Stage 6:  W[36-39]    Stage 10: W[52-55]
Stage 3:  W[24-27]    Stage 7:  W[40-43]    Stage 11: W[56-59]
Stage 4:  W[28-31]    Stage 8:  W[44-47]    Stage 12: W[60-63]
```

Maximum 2-hop combinatorial depth guaranteed at all stages.

**SDC correction:** constraints.sdc updated to 25ns period. All subsequent STA reflects actual target.

**Iteration 1 — 2700×2700µm at 50% density:**

```
Setup result:  WNS +0.100ns  — CLOSED  ✅
Hold result:   73,775 hold buffers required
               1,757 instances failed detailed placement  ❌
```

Analysis: Hold buffers consumed ~40% of available whitespace, insufficient margin for full placement.

**Iteration 2 — 3000×3000µm at 45% density:**

```
Setup result:  WNS +0.100ns  — CLOSED  ✅
Hold result:   73,775 hold buffers — all placed  ✅
DRC:           Clean  ✅
LVS:           Clean  ✅
Routing:       Complete  ✅
```

At 45% density, 3000×3000µm provides adequate whitespace (~4,950,000µm²) for complete hold buffer placement with margin.

---

## Post-Signoff: Multi-Corner Static Timing Analysis

Following initial timing closure, full multi-corner STA was performed across nine PVT corners:

| Corner | Setup WNS (ns) | Hold WNS (ns) |
|--------|---------------|---------------|
| **Overall (worst-case)** | **+2.0504** | **+0.0784** |
| nom_tt_025C_1v80 | +13.7589 | +0.2986 |
| nom_ss_100C_1v60 | +2.4695 | +0.8267 |
| nom_ff_n40C_1v95 | +17.8755 | +0.0893 |
| max_ss_100C_1v60 | +2.0504 | +0.8068 |
| max_ff_n40C_1v95 | +17.6871 | +0.0784 |
| min_ss_100C_1v60 | +2.8692 | +0.8215 |
| min_ff_n40C_1v95 | +18.0467 | +0.0815 |

**Setup violations: 0 across all corners.**
**Hold violations: 0 across all corners.**

The worst-case WNS of +2.0504ns (max_ss_100C_1v60) is the reported signoff figure. The nominal WNS of +13.7589ns implies typical silicon will operate substantially above the 40MHz signoff target.

---

## Gate-Level Simulation

Post-route GLS using the final netlist with back-annotated SDF timing:

```
Result:   PASS — all NIST FIPS 180-4 SHA-256 test vectors correct
Latency:  131 clock cycles (pipeline fill, GLS-verified)
Throughput: 1 hash per clock cycle (steady state)
```

The 131-cycle GLS-measured latency vs. the 142-stage theoretical pipeline depth reflects that valid output is produced before all internal stages are fully flushed.

---

## Final Configuration

```
Process:          SKY130 130nm
Tool:             OpenLane 2
Die size:         3000×3000µm
Density:          45%
Clock period:     25ns (40MHz)
Pipeline stages:  142 (1 + 12 + 128 + 1)
GLS latency:      131 cycles (verified)
Throughput:       1 hash/cycle
Hash rate:        40,000,000 H/s
Total cells:      203,173
Flip-flops:       88,104
K-pruning cells:  2,737 removed (synthesis-confirmed)
WNS (worst):      +2.0504ns  (max_ss_100C_1v60)
WNS (nominal):    +13.7589ns (nom_tt_025C_1v80)
Setup viol.:      0 (all corners)
Hold viol.:       0 (all corners)
DRC:              PASSED
LVS:              PASSED
Status:           RTL to GDS complete
```

---

## Key Findings

**Groups of 4:** The W expansion dependency chain creates odd/even interleaving producing a maximum 2-hop combinatorial path within groups of exactly 4 values. Any larger group size violates this bound at some positions. This rule holds for all 12 stages and all 48 expansion values.

**SDC precedence:** When constraints.sdc is present in OpenLane, it takes precedence over config.json clock period settings.

**Hold buffer density:** A 142-stage pipeline requires ~73,000 hold buffers post-CTS. Die size and density must account for this whitespace requirement beyond logic cell area alone.

**T1 split:** Splitting T1 across two half-stages converts a ~20ns combinatorial path into ~12ns + ~8ns. T2 runs in parallel with the second half at ~8ns, adding no additional latency.

**K-pruning cascading surplus:** Yosys removed 2,737 cells attributable to K-constant pruning — 30% above the 2,110-cell first-order theoretical minimum. This surplus arises from synthesis-induced cascading constant propagation through carry chains and multi-level constant folding across the T1 computation boundary.

---

*Astropelion Labs 2026.*
