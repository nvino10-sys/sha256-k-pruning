// ============================================================================
// sha256_tb.v — SHA-256 Verification Suite with W-schedule diagnostics
// SHA-256 K-Constant Adder Pruning ASIC — SKY130 130nm
// Astropelion Labs — Nicholas Corvino — 2026
// ============================================================================
`timescale 1ns/1ps

module sha256_tb;

    reg          clk, rst_n, valid_in;
    reg  [511:0] block_in;
    reg  [255:0] H_in;
    wire [255:0] hash_out;
    wire         valid_out;

    sha256_core_rolled dut (
        .clk(clk), .rst_n(rst_n), .block_in(block_in),
        .H_in(H_in), .valid_in(valid_in),
        .hash_out(hash_out), .valid_out(valid_out)
    );

    initial clk = 0;
    always #12.5 clk = ~clk;

    localparam [255:0] SHA256_IV = {
        32'h6a09e667, 32'hbb67ae85, 32'h3c6ef372, 32'ha54ff53a,
        32'h510e527f, 32'h9b05688c, 32'h1f83d9ab, 32'h5be0cd19
    };

    integer tests_run=0, tests_passed=0, tests_failed=0;

    task run_test;
        input [511:0] block;
        input [255:0] iv, expected;
        input integer  test_num;
        input [255:0]  label;
        integer timeout;
        begin
            @(negedge clk);
            block_in=block; H_in=iv; valid_in=1'b1;
            @(negedge clk);
            valid_in=1'b0;
            timeout=200;
            while (!valid_out && timeout>0) begin @(negedge clk); timeout=timeout-1; end
            tests_run=tests_run+1;
            if (timeout==0) begin
                $display("FAIL [Test %0d] TIMEOUT", test_num);
                tests_failed=tests_failed+1;
            end else if (hash_out===expected) begin
                $display("PASS [Test %0d] %s", test_num, label);
                tests_passed=tests_passed+1;
            end else begin
                $display("FAIL [Test %0d] %s", test_num, label);
                $display("     Expected: %064x", expected);
                $display("     Got:      %064x", hash_out);
                tests_failed=tests_failed+1;
            end
        end
    endtask

    initial begin
        $dumpfile("sha256_sim.vcd");
        $dumpvars(0, sha256_tb);

        rst_n=0; valid_in=0; block_in=512'b0; H_in=256'b0;
        repeat(4) @(negedge clk);
        rst_n=1;
        repeat(2) @(negedge clk);

        // =====================================================================
        // W-SCHEDULE DIAGNOSTIC — checks message schedule for abc block
        // If any of these print WRONG, the bug is in sha256_message_schedule.
        // If all print OK, the bug is in the compression round logic.
        // =====================================================================
        block_in = {32'h61626380, 416'h0, 64'h0000000000000018};
        #1; // let combinatorial settle
        $display("=== W-Schedule Diagnostic (abc block) ===");
        $display("W[ 0] = %08x  expect 61626380  %s", dut.W_flat[ 0*32 +: 32], dut.W_flat[ 0*32 +: 32]===32'h61626380 ? "OK" : "WRONG");
        $display("W[15] = %08x  expect 00000018  %s", dut.W_flat[15*32 +: 32], dut.W_flat[15*32 +: 32]===32'h00000018 ? "OK" : "WRONG");
        $display("W[16] = %08x  expect 61626380  %s", dut.W_flat[16*32 +: 32], dut.W_flat[16*32 +: 32]===32'h61626380 ? "OK" : "WRONG");
        $display("W[17] = %08x  expect 000f0000  %s", dut.W_flat[17*32 +: 32], dut.W_flat[17*32 +: 32]===32'h000f0000 ? "OK" : "WRONG");
        $display("W[18] = %08x  expect 7da86405  %s", dut.W_flat[18*32 +: 32], dut.W_flat[18*32 +: 32]===32'h7da86405 ? "OK" : "WRONG");
        $display("==========================================");
        $display("");

        $display("============================================================");
        $display("SHA-256 K-Constant Adder Pruning -- Verification Suite");
        $display("Astropelion Labs -- Nicholas Corvino -- 2026");
        $display("============================================================");
        $display("");

        // TEST 1: SHA-256("abc") — NIST FIPS 180-4
        run_test(
            {32'h61626380, 416'h0, 64'h0000000000000018},
            SHA256_IV,
            256'hba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad,
            1, "NIST FIPS 180-4: SHA256(abc)"
        );

        // TEST 2: SHA-256("") — NIST FIPS 180-4
        run_test(
            {32'h80000000, 416'h0, 64'h0000000000000000},
            SHA256_IV,
            256'he3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855,
            2, "NIST FIPS 180-4: SHA256(empty)"
        );

        // TEST 3: SHA-256("abcdefghijklmnopqrstuvwxyz") — RFC 4634
        run_test(
            {32'h61626364, 32'h65666768, 32'h696a6b6c, 32'h6d6e6f70,
             32'h71727374, 32'h75767778, 32'h797a8000, 224'h0,
             64'h00000000000000d0},
            SHA256_IV,
            256'h71c480df93d6ae2f1efad1447c66c9525e316218cf51fc8d9ed832f2daf18b73,
            3, "RFC 4634: SHA256(abcdefghijklmnopqrstuvwxyz)"
        );

        // TEST 4: SHA-256("a")
        run_test(
            {32'h61800000, 416'h0, 64'h0000000000000008},
            SHA256_IV,
            256'hca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb,
            4, "SHA256(a)"
        );

        // TEST 5: SHA-256("The quick brown fox...")
        run_test(
            {32'h54686520, 32'h71756963, 32'h6b206272, 32'h6f776e20,
             32'h666f7820, 32'h6a756d70, 32'h73206f76, 32'h65722074,
             32'h6865206c, 32'h617a7920, 32'h646f6780, 96'h0,
             64'h0000000000000158},
            SHA256_IV,
            256'hd7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592,
            5, "SHA256(The quick brown fox...)"
        );

        $display("");
        $display("============================================================");
        $display("Results: %0d/%0d tests passed", tests_passed, tests_run);
        if (tests_failed==0)
            $display("STATUS: ALL TESTS PASSED");
        else
            $display("STATUS: %0d TESTS FAILED", tests_failed);
        $display("============================================================");
        $finish;
    end

    initial begin #200000; $display("WATCHDOG TIMEOUT"); $finish; end

endmodule
