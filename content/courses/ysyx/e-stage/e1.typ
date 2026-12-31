#import "@cianel/core:0.1.0": doc
#import "@local/ysyx:0.1.0": ysyx-setup, question, quote-block, fsm-diagram as diagram
#import "@preview/fletcher:0.5.8" as fletcher: node, edge
#show: doc.with(
  title: "E1 硬件描述语言 (Verilog / HDLBits)",
  date: "2026-10-26",
  order: 1,
  tags: ("YSYX/E阶段", "Verilog", "HDLBits", "FSM",),
  summary: "HDLBits 112 道 Verilog 题目的中文题意摘要、20 张 Fletcher 状态机图与参考解答。",
)
#show: ysyx-setup

= 通过线上网站学习Verilog语言

#question[
  我们给大家推荐Verilog在线学习网站#link("https://hdlbits.01xz.net/wiki/Main_Page")[HDLBits], 它提供了丰富的习题, 并通过在线仿真判断你的代码是否正确.

  如果你对自己的Verilog水平很有自信, 可以尝试完成以下习题:

  - Sequential Logic
    - Finite State Machines
      - Lemmings 1
      - Lemmings 2
      - Lemmings 3
      - Lemmings 4
      - PS/2 packet parser
      - PS/2 packet parser and datapath
      - Serial receiver
      - Serial receiver and datapath
      - Serial receiver with parity checking

  如果你发现上述习题非常困难, 我们建议你从基础习题开始做起. 具体地, 你需要完成以下章节对应的习题:

  - Getting Started - 建议完成, 以熟悉完成习题的流程
  - Verilog Language - 建议不熟悉Verilog的同学完成
  - Combinational Logic
    - Basic Gates
      - More logic gates
      - Truth tables
      - Simple circuit A
      - Simple circuit B
      - Thermostat
      - 3-bit population count
      - Even longer vectors
    - Multiplexers
      - 2-to-1 multiplexer
      - 9-to-1 multiplexer
      - 256-to-1 4-bits multiplexer
    - Arithmetic Circuits
      - Signed addition overflow
      - 100-bits binary adder
  - Sequential Logic
    - Latches and Flip-Flops
      - D flip-flop
      - DFF with reset value
      - DFF with asynchronous reset
      - DFF with byte enable
      - Mux and DFF
      - Create circuit from truth table
      - Detect an edge
      - Detect both edges
      - Edge capture register
      - Dual-edge triggered flip-flop
    - Counters
      - Decade counter again
      - Slow decade counter
      - Counter 1000
      - 12-hour clock
    - Shift Registers
      - Left/right rotator
      - Left/right arithmetic shift by 1 or 8
      - 5-bits LFSR
      - Shift register
      - 3-input LUT
    - More Circuits - 全部完成
    - Finite State Machines - 全部完成
]

#set raw(lang: "verilog")

= 题目与学习记录

本节按现有源文件对应的 112 道题整理。每题引用块为依据原题编写的*中文题意摘要（不是逐字全文译文）*，信号名与代码标识符保留原样；题目链接指向 HDLBits 原始页面。

补充状态图与状态表属于学习笔记，与题意摘要分开。图中状态名称沿用对应程序；箭头表示在时钟边沿执行的转换，复位另行标明。Moore 输出按状态给出，Mealy 输出标在转换条件后；只绘出主要转换的图以完整转换表为准。`src/` 中的解答只做格式化，保留原有代码及行为。

== 入门

=== 开始练习

#link("https://hdlbits.01xz.net/wiki/step_one")[HDLBits · #raw("step_one", lang: none)]

#quote-block[
  *题意摘要*

  建立无输入的 `top_module`，使输出 `one` 始终为逻辑 1。通过编译和仿真熟悉 HDLBits 的提交过程；保持顶层模块名和端口名不变。
]

// supplemental-model:step_one

#raw(read("assets/e1/GettingStarted/step_one.v"), block: true)

=== 输出零

#link("https://hdlbits.01xz.net/wiki/zero")[HDLBits · #raw("zero", lang: none)]

#quote-block[
  *题意摘要*

  实现无输入电路，使输出 `zero` 恒为逻辑 0。
]

// supplemental-model:zero

#raw(read("assets/e1/GettingStarted/zero.v"), block: true)

== Verilog 语言

=== 基础语法

==== 一根导线

#link("https://hdlbits.01xz.net/wiki/wire")[HDLBits · #raw("wire", lang: none)]

#quote-block[
  *题意摘要*

  把输入 `in` 直接连接到输出 `out`，使输出持续跟随输入。使用连续赋值描述这条连接。
]

// supplemental-model:wire

#raw(read("assets/e1/VerilogLanguage/Basics/wire.v"), block: true)

==== 四根导线

#link("https://hdlbits.01xz.net/wiki/wire4")[HDLBits · #raw("wire4", lang: none)]

#quote-block[
  *题意摘要*

  实现四条连接：`w=a`、`x=b`、`y=b`、`z=c`。一个输入可以同时驱动多个输出。
]

// supplemental-model:wire4

#raw(read("assets/e1/VerilogLanguage/Basics/wire4.v"), block: true)

==== 反相器

#link("https://hdlbits.01xz.net/wiki/notgate")[HDLBits · #raw("notgate", lang: none)]

#quote-block[
  *题意摘要*

  实现单比特反相器，输出 `out` 为输入 `in` 的逻辑反值。
]

// supplemental-model:notgate

#raw(read("assets/e1/VerilogLanguage/Basics/notgate.v"), block: true)

==== 与门

#link("https://hdlbits.01xz.net/wiki/andgate")[HDLBits · #raw("andgate", lang: none)]

#quote-block[
  *题意摘要*

  实现二输入与门；仅在 `a` 和 `b` 均为 1 时令 `out` 为 1。
]

// supplemental-model:andgate

#raw(read("assets/e1/VerilogLanguage/Basics/andgate.v"), block: true)

==== 或非门

#link("https://hdlbits.01xz.net/wiki/norgate")[HDLBits · #raw("norgate", lang: none)]

#quote-block[
  *题意摘要*

  对 `a`、`b` 先求或再取反，得到 `out`。使用逐位运算描述电路。
]

// supplemental-model:norgate

#raw(read("assets/e1/VerilogLanguage/Basics/norgate.v"), block: true)

==== 同或门

#link("https://hdlbits.01xz.net/wiki/xnorgate")[HDLBits · #raw("xnorgate", lang: none)]

#quote-block[
  *题意摘要*

  实现二输入同或门；`a` 与 `b` 相等时 `out=1`，不相等时 `out=0`。
]

// supplemental-model:xnorgate

#raw(read("assets/e1/VerilogLanguage/Basics/xnorgate.v"), block: true)

==== 声明连线

#link("https://hdlbits.01xz.net/wiki/wire_decl")[HDLBits · #raw("wire_decl", lang: none)]

#quote-block[
  *题意摘要*

  分别计算 `a & b` 和 `c & d`，将两者相或得到 `out`，再取反得到 `out_n`。声明保存中间结果的连线；本题关闭了隐式网络声明。
]

// supplemental-model:wire_decl

#raw(read("assets/e1/VerilogLanguage/Basics/wire_decl.v"), block: true)

==== 7458 芯片

#link("https://hdlbits.01xz.net/wiki/7458")[HDLBits · #raw("7458", lang: none)]

#quote-block[
  *题意摘要*

  实现 7458 的两个与或逻辑单元：`p1y=(p1a & p1b & p1c) | (p1d & p1e & p1f)`，`p2y=(p2a & p2b) | (p2c & p2d)`。忽略电源引脚。
]

// supplemental-model:7458

#raw(read("assets/e1/VerilogLanguage/Basics/7458.v"), block: true)

=== 向量

==== 向量

#link("https://hdlbits.01xz.net/wiki/vector0")[HDLBits · #raw("vector0", lang: none)]

#quote-block[
  *题意摘要*

  将三位输入 `vec` 整体连接到 `outv`，并把 `vec[2]`、`vec[1]`、`vec[0]` 分别接到 `o2`、`o1`、`o0`。
]

// supplemental-model:vector0

#raw(read("assets/e1/VerilogLanguage/Vectors/vector0.v"), block: true)

==== 向量的进一步使用

#link("https://hdlbits.01xz.net/wiki/vector1")[HDLBits · #raw("vector1", lang: none)]

#quote-block[
  *题意摘要*

  拆分 16 位输入 `in`：高八位送至 `out_hi`，低八位送至 `out_lo`。注意向量索引方向，并显式声明所需网络。
]

// supplemental-model:vector1

#raw(read("assets/e1/VerilogLanguage/Vectors/vector1.v"), block: true)

==== 向量片选

#link("https://hdlbits.01xz.net/wiki/vector2")[HDLBits · #raw("vector2", lang: none)]

#quote-block[
  *题意摘要*

  交换 32 位输入中的四个字节顺序。输出从高到低依次取输入的 `[7:0]`、`[15:8]`、`[23:16]`、`[31:24]`；每个字节内部的位序保持原样。
]

// supplemental-model:vector2

#raw(read("assets/e1/VerilogLanguage/Vectors/vector2.v"), block: true)

==== 逐位运算符

#link("https://hdlbits.01xz.net/wiki/vectorgates")[HDLBits · #raw("vectorgates", lang: none)]

#quote-block[
  *题意摘要*

  对两个三位输入分别执行逐位或与逻辑或，结果送至 `out_or_bitwise` 和 `out_or_logical`。`out_not` 的高三位为 `~b`，低三位为 `~a`。
]

// supplemental-model:vectorgates

#raw(read("assets/e1/VerilogLanguage/Vectors/vectorgates.v"), block: true)

==== 四输入逻辑门

#link("https://hdlbits.01xz.net/wiki/gates4")[HDLBits · #raw("gates4", lang: none)]

#quote-block[
  *题意摘要*

  将 `in[3:0]` 作为四个输入，分别求与、或、异或归约结果，送至 `out_and`、`out_or`、`out_xor`。
]

// supplemental-model:gates4

#raw(read("assets/e1/VerilogLanguage/Vectors/gates4.v"), block: true)

==== 向量拼接

#link("https://hdlbits.01xz.net/wiki/vector3")[HDLBits · #raw("vector3", lang: none)]

#quote-block[
  *题意摘要*

  按 `a`、`b`、`c`、`d`、`e`、`f` 的顺序拼接六个五位输入，再在最低两位补 `2'b11`。将所得 32 位按从高到低的顺序拆到八位输出 `w`、`x`、`y`、`z`。
]

// supplemental-model:vector3

#raw(read("assets/e1/VerilogLanguage/Vectors/vector3.v"), block: true)

==== 向量位序反转

#link("https://hdlbits.01xz.net/wiki/vectorr")[HDLBits · #raw("vectorr", lang: none)]

#quote-block[
  *题意摘要*

  反转八位输入的位序，使 `out[i]=in[7-i]`。
]

// supplemental-model:vectorr

#raw(read("assets/e1/VerilogLanguage/Vectors/vectorr.v"), block: true)

==== 复制运算符

#link("https://hdlbits.01xz.net/wiki/vector4")[HDLBits · #raw("vector4", lang: none)]

#quote-block[
  *题意摘要*

  把八位输入 `in` 符号扩展到 32 位：保留原来的八位，并把符号位 `in[7]` 复制到新增的高 24 位。
]

// supplemental-model:vector4

#raw(read("assets/e1/VerilogLanguage/Vectors/vector4.v"), block: true)

==== 更多复制运算

#link("https://hdlbits.01xz.net/wiki/vector5")[HDLBits · #raw("vector5", lang: none)]

#quote-block[
  *题意摘要*

  对 `a`、`b`、`c`、`d`、`e` 做全部 25 组有序相等比较。输出从高到低按第一个操作数依次为 `a` 至 `e` 分组，每组再依次与 `a` 至 `e` 比较；相等输出 1。使用拼接、复制和同或运算构造向量。
]

// supplemental-model:vector5

#raw(read("assets/e1/VerilogLanguage/Vectors/vector5.v"), block: true)

=== 模块与层次结构

==== 模块

#link("https://hdlbits.01xz.net/wiki/module")[HDLBits · #raw("module", lang: none)]

#quote-block[
  *题意摘要*

  实例化已提供的 `mod_a`，把顶层的 `a`、`b`、`out` 分别接到其 `in1`、`in2`、`out` 端口。子模块定义由题目提供，无需重新编写。
]

// supplemental-model:module

#raw(read("assets/e1/VerilogLanguage/Modules/module.v"), block: true)

==== 按位置连接端口

#link("https://hdlbits.01xz.net/wiki/module_pos")[HDLBits · #raw("module_pos", lang: none)]

#quote-block[
  *题意摘要*

  实例化 `mod_a`，按其端口声明顺序连接：`out1`、`out2`、`in1`、`in2`、`in3`、`in4`。顶层输入 `a`、`b`、`c`、`d` 依次连接四个输入端口。
]

// supplemental-model:module_pos

#raw(read("assets/e1/VerilogLanguage/Modules/module_pos.v"), block: true)

==== 按名称连接端口

#link("https://hdlbits.01xz.net/wiki/module_name")[HDLBits · #raw("module_name", lang: none)]

#quote-block[
  *题意摘要*

  使用具名端口连接实例化 `mod_a`：`in1` 至 `in4` 分别连接 `a` 至 `d`，两个输出分别连接 `out1`、`out2`。具名连接不依赖书写顺序。
]

// supplemental-model:module_name

#raw(read("assets/e1/VerilogLanguage/Modules/module_name.v"), block: true)

==== 三个模块

#link("https://hdlbits.01xz.net/wiki/module_shift")[HDLBits · #raw("module_shift", lang: none)]

#quote-block[
  *题意摘要*

  将三个已提供的 `my_dff` 串联，并共用 `clk`。第一级接 `d`，每一级输出接下一级输入，最后一级输出接 `q`，构成三级移位寄存器。
]

// supplemental-model:module_shift

#raw(read("assets/e1/VerilogLanguage/Modules/module_shift.v"), block: true)

==== 模块与向量

#link("https://hdlbits.01xz.net/wiki/module_shift8")[HDLBits · #raw("module_shift8", lang: none)]

#quote-block[
  *题意摘要*

  串联三个八位 `my_dff8`，共用 `clk`。用四选一多路选择器控制 `q`：`sel=0` 选择原始 `d`，`sel=1`、`2`、`3` 分别选择延迟一、二、三个时钟周期的数据。
]

// supplemental-model:module_shift8

#raw(read("assets/e1/VerilogLanguage/Modules/module_shift8.v"), block: true)

==== 加法器一

#link("https://hdlbits.01xz.net/wiki/module_add")[HDLBits · #raw("module_add", lang: none)]

#quote-block[
  *题意摘要*

  用两个已提供的 `add16` 构成 32 位加法器。低 16 位的进位输入为 0，其进位输出接到高 16 位加法器；顶层只输出 32 位的 `sum`，忽略最终进位。
]

// supplemental-model:module_add

#raw(read("assets/e1/VerilogLanguage/Modules/module_add.v"), block: true)

==== 加法器二

#link("https://hdlbits.01xz.net/wiki/module_fadd")[HDLBits · #raw("module_fadd", lang: none)]

#quote-block[
  *题意摘要*

  用两个 `add16` 连接成 32 位加法器，同时自行实现其内部所需的单比特全加器 `add1`。`add1` 根据 `a`、`b`、`cin` 产生 `sum` 和 `cout`；`add16` 的结构由题目提供。
]

// supplemental-model:module_fadd

#raw(read("assets/e1/VerilogLanguage/Modules/module_fadd.v"), block: true)

==== 进位选择加法器

#link("https://hdlbits.01xz.net/wiki/module_cseladd")[HDLBits · #raw("module_cseladd", lang: none)]

#quote-block[
  *题意摘要*

  用三个 `add16` 实现 32 位进位选择加法器。低半部直接相加；高半部分别假设进位为 0 和 1，提前计算两组结果，再用低半部的进位选择高 16 位的和。
]

// supplemental-model:module_cseladd

#raw(read("assets/e1/VerilogLanguage/Modules/module_cseladd.v"), block: true)

==== 加减法器

#link("https://hdlbits.01xz.net/wiki/module_addsub")[HDLBits · #raw("module_addsub", lang: none)]

#quote-block[
  *题意摘要*

  用两个 `add16` 实现 32 位加减法器：`sub=0` 时计算 `a+b`，`sub=1` 时计算 `a-b`。通过将 `b` 的每一位与 `sub` 异或，并把低位进位输入设为 `sub`，实现二进制补码减法。
]

// supplemental-model:module_addsub

#raw(read("assets/e1/VerilogLanguage/Modules/module_addsub.v"), block: true)

=== 过程块

==== 组合 always 块

#link("https://hdlbits.01xz.net/wiki/alwaysblock1")[HDLBits · #raw("alwaysblock1", lang: none)]

#quote-block[
  *题意摘要*

  分别使用连续赋值和组合 `always` 块实现 `a & b`，输出为 `out_assign` 与 `out_alwaysblock`。两路应具有相同的组合逻辑行为。
]

// supplemental-model:alwaysblock1

#raw(read("assets/e1/VerilogLanguage/Procedures/alwaysblock1.v"), block: true)

==== 时钟 always 块

#link("https://hdlbits.01xz.net/wiki/alwaysblock2")[HDLBits · #raw("alwaysblock2", lang: none)]

#quote-block[
  *题意摘要*

  计算 `a ^ b`：用连续赋值产生 `out_assign`，用组合 `always` 产生 `out_always_comb`，用 `clk` 上升沿触发的 `always` 将结果保存到 `out_always_ff`。
]

// supplemental-model:alwaysblock2

#raw(read("assets/e1/VerilogLanguage/Procedures/alwaysblock2.v"), block: true)

==== if 语句

#link("https://hdlbits.01xz.net/wiki/always_if")[HDLBits · #raw("always_if", lang: none)]

#quote-block[
  *题意摘要*

  实现二选一选择器。仅当 `sel_b1` 和 `sel_b2` 同为 1 时选择 `b`，否则选择 `a`。分别以连续赋值和组合 `if` 实现 `out_assign` 与 `out_always`。
]

// supplemental-model:always_if

#raw(read("assets/e1/VerilogLanguage/Procedures/always_if.v"), block: true)

==== if 语句与锁存器

#link("https://hdlbits.01xz.net/wiki/always_if2")[HDLBits · #raw("always_if2", lang: none)]

#quote-block[
  *题意摘要*

  补全两个组合控制电路的所有分支，避免推断锁存器。`cpu_overheated` 为 1 时关闭计算机；只有尚未到达目的地且油箱不空时，`keep_driving` 才为 1。
]

// supplemental-model:always_if2

#raw(read("assets/e1/VerilogLanguage/Procedures/always_if2.v"), block: true)

==== case 语句

#link("https://hdlbits.01xz.net/wiki/always_case")[HDLBits · #raw("always_case", lang: none)]

#quote-block[
  *题意摘要*

  使用 `case` 实现四位宽的六选一选择器。`sel=0` 至 `5` 依次选择 `data0` 至 `data5`；其他选择值输出 0。
]

// supplemental-model:always_case

#raw(read("assets/e1/VerilogLanguage/Procedures/always_case.v"), block: true)

==== 优先编码器

#link("https://hdlbits.01xz.net/wiki/always_case2")[HDLBits · #raw("always_case2", lang: none)]

#quote-block[
  *题意摘要*

  对四位输入 `in` 编码，输出最低编号的置位比特的位置 `pos`。多个比特为 1 时，编号较小者优先；输入全零时输出 0。
]

// supplemental-model:always_case2

#raw(read("assets/e1/VerilogLanguage/Procedures/always_case2.v"), block: true)

==== 使用 casez 的优先编码器

#link("https://hdlbits.01xz.net/wiki/always_casez")[HDLBits · #raw("always_casez", lang: none)]

#quote-block[
  *题意摘要*

  用 `casez` 实现八位优先编码器，输出最低编号的置位比特位置 `pos`。多个输入位为 1 时选择最低位；输入全零时输出 0。
]

// supplemental-model:always_casez

#raw(read("assets/e1/VerilogLanguage/Procedures/always_casez.v"), block: true)

==== 避免锁存器

#link("https://hdlbits.01xz.net/wiki/always_nolatches")[HDLBits · #raw("always_nolatches", lang: none)]

#quote-block[
  *题意摘要*

  把 16 位 PS/2 扫描码译成方向键输出：`16'he06b` 对应 `left`，`16'he072` 对应 `down`，`16'he074` 对应 `right`，`16'he075` 对应 `up`。未匹配的输出均为 0，其他扫描码使四路输出全部为 0。
]

// supplemental-model:always_nolatches

#raw(read("assets/e1/VerilogLanguage/Procedures/always_nolatches.v"), block: true)

=== 更多 Verilog 特性

==== 条件运算符

#link("https://hdlbits.01xz.net/wiki/conditional")[HDLBits · #raw("conditional", lang: none)]

#quote-block[
  *题意摘要*

  用条件（三目）运算符求四个无符号八位数 `a`、`b`、`c`、`d` 的最小值，输出到 `min`。可以先两两比较，再比较中间结果。
]

// supplemental-model:conditional

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/conditional.v"), block: true)

==== 归约运算符

#link("https://hdlbits.01xz.net/wiki/reduction")[HDLBits · #raw("reduction", lang: none)]

#quote-block[
  *题意摘要*

  计算八位输入 `in` 的偶校验位 `parity`，使输入八位与校验位合在一起时，1 的总数为偶数。可对输入做异或归约。
]

// supplemental-model:reduction

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/reduction.v"), block: true)

==== 更宽的归约逻辑门

#link("https://hdlbits.01xz.net/wiki/gates100")[HDLBits · #raw("gates100", lang: none)]

#quote-block[
  *题意摘要*

  对 `in[99:0]` 分别进行与、或、异或归约，生成三个单比特输出 `out_and`、`out_or`、`out_xor`。
]

// supplemental-model:gates100

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/gates100.v"), block: true)

==== 用组合 for 循环反转向量

#link("https://hdlbits.01xz.net/wiki/vector100r")[HDLBits · #raw("vector100r", lang: none)]

#quote-block[
  *题意摘要*

  使用组合逻辑中的 `for` 循环反转 100 位输入，使 `out[i]=in[99-i]`。循环描述并行硬件连接，不产生逐拍执行过程。
]

// supplemental-model:vector100r

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/vector100r.v"), block: true)

==== 255 位人口计数

#link("https://hdlbits.01xz.net/wiki/popcount255")[HDLBits · #raw("popcount255", lang: none)]

#quote-block[
  *题意摘要*

  统计 `in[254:0]` 中值为 1 的比特总数，用八位 `out` 输出 0 至 255 的结果。可在组合 `for` 循环中累加各位。
]

// supplemental-model:popcount255

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/popcount255.v"), block: true)

==== 100 位行波进位加法器

#link("https://hdlbits.01xz.net/wiki/adder100i")[HDLBits · #raw("adder100i", lang: none)]

#quote-block[
  *题意摘要*

  实例化 100 个单比特全加器，连接成 100 位行波进位加法器。输入为 `a`、`b`、`cin`，输出为 `sum` 和各位的进位 `cout`；`cout[i]` 是第 `i` 位的进位输出。
]

// supplemental-model:adder100i

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/adder100i.v"), block: true)

==== 100 位十进制 BCD 加法器

#link("https://hdlbits.01xz.net/wiki/bcdadd100")[HDLBits · #raw("bcdadd100", lang: none)]

#quote-block[
  *题意摘要*

  使用 100 个已提供的 `bcd_fadd`，实现 100 位十进制数的加法。每个十进制位用四位 BCD 表示，输入和结果各为 400 位；逐位串接进位，最低位接 `cin`，最高位进位送 `cout`。
]

// supplemental-model:bcdadd100

#raw(read("assets/e1/VerilogLanguage/MoreVerilogFeatures/bcdadd100.v"), block: true)

== 组合逻辑

=== 基本逻辑门

==== 更多逻辑门

#link("https://hdlbits.01xz.net/wiki/gates")[HDLBits · #raw("gates", lang: none)]

#quote-block[
  *题意摘要*

  根据 `a`、`b` 同时产生与、或、异或、与非、或非、同或，以及 `a & ~b`，分别连接题目指定的七个输出。
]

// supplemental-model:gates

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/gates.v"), block: true)

==== 真值表

#link("https://hdlbits.01xz.net/wiki/truthtable1")[HDLBits · #raw("truthtable1", lang: none)]

#quote-block[
  *题意摘要*

  实现三输入逻辑函数 `f`。按 `x3 x2 x1` 排列，输入为 `010`、`011`、`101`、`111` 时输出 1，其余输入输出 0。可将为 1 的各行转换成最小项后相或。
]

// supplemental-model:truthtable1

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/truthtable1.v"), block: true)

==== 简单电路 A

#link("https://hdlbits.01xz.net/wiki/mt2015_q4a")[HDLBits · #raw("mt2015_q4a", lang: none)]

#quote-block[
  *题意摘要*

  实现输出关系 `z=(x ^ y) & x`，输入为单比特 `x`、`y`。
]

// supplemental-model:mt2015_q4a

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/mt2015_q4a.v"), block: true)

==== 简单电路 B

#link("https://hdlbits.01xz.net/wiki/mt2015_q4b")[HDLBits · #raw("mt2015_q4b", lang: none)]

#quote-block[
  *题意摘要*

  按原题波形确定组合逻辑：`x` 与 `y` 相同则 `z=1`，不同则 `z=0`。
]

// supplemental-model:mt2015_q4b

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/mt2015_q4b.v"), block: true)

==== 恒温器

#link("https://hdlbits.01xz.net/wiki/thermostat")[HDLBits · #raw("thermostat", lang: none)]

#quote-block[
  *题意摘要*

  `mode=1` 为制热模式，在 `too_cold=1` 时启动 `heater`；`mode=0` 为制冷模式，在 `too_hot=1` 时启动 `aircon`。制热、制冷或 `fan_on` 任意一项开启时，都要开启 `fan`。
]

// supplemental-model:thermostat

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/thermostat.v"), block: true)

==== 三位人口计数

#link("https://hdlbits.01xz.net/wiki/popcount3")[HDLBits · #raw("popcount3", lang: none)]

#quote-block[
  *题意摘要*

  统计三位输入 `in` 中 1 的个数，用两位 `out` 表示 0 至 3 的结果。
]

// supplemental-model:popcount3

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/popcount3.v"), block: true)

==== 更长的向量

#link("https://hdlbits.01xz.net/wiki/gatesv100")[HDLBits · #raw("gatesv100", lang: none)]

#quote-block[
  *题意摘要*

  对 100 位 `in` 的相邻位进行运算：`out_both[i]` 判断第 `i` 位与第 `i+1` 位是否都为 1；`out_any[i]` 判断第 `i` 位与第 `i-1` 位是否至少一个为 1；`out_different[i]` 判断第 `i` 位与第 `i+1` 位是否不同，最后一项将位 99 与位 0 相比较。
]

// supplemental-model:gatesv100

#raw(read("assets/e1/Circuits/CombinationalLogic/BasicGates/gatesv100.v"), block: true)

=== 多路选择器

==== 二选一多路选择器

#link("https://hdlbits.01xz.net/wiki/mux2to1")[HDLBits · #raw("mux2to1", lang: none)]

#quote-block[
  *题意摘要*

  `sel=0` 时将 `a` 送至 `out`；`sel=1` 时将 `b` 送至 `out`。
]

// supplemental-model:mux2to1

#raw(read("assets/e1/Circuits/CombinationalLogic/Multiplexers/mux2to1.v"), block: true)

==== 九选一总线多路选择器

#link("https://hdlbits.01xz.net/wiki/mux9to1v")[HDLBits · #raw("mux9to1v", lang: none)]

#quote-block[
  *题意摘要*

  实现 16 位宽的九选一选择器。`sel=0` 至 `8` 依次选择输入 `a` 至 `i`；`sel=9` 至 `15` 时输出 `16'hffff`。
]

// supplemental-model:mux9to1v

#raw(read("assets/e1/Circuits/CombinationalLogic/Multiplexers/mux9to1v.v"), block: true)

==== 256 选四位总线多路选择器

#link("https://hdlbits.01xz.net/wiki/mux256to1v")[HDLBits · #raw("mux256to1v", lang: none)]

#quote-block[
  *题意摘要*

  把 `in[1023:0]` 看成 256 组四位输入。`sel=0` 选择 `[3:0]`，`sel=1` 选择 `[7:4]`，以此类推，`sel=255` 选择 `[1023:1020]`。
]

// supplemental-model:mux256to1v

#raw(read("assets/e1/Circuits/CombinationalLogic/Multiplexers/mux256to1v.v"), block: true)

=== 算术电路

==== 有符号加法溢出

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2014_q1c")[HDLBits · #raw("exams/ece241_2014_q1c", lang: none)]

#quote-block[
  *题意摘要*

  对八位二进制补码输入 `a`、`b` 相加，输出八位结果 `s`，并用 `overflow` 表示有符号溢出。两个同号操作数相加而结果符号发生改变时溢出。
]

// supplemental-model:exams-ece241_2014_q1c

#raw(read("assets/e1/Circuits/CombinationalLogic/ArithmeticCircuits/exam/ece241_2014_q1c.v"), block: true)

==== 100 位二进制加法器

#link("https://hdlbits.01xz.net/wiki/adder100")[HDLBits · #raw("adder100", lang: none)]

#quote-block[
  *题意摘要*

  实现 100 位加法 `a+b+cin`。结果低 100 位送至 `sum`，最高进位送至 `cout`。
]

// supplemental-model:adder100

#raw(read("assets/e1/Circuits/CombinationalLogic/ArithmeticCircuits/adder100.v"), block: true)

== 时序逻辑

=== 锁存器与触发器

==== D 触发器

#link("https://hdlbits.01xz.net/wiki/dff")[HDLBits · #raw("dff", lang: none)]

#quote-block[
  *题意摘要*

  实现上升沿触发的 D 触发器。在每个 `clk` 上升沿将 `d` 保存到 `q`，其他时间保持输出。
]

// supplemental-model:dff

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/dff.v"), block: true)

==== 指定复位值的 D 触发器

#link("https://hdlbits.01xz.net/wiki/dff8p")[HDLBits · #raw("dff8p", lang: none)]

#quote-block[
  *题意摘要*

  实现八位、下降沿触发的 D 触发器组。`reset` 是高有效同步复位：在 `clk` 下降沿将 `q` 设为 `8'h34`；否则采样 `d`。
]

// supplemental-model:dff8p

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/dff8p.v"), block: true)

==== 异步复位 D 触发器

#link("https://hdlbits.01xz.net/wiki/dff8ar")[HDLBits · #raw("dff8ar", lang: none)]

#quote-block[
  *题意摘要*

  实现八位上升沿触发器组。`areset` 为高有效异步复位，将 `q` 立即清零；正常情况下在 `clk` 上升沿采样 `d`。
]

// supplemental-model:dff8ar

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/dff8ar.v"), block: true)

==== 带字节使能的 D 触发器

#link("https://hdlbits.01xz.net/wiki/dff16e")[HDLBits · #raw("dff16e", lang: none)]

#quote-block[
  *题意摘要*

  实现 16 位寄存器，具有低有效同步复位 `resetn` 和两位字节使能 `byteena`。复位时清零；否则在上升沿按 `byteena[1]`、`byteena[0]` 独立更新高、低字节，未使能的字节保持原值。
]

// supplemental-model:dff16e

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/dff16e.v"), block: true)

==== 多路选择器与 D 触发器（一）

#link("https://hdlbits.01xz.net/wiki/mt2015_muxdff")[HDLBits · #raw("mt2015_muxdff", lang: none)]

#quote-block[
  *题意摘要*

  实现一个移位寄存器级：在 `clk` 上升沿，`L=1` 时将 `r_in` 保存到 `Q`，否则保存 `q_in`。
]

// supplemental-model:mt2015_muxdff

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/mt2015_muxdff.v"), block: true)

==== 多路选择器与 D 触发器（二）

#link("https://hdlbits.01xz.net/wiki/exams/2014_q4a")[HDLBits · #raw("exams/2014_q4a", lang: none)]

#quote-block[
  *题意摘要*

  实现带装载和使能的单比特寄存器级。每个 `clk` 上升沿按以下优先级更新：`L=1` 时装载 `R`；否则 `E=1` 时采样 `w`；其余情况保持 `Q`。
]

// supplemental-model:exams-2014_q4a

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/exams/2014_q4a.v"), block: true)

==== 根据真值表构造电路

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2013_q7")[HDLBits · #raw("exams/ece241_2013_q7", lang: none)]

#quote-block[
  *题意摘要*

  实现 JK 触发器。每个 `clk` 上升沿，`jk=00` 保持 `Q`，`01` 清零，`10` 置一，`11` 翻转原来的 `Q`。
]

// supplemental-model:exams-ece241_2013_q7

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/exams/ece241_2013_q7.v"), block: true)

==== 检测上升沿

#link("https://hdlbits.01xz.net/wiki/edgedetect")[HDLBits · #raw("edgedetect", lang: none)]

#quote-block[
  *题意摘要*

  对八位 `in` 分别比较相邻两个时钟采样值。某位由 0 变 1 时，使对应 `pedge` 在随后的一个周期为 1，否则为 0。
]

// supplemental-model:edgedetect

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/edgedetect.v"), block: true)

==== 检测两种边沿

#link("https://hdlbits.01xz.net/wiki/edgedetect2")[HDLBits · #raw("edgedetect2", lang: none)]

#quote-block[
  *题意摘要*

  对八位 `in` 的每一位检测相邻时钟采样之间的变化。无论从 0 到 1 还是从 1 到 0，都使对应 `anyedge` 输出一个周期的脉冲。
]

// supplemental-model:edgedetect2

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/edgedetect2.v"), block: true)

==== 边沿捕获寄存器

#link("https://hdlbits.01xz.net/wiki/edgecapture")[HDLBits · #raw("edgecapture", lang: none)]

#quote-block[
  *题意摘要*

  在 32 位输入中逐位检测 1 到 0 的变化。检测到下降沿后，将对应 `out` 位置一并保持，直到高有效同步 `reset` 将其清零；复位优先于捕获。
]

// supplemental-model:edgecapture

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/edgecapture.v"), block: true)

==== 双边沿触发器

#link("https://hdlbits.01xz.net/wiki/dualedge")[HDLBits · #raw("dualedge", lang: none)]

#quote-block[
  *题意摘要*

  构造同时在 `clk` 上升沿和下降沿采样 `d` 的电路。需要用可综合的单边沿触发器和组合逻辑实现，不能直接写双边沿敏感的触发器过程。
]

// supplemental-model:dualedge

#raw(read("assets/e1/Circuits/SequentialLogic/LatchesandFlip-Flops/dualedge.v"), block: true)

=== 计数器

==== 再做十进制计数器

#link("https://hdlbits.01xz.net/wiki/count1to10")[HDLBits · #raw("count1to10", lang: none)]

#quote-block[
  *题意摘要*

  实现从 1 到 10 循环的四位计数器。每个 `clk` 上升沿递增，10 后回到 1；高有效同步 `reset` 将计数设为 1。
]

// supplemental-model:count1to10

#raw(read("assets/e1/Circuits/SequentialLogic/Counters/count1to10.v"), block: true)

==== 慢速十进制计数器

#link("https://hdlbits.01xz.net/wiki/countslow")[HDLBits · #raw("countslow", lang: none)]

#quote-block[
  *题意摘要*

  实现 0 至 9 循环计数器，只在 `slowena=1` 的 `clk` 上升沿递增。高有效同步 `reset` 将计数清零，并优先于使能。
]

// supplemental-model:countslow

#raw(read("assets/e1/Circuits/SequentialLogic/Counters/countslow.v"), block: true)

==== 模 1000 计数器

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2014_q7b")[HDLBits · #raw("exams/ece241_2014_q7b", lang: none)]

#quote-block[
  *题意摘要*

  将三个已提供的 `bcdcount` 串接为 000 至 999 的计数器，时钟频率为 1000 Hz。用各级使能 `c_enable` 控制十进制进位；每计满 1000 个时钟周期，`OneHertz` 输出一个时钟周期的高脉冲。`reset` 为同步复位。
]

// supplemental-model:exams-ece241_2014_q7b

#raw(read("assets/e1/Circuits/SequentialLogic/Counters/exams/ece241_2014_q7b.v"), block: true)

==== 十二小时制时钟

#link("https://hdlbits.01xz.net/wiki/count_clock")[HDLBits · #raw("count_clock", lang: none)]

#quote-block[
  *题意摘要*

  实现带 `ena` 秒使能的十二小时制时钟。`hh`、`mm`、`ss` 采用两位 BCD，小时为 01 至 12，分秒为 00 至 59。`pm=0` 表示上午，`pm=1` 表示下午；11:59:59 到 12:00:00 时翻转 `pm`。同步 `reset` 优先，将时钟置为上午 12:00:00。
]

// supplemental-model:count_clock

#raw(read("assets/e1/Circuits/SequentialLogic/Counters/count_clock.v"), block: true)

=== 移位寄存器

==== 左右循环移位器

#link("https://hdlbits.01xz.net/wiki/rotate100")[HDLBits · #raw("rotate100", lang: none)]

#quote-block[
  *题意摘要*

  实现带同步装载的 100 位循环移位器。`load` 优先装载 `data`；否则 `ena=01` 向右循环一位，`10` 向左循环一位，`00` 或 `11` 保持原值。
]

// supplemental-model:rotate100

#raw(read("assets/e1/Circuits/SequentialLogic/ShiftRegisters/rotate100.v"), block: true)

==== 左右算术移位一位或八位

#link("https://hdlbits.01xz.net/wiki/shift18")[HDLBits · #raw("shift18", lang: none)]

#quote-block[
  *题意摘要*

  实现带同步装载和移位使能的 64 位寄存器。`load` 优先；否则在 `ena=1` 时，`amount=00` 左移一位，`01` 左移八位，`10` 算术右移一位，`11` 算术右移八位。左移补零，右移复制符号位。
]

// supplemental-model:shift18

#raw(read("assets/e1/Circuits/SequentialLogic/ShiftRegisters/shift18.v"), block: true)

==== 五位 LFSR

#link("https://hdlbits.01xz.net/wiki/lfsr5")[HDLBits · #raw("lfsr5", lang: none)]

#quote-block[
  *题意摘要*

  实现五位最大长度 Galois LFSR，抽头位置为 5 和 3。右移反馈连接为 `q_next={q[0],q[4],q[3]^q[0],q[2],q[1]}`，周期为 31；高有效同步 `reset` 将 `q` 设为 `5'h1`。
]

// supplemental-model:lfsr5

#raw(read("assets/e1/Circuits/SequentialLogic/ShiftRegisters/lfsr5.v"), block: true)

==== 移位寄存器（一）

#link("https://hdlbits.01xz.net/wiki/exams/m2014_q4k")[HDLBits · #raw("exams/m2014_q4k", lang: none)]

#quote-block[
  *题意摘要*

  实现四级串行移位寄存器。在每个 `clk` 上升沿移入 `in`，最后一级接 `out`；低有效同步 `resetn` 清零所有级。
]

// supplemental-model:exams-m2014_q4k

#raw(read("assets/e1/Circuits/SequentialLogic/ShiftRegisters/exams/m2014_q4k.v"), block: true)

==== 移位寄存器（二）

#link("https://hdlbits.01xz.net/wiki/exams/2014_q4b")[HDLBits · #raw("exams/2014_q4b", lang: none)]

#quote-block[
  *题意摘要*

  用四个多路选择器与 D 触发器单元组成四位移位寄存器。`KEY[0]` 为时钟，`KEY[2]` 控制从 `SW[3:0]` 并行装载，`KEY[1]` 为移位使能，`KEY[3]` 从最高位串入，结果显示在 `LEDR[3:0]`。装载优先于移位。
]

// supplemental-model:exams-2014_q4b

#raw(read("assets/e1/Circuits/SequentialLogic/ShiftRegisters/exams/2014_q4b.v"), block: true)

==== 三输入查找表

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2013_q12")[HDLBits · #raw("exams/ece241_2013_q12", lang: none)]

#quote-block[
  *题意摘要*

  实现八位可编程查找表。`enable=1` 时，在 `clk` 上升沿将 `S` 移入最低位，其余位向高位移动。使用 `{A,B,C}` 作为索引选择表内一位输出到 `Z`，其中 `A` 为索引最高位。装载查找表时最高位先输入；电路只使用该移位寄存器和多路选择器。
]

// supplemental-model:exams-ece241_2013_q12

#raw(read("assets/e1/Circuits/SequentialLogic/ShiftRegisters/exams/ece241_2013_q12.v"), block: true)

=== 更多电路

==== 规则 90

#link("https://hdlbits.01xz.net/wiki/rule90")[HDLBits · #raw("rule90", lang: none)]

#quote-block[
  *题意摘要*

  实现 512 个单元的一维元胞自动机。每个时钟周期，各单元的新值为左右邻居旧值的异或；数组之外的两端邻居视为 0。`load=1` 时同步装载 `data`，否则演化一步。
]

// supplemental-model:rule90

#raw(read("assets/e1/Circuits/SequentialLogic/MoreCircuits/rule90.v"), block: true)

==== 规则 110

#link("https://hdlbits.01xz.net/wiki/rule110")[HDLBits · #raw("rule110", lang: none)]

#quote-block[
  *题意摘要*

  实现 512 单元的一维元胞自动机。按左、中、右三位旧状态决定中央单元的新状态：`111`、`100`、`000` 得 0，其余组合得 1。两端之外的邻居为 0；同步 `load` 优先装载 `data`。
]

// supplemental-model:rule110

*学习笔记：规则 110 的逻辑化简*

$
        "Center_next" = & overline(L) dot overline(C) dot R + overline(L) dot C dot overline(R) + overline(L) dot C dot R + L dot overline(C) dot R + L dot C dot overline(R) \
        = & overline(L) dot C + overline(C) dot R + C dot overline(R) \
        = & overline(L) dot C + C plus.o R
      $

#raw(read("assets/e1/Circuits/SequentialLogic/MoreCircuits/rule110.v"), block: true)

==== 16×16 康威生命游戏

#link("https://hdlbits.01xz.net/wiki/conwaylife")[HDLBits · #raw("conwaylife", lang: none)]

#quote-block[
  *题意摘要*

  实现 16×16 网格，每个单元统计上下左右及四个对角方向的八个邻居。活邻居数为 0 或 1 时死亡，为 2 时保持，为 3 时存活或出生，为 4 至 8 时死亡。网格上下、左右环绕；`q[15:0]` 为第一行，依次排列。每个上升沿同步更新，`load=1` 时优先载入 `data`。
]

// supplemental-model:conwaylife

#raw(read("assets/e1/Circuits/SequentialLogic/MoreCircuits/conwaylife.v"), block: true)

=== 有限状态机

==== 简单状态机一：异步复位

#link("https://hdlbits.01xz.net/wiki/fsm1")[HDLBits · #raw("fsm1", lang: none)]

#quote-block[
  *题意摘要*

  实现两状态 Moore 状态机。`in=1` 时保持当前状态，`in=0` 时在 `A`、`B` 之间切换；仅在 `B` 状态输出 `out=1`。`areset` 为高有效异步复位，复位状态为 `B`。
]

// supplemental-model:fsm1

*补充状态模型（学习笔记）*

复位状态为 `B`，复位同步性以各题题意为准。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("A / out=0", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("B / out=1", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((1, 0.7), (1, 0), [复位], "-|>"),
  edge((0, 0), (1, 0), raw("in=0", lang: none), "-|>", bend: 18deg),
  edge((1, 0), (0, 0), raw("in=0", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 0), raw("in=1", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 0), raw("in=1", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out`]),
  raw("A", lang: none), raw("B", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("A", lang: none), raw("B", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm1.v"), block: true)

==== 简单状态机一：同步复位

#link("https://hdlbits.01xz.net/wiki/fsm1s")[HDLBits · #raw("fsm1s", lang: none)]

#quote-block[
  *题意摘要*

  实现 `A`、`B` 两状态 Moore 状态机：`in=1` 保持，`in=0` 切换，`B` 状态的 `out` 为 1。使用高有效同步 `reset`，复位到 `B`。
]

// supplemental-model:fsm1s

*补充状态模型（学习笔记）*

复位状态为 `B`，复位同步性以各题题意为准。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("A / out=0", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("B / out=1", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((1, 0.7), (1, 0), [复位], "-|>"),
  edge((0, 0), (1, 0), raw("in=0", lang: none), "-|>", bend: 18deg),
  edge((1, 0), (0, 0), raw("in=0", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 0), raw("in=1", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 0), raw("in=1", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out`]),
  raw("A", lang: none), raw("B", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("A", lang: none), raw("B", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm1s.v"), block: true)

==== 简单状态机二：异步复位

#link("https://hdlbits.01xz.net/wiki/fsm2")[HDLBits · #raw("fsm2", lang: none)]

#quote-block[
  *题意摘要*

  实现 `OFF`、`ON` 两状态 Moore 状态机。在 `OFF` 中由 `j=1` 进入 `ON`；在 `ON` 中由 `k=1` 回到 `OFF`，否则保持。`out` 在 `ON` 时为 1；高有效异步 `areset` 复位到 `OFF`。
]

// supplemental-model:fsm2

*补充状态模型（学习笔记）*

复位状态为 `OFF`；输出列对应当前状态。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("OFF / out=0", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("ON / out=1", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (1, 0), raw("j=1", lang: none), "-|>", bend: 18deg),
  edge((1, 0), (0, 0), raw("k=1", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 0), raw("j=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 0), raw("k=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [转换条件], [下一状态], [`out`]),
  raw("OFF", lang: none), raw("j=0", lang: none), raw("OFF", lang: none), raw("0", lang: none),
  raw("OFF", lang: none), raw("j=1", lang: none), raw("ON", lang: none), raw("0", lang: none),
  raw("ON", lang: none), raw("k=0", lang: none), raw("ON", lang: none), raw("1", lang: none),
  raw("ON", lang: none), raw("k=1", lang: none), raw("OFF", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm2.v"), block: true)

==== 简单状态机二：同步复位

#link("https://hdlbits.01xz.net/wiki/fsm2s")[HDLBits · #raw("fsm2s", lang: none)]

#quote-block[
  *题意摘要*

  实现 `OFF`、`ON` 状态机：`OFF` 根据 `j` 决定是否开启，`ON` 根据 `k` 决定是否关闭；`out` 表示当前是否处于 `ON`。高有效同步 `reset` 复位到 `OFF`。
]

// supplemental-model:fsm2s

*补充状态模型（学习笔记）*

复位状态为 `OFF`；输出列对应当前状态。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("OFF / out=0", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("ON / out=1", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (1, 0), raw("j=1", lang: none), "-|>", bend: 18deg),
  edge((1, 0), (0, 0), raw("k=1", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 0), raw("j=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 0), raw("k=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [转换条件], [下一状态], [`out`]),
  raw("OFF", lang: none), raw("j=0", lang: none), raw("OFF", lang: none), raw("0", lang: none),
  raw("OFF", lang: none), raw("j=1", lang: none), raw("ON", lang: none), raw("0", lang: none),
  raw("ON", lang: none), raw("k=0", lang: none), raw("ON", lang: none), raw("1", lang: none),
  raw("ON", lang: none), raw("k=1", lang: none), raw("OFF", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm2s.v"), block: true)

==== 状态机三的组合转换逻辑

#link("https://hdlbits.01xz.net/wiki/fsm3comb")[HDLBits · #raw("fsm3comb", lang: none)]

#quote-block[
  *题意摘要*

  根据四状态转换关系，仅实现 `next_state` 和 `out` 的组合逻辑。编码为 `A=0`、`B=1`、`C=2`、`D=3`；`D` 状态输出 1，其余输出 0。不加入状态寄存器。
]

// supplemental-model:fsm3comb

*补充状态模型（学习笔记）*

状态转换事实按原题表整理；纯组合题没有复位或状态存储。独热题中的状态名称表示相应的状态位。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out`]),
  raw("A", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("C", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("C", lang: none), raw("A", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D", lang: none), raw("C", lang: none), raw("B", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm3comb.v"), block: true)

==== 状态机三的独热转换逻辑

#link("https://hdlbits.01xz.net/wiki/fsm3onehot")[HDLBits · #raw("fsm3onehot", lang: none)]

#quote-block[
  *题意摘要*

  为四状态 Moore 状态机编写独热编码的次态方程及输出逻辑。`state[0]` 至 `state[3]` 分别代表 `A` 至 `D`，输出为 `state[D]`。需要根据入边推导每一位的布尔方程；测试也会检查非独热输入组合。
]

// supplemental-model:fsm3onehot

*补充状态模型（学习笔记）*

状态转换事实按原题表整理；纯组合题没有复位或状态存储。独热题中的状态名称表示相应的状态位。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out`]),
  raw("A", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("C", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("C", lang: none), raw("A", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D", lang: none), raw("C", lang: none), raw("B", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm3onehot.v"), block: true)

==== 简单状态机三：异步复位

#link("https://hdlbits.01xz.net/wiki/fsm3")[HDLBits · #raw("fsm3", lang: none)]

#quote-block[
  *题意摘要*

  实现四状态 Moore 状态机的完整电路，包括次态逻辑、状态寄存器和输出逻辑。状态转换见下表，只有 `D` 输出 1；高有效异步 `areset` 复位到 `A`。
]

// supplemental-model:fsm3

*补充状态模型（学习笔记）*

状态转换事实按原题表整理；纯组合题没有复位或状态存储。独热题中的状态名称表示相应的状态位。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out`]),
  raw("A", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("C", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("C", lang: none), raw("A", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D", lang: none), raw("C", lang: none), raw("B", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm3.v"), block: true)

==== 简单状态机三：同步复位

#link("https://hdlbits.01xz.net/wiki/fsm3s")[HDLBits · #raw("fsm3s", lang: none)]

#quote-block[
  *题意摘要*

  实现四状态 Moore 状态机，状态转换见下表，只有 `D` 输出 1。使用高有效同步 `reset`，复位到 `A`。
]

// supplemental-model:fsm3s

*补充状态模型（学习笔记）*

状态转换事实按原题表整理；纯组合题没有复位或状态存储。独热题中的状态名称表示相应的状态位。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out`]),
  raw("A", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("C", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("C", lang: none), raw("A", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D", lang: none), raw("C", lang: none), raw("B", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm3s.v"), block: true)

==== 设计 Moore 水位控制器

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2013_q4")[HDLBits · #raw("exams/ece241_2013_q4", lang: none)]

#quote-block[
  *题意摘要*

  三个水位传感器 `s[3:1]` 从高到低排列。水位在最低传感器以下时开启全部流量 `fr1`、`fr2`、`fr3`；逐段升高时依次关闭 `fr3`、`fr2`，高于最高传感器时全部关闭。中间两段在水位下降进入时开启补充流量 `dfr`，上升进入时关闭，并在水位不变时保持该历史信息。同步 `reset` 进入最低水位、四个输出全开的状态。
]

// supplemental-model:exams-ece241_2013_q4

*补充状态模型（学习笔记）*

下表使用 Fletcher 原生节点绘制。输出顺序为 `fr3, fr2, fr1, dfr`；`s` 表示 `s[3:1]`。`UP`、`DOWN` 记录进入当前水位区间时的方向，水位不变则保留。仅列出物理上合法的传感器组合；同步复位进入 `BELOW`。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (25.0mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("状态", lang: none)), width: 25.0mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("s=000", lang: none)), width: 25.0mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("s=001", lang: none)), width: 25.0mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((3, 0), strong(raw("s=011", lang: none)), width: 25.0mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((4, 0), strong(raw("s=111", lang: none)), width: 25.0mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((5, 0), strong(raw("输出", lang: none)), width: 25.0mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("LOW_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 1), raw("HIGH_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((4, 1), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((5, 1), raw("1111", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("LOW_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("LOW_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 2), raw("HIGH_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((4, 2), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((5, 2), raw("0110", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("LOW_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("LOW_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 3), raw("HIGH_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((4, 3), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((5, 3), raw("0111", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("HIGH_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("LOW_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 4), raw("HIGH_UP", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((4, 4), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((5, 4), raw("0010", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("HIGH_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("LOW_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 5), raw("HIGH_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((4, 5), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((5, 5), raw("0011", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("BELOW", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("LOW_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 6), raw("HIGH_DOWN", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((4, 6), raw("ABOVE", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
  node((5, 6), raw("0000", lang: none), width: 25.0mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/ece241_2013_q4.v"), block: true)

==== Lemmings 一

#link("https://hdlbits.01xz.net/wiki/lemmings1")[HDLBits · #raw("lemmings1", lang: none)]

#quote-block[
  *题意摘要*

  设计 Moore 状态机控制向左或向右行走。向左时遇到 `bump_left` 转向右，向右时遇到 `bump_right` 转向左；两侧同时碰撞也按当前行进方向转向。`walk_left`、`walk_right` 表示当前方向；高有效异步 `areset` 使其向左行走。
]

// supplemental-model:lemmings1

*补充状态模型（学习笔记）*

高有效异步 `areset` 复位到 `LEFT`；两侧同时碰撞时仍只依据当前行走方向判断。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("LEFT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("RIGHT", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (1, 0), raw("bump_left", lang: none), "-|>", bend: 18deg),
  edge((1, 0), (0, 0), raw("bump_right", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 0), raw("!bump_left", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 0), raw("!bump_right", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [条件], [下一状态], [输出为 1]),
  raw("LEFT", lang: none), raw("!bump_left", lang: none), raw("LEFT", lang: none), raw("walk_left", lang: none),
  raw("LEFT", lang: none), raw("bump_left", lang: none), raw("RIGHT", lang: none), raw("walk_left", lang: none),
  raw("RIGHT", lang: none), raw("!bump_right", lang: none), raw("RIGHT", lang: none), raw("walk_right", lang: none),
  raw("RIGHT", lang: none), raw("bump_right", lang: none), raw("LEFT", lang: none), raw("walk_right", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/lemmings1.v"), block: true)

==== Lemmings 二

#link("https://hdlbits.01xz.net/wiki/lemmings2")[HDLBits · #raw("lemmings2", lang: none)]

#quote-block[
  *题意摘要*

  增加地面信号 `ground`。没有地面时停止行走并跌落，`aaah=1`；重新落地后恢复跌落前的行走方向。跌落时以及刚开始跌落、刚落地时的碰撞不改变该方向。跌落优先于碰撞，异步复位恢复向左行走。
]

// supplemental-model:lemmings2

*补充状态模型（学习笔记）*

高有效异步 `areset` 复位到 `LEFT`。`LEFT`、`RIGHT` 分别置 `walk_left`、`walk_right`；两个 `FALL` 状态置 `aaah`，其余输出为 0。转换条件互斥；无地面时优先跌落，站在地面上时才处理碰撞转向。

#align(center)[
#block(breakable: false)[
#table(
  columns: 3,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [条件], [下一状态]),
  raw("LEFT", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("LEFT", lang: none), raw("ground && bump_left", lang: none), raw("RIGHT", lang: none),
  raw("LEFT", lang: none), raw("ground && !bump_left", lang: none), raw("LEFT", lang: none),
  raw("FALL_L", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("FALL_L", lang: none), raw("ground", lang: none), raw("LEFT", lang: none),
  raw("RIGHT", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("RIGHT", lang: none), raw("ground && bump_right", lang: none), raw("LEFT", lang: none),
  raw("RIGHT", lang: none), raw("ground && !bump_right", lang: none), raw("RIGHT", lang: none),
  raw("FALL_R", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("FALL_R", lang: none), raw("ground", lang: none), raw("RIGHT", lang: none),
)
]
]

*Fletcher 状态图*

图中 `g=ground`、`bl=bump_left`、`br=bump_right`。为避免拥挤，保持状态的自环以完整转换表为准。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("LEFT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 0), raw("RIGHT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 2), raw("FALL_L", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 2), raw("FALL_R", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (2, 0), raw("g & bl", lang: none), "-|>", bend: 18deg),
  edge((2, 0), (0, 0), raw("g & br", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 2), raw("!g", lang: none), "-|>", bend: 18deg),
  edge((2, 0), (2, 2), raw("!g", lang: none), "-|>", bend: 18deg),
  edge((0, 2), (0, 0), raw("g", lang: none), "-|>", bend: 18deg),
  edge((2, 2), (2, 0), raw("g", lang: none), "-|>", bend: 18deg),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/lemmings2.v"), block: true)

==== Lemmings 三

#link("https://hdlbits.01xz.net/wiki/lemmings3")[HDLBits · #raw("lemmings3", lang: none)]

#quote-block[
  *题意摘要*

  在行走和跌落之外增加挖掘。站在地面上行走时，`dig=1` 开始挖掘并置 `digging=1`；此后持续挖掘，直到地面消失才跌落。落地后恢复挖掘前的方向。优先级为跌落、挖掘、碰撞转向；跌落时忽略 `dig`。异步复位为向左行走。
]

// supplemental-model:lemmings3

*补充状态模型（学习笔记）*

高有效异步 `areset` 复位到 `LEFT`。`LEFT`、`RIGHT` 分别置 `walk_left`、`walk_right`；两个 `FALL` 状态置 `aaah`，两个 `DIG` 状态置 `digging`，其余输出为 0。转换条件互斥，先处理无地面，再处理挖掘，最后处理碰撞。

#align(center)[
#block(breakable: false)[
#table(
  columns: 3,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [条件], [下一状态]),
  raw("LEFT", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("LEFT", lang: none), raw("ground && dig", lang: none), raw("DIG_L", lang: none),
  raw("LEFT", lang: none), raw("ground && !dig && bump_left", lang: none), raw("RIGHT", lang: none),
  raw("LEFT", lang: none), raw("ground && !dig && !bump_left", lang: none), raw("LEFT", lang: none),
  raw("FALL_L", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("FALL_L", lang: none), raw("ground", lang: none), raw("LEFT", lang: none),
  raw("DIG_L", lang: none), raw("ground", lang: none), raw("DIG_L", lang: none),
  raw("DIG_L", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("RIGHT", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("RIGHT", lang: none), raw("ground && dig", lang: none), raw("DIG_R", lang: none),
  raw("RIGHT", lang: none), raw("ground && !dig && bump_right", lang: none), raw("LEFT", lang: none),
  raw("RIGHT", lang: none), raw("ground && !dig && !bump_right", lang: none), raw("RIGHT", lang: none),
  raw("FALL_R", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("FALL_R", lang: none), raw("ground", lang: none), raw("RIGHT", lang: none),
  raw("DIG_R", lang: none), raw("ground", lang: none), raw("DIG_R", lang: none),
  raw("DIG_R", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
)
]
]

*Fletcher 状态图*

图中 `g=ground`、`bl=bump_left`、`br=bump_right`、`d=dig`。为避免拥挤，保持状态的自环以完整转换表为准。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("LEFT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 0), raw("RIGHT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 2), raw("FALL_L", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 2), raw("FALL_R", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 1), raw("DIG_L", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 1), raw("DIG_R", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (2, 0), raw("g & !d & bl", lang: none), "-|>", bend: 18deg),
  edge((2, 0), (0, 0), raw("g & !d & br", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 2), raw("!g", lang: none), "-|>", bend: 45deg),
  edge((2, 0), (2, 2), raw("!g", lang: none), "-|>", bend: 45deg),
  edge((0, 2), (0, 0), raw("g", lang: none), "-|>", bend: 45deg),
  edge((2, 2), (2, 0), raw("g", lang: none), "-|>", bend: 45deg),
  edge((0, 0), (0, 1), raw("g & d", lang: none), "-|>"),
  edge((2, 0), (2, 1), raw("g & d", lang: none), "-|>"),
  edge((0, 1), (0, 2), raw("!g", lang: none), "-|>"),
  edge((2, 1), (2, 2), raw("!g", lang: none), "-|>"),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/lemmings3.v"), block: true)

==== Lemmings 四

#link("https://hdlbits.01xz.net/wiki/lemmings4")[HDLBits · #raw("lemmings4", lang: none)]

#quote-block[
  *题意摘要*

  在前题基础上记录连续跌落时长。跌落超过 20 个时钟周期后，落地时摔死，随后所有输出保持 0，直到异步复位。恰好跌落 20 个周期可存活；超过阈值但尚未落地时仍处于跌落状态。
]

// supplemental-model:lemmings4

*补充状态模型（学习笔记）*

高有效异步 `areset` 复位到 `LEFT`。`LEFT`、`RIGHT` 分别置 `walk_left`、`walk_right`；两个 `FALL` 状态置 `aaah`，两个 `DIG` 状态置 `digging`，其余输出为 0。转换条件互斥，先处理无地面，再处理挖掘，最后处理碰撞。 `fall_count` 在进入第一个跌落周期时成为 1，可在 21 饱和；因此不会因长期跌落发生计数回绕。`SPLAT` 的全部输出为 0，且只在落地时进入。

#align(center)[
#block(breakable: false)[
#table(
  columns: 3,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [条件], [下一状态]),
  raw("LEFT", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("LEFT", lang: none), raw("ground && dig", lang: none), raw("DIG_L", lang: none),
  raw("LEFT", lang: none), raw("ground && !dig && bump_left", lang: none), raw("RIGHT", lang: none),
  raw("LEFT", lang: none), raw("ground && !dig && !bump_left", lang: none), raw("LEFT", lang: none),
  raw("FALL_L", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("FALL_L", lang: none), raw("ground && fall_count <= 20", lang: none), raw("LEFT", lang: none),
  raw("FALL_L", lang: none), raw("ground && fall_count > 20", lang: none), raw("SPLAT", lang: none),
  raw("DIG_L", lang: none), raw("ground", lang: none), raw("DIG_L", lang: none),
  raw("DIG_L", lang: none), raw("!ground", lang: none), raw("FALL_L", lang: none),
  raw("RIGHT", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("RIGHT", lang: none), raw("ground && dig", lang: none), raw("DIG_R", lang: none),
  raw("RIGHT", lang: none), raw("ground && !dig && bump_right", lang: none), raw("LEFT", lang: none),
  raw("RIGHT", lang: none), raw("ground && !dig && !bump_right", lang: none), raw("RIGHT", lang: none),
  raw("FALL_R", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("FALL_R", lang: none), raw("ground && fall_count <= 20", lang: none), raw("RIGHT", lang: none),
  raw("FALL_R", lang: none), raw("ground && fall_count > 20", lang: none), raw("SPLAT", lang: none),
  raw("DIG_R", lang: none), raw("ground", lang: none), raw("DIG_R", lang: none),
  raw("DIG_R", lang: none), raw("!ground", lang: none), raw("FALL_R", lang: none),
  raw("SPLAT", lang: none), raw("任意输入", lang: none), raw("SPLAT", lang: none),
)
]
]

*Fletcher 状态图*

图中 `g=ground`、`bl=bump_left`、`br=bump_right`、`d=dig`、`c=fall_count`。为避免拥挤，保持状态的自环以完整转换表为准。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("LEFT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 0), raw("RIGHT", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 2), raw("FALL_L", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 2), raw("FALL_R", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 1), raw("DIG_L", lang: none), corner-radius: 3pt, inset: 5pt),
  node((2, 1), raw("DIG_R", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 3), raw("SPLAT", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (2, 0), raw("g & !d & bl", lang: none), "-|>", bend: 18deg),
  edge((2, 0), (0, 0), raw("g & !d & br", lang: none), "-|>", bend: 18deg),
  edge((0, 0), (0, 2), raw("!g", lang: none), "-|>", bend: 45deg),
  edge((2, 0), (2, 2), raw("!g", lang: none), "-|>", bend: 45deg),
  edge((0, 2), (0, 0), raw("g & c<=20", lang: none), "-|>", bend: 45deg),
  edge((2, 2), (2, 0), raw("g & c<=20", lang: none), "-|>", bend: 45deg),
  edge((0, 0), (0, 1), raw("g & d", lang: none), "-|>"),
  edge((2, 0), (2, 1), raw("g & d", lang: none), "-|>"),
  edge((0, 1), (0, 2), raw("!g", lang: none), "-|>"),
  edge((2, 1), (2, 2), raw("!g", lang: none), "-|>"),
  edge((0, 2), (1, 3), raw("g & c>20", lang: none), "-|>"),
  edge((2, 2), (1, 3), raw("g & c>20", lang: none), "-|>"),
  edge((1, 3), (1, 3), raw("任意", lang: none), "-|>", loop-angle: -90deg, bend: 130deg),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/lemmings4.v"), block: true)

==== 独热状态机

#link("https://hdlbits.01xz.net/wiki/fsm_onehot")[HDLBits · #raw("fsm_onehot", lang: none)]

#quote-block[
  *题意摘要*

  实现十状态 Moore 状态机的组合次态与输出逻辑，`state[i]` 表示 `Si`。按各状态的入边分别推导 `next_state[i]`；`out1` 在 `S8`、`S9` 有效，`out2` 在 `S7`、`S9` 有效。需要直接实现独热布尔方程，测试包含非独热输入。
]

// supplemental-model:fsm_onehot

*补充状态模型（学习笔记）*

表中为原图的状态转换关系。此题仅实现组合逻辑，独热方程须同时保留各条入边，不应把非独热输入强制改为某个合法状态。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in=0`], [`in=1`], [`out1,out2`]),
  raw("S0", lang: none), raw("S0", lang: none), raw("S1", lang: none), raw("00", lang: none),
  raw("S1", lang: none), raw("S0", lang: none), raw("S2", lang: none), raw("00", lang: none),
  raw("S2", lang: none), raw("S0", lang: none), raw("S3", lang: none), raw("00", lang: none),
  raw("S3", lang: none), raw("S0", lang: none), raw("S4", lang: none), raw("00", lang: none),
  raw("S4", lang: none), raw("S0", lang: none), raw("S5", lang: none), raw("00", lang: none),
  raw("S5", lang: none), raw("S8", lang: none), raw("S6", lang: none), raw("00", lang: none),
  raw("S6", lang: none), raw("S9", lang: none), raw("S7", lang: none), raw("00", lang: none),
  raw("S7", lang: none), raw("S0", lang: none), raw("S7", lang: none), raw("01", lang: none),
  raw("S8", lang: none), raw("S0", lang: none), raw("S1", lang: none), raw("10", lang: none),
  raw("S9", lang: none), raw("S0", lang: none), raw("S1", lang: none), raw("11", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_onehot.v"), block: true)

==== PS/2 数据包解析器

#link("https://hdlbits.01xz.net/wiki/fsm_ps2")[HDLBits · #raw("fsm_ps2", lang: none)]

#quote-block[
  *题意摘要*

  输入每周期提供一个字节，数据包包含连续三个字节。尚未同步时，丢弃 `in[3]=0` 的字节，以 `in[3]=1` 的字节作为第一字节；随后无条件接收另两个字节。第三字节接收完成后的周期令 `done=1`，然后继续寻找下一包。高有效同步复位回到等待第一字节。
]

// supplemental-model:fsm_ps2

*补充状态模型（学习笔记）*

状态名称表示下一待收位置：`BYTE2` 表示第一字节已收，`BYTE3` 表示前两字节已收；进入 `DONE` 时第三字节已收。`DONE` 周期仍接收输入，因此支持背靠背的数据包；同步复位到 `BYTE1`。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("BYTE1", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("BYTE2", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 1), raw("BYTE3", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 1), raw("DONE / done=1", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (0, 0), raw("in[3]=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((0, 0), (1, 0), raw("in[3]=1", lang: none), "-|>"),
  edge((1, 0), (1, 1), raw("任意", lang: none), "-|>"),
  edge((1, 1), (0, 1), raw("任意", lang: none), "-|>"),
  edge((0, 1), (0, 0), raw("in[3]=0", lang: none), "-|>"),
  edge((0, 1), (1, 0), raw("in[3]=1", lang: none), "-|>"),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in[3]=0`], [`in[3]=1`], [`done`]),
  raw("BYTE1", lang: none), raw("BYTE1", lang: none), raw("BYTE2", lang: none), raw("0", lang: none),
  raw("BYTE2", lang: none), raw("BYTE3", lang: none), raw("BYTE3", lang: none), raw("0", lang: none),
  raw("BYTE3", lang: none), raw("DONE", lang: none), raw("DONE", lang: none), raw("0", lang: none),
  raw("DONE", lang: none), raw("BYTE1", lang: none), raw("BYTE2", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_ps2.v"), block: true)

==== PS/2 数据包解析器与数据通路

#link("https://hdlbits.01xz.net/wiki/fsm_ps2data")[HDLBits · #raw("fsm_ps2data", lang: none)]

#quote-block[
  *题意摘要*

  为三字节解析器加入数据寄存器。`done=1` 时，`out_bytes[23:16]`、`[15:8]`、`[7:0]` 依次为收到的第一、第二、第三字节；`done=0` 时输出数据不作要求。沿用第一字节的 `in[3]` 同步规则和同步复位。
]

// supplemental-model:fsm_ps2data

*补充状态模型（学习笔记）*

状态名称表示下一待收位置：`BYTE2` 表示第一字节已收，`BYTE3` 表示前两字节已收；进入 `DONE` 时第三字节已收。`DONE` 周期仍接收输入，因此支持背靠背的数据包；同步复位到 `BYTE1`。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("BYTE1", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("BYTE2", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 1), raw("BYTE3", lang: none), corner-radius: 3pt, inset: 5pt),
  node((0, 1), raw("DONE / done=1", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (0, 0), raw("in[3]=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((0, 0), (1, 0), raw("in[3]=1", lang: none), "-|>"),
  edge((1, 0), (1, 1), raw("任意", lang: none), "-|>"),
  edge((1, 1), (0, 1), raw("任意", lang: none), "-|>"),
  edge((0, 1), (0, 0), raw("in[3]=0", lang: none), "-|>"),
  edge((0, 1), (1, 0), raw("in[3]=1", lang: none), "-|>"),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`in[3]=0`], [`in[3]=1`], [`done`]),
  raw("BYTE1", lang: none), raw("BYTE1", lang: none), raw("BYTE2", lang: none), raw("0", lang: none),
  raw("BYTE2", lang: none), raw("BYTE3", lang: none), raw("BYTE3", lang: none), raw("0", lang: none),
  raw("BYTE3", lang: none), raw("DONE", lang: none), raw("DONE", lang: none), raw("0", lang: none),
  raw("DONE", lang: none), raw("BYTE1", lang: none), raw("BYTE2", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_ps2data.v"), block: true)

==== 串行接收器

#link("https://hdlbits.01xz.net/wiki/fsm_serial")[HDLBits · #raw("fsm_serial", lang: none)]

#quote-block[
  *题意摘要*

  串行帧依次包含起始位 0、八个数据位和停止位 1，空闲线为 1。检测起始位后计数接收八位，再检查停止位；帧有效时输出一个周期的 `done`。若预期停止位处为 0，则持续等待线路出现 1 后再开始寻找下一帧。同步复位进入空闲状态。
]

// supplemental-model:fsm_serial

*补充状态模型（学习笔记）*

同步复位到 `IDLE`；只有 `STOP` 状态的 `done=1`。`START`（编码 1）表示起始位已经采样，接下来在状态 1 至 8 各采样一个数据位。下表使用 Fletcher 原生节点绘制，`START (1) .. 8` 给出八个数据采样状态的展开规则。


#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (50mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("当前状态", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("条件", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("下一状态", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("IDLE / STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("IDLE / STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("START", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("START (1) .. 8", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("任意", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("state+1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("9", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("9", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 7), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 7), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 7), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_serial.v"), block: true)

==== 串行接收器与数据通路

#link("https://hdlbits.01xz.net/wiki/fsm_serialdata")[HDLBits · #raw("fsm_serialdata", lang: none)]

#quote-block[
  *题意摘要*

  在串行接收状态机上增加八位数据寄存器。数据按最低位先发的顺序接收，在有效停止位之后使 `done=1`，同时在 `out_byte` 给出接收到的字节；其他周期的数据输出不作要求。保留停止位错误后的恢复规则。
]

// supplemental-model:fsm_serialdata

*补充状态模型（学习笔记）*

同步复位到 `IDLE`；只有 `STOP` 状态的 `done=1`。`START`（编码 1）表示起始位已经采样，接下来在状态 1 至 8 各采样一个数据位。下表使用 Fletcher 原生节点绘制，`START (1) .. 8` 给出八个数据采样状态的展开规则。


#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (50mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("当前状态", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("条件", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("下一状态", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("IDLE / STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("IDLE / STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("START", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("START (1) .. 8", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("任意", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("state+1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("9", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("9", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 7), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 7), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 7), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_serialdata.v"), block: true)

==== 带奇偶校验的串行接收器

#link("https://hdlbits.01xz.net/wiki/fsm_serialdp")[HDLBits · #raw("fsm_serialdp", lang: none)]

#quote-block[
  *题意摘要*

  在八个数据位与停止位之间增加一位奇校验位。数据和校验位合计的 1 必须为奇数；只有停止位正确且奇校验通过时才报告 `done` 并提供有效 `out_byte`。利用题目提供的 `parity` 模块累计校验：在 `clk` 上升沿，`reset=1` 时将 `odd` 清零，否则在 `in=1` 时翻转 `odd`；每帧开始前清零，保留错误停止位的等待恢复逻辑。
]

// supplemental-model:fsm_serialdp

*补充状态模型（学习笔记）*

同步复位到 `IDLE`；只有 `STOP` 状态的 `done=1`。`START`（编码 1）表示起始位已经采样，接下来在状态 1 至 8 各采样一个数据位。下表使用 Fletcher 原生节点绘制，`START (1) .. 8` 给出八个数据采样状态的展开规则。 `PARITY_BIT` 再接收校验位，`CHECK_STOP` 同时检查停止位和已累计的 `odd`；校验失败不进入 `STOP`。


#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (50mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("当前状态", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("条件", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("下一状态", lang: none)), width: 50mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("IDLE / STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("IDLE / STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("START", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("START (1) .. 8", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("任意", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("state+1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("PARITY_BIT (9)", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("任意", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("CHECK_STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("CHECK_STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("in=1 && odd=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("CHECK_STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("in=1 && odd=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 7), raw("CHECK_STOP", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 7), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 7), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 8), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 8), raw("in=0", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 8), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 9), raw("ERROR", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 9), raw("in=1", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 9), raw("IDLE", lang: none), width: 50mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_serialdp.v"), block: true)

==== 序列识别

#link("https://hdlbits.01xz.net/wiki/fsm_hdlc")[HDLBits · #raw("fsm_hdlc", lang: none)]

#quote-block[
  *题意摘要*

  识别 HDLC 风格的比特序列：连续五个 1 后的 0 是填充位，输出 `disc`；连续六个 1 后的 0 构成标志，输出 `flag`；连续七个或更多的 1 表示错误，输出 `err`。使用同步复位的 Moore 状态机，在识别对应序列后给出输出。
]

// supplemental-model:fsm_hdlc

*补充状态模型（学习笔记）*

同步复位到 `NONE`，等价于此前已收到 0。`ERROR` 在连续的后续 1 上保持，直到收到 0；`DISCARD`、`FLAG` 为结果输出状态，仍可在该周期处理下一个输入。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (37.5mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("当前状态", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("in=0", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("in=1", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((3, 0), strong(raw("输出为 1", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("ONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 1), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("ONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("TWO", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 2), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("TWO", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("THREE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 3), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("THREE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("FOUR", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 4), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("FOUR", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("FIVE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 5), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("FIVE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("DISCARD", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("SIX", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 6), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 7), raw("SIX", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 7), raw("FLAG", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 7), raw("ERROR", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 7), raw("—", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 8), raw("ERROR", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 8), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 8), raw("ERROR", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 8), raw("err", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 9), raw("DISCARD", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 9), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 9), raw("ONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 9), raw("disc", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 10), raw("FLAG", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 10), raw("NONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 10), raw("ONE", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 10), raw("flag", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/fsm_hdlc.v"), block: true)

==== 设计 Mealy 状态机

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2013_q8")[HDLBits · #raw("exams/ece241_2013_q8", lang: none)]

#quote-block[
  *题意摘要*

  设计恰好三个状态的 Mealy 状态机，检测序列 `101`，允许相邻匹配重叠。例如输入 `10101` 应检测到两次。输出 `z` 在当前状态已经匹配 `10` 且当前 `x=1` 时有效；`aresetn` 是低有效异步复位。
]

// supplemental-model:exams-ece241_2013_q8

*补充状态模型（学习笔记）*

恰好三个状态。边标签为 `x/z`；检测完成后回到已匹配单个 1 的 `S1`，因此允许重叠。低有效异步复位到 `IDLE`。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("IDLE", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("S1: 已收 1", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 1), raw("S10: 已收 10", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (0, 0), raw("0/0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((0, 0), (1, 0), raw("1/0", lang: none), "-|>"),
  edge((1, 0), (1, 0), raw("1/0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 1), raw("0/0", lang: none), "-|>", bend: 18deg),
  edge((1, 1), (0, 0), raw("0/0", lang: none), "-|>"),
  edge((1, 1), (1, 0), raw("1/1", lang: none), "-|>", bend: 18deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 3,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`x=0` 次态 / `z`], [`x=1` 次态 / `z`]),
  raw("IDLE", lang: none), raw("IDLE / 0", lang: none), raw("S1 / 0", lang: none),
  raw("S1", lang: none), raw("S10 / 0", lang: none), raw("S1 / 0", lang: none),
  raw("S10", lang: none), raw("IDLE / 0", lang: none), raw("S1 / 1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/ece241_2013_q8.v"), block: true)

==== 串行二进制补码器：Moore 状态机

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2014_q5a")[HDLBits · #raw("exams/ece241_2014_q5a", lang: none)]

#quote-block[
  *题意摘要*

  按最低位优先接收任意长度的二进制数，通过 Moore 状态机逐位输出其二进制补码。最低位开始，遇到第一个 1 之前照原样输出，保留第一个 1，随后各位取反。`areset` 为高有效异步复位，界定新一次转换；复位状态输出 0。
]

// supplemental-model:exams-ece241_2014_q5a

*补充状态模型（学习笔记）*

高有效异步复位到 `IDLE`。`ONE`、`ZERO` 都表示已越过第一个 1，状态区分本周期应输出的值；这保证输出只依赖当前状态。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("IDLE / z=0", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("ONE / z=1", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 1), raw("ZERO / z=0", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (0, 0), raw("x=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((0, 0), (1, 0), raw("x=1", lang: none), "-|>"),
  edge((1, 0), (1, 0), raw("x=0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((1, 0), (1, 1), raw("x=1", lang: none), "-|>", bend: 18deg),
  edge((1, 1), (1, 0), raw("x=0", lang: none), "-|>", bend: 18deg),
  edge((1, 1), (1, 1), raw("x=1", lang: none), "-|>", loop-angle: -90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`x=0`], [`x=1`], [`z`]),
  raw("IDLE", lang: none), raw("IDLE", lang: none), raw("ONE", lang: none), raw("0", lang: none),
  raw("ONE", lang: none), raw("ONE", lang: none), raw("ZERO", lang: none), raw("1", lang: none),
  raw("ZERO", lang: none), raw("ONE", lang: none), raw("ZERO", lang: none), raw("0", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/ece241_2014_q5a.v"), block: true)

==== 串行二进制补码器：Mealy 状态机

#link("https://hdlbits.01xz.net/wiki/exams/ece241_2014_q5b")[HDLBits · #raw("exams/ece241_2014_q5b", lang: none)]

#quote-block[
  *题意摘要*

  使用独热编码的 Mealy 状态机实现最低位先输入的串行二进制补码转换。尚未接收到第一个 1 时输出 `x`，此后输出 `~x`。高有效异步 `areset` 回到初始状态；输出由当前状态和当前输入共同决定。
]

// supplemental-model:exams-ece241_2014_q5b

*补充状态模型（学习笔记）*

按原题要求使用独热编码，`A=01`、`B=10`，高有效异步复位到 `A`。边标签为 `x/z`。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: (23mm, 17mm),
  node-stroke: 0.7pt,
  node-fill: rgb("#f4f8f8"),
  node-shape: fletcher.shapes.rect,
  edge-stroke: 0.6pt,
  label-size: 7pt,
  node((0, 0), raw("A", lang: none), corner-radius: 3pt, inset: 5pt),
  node((1, 0), raw("B", lang: none), corner-radius: 3pt, inset: 5pt),
  edge((-0.6, 0), (0, 0), [复位], "-|>"),
  edge((0, 0), (0, 0), raw("0/0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
  edge((0, 0), (1, 0), raw("1/1", lang: none), "-|>"),
  edge((1, 0), (1, 0), raw("0/1, 1/0", lang: none), "-|>", loop-angle: 90deg, bend: 130deg),
)
]

#align(center)[
#block(breakable: false)[
#table(
  columns: 3,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`x=0` 次态 / `z`], [`x=1` 次态 / `z`]),
  raw("A", lang: none), raw("A / 0", lang: none), raw("B / 1", lang: none),
  raw("B", lang: none), raw("B / 1", lang: none), raw("B / 0", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/ece241_2014_q5b.v"), block: true)

==== 三周期计数状态机

#link("https://hdlbits.01xz.net/wiki/exams/2014_q3fsm")[HDLBits · #raw("exams/2014_q3fsm", lang: none)]

#quote-block[
  *题意摘要*

  复位后等待 `s=1`，随后开始检查 `w`，且不再受 `s` 影响。把后续输入分为互不重叠的三个周期一组；一组中恰有两个周期的 `w=1` 时，在下一周期令 `z=1`，否则为 0。检查下一组与前一组的结果输出可以同时进行，并尽量减少状态数量。`reset` 为高有效同步复位。
]

// supplemental-model:exams-2014_q3fsm

*补充状态模型（学习笔记）*

按现有程序展开为八个状态；原题要求尽量减少状态。同步复位到 `A`，`A` 只检查 `s`，其余状态只检查 `w`。`C0/C1` 记录本组已收一位的计数，`D0/D1/D2` 记录已收两位的计数；`Z1` 同时输出上一组结果并接收下一组首位。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (37.5mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("当前状态", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("w=0", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("w=1", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((3, 0), strong(raw("z", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("A", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("s=0: A; s=1: B", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("与 w 无关", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 1), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("B", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("C0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("C1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 2), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("C0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("D0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("D1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 3), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("C1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("D1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("D2", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 4), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("D0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("B", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("B", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 5), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("D1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("B", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("Z1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 6), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 7), raw("D2", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 7), raw("Z1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 7), raw("B", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 7), raw("0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 8), raw("Z1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 8), raw("C0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 8), raw("C1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 8), raw("1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2014_q3fsm.v"), block: true)

==== 五状态 Moore 状态机

#link("https://hdlbits.01xz.net/wiki/exams/2014_q3bfsm")[HDLBits · #raw("exams/2014_q3bfsm", lang: none)]

#quote-block[
  *题意摘要*

  实现原题五状态 Moore 状态机。状态编码为 `A=000`、`B=001`、`C=010`、`D=011`、`E=100`；`D`、`E` 状态的 `z=1`，其余为 0。状态转换见补充表；高有效同步复位到 `A`。
]

// supplemental-model:exams-2014_q3bfsm

*补充状态模型（学习笔记）*

根据原题状态表整理。完整状态机同步复位到 `A`；逻辑方程题仅计算 `Y0` 和 `z`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态（编码）], [`x=0`], [`x=1`], [`z`]),
  raw("A (000)", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B (001)", lang: none), raw("B", lang: none), raw("E", lang: none), raw("0", lang: none),
  raw("C (010)", lang: none), raw("C", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("D (011)", lang: none), raw("B", lang: none), raw("C", lang: none), raw("1", lang: none),
  raw("E (100)", lang: none), raw("D", lang: none), raw("E", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2014_q3bfsm.v"), block: true)

==== 五状态机的逻辑方程

#link("https://hdlbits.01xz.net/wiki/exams/2014_q3c")[HDLBits · #raw("exams/2014_q3c", lang: none)]

#quote-block[
  *题意摘要*

  沿用五状态机及其二进制编码，根据当前状态 `y[2:0]` 和输入 `x`，仅实现次态最低位 `Y0` 与输出 `z` 的组合逻辑。模块虽有 `clk` 端口，本题不需要状态寄存器。
]

// supplemental-model:exams-2014_q3c

*补充状态模型（学习笔记）*

根据原题状态表整理。完整状态机同步复位到 `A`；逻辑方程题仅计算 `Y0` 和 `z`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态（编码）], [`x=0`], [`x=1`], [`z`]),
  raw("A (000)", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B (001)", lang: none), raw("B", lang: none), raw("E", lang: none), raw("0", lang: none),
  raw("C (010)", lang: none), raw("C", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("D (011)", lang: none), raw("B", lang: none), raw("C", lang: none), raw("1", lang: none),
  raw("E (100)", lang: none), raw("D", lang: none), raw("E", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2014_q3c.v"), block: true)

==== 次态逻辑

#link("https://hdlbits.01xz.net/wiki/exams/m2014_q6b")[HDLBits · #raw("exams/m2014_q6b", lang: none)]

#quote-block[
  *题意摘要*

  对于六状态机，采用 `A=000`、`B=001`、`C=010`、`D=011`、`E=100`、`F=101` 的编码。根据 `y[3:1]` 和 `w`，只实现次态的第二位 `Y2`。
]

// supplemental-model:exams-m2014_q6b

*补充状态模型（学习笔记）*

根据原题图整理。独热编码题把 `A` 至 `F` 依次映射到从低到高的六个状态位；次态第二位的二进制编码题与独热编码题含义不同，不能混用。完整状态机同步复位到 `A`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态（二进制）], [`w=0`], [`w=1`], [`z`]),
  raw("A (000)", lang: none), raw("B", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("B (001)", lang: none), raw("C", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("C (010)", lang: none), raw("E", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D (011)", lang: none), raw("F", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("E (100)", lang: none), raw("E", lang: none), raw("D", lang: none), raw("1", lang: none),
  raw("F (101)", lang: none), raw("C", lang: none), raw("D", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/m2014_q6b.v"), block: true)

==== 独热次态逻辑

#link("https://hdlbits.01xz.net/wiki/exams/m2014_q6c")[HDLBits · #raw("exams/m2014_q6c", lang: none)]

#quote-block[
  *题意摘要*

  采用六位独热编码，`y[1]` 至 `y[6]` 分别表示 `A` 至 `F`。根据状态图的入边，仅实现对应 `B`、`D` 的次态位 `Y2`、`Y4`。
]

// supplemental-model:exams-m2014_q6c

*补充状态模型（学习笔记）*

根据原题图整理。独热编码题把 `A` 至 `F` 依次映射到从低到高的六个状态位；次态第二位的二进制编码题与独热编码题含义不同，不能混用。完整状态机同步复位到 `A`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态（二进制）], [`w=0`], [`w=1`], [`z`]),
  raw("A (000)", lang: none), raw("B", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("B (001)", lang: none), raw("C", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("C (010)", lang: none), raw("E", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D (011)", lang: none), raw("F", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("E (100)", lang: none), raw("E", lang: none), raw("D", lang: none), raw("1", lang: none),
  raw("F (101)", lang: none), raw("C", lang: none), raw("D", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/m2014_q6c.v"), block: true)

==== 六状态机

#link("https://hdlbits.01xz.net/wiki/exams/m2014_q6")[HDLBits · #raw("exams/m2014_q6", lang: none)]

#quote-block[
  *题意摘要*

  实现原题六状态 Moore 状态机，转换关系见下表。`E`、`F` 状态输出 `z=1`，其余输出 0。使用高有效同步 `reset`，复位到 `A`。
]

// supplemental-model:exams-m2014_q6

*补充状态模型（学习笔记）*

根据原题图整理。独热编码题把 `A` 至 `F` 依次映射到从低到高的六个状态位；次态第二位的二进制编码题与独热编码题含义不同，不能混用。完整状态机同步复位到 `A`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态（二进制）], [`w=0`], [`w=1`], [`z`]),
  raw("A (000)", lang: none), raw("B", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("B (001)", lang: none), raw("C", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("C (010)", lang: none), raw("E", lang: none), raw("D", lang: none), raw("0", lang: none),
  raw("D (011)", lang: none), raw("F", lang: none), raw("A", lang: none), raw("0", lang: none),
  raw("E (100)", lang: none), raw("E", lang: none), raw("D", lang: none), raw("1", lang: none),
  raw("F (101)", lang: none), raw("C", lang: none), raw("D", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/m2014_q6.v"), block: true)

==== 六状态机（二）

#link("https://hdlbits.01xz.net/wiki/exams/2012_q2fsm")[HDLBits · #raw("exams/2012_q2fsm", lang: none)]

#quote-block[
  *题意摘要*

  实现六状态 Moore 状态机，根据输入 `w` 转移，`E`、`F` 状态输出 `z=1`。转换关系见下表；`reset` 是高有效同步复位，复位状态为 `A`。状态转换与状态寄存器使用分开的 `always` 块，输出可用连续赋值或 `always` 块描述。
]

// supplemental-model:exams-2012_q2fsm

*补充状态模型（学习笔记）*

根据原题图整理。完整状态机同步复位到 `A`；独热方程题只输出 `Y1` 和 `Y3`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`w=0`], [`w=1`], [`z`]),
  raw("A", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("D", lang: none), raw("C", lang: none), raw("0", lang: none),
  raw("C", lang: none), raw("D", lang: none), raw("E", lang: none), raw("0", lang: none),
  raw("D", lang: none), raw("A", lang: none), raw("F", lang: none), raw("0", lang: none),
  raw("E", lang: none), raw("D", lang: none), raw("E", lang: none), raw("1", lang: none),
  raw("F", lang: none), raw("D", lang: none), raw("C", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2012_q2fsm.v"), block: true)

==== 独热状态机方程

#link("https://hdlbits.01xz.net/wiki/exams/2012_q2b")[HDLBits · #raw("exams/2012_q2b", lang: none)]

#quote-block[
  *题意摘要*

  沿用上一题状态图，使用六位独热编码，`y[0]` 至 `y[5]` 分别表示 `A` 至 `F`。只实现对应 `B` 和 `D` 的次态方程 `Y1`、`Y3`。
]

// supplemental-model:exams-2012_q2b

*补充状态模型（学习笔记）*

根据原题图整理。完整状态机同步复位到 `A`；独热方程题只输出 `Y1` 和 `Y3`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [`w=0`], [`w=1`], [`z`]),
  raw("A", lang: none), raw("A", lang: none), raw("B", lang: none), raw("0", lang: none),
  raw("B", lang: none), raw("D", lang: none), raw("C", lang: none), raw("0", lang: none),
  raw("C", lang: none), raw("D", lang: none), raw("E", lang: none), raw("0", lang: none),
  raw("D", lang: none), raw("A", lang: none), raw("F", lang: none), raw("0", lang: none),
  raw("E", lang: none), raw("D", lang: none), raw("E", lang: none), raw("1", lang: none),
  raw("F", lang: none), raw("D", lang: none), raw("C", lang: none), raw("1", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2012_q2b.v"), block: true)

==== 请求仲裁状态机

#link("https://hdlbits.01xz.net/wiki/exams/2013_q2afsm")[HDLBits · #raw("exams/2013_q2afsm", lang: none)]

#quote-block[
  *题意摘要*

  实现三路请求仲裁器，输入为 `r[3:1]`，输出为 `g[3:1]`。空闲时按 `r[1]`、`r[2]`、`r[3]` 的顺序优先授权；授权后保持，直到对应请求撤销，再返回空闲状态。`resetn` 为低有效同步复位。状态转换与状态寄存器使用分开的 `always` 块，输出可用连续赋值或 `always` 块描述。
]

// supplemental-model:exams-2013_q2afsm

*补充状态模型（学习笔记）*

输出列对应当前状态。低有效同步 `resetn` 复位到 `A`；已有授权不会被其他高优先级请求抢占，释放后先回到 `A`。

#align(center)[
#block(breakable: false)[
#table(
  columns: 4,
  align: center + horizon,
  inset: 5pt,
  stroke: 0.4pt + luma(180),
  table.header([当前状态], [条件], [下一状态], [`g[3:1]`]),
  raw("A", lang: none), raw("r[1]", lang: none), raw("B", lang: none), raw("000", lang: none),
  raw("A", lang: none), raw("!r[1] && r[2]", lang: none), raw("C", lang: none), raw("000", lang: none),
  raw("A", lang: none), raw("!r[1] && !r[2] && r[3]", lang: none), raw("D", lang: none), raw("000", lang: none),
  raw("A", lang: none), raw("r=000", lang: none), raw("A", lang: none), raw("000", lang: none),
  raw("B", lang: none), raw("r[1] / !r[1]", lang: none), raw("B / A", lang: none), raw("001", lang: none),
  raw("C", lang: none), raw("r[2] / !r[2]", lang: none), raw("C / A", lang: none), raw("010", lang: none),
  raw("D", lang: none), raw("r[3] / !r[3]", lang: none), raw("D / A", lang: none), raw("100", lang: none),
)
]
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2013_q2afsm.v"), block: true)

==== 另一个状态机

#link("https://hdlbits.01xz.net/wiki/exams/2013_q2bfsm")[HDLBits · #raw("exams/2013_q2bfsm", lang: none)]

#quote-block[
  *题意摘要*

  低有效同步 `resetn` 将电路保持在初始状态；解除复位后的下一周期令 `f=1`，仅持续一周期，再监测 `x`。连续检测到 `1,0,1` 后置 `g=1`，随后两个周期内若出现 `y=1`，则一直保持 `g=1`；否则在两个周期后令 `g=0` 并保持，直到重新复位。
]

// supplemental-model:exams-2013_q2bfsm

*补充状态模型（学习笔记）*

低有效同步 `resetn` 优先，将任意状态复位到 `A`。`F` 周期只输出 `f`，从其后的 `X0` 才开始采样序列；进入 `Y1` 后，分别在 `Y1` 和 `Y2` 的结束边沿检查 `y`。

#align(center)[
#set text(size: 8pt)
#diagram(
  spacing: 0pt,
  cell-size: (37.5mm, 9mm),
  node-stroke: 0.4pt + luma(180),
  node-shape: fletcher.shapes.rect,
  node((0, 0), strong(raw("当前状态", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((1, 0), strong(raw("条件", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((2, 0), strong(raw("下一状态", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((3, 0), strong(raw("f,g", lang: none)), width: 37.5mm, height: 9mm, inset: 2pt, fill: luma(240)),
  node((0, 1), raw("A", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 1), raw("解除复位", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 1), raw("F", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 1), raw("00", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 2), raw("F", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 2), raw("任意", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 2), raw("X0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 2), raw("10", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 3), raw("X0", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 3), raw("x=0 / x=1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 3), raw("X0 / X1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 3), raw("00", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 4), raw("X1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 4), raw("x=0 / x=1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 4), raw("X10 / X1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 4), raw("00", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 5), raw("X10", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 5), raw("x=0 / x=1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 5), raw("X0 / Y1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 5), raw("00", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 6), raw("Y1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 6), raw("y=0 / y=1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 6), raw("Y2 / G_ON", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 6), raw("01", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 7), raw("Y2", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 7), raw("y=0 / y=1", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 7), raw("G_OFF / G_ON", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 7), raw("01", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 8), raw("G_ON", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 8), raw("任意", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 8), raw("G_ON", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 8), raw("01", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((0, 9), raw("G_OFF", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((1, 9), raw("任意", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((2, 9), raw("G_OFF", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
  node((3, 9), raw("00", lang: none), width: 37.5mm, height: 9mm, inset: 2pt, fill: white),
)
]

#raw(read("assets/e1/Circuits/SequentialLogic/FiniteStateMachines/exams/2013_q2bfsm.v"), block: true)

