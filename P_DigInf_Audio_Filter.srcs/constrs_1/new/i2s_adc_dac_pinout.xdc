



set_property IOSTANDARD LVCMOS33 [get_ports adc_mclk_ext]
set_property IOSTANDARD LVCMOS33 [get_ports dac_mclk_ext]
set_property IOSTANDARD LVCMOS33 [get_ports adc_bclk_ext]
set_property IOSTANDARD LVCMOS33 [get_ports adc_lrclk_ext]
set_property IOSTANDARD LVCMOS33 [get_ports adc_sdata_ext]
set_property IOSTANDARD LVCMOS33 [get_ports dac_bclk_ext]
set_property IOSTANDARD LVCMOS33 [get_ports dac_lrclk_ext]
set_property IOSTANDARD LVCMOS33 [get_ports dac_sdata_ext]
set_property PACKAGE_PIN M15 [get_ports adc_mclk_ext]
set_property PACKAGE_PIN L14 [get_ports dac_mclk_ext]
set_property PACKAGE_PIN N13 [get_ports adc_bclk_ext]
set_property PACKAGE_PIN L12 [get_ports adc_lrclk_ext]
set_property PACKAGE_PIN H11 [get_ports dac_bclk_ext]
set_property PACKAGE_PIN R12 [get_ports dac_lrclk_ext]
set_property PACKAGE_PIN M14 [get_ports adc_sdata_ext]
set_property PACKAGE_PIN P15 [get_ports dac_sdata_ext]

set_property DRIVE 4 [get_ports adc_mclk_ext]
set_property DRIVE 4 [get_ports dac_mclk_ext]
set_property SLEW SLOW [get_ports adc_mclk_ext]
set_property SLEW SLOW [get_ports dac_mclk_ext]

set_property DRIVE 4 [get_ports adc_bclk_ext]
set_property DRIVE 4 [get_ports adc_lrclk_ext]
set_property DRIVE 4 [get_ports dac_bclk_ext]
set_property DRIVE 4 [get_ports dac_lrclk_ext]
set_property SLEW SLOW [get_ports adc_bclk_ext]
set_property SLEW SLOW [get_ports adc_lrclk_ext]
set_property SLEW SLOW [get_ports dac_bclk_ext]
set_property SLEW SLOW [get_ports dac_lrclk_ext]
set_property SLEW SLOW [get_ports dac_sdata_ext]
set_property DRIVE 4 [get_ports dac_sdata_ext]

# Generated I2S bit clocks (MCLK = 24.572 MHz, BCLK = MCLK / 8 = 3.072 MHz for 48 kHz 32-bit I2S)
create_generated_clock -name adc_bclk \
    -source [get_pins i2s_loop_i/clk_wiz_1/inst/mmcm_adv_inst/CLKOUT0] \
    -divide_by 8 \
    [get_ports adc_bclk_ext]

create_generated_clock -name dac_bclk \
    -source [get_pins i2s_loop_i/clk_wiz_1/inst/mmcm_adv_inst/CLKOUT0] \
    -divide_by 8 \
    [get_ports dac_bclk_ext]

# External DAC (UDA1334A): DATAI t_su=20ns, t_h=0ns; WS t_su=20ns, t_h=20ns (+/-0.5ns board skew)
set_output_delay -clock [get_clocks dac_bclk] -max 20.500 [get_ports dac_sdata_ext]
set_output_delay -clock [get_clocks dac_bclk] -min -0.500 [get_ports dac_sdata_ext]
set_output_delay -clock [get_clocks dac_bclk] -max 20.500 [get_ports dac_lrclk_ext]
set_output_delay -clock [get_clocks dac_bclk] -min -20.500 [get_ports dac_lrclk_ext]

# External ADC (PCM1808 Slave Mode): LRCK t_LRSU=50ns, t_LRHD=10ns; DOUT t_CKDO=-10..40ns from BCK falling edge (+/-0.5ns board skew)
set_output_delay -clock [get_clocks adc_bclk] -max 50.500 [get_ports adc_lrclk_ext]
set_output_delay -clock [get_clocks adc_bclk] -min -10.500 [get_ports adc_lrclk_ext]
set_input_delay -clock [get_clocks adc_bclk] -clock_fall -max 40.500 [get_ports adc_sdata_ext]
set_input_delay -clock [get_clocks adc_bclk] -clock_fall -min -10.500 [get_ports adc_sdata_ext]

# Multicycle paths between MCLK (24.572 MHz) and BCLK (MCLK/8):
# Outputs launch on BCLK falling edge (4 MCLK cycles before BCLK rising edge)
set_multicycle_path -setup 4 -start -from [get_clocks -of_objects [get_pins i2s_loop_i/clk_wiz_1/inst/mmcm_adv_inst/CLKOUT0]] -to [get_ports {dac_sdata_ext dac_lrclk_ext adc_lrclk_ext}]
set_multicycle_path -hold  3 -start -from [get_clocks -of_objects [get_pins i2s_loop_i/clk_wiz_1/inst/mmcm_adv_inst/CLKOUT0]] -to [get_ports {dac_sdata_ext dac_lrclk_ext adc_lrclk_ext}]

# ADC SDATA launches on BCLK falling edge and is sampled on BCLK rising edge (4 MCLK cycles later)
set_multicycle_path -setup 4 -end -from [get_ports adc_sdata_ext] -to [get_clocks -of_objects [get_pins i2s_loop_i/clk_wiz_1/inst/mmcm_adv_inst/CLKOUT0]]
set_multicycle_path -hold  3 -end -from [get_ports adc_sdata_ext] -to [get_clocks -of_objects [get_pins i2s_loop_i/clk_wiz_1/inst/mmcm_adv_inst/CLKOUT0]]

set_property C_CLK_INPUT_FREQ_HZ 300000000 [get_debug_cores dbg_hub]
set_property C_ENABLE_CLK_DIVIDER false [get_debug_cores dbg_hub]
set_property C_USER_SCAN_CHAIN 1 [get_debug_cores dbg_hub]
connect_debug_port dbg_hub/clk [get_nets adc_mclk_ext_OBUF]
