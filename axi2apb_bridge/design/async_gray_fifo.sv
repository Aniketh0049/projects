`timescale 1ns/1ps

module async_fifo #(parameter WIDTH = 8, DEPTH = 16) (
    input wr_clk,
    input rd_clk,
    input rst,

    input wr_en,
    input rd_en,

    input  [WIDTH-1:0] wdata,
    output reg [WIDTH-1:0] rdata,

    output full,
    output empty
);

    localparam ADDR = $clog2(DEPTH);

    // Binary pointers
    reg [ADDR:0] wptr_bin, rptr_bin;
    reg [ADDR:0] wptr_gray, rptr_gray;

    // Synced pointers
    reg [ADDR:0] wptr_gray_sync1, wptr_gray_sync2;
    reg [ADDR:0] rptr_gray_sync1, rptr_gray_sync2;

    // Memory
    reg [WIDTH-1:0] mem [0:DEPTH-1];

    // =========================
    // WRITE DOMAIN
    // =========================
    always @(posedge wr_clk or posedge rst) begin
        if (rst) begin
            wptr_bin  <= 0;
            wptr_gray <= 0;
        end else begin
            if (wr_en && !full) begin
                mem[wptr_bin[ADDR-1:0]] <= wdata;
                wptr_bin <= wptr_bin + 1;
                wptr_gray <= (wptr_bin + 1) ^ wptr_bin;
            end
        end
    end

    // =========================
    // READ DOMAIN
    // =========================
    always @(posedge rd_clk or posedge rst) begin
        if (rst) begin
            rptr_bin  <= 0;
            rptr_gray <= 0;
            rdata     <= 0;
        end else begin
            if (rd_en && !empty) begin
                rdata <= mem[rptr_bin[ADDR-1:0]];
                rptr_bin <= rptr_bin + 1;
                rptr_gray <= (rptr_bin + 1) ^ rptr_bin;
            end
        end
    end

    // =========================
    // POINTER SYNC (CDC)
    // =========================

    // Write pointer → Read clock domain
    always @(posedge rd_clk or posedge rst) begin
        if (rst) begin
            wptr_gray_sync1 <= 0;
            wptr_gray_sync2 <= 0;
        end else begin
            wptr_gray_sync1 <= wptr_gray;
            wptr_gray_sync2 <= wptr_gray_sync1;
        end
    end

    // Read pointer → Write clock domain
    always @(posedge wr_clk or posedge rst) begin
        if (rst) begin
            rptr_gray_sync1 <= 0;
            rptr_gray_sync2 <= 0;
        end else begin
            rptr_gray_sync1 <= rptr_gray;
            rptr_gray_sync2 <= rptr_gray_sync1;
        end
    end

    // =========================
    // FULL & EMPTY LOGIC
    // =========================

    // FULL condition
    assign full =
        (wptr_gray == {~rptr_gray_sync2[ADDR:ADDR-1],
                       rptr_gray_sync2[ADDR-2:0]});

    // EMPTY condition
    assign empty = (rptr_gray == wptr_gray_sync2);

endmodule
