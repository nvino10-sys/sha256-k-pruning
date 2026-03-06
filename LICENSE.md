# Astropelion Labs — Dual License Notice

**K-Constant Adder Pruning for SHA-256 Hardware**
**Patent Pending — US Provisional Application No. 63/995,969**
**Filed: March 4, 2026 | Inventor: Nicholas M. Corvino | Astropelion Labs**

---

This repository contains two distinct categories of content, each governed
by separate license terms. Read this notice carefully before using any
material from this repository.

---

## PART 1 — OPEN SOURCE LICENSE (CERN-OHL-S v2.0)

### What Is Covered

The following materials in this repository are licensed under the
**CERN Open Hardware Licence Version 2 — Strongly Reciprocal (CERN-OHL-S-2.0)**:

- RTL source files comprising the proof-of-concept rolled SHA-256 core
  (`sha256_core.v`, `sha256_round.v`, and directly associated modules)
- Testbench files and simulation scripts
- Synthesis scripts and OpenLane configuration files
- GDS, DEF, and LEF files from the published SKY130 demonstration run
- This paper and associated documentation in `/docs` and `/paper`
- Any other file not explicitly listed under Part 2 below

The full text of the CERN-OHL-S v2.0 license is available at:
https://cern-ohl.web.cern.ch/
SPDX identifier: `CERN-OHL-S-2.0`

### Your Rights Under CERN-OHL-S v2.0

You are free to:
- **Use** the covered source for any purpose, including commercial products,
  subject to the conditions below
- **Study** and examine the covered source
- **Modify** the covered source
- **Distribute** copies of the covered source or modified versions
- **Make** products based on the covered source

**Subject to the following conditions:**

1. You must retain all copyright, patent, and attribution notices
2. You must make the complete source of any modified version available
   under CERN-OHL-S v2.0 or a compatible license
3. You must include a copy of this license with any distribution
4. Modified versions must be clearly marked as such
5. **You must comply with the Commercial License Requirement in Part 3 below**

### Patent Grant (CERN-OHL-S v2.0 Section 5)

Subject to the terms of CERN-OHL-S v2.0, each Contributor grants you a
perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable
patent license to make, have made, use, offer to sell, sell, import, and
otherwise transfer the Covered Source and Products, where such license
applies only to those patent claims licensable by such Contributor that
are necessarily infringed by their contribution(s) alone or by combination
of their contribution(s) with the Covered Source.

**IMPORTANT:** This patent grant applies to the proof-of-concept covered
source as published. It does NOT constitute a license to implement the
K-Constant Adder Pruning method in commercial production silicon without
executing the Commercial License Agreement described in Part 3.

---

## PART 2 — ALL RIGHTS RESERVED (Commercial Implementation)

The following materials are **NOT** covered by the CERN-OHL-S v2.0 license.
All rights are reserved. No license of any kind is granted to these materials
except under a separately executed Commercial License Agreement:

- The fully unrolled, pipelined SHA-256 mining accelerator RTL
  (any file referencing `sha256_core4_unrolled`, `sha256_message_schedule_pipe`,
  or multi-stage pipeline architecture)
- Any production-ready implementation of the K-Constant Adder Pruning method
  optimized for commercial deployment
- Any implementation achieving throughput beyond single-round iterative
  execution through pipeline unrolling of SHA-256 rounds

Use of any material in this Part 2 requires a signed Commercial License
Agreement. See Part 3.

---

## PART 3 — COMMERCIAL LICENSE REQUIREMENT

### When a Commercial License Is Required

You **must** obtain and execute a Commercial License Agreement before:

1. **Manufacturing** any semiconductor device, integrated circuit, or
   FPGA configuration that incorporates the K-Constant Adder Pruning
   method (whether using the proof-of-concept source or any independent
   implementation achieving equivalent results through compile-time
   constant propagation of SHA-256 round constants K[0]–K[63])

2. **Selling, distributing, or deploying** any product that incorporates
   the Licensed Technology or an Equivalent Implementation

3. **Using** the Part 2 materials described above for any purpose

4. **Implementing** an Equivalent Implementation — defined as any hardware
   implementation that achieves gate-level pruning of SHA-256 round constant
   adder logic through compile-time constant propagation, regardless of HDL
   syntax, synthesis tool, or whether the implementation is described as
   applying this technique. The test is structural: if the synthesized
   netlist contains asymmetric adder trees shaped by K-constant bit patterns,
   a commercial license is required.

### When a Commercial License Is NOT Required

No commercial license is required for:

- Academic research and publication, provided no commercial product
  is manufactured or sold
- Educational use in courses, workshops, or tutorials
- Personal non-commercial experimentation
- Contributing improvements back to this repository under CERN-OHL-S v2.0
- FPGA implementation for personal, non-revenue-generating use

### Transition from Research to Commercial Use

The transition from non-commercial to commercial use occurs at the **earlier** of:

- First customer shipment of a product incorporating the Licensed Technology
- First revenue event associated with such a product
- Commencement of volume synthesis runs intended for commercial deployment

At that point, a Commercial License Agreement must be in place regardless
of whether the underlying RTL originated from this repository.

### How to Obtain a Commercial License

Contact Astropelion Labs to initiate licensing discussions:

**Email:** astropelionlabs@gmail.com
**Subject line:** Commercial License Inquiry — K-Constant SHA-256

The Commercial License Agreement governs fees, royalty rates, audit rights,
reporting obligations, and all other commercial terms. A copy of the standard
Commercial License Agreement is available in `/patent/COMMERCIAL_LICENSE_AGREEMENT.pdf`
in this repository.

---

## PART 4 — PATENT NOTICE

This repository and the technology it describes are subject to:

**US Provisional Patent Application No. 63/995,969**
Filed: March 4, 2026
Inventor: Nicholas M. Corvino
Assignee: Astropelion Labs

Patent applications corresponding to this provisional may be filed in
the United States and internationally. Publication of this repository
and associated paper constitutes prior art establishing the priority
date of March 4, 2026.

Any use of the Licensed Technology or Equivalent Implementation in
commercial silicon after the date of publication of the patent application,
without a valid Commercial License Agreement, constitutes willful patent
infringement and may subject the infringer to enhanced damages under
35 U.S.C. § 284.

---

## PART 5 — COPYRIGHT NOTICE

Copyright © 2026 Nicholas M. Corvino. All rights reserved.

The proof-of-concept covered source is licensed under CERN-OHL-S v2.0
as described in Part 1. All other rights are reserved as described
in Part 2.

---

## PART 6 — DISCLAIMER OF WARRANTIES

THE COVERED SOURCE AND ALL ASSOCIATED MATERIALS ARE PROVIDED "AS IS"
WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT
LIMITED TO WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
PURPOSE, AND NON-INFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES, OR OTHER LIABILITY
ARISING FROM USE OF THIS REPOSITORY OR ITS CONTENTS.

The fact that this design has been verified to produce correct SHA-256
output and has been demonstrated on SKY130 does not constitute a warranty
of performance in any particular implementation or at any particular
process node.

---

## SUMMARY TABLE

| Use Case                                        | License Required        |
|-------------------------------------------------|-------------------------|
| Academic research and publication               | CERN-OHL-S v2.0 (free)  |
| Educational / personal FPGA experimentation     | CERN-OHL-S v2.0 (free)  |
| Contributing improvements back to this repo     | CERN-OHL-S v2.0 (free)  |
| Commercial ASIC manufacturing                   | Commercial License Req'd |
| Commercial FPGA product deployment              | Commercial License Req'd |
| Any Equivalent Implementation in production     | Commercial License Req'd |
| Access to unrolled pipeline implementation      | Commercial License Req'd |

**When in doubt, email astropelionlabs@gmail.com before shipping.**

---

*Astropelion Labs | astropelionlabs@gmail.com | Patent Pending: US 63/995,969 | March 4, 2026*
