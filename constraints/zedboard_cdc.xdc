# Apply after synthesis. Only first-stage synchronizer inputs are asynchronous.
set_false_path -to [get_pins -hier -filter {NAME =~ */frames_to_cpu/sync1_reg/D}]
set_false_path -to [get_pins -hier -filter {NAME =~ */level_meta_reg*/D}]
