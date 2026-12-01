import pixel_pkg::*;

module median_kernel_calc (
    input  pixel_t kernel_i[KERNEL_LEN][KERNEL_LEN],
    output pixel_t pixel_o
);

  // Copy each kernel pixel into its own variable
  pixel_t p00, p01, p10, p11;
  assign p00 = kernel_i[0][0];
  assign p01 = kernel_i[0][1];
  assign p10 = kernel_i[1][0];
  assign p11 = kernel_i[1][1];

  always_comb begin
    pixel_o.red   = pixel_pkg::find_median_channel(p00.red,   p01.red,   p10.red,   p11.red);
    pixel_o.green = pixel_pkg::find_median_channel(p00.green, p01.green, p10.green, p11.green);
    pixel_o.blue  = pixel_pkg::find_median_channel(p00.blue,  p01.blue,  p10.blue,  p11.blue);
  end

endmodule