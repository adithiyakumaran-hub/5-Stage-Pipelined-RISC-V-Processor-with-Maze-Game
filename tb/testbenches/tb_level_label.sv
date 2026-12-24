`timescale 1ns/1ps
module tb_level_label;
    reg [9:0] x=0,y=0;
    reg [1:0] level_code=0;
    wire hit;
    wire [11:0] color;
    level_label dut (.x(x),.y(y),.level_code(level_code),.hit(hit),.color(color));
    integer level, px, py, hits;
    initial begin
        for (level=1;level<=3;level=level+1) begin
            level_code=level; hits=0;
            for (py=440;py<476;py=py+1)
                for (px=170;px<470;px=px+1) begin
                    x=px; y=py; #1;
                    if (hit) begin
                        hits=hits+1;
                        if (py<444 || py>=472 || px<(level==2?176:200) ||
                            px>=(level==2?464:440)) $fatal(1,"FAIL label bounds");
                        if (color !== (level==1?12'h5f7:level==2?12'hfc3:12'hf43))
                            $fatal(1,"FAIL label color");
                    end
                end
            if (hits<500) $fatal(1,"FAIL missing label level %0d",level);
        end
        $display("PASS: Easy/Medium/Hard level labels");
        $finish;
    end
endmodule
