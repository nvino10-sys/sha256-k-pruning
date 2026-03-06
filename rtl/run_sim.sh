#!/bin/bash
# ============================================================================
# run_sim.sh
# SHA-256 Reference Implementation Verification
#
# Compiles and runs the testbench against the rolled reference implementation.
# Requires: iverilog, vvp (Icarus Verilog)
#
# Install: sudo apt install iverilog
#
# Usage: ./run_sim.sh
# ============================================================================
set -e
echo "============================================================"
echo "SHA-256 K-Constant Adder Pruning — Reference Simulation"
echo "Astropelion Labs — Nicholas Corvino — 2026"
echo "============================================================"

# Check iverilog available
if ! command -v iverilog &> /dev/null; then
    echo "ERROR: iverilog not found"
    echo "Install with: sudo apt install iverilog"
    exit 1
fi

# Compile
echo "Compiling..."
iverilog -o sha256_sim \
    sha256_tb.v \
    sha256_core_rolled.v \
    -Wall \
    2>&1

echo "Running simulation..."
vvp sha256_sim

echo ""
echo "VCD waveform written to sha256_sim.vcd"
echo "View with: gtkwave sha256_sim.vcd"
