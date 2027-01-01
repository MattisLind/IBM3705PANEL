    // All initialization ends before the first A call. Memory is addressed
    // in bytes here for comparison to SAR, in words on the connector.
    function automatic [17:0] packed_word(input [15:0] data);
        packed_word={~^data[15:8],~^data[7:0],data};
    endfunction
    task automatic put(input [17:0] addr, input [15:0] data);
        dut.ram.words[addr[17:1]]=packed_word(data);
    endtask
    task seed(input [4:0] index,input [17:0] value);
     begin
      {dut.cpu.data.registers.sheet_df002.store[31-index],
       dut.cpu.data.registers.sheet_dg002.store[31-index],
       dut.cpu.data.registers.sheet_dh002.store[31-index],
       dut.cpu.data.registers.sheet_dj002.store[31-index],
       dut.cpu.data.registers.sheet_dk002.store[31-index],
       dut.cpu.data.registers.sheet_dl002.store[31-index],
       dut.cpu.data.registers.sheet_dm002.store[31-index]} =
        ~{~^value[17:16],value[17:16],~^value[15:8],value[15:8],~^value[7:0],value[7:0]};
     end
    endtask
    function automatic [17:0] read_ls(input [4:0] index);
     reg [20:0] raw;
     begin
      raw = ~{dut.cpu.data.registers.sheet_df002.store[31-index],
       dut.cpu.data.registers.sheet_dg002.store[31-index],
       dut.cpu.data.registers.sheet_dh002.store[31-index],
       dut.cpu.data.registers.sheet_dj002.store[31-index],
       dut.cpu.data.registers.sheet_dk002.store[31-index],
       dut.cpu.data.registers.sheet_dl002.store[31-index],
       dut.cpu.data.registers.sheet_dm002.store[31-index]};
      read_ls = {raw[19:18],raw[16:9],raw[7:0]};
     end
    endfunction

