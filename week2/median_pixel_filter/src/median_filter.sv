import pixel_pkg::*;

module median_filter #(
  parameter int IMAGE_LEN    = 1080,
  parameter int IMAGE_HEIGHT = 720
) (
  input logic clk,
  input logic rst, //synchronous reset high
  input logic start_i, //starting a new frame
  input logic pixel_valid_i, //current input pixel is valid
  input       pixel_t pixel_i, //input pixel data

  output logic done_o, //the whole image is filtered
  output logic pixel_valid_o, //current output pixel is valid
  output       pixel_t pixel_o //output pixel data
);

  //NOTE: Remember, _q means the signal is clocked, _d means the signal is combinational

  // Local parameters
  localparam int X_COUNTER_W = $clog2(IMAGE_LEN);
  localparam int Y_COUNTER_W = $clog2(IMAGE_HEIGHT);
  localparam int SHIFT_REG_W = IMAGE_LEN + KERNEL_LEN - 1;


  // FSM States
  // TODO: Below this enum, declare two instances of 'state_t',
  // One should represent the current state, then next represents the next state
  typedef enum logic [1:0] {IDLE, CALCULATE} state_t;
  state_t state_q, state_d;


  // Row/Col Counters
  // TODO: Use the local parameters above to create an x_counter and a y_counter
  // Each counter needs an _q signal to store the counter value, and an _d signal to update that value
  logic [X_COUNTER_W-1:0] x_count_q, x_count_d;
  logic [Y_COUNTER_W-1:0] y_count_q, y_count_d;


  // Storage Buffer to hold pixels
  pixel_t                 pixel_shift_reg_d[SHIFT_REG_W];
  pixel_t                 pixel_shift_reg_q[SHIFT_REG_W];
  pixel_t                 kernel           [KERNEL_LEN] [KERNEL_LEN];
  pixel_t                 pixel_d;

  // Control Signals
  logic x_inbounds;
  logic y_inbounds;
  logic kernel_valid;

  logic done_d;

  // TODO: Write a combinational process to check if things are inbounds based on the current X and Y count
  // If the x counter is inbounds, set x_inbounds = 1, if y counter is inbounds, set y_inbounds = 1, else 0
  always_comb begin
    x_inbounds = (x_count_q  != '0); 
    y_inbounds = (y_count_q != '0);
  end

  // TODO: write a combinational process that shifts the input pixel into pixel_shift_reg_d
  // Make sure to check that the input pixel is valid.
  always_comb begin
    pixel_shift_reg_d = pixel_shift_reg_q; // next = current
    if (pixel_valid_i) begin 
      pixel_shift_reg_d[0] = pixel_i;
      for (int i = 1; i < SHIFT_REG_W; i++)
        pixel_shift_reg_d[i] = pixel_shift_reg_q[i-1];
    end
  end

  
  // Compute next State
  always_comb begin
    // TODO: Place your default values here to avoid latches
    state_d = state_q;
    x_count_d = x_count_q;
    y_count_d = y_count_q;
    kernel_valid = 1'b0;
    done_d = 1'b0;

    // TODO Write a case statement here to decode the next state logic
    // This is the 1st process in your two process FSM
    case (state_q)

      IDLE: begin
        if (start_i) begin
          x_count_d = '0;
          y_count_d = '0;
          state_d = CALCULATE;
        end
      end

      CALCULATE: begin
        if (pixel_valid_i) begin
          kernel_valid = x_inbounds && y_inbounds;
          
          if (x_count_q == IMAGE_LEN - 1) begin // end of a row
            x_count_d = '0;
            y_count_d = y_count_q + 1;

            if (y_count_q == IMAGE_HEIGHT - 1) begin // last row
              done_d = 1'b1;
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

  // This masks the kernel to make things easier to read 
  always_comb begin
    kernel[0][0] = pixel_shift_reg_q[SHIFT_REG_W-1];
    kernel[0][1] = pixel_shift_reg_q[SHIFT_REG_W-2];
    kernel[1][0] = pixel_shift_reg_q[0];
    kernel[1][1] = pixel_i;
  end

  // TODO: Instatitate an instance of the 'median_kernel_calc' module
  // This look in the folder for to see median_kernel_calc's input and output ports
  // HINT: Pass the entire kernel as the input into the module

  median_kernel_calc u_kernel_calc (
    .kernel_i (kernel),
    .pixel_o (pixel_d)
  );

  // TODO: Write a synchronous clocked block to update our registers
  // Make sure that this block has a synchronous, active high reset

  always_ff @(posedge clk) begin
    if (rst) begin
      state_q <= IDLE;
      x_count_q <= '0;
      y_count_q <= '0;
      pixel_o <= '0;
      pixel_valid_o <= 1'b0;
      done_o <= 1'b0;
    end else begin
      state_q <= state_d;
      x_count_q <= x_count_d;
      y_count_q <= y_count_d;
      pixel_shift_reg_q <= pixel_shift_reg_d;
      pixel_o <= pixel_d;
      pixel_valid_o <= kernel_valid;
      done_o <= done_d;
    end
  end
endmodule
