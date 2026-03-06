# Architecture
### SHA-256 K-Constant Adder Pruning ASIC
**Astropelion Labs — Nicholas Corvino — 2026**

---

## Overview

A fully pipelined SHA-256 mining ASIC implementing a novel gate-level optimization derived from a mathematical property of the SHA-256 specification. The design processes one complete SHA-256 hash per clock cycle at sustained throughput, achieving 40,000,000 hashes per second at 40 MHz on SKY130 130nm.

The optimization targets the 64 fixed round constants (K values) defined by the SHA-256 specification. By hardcoding these constants at design time rather than routing them as signals, synthesis tools automatically generate asymmetric adder trees where zero-bit positions require no gate logic. Yosys confirmed removal of 2,737 cells attributable to K-constant pruning — 30% above the theoretical gate-count minimum due to cascading constant propagation through carry chains.

---

## The Core Innovation

### What Standard Implementations Do

Every SHA-256 hardware implementation following the standard reference routes K constants as runtime signals:

```verilog
// Standard approach — K routed as signal, selected by MUX at runtime
T1 = h + Sigma1(e) + Ch(e,f,g) + K[round] + W[round];
```

Synthesis tools receiving a 32-bit signal input generate general-purpose adder trees capable of handling any value at that input — including bit positions that the K constant will never exercise. These gates are instantiated, consume area, and switch on every clock cycle.

### What This Design Does

K constants are resolved at elaboration time per pipeline stage:

```verilog
// K hardcoded at design time — synthesis sees a literal constant
// STAGE_NUM is a parameter; K_const(STAGE_NUM) returns a literal value
T1 = h + Sigma1(e) + Ch(e,f,g) + K_const(STAGE_NUM) + W[STAGE_NUM];
```

The synthesis tool sees an adder with one fixed input and generates an asymmetric adder tree — gates exist only where the K constant bit is 1. Gates for zero bit positions are pruned automatically. Each of the 64 pipeline stages produces a structurally distinct adder tree.

### The Bit Analysis

```
Total bit positions:       64 rounds × 32 bits = 2,048
Zero bits (prunable):      1,055  (51.5%)
One bits (gate required):    993  (48.5%)
```

This optimization is process-independent. The K constants are defined by the SHA-256 specification and are immutable regardless of technology node.

---

## Pipeline Architecture

Total: **142 registered stages.** GLS-verified latency: **131 cycles.** Throughput: **1 hash per clock cycle.**

```
┌─────────────┐   ┌──────────────────────┐   ┌──────────────────────────────┐   ┌────────┐
│ BLOCK REG   │ → │ MESSAGE SCHEDULE     │ → │ ROUND PIPELINE               │ → │ OUTPUT │
│ 1 stage     │   │ 12 stages            │   │ 128 half-stages              │   │ 1 stage│
│ 1 cycle     │   │ 12 cycles            │   │ 64 rounds × 2 half-stages    │   │ 1 cycle│
└─────────────┘   └──────────────────────┘   └──────────────────────────────┘   └────────┘
                   W[16-63] expanded            K hardcoded per half-stage
                   in groups of 4               T1 split: ~12ns + ~8ns
```

---

## Message Schedule Pipeline

### The Problem

The SHA-256 message schedule dependency chain:

```
W[i] = sigma1(W[i-2]) + W[i-7] + sigma0(W[i-15]) + W[i-16]
```

Computing all 48 values (W[16]–W[63]) combinatorially produces a critical path exceeding 40 ns at 130nm — far beyond a 25 ns clock budget.

### The Solution — Groups of 4

Pipelined across 12 stages, each computing exactly 4 W values:

```
Stage 1:  W[16-19]    Stage 4:  W[28-31]    Stage 7:  W[40-43]    Stage 10: W[52-55]
Stage 2:  W[20-23]    Stage 5:  W[32-35]    Stage 8:  W[44-47]    Stage 11: W[56-59]
Stage 3:  W[24-27]    Stage 6:  W[36-39]    Stage 9:  W[48-51]    Stage 12: W[60-63]
```

### Why Exactly 4 Values Per Stage

The W dependency chain creates odd/even interleaving patterns. Within a group of N values, maximum combinatorial hop count scales with group size:

```
Group of 4:  max 2 hops  (~4 ns at 130nm)   ✅ fits in 25 ns period
Group of 8:  max 4 hops  (~8 ns at 130nm)   ✅ but reduces margin
Group of 16: max 8 hops  (~16 ns at 130nm)  ❌ marginal with clock tree skew
```

Groups of 4 guarantee a maximum 2-hop combinatorial depth for all 12 stages and all 48 expansion values.

### Dual Scheduler Instances

Two identical message schedule pipeline instances — one serving round stages 0–31, one serving 32–63. The placer naturally separates them to opposite die halves based on fanout connectivity, reducing average wire length to the W register bank by approximately 50%.

---

## Round Pipeline

### T1 Critical Path

```
T1 = h + Sigma1(e) + Ch(e,f,g) + K[t] + W[t]   (~17-20 ns combined at 130nm)
T2 = Sigma0(a) + Maj(a,b,c)
```

T1 is a five-input addition chain exceeding a single clock cycle budget at 40 MHz.

### T1 Pipeline Split

T1 is divided across two half-stages per round:

```
Half-stage 2g   (even):   T1_pre = h + Sigma1(e) + Ch(e,f,g)        (~12 ns)

Half-stage 2g+1 (odd):    T1     = T1_pre + K[g] + W[g]             (~8 ns)
                           T2     = Sigma0(a) + Maj(a,b,c)           (~8 ns, parallel)
                           State  = {T1+T2, a, b, c, d+T1, e, f, g}
```

K[g] appears in the odd half-stage as a hardcoded literal. This is where synthesis performs K-constant pruning. T2 runs in parallel with the second T1 half — both fit within the 25 ns clock period.

### Half-Stage Count

```
64 rounds × 2 half-stages = 128 half-stages total
```

---

## Physical Implementation

### Key Numbers

```
Tool:              OpenLane 2 / OpenROAD / Yosys
PDK:               SkyWater SKY130 130nm
Die Size:          3000×3000 µm (9.0 mm²)
Density:           45%
Clock Period:      25 ns (40 MHz)
WNS (worst case):  +2.0504 ns  (max_ss_100C_1v60 corner)
WNS (nominal):     +13.7589 ns (nom_tt_025C_1v80 corner)
Setup Violations:  0 (all corners)
Hold Violations:   0 (all corners)
Total Cells:       203,173
Flip-Flops:        88,104  (43.4%)
Combinational:     115,069 (56.6%)
Power (nominal):   2.75 W  (2.333W comb / 0.306W seq / 0.112W clock)
DRC:               PASSED
LVS:               PASSED
```

### Key Design Decisions

**Die size (3,000 × 3,000 µm):** The deep pipeline register structure (88,104 flip-flops) requires approximately 73,000 hold buffers after clock tree synthesis. Smaller die sizes at equivalent density failed detailed placement due to insufficient whitespace for hold buffer insertion.

**Density at 45%:** 55% whitespace is consumed by hold buffers, clock tree cells, filler cells, and routing. Higher density caused detailed placement failures during hold repair.

**Clock period at 25 ns:** The T1 first half-stage measures ~12 ns combinatorial depth. Combined with clock tree skew (~3–4 ns at this die size), 25 ns provides margin at worst-case corners.

---

## Simulation

```bash
cd rtl
chmod +x run_sim.sh
./run_sim.sh
```

Tests run against NIST FIPS 180-4 standard vectors and Bitcoin genesis block header. Gate-level simulation (GLS) confirmed valid hash output after 131 clock cycles.

---

## Further Reading

- `docs/k_constant_analysis.md` — Mathematical basis of the K-constant optimization
- `docs/timing_history.md` — Design iteration history and key architectural decisions
- `implementation/` — Full timing reports, power analysis, synthesis logs
- Associated publication — [ArXiv link forthcoming]

---

*Patent pending — US Provisional No. 63/995,969. Astropelion Labs 2026.*
