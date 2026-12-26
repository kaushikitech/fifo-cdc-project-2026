`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.12.2026 22:53:34
// Design Name: 
// Module Name: async_fifo_tb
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

`timescale 1ns / 1ps

module async_fifo_tb;
    // Parameters
    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 4;
    parameter DEPTH = 16;

    // Clock and reset
    reg wr_clk;
    reg rd_clk;
    reg rst_n;

    // FIFO inputs
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] wr_data;
    reg [ADDR_WIDTH:0] wr_ptr_before;
    reg [ADDR_WIDTH:0] rd_ptr_before;
    // Check whether two Gray-code values differ by at most one bit
function integer gray_one_bit_change(
    input [ADDR_WIDTH:0] previous,
    input [ADDR_WIDTH:0] current
);
    reg [ADDR_WIDTH:0] difference;
    begin
        difference = previous ^ current;
        gray_one_bit_change = (difference == 0) ||
                              ((difference & (difference - 1'b1)) == 0);
    end
endfunction
    // Scoreboard: stores expected FIFO data
    reg [DATA_WIDTH-1:0] expected_queue[$];
    semaphore scoreboard_lock = new(1);
    // Functional coverage counters
integer write_count = 0;
integer read_count = 0;
integer wr_gray_transition_count = 0;
integer rd_gray_transition_count = 0;
integer full_count = 0;
integer empty_count = 0;
integer simultaneous_count = 0;
integer reset_recovery_count = 0;
integer data_match_count = 0;


    // FIFO outputs
    wire [DATA_WIDTH-1:0] rd_data;
    wire full;
    wire empty;
    // Write-domain functional coverage
covergroup write_coverage @(posedge wr_clk);
    coverpoint full {
        bins not_full = {0};
        bins is_full  = {1};
    }
endgroup

// Read-domain functional coverage
covergroup read_coverage @(posedge rd_clk);
    coverpoint empty {
        bins not_empty = {0};
        bins is_empty  = {1};
    }
endgroup

write_coverage wr_cov = new();
read_coverage rd_cov = new();

    // Instantiate FIFO
    reg [ADDR_WIDTH:0] previous_wr_gray;
reg [ADDR_WIDTH:0] previous_rd_gray;
    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .empty(empty)
    );

    // Write clock: 10 ns period
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end

    // Read clock: 14 ns period
    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;
    end
  // Write pointer Gray-code monitor
always @(posedge wr_clk or negedge rst_n) begin
    if (!rst_n) begin
        previous_wr_gray = 0;
    end
    else begin
    #1;
        if (!gray_one_bit_change(
            previous_wr_gray, dut.wr_ptr_gray
        ))
            $fatal(1, "CDC ERROR: Write Gray pointer changed by more than one bit");
    if (previous_wr_gray != dut.wr_ptr_gray)
    wr_gray_transition_count = wr_gray_transition_count + 1;
        previous_wr_gray = dut.wr_ptr_gray;
    end
end
// Read pointer Gray-code monitor
always @(posedge rd_clk or negedge rst_n) begin
    if (!rst_n) begin
        previous_rd_gray = 0;
    end
    else begin
    #1;
        if (!gray_one_bit_change(
            previous_rd_gray, dut.rd_ptr_gray
        ))
            $fatal(1, "CDC ERROR: Read Gray pointer changed by more than one bit");
    if (previous_rd_gray != dut.rd_ptr_gray)
    rd_gray_transition_count = rd_gray_transition_count + 1;
        previous_rd_gray = dut.rd_ptr_gray;
    end
end
// Assertion: FIFO must not advance write pointer when full
property no_write_when_full;
    @(posedge wr_clk)
    disable iff (!rst_n)
    (full && wr_en) |=> $stable(dut.wr_ptr_bin);
endproperty

assert property (no_write_when_full)
    else $fatal(1, "ASSERTION FAILED: Write pointer advanced while FIFO was full");
// Assertion: FIFO must not advance read pointer when empty
property no_read_when_empty;
    @(posedge rd_clk)
    disable iff (!rst_n)
    (empty && rd_en) |=> $stable(dut.rd_ptr_bin);
endproperty

assert property (no_read_when_empty)
    else $fatal(1, "ASSERTION FAILED: Read pointer advanced while FIFO was empty");
   // Assertion: Write pointer must reset to zero
assert property (
    @(posedge wr_clk)
    !rst_n |-> (dut.wr_ptr_bin == 0)
)
else $fatal(1, "ASSERTION FAILED: Write pointer did not reset");

// Assertion: Read pointer must reset to zero
assert property (
    @(posedge rd_clk)
    !rst_n |-> (dut.rd_ptr_bin == 0)
)
else $fatal(1, "ASSERTION FAILED: Read pointer did not reset");
// Assertion: FIFO cannot be FULL and EMPTY simultaneously
assert property (
    @(posedge wr_clk)
    disable iff (!rst_n)
    !(full && empty)
)
else $fatal(1, "ASSERTION FAILED: FIFO is FULL and EMPTY simultaneously");
    // Reset
    initial begin
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        previous_wr_gray = 0;
previous_rd_gray = 0;

        repeat (4) @(posedge wr_clk);
        @(negedge wr_clk);
        rst_n = 1;
    end

    // Write task
task automatic fifo_write(input [DATA_WIDTH-1:0] data);
    reg write_accepted;

    begin
        @(negedge wr_clk);

        while (full)
            @(negedge wr_clk);

        wr_data = data;
        wr_en = 1;

        write_accepted = !full;

        @(posedge wr_clk);

        if (write_accepted) begin
    scoreboard_lock.get(1);
    expected_queue.push_back(data);
    scoreboard_lock.put(1);
end
            if (write_accepted)
    write_count = write_count + 1;

        @(negedge wr_clk);

        wr_en = 0;
    end
endtask

    // Read and verify task
task automatic fifo_read;
    reg [DATA_WIDTH-1:0] actual;
    reg [DATA_WIDTH-1:0] expected_from_queue;

    begin
        @(negedge rd_clk);

        while (empty)
            @(negedge rd_clk);

        rd_en = 1;
        #1;

        actual = rd_data;

        if (expected_queue.size() == 0)
            $fatal(1, "SCOREBOARD ERROR: Read attempted with empty queue");

        expected_from_queue = expected_queue.pop_front();
        read_count = read_count + 1;

        if (actual !== expected_from_queue)
            $fatal(1, "SCOREBOARD ERROR: Expected=%h Actual=%h",
                   expected_from_queue, actual);

        $display("PASS: Scoreboard verified Data=%h", actual);
        data_match_count = data_match_count + 1;

        @(posedge rd_clk);
        @(negedge rd_clk);

        rd_en = 0;
    end
endtask

    // Main test sequence
    initial begin

        wait(rst_n == 1);
        repeat (3) @(posedge wr_clk);

        $display("Starting Asynchronous FIFO Test");

        // Test 1: Write all 16 locations
        for (integer i = 0; i < DEPTH; i = i + 1) begin
            fifo_write(i + 8'h10);
        end

        #1;

        if (full !== 1'b1)
            $fatal(1, "FAIL: FIFO did not assert FULL");
            full_count = full_count + 1;

        $display("PASS: FIFO FULL condition detected");

        // Test 2: Read all 16 locations
        for (integer i = 0; i < DEPTH; i = i + 1) begin
            fifo_read();
        end

        // Allow read pointer synchronization
        repeat (3) @(posedge rd_clk);

        if (empty !== 1'b1)
            $fatal(1, "FAIL: FIFO did not assert EMPTY");
            empty_count = empty_count + 1;

        $display("PASS: FIFO EMPTY condition detected");

        // Test 3: Random data testing
$display("Starting Random Data Test");

for (integer j = 0; j < 50; j = j + 1) begin
    reg [DATA_WIDTH-1:0] random_data;

    random_data = $urandom;

    fifo_write(random_data);
    fifo_read();
end

$display("PASS: Random data test completed");
// Test 4: Simultaneous read and write
$display("Starting Simultaneous Read/Write Test");

fork
    begin
        for (integer w = 0; w < 30; w = w + 1) begin
            fifo_write(w + 8'h40);
        end
    end

    begin
        for (integer r = 0; r < 30; r = r + 1) begin
            fifo_read();
        end
    end
join
simultaneous_count = simultaneous_count + 1;

$display("PASS: Simultaneous Read/Write Test");
// Test 5: Overflow protection
$display("Starting Overflow Protection Test");
// Fill FIFO completely
for (integer k = 0; k < DEPTH; k = k + 1) begin
    fifo_write(k + 8'h80);
end

// Allow FULL flag to update
repeat (3) @(posedge wr_clk);

if (full !== 1'b1)
    $fatal(1, "FAIL: FIFO did not become FULL");

$display("PASS: FIFO is FULL");
// Attempt write while FIFO is FULL
wr_ptr_before = dut.wr_ptr_bin;
if (!full)
    $fatal(1, "TEST ERROR: FIFO should be FULL before overflow attempt");

@(negedge wr_clk);
wr_data = 8'hFF;
wr_en = 1;

@(posedge wr_clk);
#1;

if (dut.wr_ptr_bin !== wr_ptr_before)
    $fatal(1, "FAIL: Write pointer changed during overflow");
$display("PASS: Write pointer remained unchanged during overflow");
$display("PASS: Overflow protection verified");

@(negedge wr_clk);
wr_en = 0;
// Test 6: Underflow protection
$display("Starting Underflow Protection Test");

// Empty the FIFO completely
for (integer m = 0; m < DEPTH; m = m + 1) begin
    fifo_read();
end

repeat (3) @(posedge rd_clk);

if (empty !== 1'b1)
    $fatal(1, "FAIL: FIFO did not become EMPTY");

$display("PASS: FIFO is EMPTY");
// Attempt read while FIFO is EMPTY
rd_ptr_before = dut.rd_ptr_bin;
if (!empty)
    $fatal(1, "TEST ERROR: FIFO should be EMPTY before underflow attempt");

@(negedge rd_clk);
rd_en = 1;

@(posedge rd_clk);
#1;

if (dut.rd_ptr_bin !== rd_ptr_before)
    $fatal(1, "FAIL: Read pointer changed during underflow");
    $display("PASS: Read pointer remained unchanged during underflow");

$display("PASS: Underflow protection verified");

@(negedge rd_clk);
rd_en = 0;
// Test 7: Reset during operation
$display("Starting Reset During Operation Test");

// Write three entries before reset
fifo_write(8'hA1);
fifo_write(8'hB2);
fifo_write(8'hC3);

$display("FIFO populated. Asserting reset...");
// Assert asynchronous reset
@(negedge wr_clk);
rst_n = 1'b0;
expected_queue.delete();

// Hold reset active
repeat (3) @(posedge wr_clk);

// Deassert reset
@(negedge wr_clk);
rst_n = 1'b1;

// Allow both reset synchronizers to release
repeat (4) @(posedge wr_clk);
repeat (4) @(posedge rd_clk);
// Verify FIFO reset state
if (empty !== 1'b1)
    $fatal(1, "FAIL: FIFO is not EMPTY after reset");

if (full !== 1'b0)
    $fatal(1, "FAIL: FIFO is FULL after reset");

if (dut.wr_ptr_bin !== 0)
    $fatal(1, "FAIL: Write pointer not reset");

if (dut.rd_ptr_bin !== 0)
    $fatal(1, "FAIL: Read pointer not reset");

$display("PASS: Reset during operation verified");
// Test 8: FIFO recovery after reset
$display("Starting Post-Reset Recovery Test");

fifo_write(8'hD5);
fifo_read();

$display("PASS: FIFO recovery after reset verified");
reset_recovery_count = reset_recovery_count + 1;
if (expected_queue.size() != 0)
    $fatal(1, "SCOREBOARD ERROR: Unread data remains in queue");

$display("PASS: Scoreboard queue is empty");
$display("\n========== FUNCTIONAL COVERAGE ==========");
$display("Successful Writes       : %0d", write_count);
$display("Successful Reads        : %0d", read_count);
$display("Data Integrity Matches  : %0d", data_match_count);
$display("Write Gray Transitions  : %0d", wr_gray_transition_count);
$display("Read Gray Transitions   : %0d", rd_gray_transition_count);
$display("FIFO Full Condition     : %0d", full_count);
$display("FIFO Empty Condition    : %0d", empty_count);
$display("Simultaneous Read/Write : %0d", simultaneous_count);
$display("Reset Recovery Tests    : %0d", reset_recovery_count);
$display("==========================================");

$display("ALL TESTS COMPLETED SUCCESSFULLY");

$finish;
    end

endmodule
