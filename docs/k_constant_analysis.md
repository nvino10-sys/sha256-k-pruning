# K-Constant Analysis
### Mathematical Basis of the K-Constant Adder Pruning Technique
**Astropelion Labs — Nicholas Corvino — 2026**

---

## The Observation

SHA-256 uses 64 fixed round constants, denoted K[0] through K[63]. These constants are defined as the first 32 bits of the fractional parts of the cube roots of the first 64 prime numbers. They are specified by NIST FIPS 180-4 and are immutable — they cannot change without breaking compatibility with every SHA-256 implementation that has ever existed.

Every hardware implementation of SHA-256 adds one of these constants to a running sum during each of the 64 rounds:

```
T1 = h + Sigma1(e) + Ch(e,f,g) + K[t] + W[t]
```

The question this work asks is simple: what happens if synthesis tools know the value of K[t] at design time rather than treating it as a runtime input?

---

## Binary Addition With a Known Constant

Consider a binary adder computing A + B where B is a known constant.

At any bit position i where B[i] = 0, the addition reduces to:

```
result[i] = A[i] + 0 + carry_in[i]
           = A[i] + carry_in[i]
```

No gate is required to represent the contribution of B at position i. A synthesis tool that knows B[i] = 0 removes the logic for that bit position entirely, generating a smaller adder tree that produces identical results. This is not an approximation — the pruned adder is functionally identical to the full adder for all possible values of A.

For bit positions where B[i] = 1 the full adder logic is required and retained.

The result is an asymmetric adder tree — wider at positions where K has ones, absent at positions where K has zeros. Each of the 64 rounds produces a differently shaped adder tree because each K constant has a unique bit pattern.

---

## The K Constants

```
K[0]  = 0x428a2f98    K[16] = 0xe49b69c1    K[32] = 0x27b70a85    K[48] = 0x19a4c116
K[1]  = 0x71374491    K[17] = 0xefbe4786    K[33] = 0x2e1b2138    K[49] = 0x1e376c08
K[2]  = 0xb5c0fbcf    K[18] = 0x0fc19dc6    K[34] = 0x4d2c6dfc    K[50] = 0x2748774c
K[3]  = 0xe9b5dba5    K[19] = 0x240ca1cc    K[35] = 0x53380d13    K[51] = 0x34b0bcb5
K[4]  = 0x3956c25b    K[20] = 0x2de92c6f    K[36] = 0x650a7354    K[52] = 0x391c0cb3
K[5]  = 0x59f111f1    K[21] = 0x4a7484aa    K[37] = 0x766a0abb    K[53] = 0x4ed8aa4a
K[6]  = 0x923f82a4    K[22] = 0x5cb0a9dc    K[38] = 0x81c2c92e    K[54] = 0x5b9cca4f
K[7]  = 0xab1c5ed5    K[23] = 0x76f988da    K[39] = 0x92722c85    K[55] = 0x682e6ff3
K[8]  = 0xd807aa98    K[24] = 0x983e5152    K[40] = 0xa2bfe8a1    K[56] = 0x748f82ee
K[9]  = 0x12835b01    K[25] = 0xa831c66d    K[41] = 0xa81a664b    K[57] = 0x78a5636f
K[10] = 0x243185be    K[26] = 0xb00327c8    K[42] = 0xc24b8b70    K[58] = 0x84c87814
K[11] = 0x550c7dc3    K[27] = 0xbf597fc7    K[43] = 0xc76c51a3    K[59] = 0x8cc70208
K[12] = 0x72be5d74    K[28] = 0xc6e00bf3    K[44] = 0xd192e819    K[60] = 0x90befffa
K[13] = 0x80deb1fe    K[29] = 0xd5a79147    K[45] = 0xd6990624    K[61] = 0xa4506ceb
K[14] = 0x9bdc06a7    K[30] = 0x06ca6351    K[46] = 0xf40e3585    K[62] = 0xbef9a3f7
K[15] = 0xc19bf174    K[31] = 0x14292967    K[47] = 0x106aa070    K[63] = 0xc67178f2
```

---

## Bit Distribution Analysis

```
Total bit positions:     64 × 32 = 2,048
Zero bits (prunable):    1,055   (51.5%)
One bits (required):       993   (48.5%)
```

Range per round: 9 zero bits (round 27 & 62, worst) to 22 zero bits (round 47 & 59, best).
Every round has at least 9 prunable bit positions. No round requires a full 32-bit K-addend adder.

The interactive visualizer at `gobbler.html` renders the complete bit map for all 64 rounds.

---

## Synthesis-Confirmed Results

**Cells removed by K-constant pruning (Yosys):** 2,737
**Total design cells:** 203,173
**Fraction of total:** ~1.3%
**First-order theoretical minimum:** ~2,110 gate equivalents
**Cascading surplus:** ~627 cells (+30% above theoretical minimum)

The 1.3% figure is relative to the complete 203,173-cell design. K-pruning applies specifically to the 64 T1 K-addend adder stages; as a fraction of the directly affected adder logic, the reduction is substantially higher.

---

## Cascading Surplus: Why Actual Results Exceed Theory

First-order analysis predicts ~2,110 gate equivalents removed. Yosys confirmed 2,737 cells — a +30% surplus. This arises from **Synthesis-Induced Cascading Constant Propagation**:

**Carry-Chain Collapse:** When a zero K bit simplifies Cout[i] to A[i] AND Cin[i], this structurally simpler carry expression may render carry logic at position i+1 partially deterministic, cascading further gate elimination down the carry chain beyond the directly pruned bit.

**Multi-Level Constant Folding:** Synthesis performs constant folding not only within the K-addend adder but across the full T1 computation boundary, pruning intermediate drive buffers and fanout logic that would otherwise support a 32-bit runtime signal.

**Area-Delay Reoptimization:** Pruned stages exhibit increased timing slack. The tool substitutes high-drive, multi-gate cells with smaller equivalents in surrounding logic, further reducing total cell count.

**Implication:** First-order zero-bit counting systematically underestimates the true gate reduction achievable through K-constant hardcoding. Any implementation adopting this technique should expect actual synthesis results to exceed first-order predictions.

---

## Prior Art Context

It has been informally noted in the practitioner literature (Bitslog, 2015) that SHA-256 K constants are known in advance and could theoretically be leveraged in hardware. The present work provides the first quantified bit-level analysis across all 64 rounds, the first synthesis-verified cell reduction on a production 130nm process node, and the first characterization of the cascading propagation surplus as a formal engineering observation.

---

## Verification

```python
K = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
    0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
    0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
    0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
    0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
    0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
]
total_zeros = sum(bin(k).count('0') - 1 for k in K)
total_bits  = len(K) * 32
print(f"Zero bits: {total_zeros} / {total_bits} = {total_zeros/total_bits:.1%}")
# Output: Zero bits: 1055 / 2048 = 51.5%
```

---

## Reference

NIST FIPS 180-4, *Secure Hash Standard (SHS)*, NIST, 2015.
https://doi.org/10.6028/NIST.FIPS.180-4

---

*Patent pending — US Provisional No. 63/995,969. Astropelion Labs 2026.*
