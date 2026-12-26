# =====================================
# ASYNCHRONOUS FIFO CLOCK CONSTRAINTS
# =====================================

# Write clock: 100 MHz
create_clock -name wr_clk -period 10.000 [get_ports wr_clk]
# Read clock: approximately 71.43 MHz
create_clock -name rd_clk -period 14.000 [get_ports rd_clk]
# The two clocks are asynchronous
set_clock_groups -asynchronous \
    -group [get_clocks wr_clk] \
    -group [get_clocks rd_clk]
# Write data input timing assumptions
set_input_delay -clock [get_clocks wr_clk] -max 2.000 [get_ports {wr_data[*]}]
set_input_delay -clock [get_clocks wr_clk] -min 0.500 [get_ports {wr_data[*]}]
# Read data output timing assumptions
set_output_delay -clock [get_clocks rd_clk] -max 2.000 [get_ports {rd_data[*]}]
set_output_delay -clock [get_clocks rd_clk] -min 0.500 [get_ports {rd_data[*]}]
# Read enable input delays
set_input_delay -clock [get_clocks rd_clk] -max 2.000 [get_ports rd_en]
set_input_delay -clock [get_clocks rd_clk] -min 0.500 [get_ports rd_en]

# Write enable input delays
set_input_delay -clock [get_clocks wr_clk] -max 2.000 [get_ports wr_en]
set_input_delay -clock [get_clocks wr_clk] -min 0.500 [get_ports wr_en]

# Empty flag output delays
set_output_delay -clock [get_clocks rd_clk] -max 2.000 [get_ports empty]
set_output_delay -clock [get_clocks rd_clk] -min 0.500 [get_ports empty]


# Reset input delays (provisional timing assumptions)
#set_output_delay -clock [get_clocks wr_clk] -max 2.000 [get_ports full]
#set_output_delay -clock [get_clocks wr_clk] -min 0.500 [get_ports full]
# =====================================
# GRAY-CODED POINTER CDC BUS SKEW
# =====================================

# Write pointer crossing: wr_clk to rd_clk
# Write pointer crossing: wr_clk to rd_clk
# =====================================
# GRAY-CODED POINTER CDC BUS SKEW
# =====================================

# Write pointer: wr_clk -> rd_clk
# =====================================
# GRAY-CODED POINTER CDC BUS SKEW
# =====================================

# Write pointer: wr_clk -> rd_clk
# =====================================
# GRAY-CODED POINTER CDC BUS SKEW
# =====================================

# Write pointer: wr_clk -> rd_clk
set_bus_skew 10.000 \
    -from [get_pins {wr_ptr_gray_reg[0]/C wr_ptr_gray_reg[1]/C wr_ptr_gray_reg[2]/C wr_ptr_gray_reg[3]/C wr_ptr_bin_reg[4]/C}] \
    -to [get_pins {sync_write_pointer/sync_stage1_reg[0]/D sync_write_pointer/sync_stage1_reg[1]/D sync_write_pointer/sync_stage1_reg[2]/D sync_write_pointer/sync_stage1_reg[3]/D sync_write_pointer/sync_stage1_reg[4]/D}]

# Read pointer: rd_clk -> wr_clk
set_bus_skew 10.000 \
    -from [get_pins {rd_ptr_gray_reg[0]/C rd_ptr_gray_reg[1]/C rd_ptr_gray_reg[2]/C rd_ptr_gray_reg[3]/C rd_ptr_bin_reg[4]/C}] \
    -to [get_pins {sync_read_pointer/sync_stage1_reg[0]/D sync_read_pointer/sync_stage1_reg[1]/D sync_read_pointer/sync_stage1_reg[2]/D sync_read_pointer/sync_stage1_reg[3]/D sync_read_pointer/sync_stage1_reg[4]/D}]