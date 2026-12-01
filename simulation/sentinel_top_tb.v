`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 01:59:59 PM
// Design Name: 
// Module Name: lab6d_top_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module lab6d_top_tb;

    localparam integer STABLE       = 4;
    localparam integer BIT          = 4;
    localparam integer ANIM         = 50;
    localparam integer FRAME_CYCLES = 10 * BIT;

    // ------------------------------------------------------------------
    // DUT
    // ------------------------------------------------------------------
    reg         clk;
    reg         btnC;
    reg         btnU;
    reg  [15:0] sw;
    wire [15:0] led;

    lab6d_top #(
        .STABLE_CYCLES(STABLE),
        .BIT_CYCLES   (BIT),
        .ANIM_CYCLES  (ANIM)
    ) DUT (
        .clk (clk),
        .btnC(btnC),
        .btnU(btnU),
        .sw  (sw),
        .led (led)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;                       // 100 MHz

    integer errors = 0;

    // ------------------------------------------------------------------
    // Summary / failure helpers
    // ------------------------------------------------------------------
    task finish_sim;
        begin
            $display("============================================");
            if (errors == 0)
                $display("PASS: all Lab 6d checks passed (demo steps 1-6 + extras).");
            else
                $display("FAIL: %0d error(s) detected.", errors);
            $display("============================================");
            $finish;
        end
    endtask

    task check;
        input [8*64-1:0] msg;                   // 64 characters
        input            cond;
        begin
            if (cond !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: %0s (t=%0t)", msg, $time);
            end
        end
    endtask

    task timeout_fail;
        input [8*64-1:0] msg;
        begin
            errors = errors + 1;
            $display("FAIL: TIMEOUT waiting for %0s (t=%0t)", msg, $time);
            finish_sim;
        end
    endtask

    // Global watchdog (backup only; every wait also has its own limit)
    initial begin
        #3_000_000;
        errors = errors + 1;
        $display("FAIL: global watchdog expired");
        finish_sim;
    end

    // ------------------------------------------------------------------
    // Small helpers
    // ------------------------------------------------------------------
    task wait_cycles;
        input integer n;
        begin
            repeat (n) @(negedge clk);
        end
    endtask

    function [7:0] start_pat;
        input [1:0] m;
        begin
            case (m)
                2'd0:    start_pat = 8'h00;
                2'd1:    start_pat = 8'hFF;
                2'd2:    start_pat = 8'hAA;
                default: start_pat = 8'h01;
            endcase
        end
    endfunction

    function onehot8;
        input [7:0] v;
        begin
            onehot8 = (v != 8'h00) && ((v & (v - 8'h01)) == 8'h00);
        end
    endfunction

    // ------------------------------------------------------------------
    // Monitors (sampled at the falling edge, i.e. in the middle of a cycle,
    // so a one-cycle event is seen exactly once)
    // ------------------------------------------------------------------
    integer     cv_count = 0;        // command_valid events
    reg  [3:0]  cv_cmd   = 4'h0;     // command seen with the last command_valid
    reg  [7:0]  pat_after_cv = 8'h00;// led[7:0] one cycle after command_valid
    reg         cv_d     = 1'b0;
    integer     fe_count = 0;        // frame-completion events (word_valid | frame_error)
    integer     tx_count = 0;        // rising edges of LED11 (transmitter busy)
    reg         txb_d    = 1'b0;
    integer     tick_count = 0;      // animation ticks

    always @(negedge clk) begin
        if (cv_d === 1'b1) pat_after_cv = led[7:0];
        cv_d = (DUT.command_valid === 1'b1);
        if (DUT.command_valid === 1'b1) begin
            cv_count = cv_count + 1;
            cv_cmd   = DUT.command_out;
        end
        if (DUT.word_valid === 1'b1 || DUT.frame_error === 1'b1)
            fe_count = fe_count + 1;
        if (DUT.animation_tick === 1'b1)
            tick_count = tick_count + 1;
        if (led[11] === 1'b1 && txb_d !== 1'b1)
            tx_count = tx_count + 1;
        txb_d = (led[11] === 1'b1);
    end

    // ------------------------------------------------------------------
    // Serial-line monitor: LED10 sampled in the middle of each bit
    // ------------------------------------------------------------------
    integer     serial_frames = 0;
    reg  [9:0]  frame_bits    = 10'h3FF;   // [0]=start, [8:1]=data, [9]=stop
    reg         prev_line     = 1'b1;
    integer     fi;

    initial begin
        forever begin
            @(negedge clk);
            if (prev_line === 1'b1 && led[10] === 1'b0) begin
                repeat (BIT / 2) @(negedge clk);
                frame_bits[0] = led[10];
                for (fi = 1; fi < 10; fi = fi + 1) begin
                    repeat (BIT) @(negedge clk);
                    frame_bits[fi] = led[10];
                end
                serial_frames = serial_frames + 1;
                prev_line = 1'b1;
            end else begin
                prev_line = (led[10] === 1'b1);
            end
        end
    end

    task check_serial;
        reg lsb_ok, msb_ok;
        begin
            check("serial: start bit is 0", frame_bits[0] === 1'b0);
            check("serial: stop bit is 1",  frame_bits[9] === 1'b1);
            lsb_ok = (frame_bits[8:1] === DUT.channel_word);
            msb_ok = ({frame_bits[1], frame_bits[2], frame_bits[3], frame_bits[4],
                       frame_bits[5], frame_bits[6], frame_bits[7], frame_bits[8]}
                      === DUT.channel_word);
            check("serial: data bits equal channel_word (LSB/MSB first)", lsb_ok || msb_ok);
        end
    endtask

    // ------------------------------------------------------------------
    // Reference model + scoreboard (LED pattern and status flip-flops)
    // ------------------------------------------------------------------
    reg  [1:0] exp_mode = 2'd0;
    reg  [7:0] exp_pat  = 8'h00;
    reg  [2:0] exp_st   = 3'b000;        // {rejected, corrected, no_error}
    reg        sb_enable = 1'b0;
    integer    sb_reports = 0;

    always @(posedge clk) begin
        if (DUT.sync_reset === 1'b1) begin
            exp_mode <= 2'd0;
            exp_pat  <= 8'h00;
            exp_st   <= 3'b000;
        end else begin
            if (DUT.command_valid === 1'b1 && DUT.command_out <= 4'h3) begin
                exp_mode <= DUT.command_out[1:0];
                exp_pat  <= start_pat(DUT.command_out[1:0]);
            end else if (DUT.animation_tick === 1'b1) begin
                if (exp_mode == 2'd2)
                    exp_pat <= (exp_pat == 8'hAA) ? 8'h55 : 8'hAA;
                else if (exp_mode == 2'd3)
                    exp_pat <= {exp_pat[6:0], exp_pat[7]};
            end
            if (DUT.frame_error === 1'b1)
                exp_st <= 3'b100;
            else if (DUT.word_valid === 1'b1) begin
                if (DUT.no_error === 1'b1)                     exp_st <= 3'b001;
                else if (DUT.single_error_corrected === 1'b1)  exp_st <= 3'b010;
                else if (DUT.double_error_detected === 1'b1)   exp_st <= 3'b100;
            end
        end
    end

    always @(negedge clk) begin
        if (sb_enable && sb_reports < 10) begin
            if (led[7:0] !== exp_pat) begin
                sb_reports = sb_reports + 1; errors = errors + 1;
                $display("FAIL: scoreboard led[7:0]=%h expected %h (t=%0t)", led[7:0], exp_pat, $time);
            end
            if (led[15:13] !== exp_st) begin
                sb_reports = sb_reports + 1; errors = errors + 1;
                $display("FAIL: scoreboard led[15:13]=%b expected %b (t=%0t)", led[15:13], exp_st, $time);
            end
            if (led[9:8] !== 2'b00) begin
                sb_reports = sb_reports + 1; errors = errors + 1;
                $display("FAIL: LED9/LED8 must be 0 (t=%0t)", $time);
            end
            if ((^led) === 1'bx) begin
                sb_reports = sb_reports + 1; errors = errors + 1;
                $display("FAIL: LED outputs contain X/Z (t=%0t)", $time);
            end
        end
    end

    // ------------------------------------------------------------------
    // Waiting tasks, each with its own timeout
    // ------------------------------------------------------------------
    task wait_frame_end;                    // until fe_count > prev
        input integer prev;
        integer n;
        begin
            n = 0;
            while (fe_count <= prev) begin
                @(negedge clk);
                n = n + 1;
                if (n > 20 * FRAME_CYCLES) timeout_fail("frame completion (word_valid/frame_error)");
            end
        end
    endtask

    task wait_serial;                       // until serial monitor captured a frame
        input integer prev;
        integer n;
        begin
            n = 0;
            while (serial_frames <= prev) begin
                @(negedge clk);
                n = n + 1;
                if (n > 20 * FRAME_CYCLES) timeout_fail("serial frame on LED10");
            end
        end
    endtask

    // Returns at the falling edge after the clock edge that applied a tick
    task wait_tick;
        integer n;
        begin
            n = 0;
            @(negedge clk);
            while (DUT.animation_tick !== 1'b1) begin
                @(negedge clk);
                n = n + 1;
                if (n > 3 * ANIM) timeout_fail("animation tick");
            end
            @(negedge clk);
        end
    endtask

    task wait_pattern;
        input [7:0] pat;
        integer n;
        begin
            n = 0;
            while (led[7:0] !== pat) begin
                wait_tick;
                n = n + 1;
                if (n > 12) timeout_fail("CHASE pattern to reach expected position");
            end
        end
    endtask

    // ------------------------------------------------------------------
    // A person pressing BTNC: bouncing press, hold, bouncing release.
    // Every bounce pulse is shorter than STABLE_CYCLES.
    // ------------------------------------------------------------------
    task press_btnC;
        input integer hold;
        begin
            @(negedge clk);
            btnC = 1; wait_cycles(1);  btnC = 0; wait_cycles(2);   // bounce
            btnC = 1; wait_cycles(2);  btnC = 0; wait_cycles(1);   // bounce
            btnC = 1; wait_cycles(1);  btnC = 0; wait_cycles(2);   // bounce
            btnC = 1; wait_cycles(hold);                           // settled, held
            btnC = 0; wait_cycles(1);                              // release bounce
            btnC = 1; wait_cycles(2);
            btnC = 0; wait_cycles(1);
            btnC = 1; wait_cycles(1);
            btnC = 0; wait_cycles(2 * STABLE + 4);                 // settled low
        end
    endtask

    // ------------------------------------------------------------------
    // Send one frame and check everything that must hold for it.
    //   exp_status : expected {LED15,LED14,LED13}
    //   exp_cv     : 1 if a command_valid is expected for this frame
    //   exp_cmd    : command expected with that command_valid
    // ------------------------------------------------------------------
    task run_frame;
        input [3:0] cmd;
        input [7:0] mask;
        input integer hold;
        input [2:0] exp_status;
        input       exp_cv;
        input [3:0] exp_cmd;
        integer tx0, fe0, sf0, cv0;
        begin
            tx0 = tx_count; fe0 = fe_count; sf0 = serial_frames; cv0 = cv_count;
            @(negedge clk);
            sw[3:0]  = cmd;
            sw[11:4] = mask;
            press_btnC(hold);
            wait_frame_end(fe0);
            wait_serial(sf0);
            wait_cycles(2 * FRAME_CYCLES);          // quiet time: a second frame would show up here

            check("exactly one frame transmitted (LED11 rose once)", tx_count == tx0 + 1);
            check("exactly one frame completed at the receiver",     fe_count == fe0 + 1);
            check("exactly one frame seen on the serial line",       serial_frames == sf0 + 1);
            check("transmitter and receiver idle again",             led[12:11] === 2'b00);
            check("serial line idles high",                          led[10] === 1'b1);
            check("status LEDs {15,14,13} as expected",              led[15:13] === exp_status);
            if (exp_cv) begin
                check("exactly one command_valid for the frame",     cv_count == cv0 + 1);
                check("command_valid carried the intended command",  cv_cmd === exp_cmd);
                if (exp_cmd <= 4'h3)
                    check("pattern one cycle after command = start pattern",
                          pat_after_cv === start_pat(exp_cmd[1:0]));
            end else begin
                check("no command_valid for a rejected frame",       cv_count == cv0);
            end
            check_serial;
        end
    endtask

    // ------------------------------------------------------------------
    // CHASE continuity: snapshot, then verify the pattern advanced by exactly
    // the number of ticks that occurred (no restart, no freeze)
    // ------------------------------------------------------------------
    reg  [7:0] snap_p;
    integer    snap_t;
    integer    k;
    reg  [7:0] exp_rot;

    task snap_chase;
        begin
            wait_tick;
            snap_p = led[7:0];
            snap_t = tick_count;
        end
    endtask

    task check_chase_cont;
        input [8*64-1:0] msg;
        begin
            wait_tick;
            exp_rot = snap_p;
            for (k = 0; k < (tick_count - snap_t); k = k + 1)
                exp_rot = {exp_rot[6:0], exp_rot[7]};
            check(msg, led[7:0] === exp_rot);
        end
    endtask

    // ------------------------------------------------------------------
    // Main sequence
    // ------------------------------------------------------------------
    integer n, i, j;
    reg [7:0] p0;
    integer cvr;

    initial begin
        btnC = 1'b0;
        btnU = 1'b1;
        sw   = 16'h0000;

        // ---------------- reset (BTNU, with a bounce on release) -------------
        wait_cycles(5);
        btnU = 1'b0; wait_cycles(1);
        btnU = 1'b1; wait_cycles(1);
        btnU = 1'b0; wait_cycles(8);
        sb_enable = 1'b1;
        $display("Checking reset state");
        check("after reset: led[7:0] = 00",         led[7:0]   === 8'h00);
        check("after reset: status LEDs cleared",   led[15:13] === 3'b000);
        check("after reset: TX/RX idle",            led[12:11] === 2'b00);
        check("after reset: serial line high",      led[10]    === 1'b1);

        // ---------------- Demo 1: one long bouncing press = one frame --------
        $display("Demo 1: input conditioning (long press -> exactly one frame)");
        run_frame(4'h1, 8'h00, 150, 3'b001, 1'b1, 4'h1);   // hold >> frame duration
        check("Demo 1: ON pattern FF", led[7:0] === 8'hFF);

        // ---------------- Demo 2: ALTERNATE, no error ------------------------
        $display("Demo 2: no error, ALTERNATE");
        run_frame(4'h2, 8'h00, 20, 3'b001, 1'b1, 4'h2);    // pattern after command checked = AA
        wait_tick; p0 = led[7:0];
        check("Demo 2: pattern is AA or 55",      (p0 === 8'hAA) || (p0 === 8'h55));
        wait_tick;
        check("Demo 2: pattern toggles",          led[7:0] === ~p0);
        wait_tick;
        check("Demo 2: pattern toggles back",     led[7:0] === p0);

        // ---------------- Demo 3: CHASE, single error ------------------------
        $display("Demo 3: single error, CHASE");
        run_frame(4'h3, 8'b00000001, 20, 3'b010, 1'b1, 4'h3);
        check("Demo 3: mode is CHASE", DUT.mode === 2'd3);
        wait_tick;
        check("Demo 3: CHASE is one-hot", onehot8(led[7:0]));
        snap_chase;
        check_chase_cont("Demo 3: CHASE keeps rotating");

        // ---------------- Demo 4: CHASE running, double error ----------------
        $display("Demo 4: double error, CHASE continues");
        wait_pattern(8'h10);
        snap_chase;
        run_frame(4'h0, 8'b00000011, 20, 3'b100, 1'b0, 4'h0);
        check("Demo 4: mode still CHASE", DUT.mode === 2'd3);
        check_chase_cont("Demo 4: CHASE continued without restart");
        check("Demo 4: pattern not cleared", led[7:0] !== 8'h00);

        // ---------------- Demo 5: unsupported command ------------------------
        $display("Demo 5: unsupported command 4'hA");
        snap_chase;
        run_frame(4'hA, 8'h00, 20, 3'b001, 1'b1, 4'hA);
        check("Demo 5: mode unchanged (CHASE)", DUT.mode === 2'd3);
        check_chase_cont("Demo 5: animation unchanged, no restart");

        // ---------------- Demo 6: recovery -----------------------------------
        $display("Demo 6: recovery, send OFF");
        run_frame(4'h0, 8'h00, 20, 3'b001, 1'b1, 4'h0);
        check("Demo 6: led[7:0] = 00", led[7:0] === 8'h00);
        wait_tick;
        check("Demo 6: still 00 after a tick", led[7:0] === 8'h00);
        check("Demo 6: mode OFF", DUT.mode === 2'd0);

        // ---------------- Extra 1: every single-bit mask is corrected --------
        $display("Extra 1: all 8 single-bit masks");
        for (i = 0; i < 8; i = i + 1) begin
            run_frame(4'h1, 8'h00,            12, 3'b001, 1'b1, 4'h1);
            run_frame(4'h1, (8'h01 << i),     12, 3'b010, 1'b1, 4'h1);
        end

        // ---------------- Extra 2: every double-bit mask is rejected ---------
        $display("Extra 2: all 28 double-bit masks");
        for (i = 0; i < 8; i = i + 1)
            for (j = i + 1; j < 8; j = j + 1) begin
                run_frame(4'h1, 8'h00,                          12, 3'b001, 1'b1, 4'h1);
                run_frame(4'h0, (8'h01 << i) | (8'h01 << j),    12, 3'b100, 1'b0, 4'h0);
                check("Extra 2: ON pattern unchanged by rejected frame", led[7:0] === 8'hFF);
            end

        // ---------------- Extra 3: BTNU in the middle of a frame -------------
        $display("Extra 3: reset during transmission");
        run_frame(4'h1, 8'h00, 12, 3'b001, 1'b1, 4'h1);     // led = FF, status = no error
        cvr = cv_count;
        @(negedge clk);
        sw[3:0] = 4'h2; sw[11:4] = 8'h00;
        btnC = 1'b1;
        n = 0;
        while (led[11] !== 1'b1) begin
            @(negedge clk);
            n = n + 1;
            if (n > 60) timeout_fail("transmitter busy after BTNC press");
        end
        btnC = 1'b0;
        wait_cycles(8);                                      // frame is half way
        btnU = 1'b1; wait_cycles(1);
        btnU = 1'b0; wait_cycles(1);
        btnU = 1'b1; wait_cycles(3);
        btnU = 1'b0; wait_cycles(6);
        check("reset: led[7:0] cleared",          led[7:0]   === 8'h00);
        check("reset: status LEDs cleared",       led[15:13] === 3'b000);
        check("reset: TX/RX idle",                led[12:11] === 2'b00);
        wait_cycles(10 * FRAME_CYCLES);
        check("reset: aborted frame gives no command", cv_count == cvr);
        check("reset: led[7:0] still 00",         led[7:0]   === 8'h00);
        check("reset: status still cleared",      led[15:13] === 3'b000);
        check("reset: TX/RX still idle",          led[12:11] === 2'b00);
        run_frame(4'h3, 8'h00, 12, 3'b001, 1'b1, 4'h3);     // system works again
        run_frame(4'h0, 8'h00, 12, 3'b001, 1'b1, 4'h0);
        check("final: led[7:0] = 00", led[7:0] === 8'h00);

        finish_sim;
    end

endmodule
