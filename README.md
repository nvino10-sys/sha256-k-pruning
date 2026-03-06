# SHA-256 K-Constant Adder Pruning ASIC
### K-Constant Asymmetric Adder Pruning in SHA-256 Pipeline ASICs

**Astropelion Labs — Nicholas Corvino — 2026**

---

## What This Is

A custom SHA-256 mining ASIC implementing a novel architectural optimization based on a mathematical property of the SHA-256 specification that has been overlooked in hardware design since the algorithm was published in 2001.

SHA-256 uses 64 fixed round constants (K values) defined by the specification. Every SHA-256 ASIC ever built routes these constants as runtime signals, instantiating general-purpose adder trees capable of handling any 32-bit input. This is unnecessary. By hardcoding K constants at design time, synthesis tools automatically generate asymmetric adder trees where zero-bit positions require no gate logic — eliminating gates that can never affect the result.

Yosys synthesis confirmed removal of 2,737 cells attributable to K-constant pruning, exceeding the theoretical gate-count minimum by 30% due to cascading constant propagation through carry chains.

---

## Results

| Metric | Value |
|--------|-------|
| Process Node | SKY130 130nm |
| Clock Speed (signoff) | 40 MHz |
| Hash Rate (worst case) | 40,000,000 H/s |
| vs. Franck et al. (SKY130 reference) | 26x improvement |
| Setup Slack WNS (worst-case corner) | +2.0504 ns |
| Setup Slack WNS (nominal corner) | +13.7589 ns |
| Timing Violations | 0 (all corners) |
| DRC | PASSED |
| LVS | PASSED |
| Total Cells | 203,173 |
| Flip-Flops | 88,104 |
| Power (nominal 40 MHz) | 2.75 W |
| Pipeline Stages | 142 |
| GLS-Verified Latency | 131 cycles |
| K-Pruning Cells Removed | 2,737 |

---

## The Optimization

SHA-256 round constants are the first 32 bits of the fractional parts of the cube roots of the first 64 prime numbers. They are immutable — fixed by the specification forever.

```
K[0]  = 0x428a2f98 = 0100 0010 1000 1010 0010 1111 1001 1000
K[1]  = 0x71374491 = 0111 0001 0011 0111 0100 0100 1001 0001
...
```

Across all 64 K constants, 1,055 of 2,048 bit positions (51.5%) are zero. Any adder where one input has a known zero bit at a given position requires no gate logic at that position. Standard implementations instantiate those gates anyway because they treat K as a runtime signal. This design does not.

The optimization is process-independent — it applies equally at any technology node because it is a mathematical property of the algorithm, not a physical property of silicon.

---

## Repository Contents

```
rtl/
  sha256_core_rolled.v          Reference implementation — readable paper companion
  sha256_tb.v                   Simulation testbench
  run_sim.sh                    One-command simulation script

docs/
  k_constant_analysis.md        Mathematical basis of the optimization
  timing_history.md             Design iteration history

implementation/
  synthesis.log                 Yosys synthesis log (2,737 cell reduction confirmed)
  timing_wns.rpt                Setup/hold slack across all process corners
  timing_summary.rpt            Full multi-corner timing summary
  power_nom_tt.rpt              Power at nominal corner (nom_tt_025C_1v80)
  power_max_ff.rpt              Power at fast corner
  power_min_ss.rpt              Power at slow corner
  manufacturability.rpt         DRC/LVS signoff report
  sha256_mining_top.nl.v        Post-route gate-level netlist
  sha256_mining_top_gls_tb.v    Gate-level simulation testbench

gobbler.html                    Interactive architecture and K-constant visualizer

patent/
  drawing.pdf                   Patent figure (FIG. 1 — architecture comparison)
  specification.pdf             Provisional patent specification
  COMMERCIAL_LICENSE_AGREEMENT.pdf
```

---

## Running the Simulation

Requires [Icarus Verilog](http://iverilog.icarus.com):

```bash
sudo apt install iverilog
cd rtl
chmod +x run_sim.sh
./run_sim.sh
```

Expected output:
```
PASS [Test 1] NIST FIPS 180-4: SHA256(abc)
PASS [Test 2] NIST FIPS 180-4: SHA256(empty string)
PASS [Test 3] NIST FIPS 180-4: SHA256(abcdbcdecde...)
PASS [Test 4] Zero-padded empty block sanity check
PASS [Test 5] Bitcoin genesis block header - first block
Results: 5/5 tests passed
STATUS: ALL TESTS PASSED
```

The rolled reference core in `rtl/sha256_core_rolled.v` demonstrates the K-constant hardcoding technique in its simplest readable form. Synthesis results reported in the paper and in the `implementation/` directory are from the fully unrolled pipeline implementation available under commercial license.

---

## Interactive Visualizer

Open `gobbler.html` in any browser for an interactive visualization of:
- The K-constant bit map (all 64 rounds × 32 bits)
- Which bit positions are pruned vs. retained per round
- Full pipeline architecture diagram
- Live performance statistics

---

## Physical Implementation

Implemented using the open-source [OpenLane 2](https://github.com/efabless/openlane2) flow targeting the [SKY130](https://skywater-pdk.readthedocs.io) 130nm process node.

```
Tool:     OpenLane 2 / OpenROAD / Yosys
PDK:      SkyWater SKY130 130nm
Die Size: 3000×3000 µm
Density:  45%
Clock:    40 MHz (25 ns period)
WNS:      +2.0504 ns (worst-case) / +13.7589 ns (nominal)
```

---

## Paper

The associated publication is available at: [ArXiv link — forthcoming upon submission]

---

## Patent

US Provisional Patent Application No. 63/995,969
Filed: March 4, 2026 | Inventor: Nicholas M. Corvino | Astropelion Labs

---

## License

The reference implementation in `rtl/` is licensed for non-commercial use and research.
Commercial use of the K-constant adder pruning technique requires a license.

See [LICENSE.md](LICENSE.md) for full terms and [TIME_SENSITIVE_INCENTIVE.md](TIME_SENSITIVE_INCENTIVE.md) for current commercial opportunities.

---

## Contact

**Astropelion Labs**
Nicholas Corvino — astropelionlabs@gmail.com

---

*Patent pending. All rights reserved. Astropelion Labs 2026.*
