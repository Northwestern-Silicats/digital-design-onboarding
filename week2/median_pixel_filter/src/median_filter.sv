import pixel_pkg::*;

module median_filter #(
  parameter int IMAGE_LEN    = 1080,
  parameter int IMAGE_HEIGHT = 720
) (
  input logic clk,
  input logic rst,            // synchronous reset high
  input logic start_i,        // starting a new frame
  input logic pixel_valid_i,  // current input pixel is valid
  input       pixel_t pixel_i,

  output logic done_o,        // the whole image is filtered
  output logic pixel_valid_o, // current output pixel is valid
  output       pixel_t pixel_o
);

  // Local parameters
  localparam int X_COUNTER_W = $clog2(IMAGE_LEN);
  localparam int Y_COUNTER_W = $clog2(IMAGE_HEIGHT);
  localparam int SHIFT_REG_W = IMAGE_LEN + KERNEL_LEN - 1;

  // FSM States
  typedef enum logic [1:0] {IDLE, CALCULATE} state_t;
  state_t state_q, state_d;

  // Row/Col Counters
  logic [X_COUNTER_W-1:0] x_count_q, x_count_d;
  logic [Y_COUNTER_W-1:0] y_count_q, y_count_d;

  // Storage Buffer to hold pixels
  pixel_t pixel_shift_reg_d[SHIFT_REG_W];
  pixel_t pixel_shift_reg_q[SHIFT_REG_W];
  pixel_t kernel           [KERNEL_LEN] [KERNEL_LEN];
  pixel_t pixel_d;

  // Control Signals
  logic x_inbounds;
  logic y_inbounds;
  logic kernel_valid;
  logic done_d;

  // In-bounds: a 2x2 window exists when not in the first row or first column
  always_comb begin
    x_inbounds = (x_count_q != '0);
    y_inbounds = (y_count_q != '0);
  end

  // Shift the input pixel into the buffer
  always_comb begin
    for (int i = 0; i < SHIFT_REG_W; i++)
      pixel_shift_reg_d[i] = pixel_shift_reg_q[i];   // default: hold
    if (pixel_valid_i) begin
      pixel_shift_reg_d[0] = pixel_i;
      for (int i = 1; i < SHIFT_REG_W; i++)
        pixel_shift_reg_d[i] = pixel_shift_reg_q[i-1];
    end
  end

  // Compute next state
  always_comb begin
    state_d      = state_q;
    x_count_d    = x_count_q;
    y_count_d    = y_count_q;
    kernel_valid = 1'b0;
    done_d       = 1'b0;

    case (state_q)
      IDLE: begin
        if (start_i) begin
          x_count_d = '0;
          y_count_d = '0;
          state_d   = CALCULATE;
        end
      end

      CALCULATE: begin
        if (pixel_valid_i) begin
          kernel_valid = x_inbounds && y_inbounds;

          if (x_count_q == IMAGE_LEN - 1) begin        // end of a row
            x_count_d = '0;
            y_count_d = y_count_q + 1;

            if (y_count_q == IMAGE_HEIGHT - 1) begin   // last row
              done_d  = 1'b1;
              state_d = IDLE;
            end
          end else begin
            x_count_d = x_count_q + 1;
          end
        end
      end

      default: state_d = IDLE;
    endcase
  end

  // Map the buffer onto the 2x2 kernel
  always_comb begin
    kernel[0][0] = pixel_shift_reg_q[SHIFT_REG_W-1];
    kernel[0][1] = pixel_shift_reg_q[SHIFT_REG_W-2];
    kernel[1][0] = pixel_shift_reg_q[0];
    kernel[1][1] = pixel_i;
  end

  median_kernel_calc u_kernel_calc (
    .kernel_i (kernel),
    .pixel_o  (pixel_d)
  );

  // Registers: synchronous, active-high reset
  always_ff @(posedge clk) begin
    if (rst) begin
      state_q       <= IDLE;
      x_count_q     <= '0;
      y_count_q     <= '0;
      pixel_o       <= '0;
      pixel_valid_o <= 1'b0;
      done_o        <= 1'b0;
    end else begin
      state_q   <= state_d;
      x_count_q <= x_count_d;
      y_count_q <= y_count_d;
      for (int i = 0; i < SHIFT_REG_W; i++)
        pixel_shift_reg_q[i] <= pixel_shift_reg_d[i];
      pixel_o       <= pixel_d;
      pixel_valid_o <= kernel_valid;
      done_o        <= done_d;
    end
  end

endmodule