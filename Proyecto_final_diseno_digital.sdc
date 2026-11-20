create_clock -name clk_50 -period 20.000 [get_ports MAX10_CLK1_50]
derive_clock_uncertainty

# Entradas asíncronas (se sincronizan en lógica) y salidas lentas
set_false_path -from [get_ports {KEY[*] SW[*] GSENSOR_SDO}]
set_false_path -to   [get_ports {LEDR[*] HEX*[*] VGA_* GSENSOR_CS_N GSENSOR_SCLK GSENSOR_SDI}]
