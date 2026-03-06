// ============================================================================
// sha256_core_rolled.v
// SHA-256 Core — Rolled Reference Implementation
//
// CORE INNOVATION:
// K constants are hardcoded per round at design time rather than routed
// as runtime signals. Synthesis tools automatically generate asymmetric
// adder trees where zero-bit positions in each K constant require no
// gate logic — reducing gate count in the K-addend path proportional
// to the fraction of zero bits across all 64 K constants (~51.5%).
//
// SHA-256 K-Constant Adder Pruning ASIC — SKY130 130nm
// Astropelion Labs — Nicholas Corvino — 2026
// ============================================================================

`timescale 1ns/1ps

// ============================================================================
// sha256_message_schedule
// Pure combinatorial. W[i] packed at W_flat[i*32 +: 32].
// W[0] at bits 31:0, W[63] at bits 2047:2016.
// Access pattern: W_flat[round*32 +: 32] gives W[round]. Simple and consistent.
// ============================================================================
/* verilator lint_off UNOPTFLAT */
module sha256_message_schedule (
    input  wire  [511:0]  block_in,
    output wire [2047:0]  W_flat
);
    wire [31:0] W [0:63];
    genvar i;

    // W[0..15] from block — W[0] = block_in[511:480] (big-endian word order)
    generate
        for (i = 0; i < 16; i = i + 1) begin : load
            assign W[i] = block_in[511 - i*32 -: 32];
        end
    endgenerate

    // W[16..63] — each is a combinatorial function of earlier W wires
    generate
        for (i = 16; i < 64; i = i + 1) begin : expand
            wire [31:0] s0 = {W[i-15][6:0],  W[i-15][31:7]}
                           ^ {W[i-15][17:0], W[i-15][31:18]}
                           ^ (W[i-15] >> 3);
            wire [31:0] s1 = {W[i-2][16:0],  W[i-2][31:17]}
                           ^ {W[i-2][18:0],  W[i-2][31:19]}
                           ^ (W[i-2] >> 10);
            assign W[i] = W[i-16] + s0 + W[i-7] + s1;
        end
    endgenerate

    // Pack: W[i] at bits [i*32 +: 32]
    // W[0]  -> W_flat[31:0]
    // W[1]  -> W_flat[63:32]
    // W[63] -> W_flat[2047:2016]
    generate
        for (i = 0; i < 64; i = i + 1) begin : pack
            assign W_flat[i*32 +: 32] = W[i];
        end
    endgenerate

endmodule
/* verilator lint_on UNOPTFLAT */

// ============================================================================
// sha256_core_rolled
// ============================================================================
module sha256_core_rolled (
    input  wire         clk,
    input  wire         rst_n,
    input  wire [511:0] block_in,
    input  wire [255:0] H_in,
    input  wire         valid_in,
    output reg  [255:0] hash_out,
    output reg          valid_out
);

    wire [2047:0] W_flat;
    sha256_message_schedule u_sched (
        .block_in(block_in),
        .W_flat  (W_flat)
    );

    // W[round] — consistent with pack above: W[i] at i*32
    wire [31:0] W_current = W_flat[round*32 +: 32];

    // IV aliases
    wire [31:0] H0=H_in[255:224], H1=H_in[223:192];
    wire [31:0] H2=H_in[191:160], H3=H_in[159:128];
    wire [31:0] H4=H_in[127:96],  H5=H_in[95:64];
    wire [31:0] H6=H_in[63:32],   H7=H_in[31:0];

    reg [31:0] a_reg, b_reg, c_reg, d_reg;
    reg [31:0] e_reg, f_reg, g_reg, h_reg;
    reg [5:0]  round;
    reg        running;

    // K constant — combinatorial on round
    reg [31:0] K_current;
    always @(*) begin
        case (round)
            6'd0:  K_current=32'h428a2f98; 6'd1:  K_current=32'h71374491;
            6'd2:  K_current=32'hb5c0fbcf; 6'd3:  K_current=32'he9b5dba5;
            6'd4:  K_current=32'h3956c25b; 6'd5:  K_current=32'h59f111f1;
            6'd6:  K_current=32'h923f82a4; 6'd7:  K_current=32'hab1c5ed5;
            6'd8:  K_current=32'hd807aa98; 6'd9:  K_current=32'h12835b01;
            6'd10: K_current=32'h243185be; 6'd11: K_current=32'h550c7dc3;
            6'd12: K_current=32'h72be5d74; 6'd13: K_current=32'h80deb1fe;
            6'd14: K_current=32'h9bdc06a7; 6'd15: K_current=32'hc19bf174;
            6'd16: K_current=32'he49b69c1; 6'd17: K_current=32'hefbe4786;
            6'd18: K_current=32'h0fc19dc6; 6'd19: K_current=32'h240ca1cc;
            6'd20: K_current=32'h2de92c6f; 6'd21: K_current=32'h4a7484aa;
            6'd22: K_current=32'h5cb0a9dc; 6'd23: K_current=32'h76f988da;
            6'd24: K_current=32'h983e5152; 6'd25: K_current=32'ha831c66d;
            6'd26: K_current=32'hb00327c8; 6'd27: K_current=32'hbf597fc7;
            6'd28: K_current=32'hc6e00bf3; 6'd29: K_current=32'hd5a79147;
            6'd30: K_current=32'h06ca6351; 6'd31: K_current=32'h14292967;
            6'd32: K_current=32'h27b70a85; 6'd33: K_current=32'h2e1b2138;
            6'd34: K_current=32'h4d2c6dfc; 6'd35: K_current=32'h53380d13;
            6'd36: K_current=32'h650a7354; 6'd37: K_current=32'h766a0abb;
            6'd38: K_current=32'h81c2c92e; 6'd39: K_current=32'h92722c85;
            6'd40: K_current=32'ha2bfe8a1; 6'd41: K_current=32'ha81a664b;
            6'd42: K_current=32'hc24b8b70; 6'd43: K_current=32'hc76c51a3;
            6'd44: K_current=32'hd192e819; 6'd45: K_current=32'hd6990624;
            6'd46: K_current=32'hf40e3585; 6'd47: K_current=32'h106aa070;
            6'd48: K_current=32'h19a4c116; 6'd49: K_current=32'h1e376c08;
            6'd50: K_current=32'h2748774c; 6'd51: K_current=32'h34b0bcb5;
            6'd52: K_current=32'h391c0cb3; 6'd53: K_current=32'h4ed8aa4a;
            6'd54: K_current=32'h5b9cca4f; 6'd55: K_current=32'h682e6ff3;
            6'd56: K_current=32'h748f82ee; 6'd57: K_current=32'h78a5636f;
            6'd58: K_current=32'h84c87814; 6'd59: K_current=32'h8cc70208;
            6'd60: K_current=32'h90befffa; 6'd61: K_current=32'ha4506ceb;
            6'd62: K_current=32'hbef9a3f7; 6'd63: K_current=32'hc67178f2;
            default: K_current=32'h0;
        endcase
    end

    // Compression round — all wires
    wire [31:0] Sigma1_e = {e_reg[5:0],  e_reg[31:6]}
                         ^ {e_reg[10:0], e_reg[31:11]}
                         ^ {e_reg[24:0], e_reg[31:25]};
    wire [31:0] Sigma0_a = {a_reg[1:0],  a_reg[31:2]}
                         ^ {a_reg[12:0], a_reg[31:13]}
                         ^ {a_reg[21:0], a_reg[31:22]};
    wire [31:0] Ch_efg   = (e_reg & f_reg) ^ (~e_reg & g_reg);
    wire [31:0] Maj_abc  = (a_reg & b_reg) ^ (a_reg & c_reg) ^ (b_reg & c_reg);
    wire [31:0] T1       = h_reg + Sigma1_e + Ch_efg + K_current + W_current;
    wire [31:0] T2       = Sigma0_a + Maj_abc;
    wire [31:0] new_a    = T1 + T2;
    wire [31:0] new_e    = d_reg + T1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            round     <= 6'd0;
            running   <= 1'b0;
            valid_out <= 1'b0;
            hash_out  <= 256'b0;
            a_reg<=0; b_reg<=0; c_reg<=0; d_reg<=0;
            e_reg<=0; f_reg<=0; g_reg<=0; h_reg<=0;
        end else begin
            valid_out <= 1'b0;
            if (valid_in && !running) begin
                a_reg<=H0; b_reg<=H1; c_reg<=H2; d_reg<=H3;
                e_reg<=H4; f_reg<=H5; g_reg<=H6; h_reg<=H7;
                round   <= 6'd0;
                running <= 1'b1;
            end else if (running) begin
                a_reg<=new_a; b_reg<=a_reg; c_reg<=b_reg; d_reg<=c_reg;
                e_reg<=new_e; f_reg<=e_reg; g_reg<=f_reg; h_reg<=g_reg;
                if (round == 6'd63) begin
                    running   <= 1'b0;
                    valid_out <= 1'b1;
                    hash_out  <= {H0+new_a, H1+a_reg, H2+b_reg, H3+c_reg,
                                  H4+new_e, H5+e_reg, H6+f_reg, H7+g_reg};
                end else begin
                    round <= round + 1;
                end
            end
        end
    end

endmodule
