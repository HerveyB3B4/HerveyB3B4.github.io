#import "@cianel/core:0.1.0": doc
#import "@local/ysyx:0.1.0": ysyx-setup, question, quote-block, r-type-table, i-type-table, s-type-table, u-type-table
#show: doc.with(
  title: "F6 功能完备的迷你 RISC-V 处理器 (v2407)",
  date: "2026-09-28",
  order: 4,
  tags: ("YSYX/F阶段", "RISC-V", "miniRV", "Logisim",),
  summary: "围绕 RV32I 子集实现 miniRV 指令编码、单周期数据通路、访存与外设适配。",
)
#show: ysyx-setup

= 迷你RISC-V指令集

== 通过RTFM初步了解RISC-V指令集

#question[
  查阅RISC-V手册的目录, 你发现RV32I在哪一章进行介绍? 尝试在该章节中查阅RV32I的相关内容, 回答下列问题:

  + PC寄存器的位宽是多少?
  + GPR共有多少个? 每个GPR的位宽是多少?
  + `R[0]` 和sISA的 `R[0]` 有什么不同之处?
  + 指令编码的位宽是多少? 指令有多少种基本格式?
  + 在指令的基本格式中, 需要多少位来表示一个GPR? 为什么?
  + `add` 指令的格式具体是什么?
  + 还有一种基础指令集称为RV32E, 它和RV32I有什么不同?
]

RV32I 的相关内容在 `Chapter 2. RV32I Base Integer Instruction Set, Version 2.1` 中。

+ PC 寄存器的位宽是 32 位;
+ RV32I 有 32 个 GPR（x0-x31），其中 x0 恒为 0，其余 31 个可以正常写入，每个 GPR 的位宽是 32 位;
+ RV32I 的 `R[0]` 的所有位都被固定为 0 , sISA 的 `R[0]` 是通用寄存器;
+ 指令编码的位宽是 32 , 指令有 4 种基本格式;
+ 在指令的基本格式中, 需要 5 位来表示一个GPR，因为一共有 32 个 GPR ，编号从 0 - 31 ，需要使用 5 位二进制表示;
+ `add` 指令采用 R 型编码，`funct7` 为 `0000000`、`funct3` 为 `000`、`opcode` 为 `0110011`，其格式如@tbl:add 所示；

  #figure(
    r-type-table("0000000", "000", "0110011", [ADD]),
    caption: [`add` 指令格式],
  ) <tbl:add>

+ RV32E 和 RV64E 将整数寄存器数量减少到 16 个通用寄存器（x0-x15），其中 x0 是专用的零寄存器。

= 只有两条指令的minirv处理器

== RTFM(2)

#question[
  查阅RISC-V手册, 找到 `addi` 指令的编码和相应的功能描述. 在第34章 `RV32/64G Instruction Set Listings` 中有一些指令表, 可以帮助你查阅 `addi` 指令的编码.
]

`addi` 指令采用 I 型编码，`opcode` 为 `0010011`、`funct3` 为 `000`，编码如@tbl:addi 所示。

#figure(
  i-type-table("0010011", "000", [ADDI], [`imm[11:0]`]),
  caption: [`addi` 指令格式],
) <tbl:addi>

`addi` 的功能表述在 `2.4.1. Integer Register-Immediate Instructions` 中。

#quote-block[
  #figure(
    image("assets/f6-v2407/2_addi.svg"),
  )

  ADDI adds the sign-extended 12-bit immediate to register _rs1_. Arithmetic overflow is ignored and the result is simply the low XLEN bits of the result. ADDI _rd_, _rs1_, 0 is used to implement the MV _rd_, _rs1_ assembler pseudoinstruction.
]

ADDI 指令将经过符号扩展的 12 位立即数与寄存器 _rs1_ 中的值相加。算术溢出会被忽略，结果仅保留计算所得值的低 XLEN 位。ADDI _rd_, _rs1_, 0 可用于实现汇编伪指令 MV _rd_, _rs1_。

== RTFM(3)

#question[
  为了了解RISC-V对存储器的若干约定, 你需要阅读RISC-V手册第1.4节的第一段, 从ISA的层面了解存储器的规格, 尤其是宽度的定义.
]

`1.4. Memory` 中对存储器地址空间和数据宽度的描述如下：

#quote-block[
  A RISC-V hart has a single byte-addressable address space of $2^"XLEN"$ bytes for all memory accesses. A _word_ of memory is defined as 32 bits (4 bytes). Correspondingly, a _halfword_ is 16 bits (2 bytes), a _doubleword_ is 64 bits (8 bytes), and a _quadword_ is 128 bits (16 bytes). The memory address space is circular, so that the byte at address $2^"XLEN" - 1$ is adjacent to the byte at address zero. Accordingly, memory address computations done by the hardware ignore overflow and instead wrap around modulo $2^"XLEN"$.
]

RISC-V 的一个 hart 拥有一个以字节为寻址单位、大小为 $2^"XLEN"$ 字节的统一地址空间，用于所有内存访问。内存中的一个“字”（_word_）定义为 32 位（4 字节）。相应地，“半字”（_halfword_）为 16 位（2 字节），“双字”（_doubleword_）为 64 位（8 字节），“四倍字”（_quadword_）为 128 位（16 字节）。该内存地址空间是循环的，即地址 $2^"XLEN" - 1$ 处的字节与地址 0 处的字节相邻。因此，硬件在进行内存地址计算时会忽略溢出，而是按 $2^"XLEN"$ 取模进行回绕。

== RTFM(4)

#question[
  查阅RISC-V手册, 找到 `jalr` 指令的编码和相应的功能描述.
]

`jalr` 指令采用 I 型编码，`opcode` 为 `1100111`、`funct3` 为 `000`，编码如@tbl:jalr 所示。

#figure(
  i-type-table("1100111", "000", [JALR], [`offset[11:0]`]),
  caption: [`jalr` 指令格式],
) <tbl:jalr>


`jalr` 的功能表述在 `2.5.1. Unconditional Jumps` 中。

#quote-block[
  The indirect jump instruction JALR (jump and link register) uses the I-type encoding. The target address is obtained by adding the sign-extended 12-bit I-immediate to the register _rs1_, then setting the least-significant bit of the result to zero. The address of the instruction following the jump (`pc`+4) is written to register _rd_. Register `x0` can be used as the destination if the result is not required.

  #figure(
    image("assets/f6-v2407/4_jalr.svg"),
  )
]

间接跳转指令 JALR（寄存器跳转并链接，Jump and Link Register）采用 I 型编码。目标地址的计算方式是：将经过符号扩展的 12 位立即数（I-immediate）与寄存器 _rs1_ 的值相加，并将所得结果的最低位清零。跳转指令的下一条指令地址（即 `pc` + 4）会被写入寄存器 rd。如果不需要保存该结果，可以将寄存器 `x0` 用作目标寄存器。

== 实现两条指令的minirv处理器

#question[
  理解 `addi` 和 `jalr` 指令的功能后, 根据你之前设计sISA处理器的经验, 尝试设计一个支持这两条RISC-V指令的处理器.

  由于GPR需要进行较多的连线工作, 为了减轻大家的负担, 我们准备了一个预先完成大量连线工作的#link("https://ysyx.oscc.cc/slides/2407/resources/code/logisim/GPR.circ")[GPR子模块]. 下载后, 通过Logisim打开文件 `GPR.circ` , 即可看到GPR的电路设计, 你可以整体选择这个电路后, 通过复制和粘贴将其加入到你工程中. 不过, 这个电路并没有实现GPR的完整功能, 你需要根据你对GPR的理解完善它.

  为了帮助你对处理器进行简单的测试, 我们准备了如下测试程序. 在下面的汇编指令中, GPR采用了ABI助记符(mnemonic), 名称更能反映其功能, 例如, 用 `zero` 表示编号为 `0` 的GPR. 汇编指令中还有 `a0` 和 `ra` , 你可以通过解析相应的指令编码得知对应的GPR编号.

  ```
  00000000 <_start>:
     0:	01400513          	addi	a0,zero,20
     4:	010000e7          	jalr	ra,16(zero) # 10 <fun>
     8:	00c000e7          	jalr	ra,12(zero) # c <halt>

  0000000c <halt>:
     c:	00c00067          	jalr	zero,12(zero) # c <halt>

  00000010 <fun>:
    10:	00a50513          	addi	a0,a0,10
    14:	00008067          	jalr	zero,0(ra)
  ```

  尝试通过指令集的状态机理解这个程序的功能. 理解后, 将程序放置在ROM中, 并尝试运行你的处理器, 然后检查处理器的运行结果是否符合预期.
]


根据 RISC-V 指令集的定义，`addi` 用于将寄存器的值与立即数相加，并将结果写入目的寄存器；`jalr` 则需要保存返回地址，并跳转到指定位置。两条指令的行为可以表示为：

- `addi`：`R[rd] = R[rs1] + sext(imm)`，`PC = PC + 4`。
- `jalr`：`R[rd] = PC + 4`，`PC = (R[rs1] + sext(imm)) & 0xfffffffe`。

根据这两条指令需要完成的操作，将处理器划分为 IFU、IDU、GPR、EXU、WBU 和 PCU 六个子模块，分别实现取指、译码、寄存器读写、运算、写回和 PC 更新。

*1. IFU（取指单元）*

IFU 负责保存当前 PC、读取指令以及计算 `PC + 4`。

使用一个 32 位寄存器保存 PC，每个时钟上升沿将 `next_pc` 写入寄存器。由于 RISC-V 使用字节地址，且当前指令长度均为 4 字节，因此使用 32 位加法器将 PC 加 4，得到顺序执行时的下一条指令地址。

ROM 使用多路选择器和常数实现。将测试程序的六条机器码分别作为常数输入，通过 PC 选择当前需要执行的指令。在当前电路中，使用 16 选 1 多路选择器，以 `PC[4:1]` 作为选择信号，因此地址为 `0、4、8、12、16、20` 的指令分别连接到第 `0、2、4、6、8、10` 路输入。

#figure(
  image("assets/f6-v2407/5_IFU.svg"),
  caption: [IFU 取指单元],
) <fig:IFU>

*2. IDU（指令译码单元）*

IDU 负责解析 IFU 输出的 32 位指令，提取寄存器编号和立即数，并判断当前指令的类型。

`addi` 和 `jalr` 都采用 I 型指令格式，因此可以通过 Splitter 将指令拆分为以下字段：

- `inst[6:0]`：7 位操作码 `opcode`。
- `inst[11:7]`：5 位目的寄存器编号 `rd`。
- `inst[14:12]`：3 位功能码 `funct3`。
- `inst[19:15]`：5 位源寄存器编号 `rs1`。
- `inst[31:20]`：12 位立即数 `imm`。

使用比较器判断 `opcode` 和 `funct3`，再通过与门生成指令类型信号。其中，`addi` 的操作码为 `0x13`，`jalr` 的操作码为 `0x67`，两者的 `funct3` 均为 `000`。

此外，使用 Bit Extender 将 12 位立即数符号扩展为 32 位，以支持负立即数参与运算。

#figure(
  image("assets/f6-v2407/5_IDU.svg"),
  caption: [IDU 指令译码单元],
) <fig:IDU>

*3. GPR（通用寄存器堆）*

GPR 用于保存处理器执行过程中的数据。当前处理器采用 RV32E 的寄存器配置，包含 16 个 32 位通用寄存器，其中 `x0` 的值始终为 0，写入操作不会改变它。

在提供的 GPR 半成品基础上，使用 Register 保存寄存器数据，并通过 Decoder 对写地址进行译码。只有写使能有效且地址匹配的寄存器，才会在时钟上升沿写入 `wdata`。

读取部分使用两个多路选择器，根据 `raddr1` 和 `raddr2` 选择对应寄存器的数据，分别输出 `rdata1` 和 `rdata2`。当前两条指令只需要读取 `rs1`，因此暂时只使用第一个读端口。

#figure(
  image("assets/f6-v2407/5_GPR.svg"),
  caption: [GPR 通用寄存器堆],
) <fig:GPR>

*4. EXU（执行单元）*

EXU 负责计算指令的运算结果。

由于 `addi` 和 `jalr` 都需要计算寄存器值与立即数之和，因此两条指令可以共用一个 32 位加法器，将 GPR 读取的 `rs1_data` 与 IDU 输出的 `imm` 相加，得到 `add_result`。

对于 `addi`，直接将 `add_result` 作为运算结果；对于 `jalr`，还需要将计算结果的最低位清零，因此使用一个 32 位与门，将 `add_result` 与常数 `0xfffffffe` 相与，得到 `jalr_target`。

#figure(
  image("assets/f6-v2407/5_EXU.svg"),
  caption: [EXU 执行单元],
) <fig:EXU>

*5. WBU（写回单元）*

WBU 负责选择写回 GPR 的数据，并生成写使能信号。

`addi` 需要将 EXU 的加法结果写入目的寄存器，而 `jalr` 需要将当前指令的 `PC + 4` 写入目的寄存器，作为函数返回地址。

因此，使用一个 32 位二选一多路选择器，以 `is_jalr` 为选择信号：执行 `addi` 时选择 `add_result`，执行 `jalr` 时选择 `pc4`。

由于两条指令都需要执行寄存器写回，因此通过或门将 `is_addi` 和 `is_jalr` 合并，生成写使能信号 `wen`。

#figure(
  image("assets/f6-v2407/5_WBU.svg"),
  caption: [WBU 写回单元],
) <fig:WBU>

*6. PCU（PC 更新单元）*

PCU 负责计算下一条指令的地址。

对于 `addi`，处理器顺序执行，下一条指令地址为 `PC + 4`；对于 `jalr`，则需要跳转到 EXU 计算得到的 `jalr_target`。

因此，使用一个 32 位二选一多路选择器，以 `is_jalr` 为选择信号，在 `pc4` 和 `jalr_target` 之间进行选择，并将结果作为 `next_pc` 送回 IFU。

#figure(
  image("assets/f6-v2407/5_PCU.svg"),
  caption: [PCU 更新单元],
) <fig:PCU>

*7. minirv 处理器*

完成六个子模块后，将它们连接起来。IFU 输出的指令送入 IDU 进行译码；IDU 提供寄存器地址、立即数和指令类型；GPR 根据源寄存器编号输出数据；EXU 完成加法运算；WBU 选择写回数据并控制 GPR 写入；PCU 选择下一条指令地址，并将结果反馈给 IFU。

其中，IFU 的 PC 寄存器和 GPR 使用相同的时钟和复位信号，使处理器能够在每个时钟上升沿更新状态，实现逐条执行指令。

#figure(
  image("assets/f6-v2407/5_minirv.svg"),
  caption: [支持 `addi` 和 `jalr` 指令的 minirv 处理器],
) <fig:minirv>

*8. 运行测试程序*

将题目提供的六条机器指令放入 IFU 的 ROM 中，通过 Logisim 的 Timing Diagram 观察时钟、PC 和 GPR 的变化。

程序首先执行 `addi a0,zero,20`，将 `a0` 设置为 20；随后通过 `jalr ra,16(zero)` 将返回地址 8 保存到 `ra`，并跳转到 `fun`。在函数中执行 `addi a0,a0,10`，使 `a0` 变为 30，再通过 `jalr zero,0(ra)` 返回地址 8。最后跳转到 `halt`，进入死循环。

从波形中可以看到，PC 依次经过 `0 → 4 → 16 → 20 → 8 → 12`，随后保持为 12；`x0` 始终为 0，`a0` 先变为 20，再变为 30。

#figure(
  image("assets/f6-v2407/5_result.png"),
  caption: [minirv 处理器的运行波形],
) <fig:minirv_result>

测试结果与程序的预期行为一致，说明处理器能够正确执行 `addi` 和 `jalr` 指令，实现寄存器加法、函数调用、函数返回和程序跳转。

== 测试addi指令

#question[
  在上述测试程序中, `addi` 指令的立即数比较小. 为了测试符号扩展的实现是否正确, 你需要让处理器执行一些立即数为负数的 `addi` 指令. 尝试编写若干条这种类型的 `addi` 指令, 并放置到ROM中, 检查你的实现是否正确.
]

编写如下程序：

```text
0:  fff00513   addi a0,zero,-1    # a0 = -1
4:  fff50513   addi a0,a0,-1      # a0 = -2
8:  80000593   addi a1,zero,-2048 # a1 = -2048
c:  7ff00613   addi a2,zero,2047  # a2 = 2047
10: fff00013   addi zero,zero,-1  # x0 = 0
14: 01400067   jalr zero,20(zero) # 跳转到地址 20
```

运行后，`a0 = 0xfffffffe`（-2）、`a1 = 0xfffff800`（-2048）、`a2 = 0x000007ff`（2047），`x0` 始终为 0，PC 最终停留在地址 `0x14`。测试结果与预期一致，说明 `addi` 指令能够正确处理正数和负数立即数。

#figure(
  image("assets/f6-v2407/6_result.png"),
  caption: [`addi` 指令的符号扩展测试结果],
) <fig:addi_test>

= 实现完整的minirv处理器

== 实现完整的minirv处理器

#question[
  实现 `add` 和 `lui` 指令. 实现后, 尝试编写一些简单的指令序列放置到ROM中, 来初步检查你的实现是否正确.
]

本阶段需要在已经支持 `addi`、`jalr` 的处理器上增加 `add` 和 `lui`。为确定需要扩展的数据通路，先根据指令集手册明确两条指令的操作数来源、运算方式和写回结果，再对已有模块进行修改。

*1. RTFM：了解 add 和 lui 指令*

`add` 采用 R 型指令格式，其 `opcode` 为 `0110011`，`funct3` 为 `000`，`funct7` 为 `0000000`，编码如@tbl:add_rtype 所示。

#figure(
  r-type-table("0000000", "000", "0110011", [ADD]),
  caption: [`add` 指令格式],
) <tbl:add_rtype>

`add` 指令的功能描述位于 `2.4.2. Integer Register-Register Operations` 中。

#quote-block[
  #figure(
    image("assets/f6-v2407/7_add.svg"),
  )

  ADD performs the addition of _rs1_ and _rs2_. ... Overflows are ignored and the low XLEN bits of results are written to the destination _rd_.
]

ADD 指令将寄存器 `rs1` 和 `rs2` 中的值相加。算术溢出会被忽略，结果仅保留低 XLEN 位，并写入目的寄存器 `rd`。

`lui` 采用 U 型指令格式，其 `opcode` 为 `0110111`，编码如@tbl:lui_utype 所示。

#figure(
  u-type-table("0110111", [LUI]),
  caption: [`lui` 指令格式],
) <tbl:lui_utype>

`lui` 指令的功能描述位于 `2.4.1. Integer Register-Immediate Instructions` 中。

#quote-block[
  #figure(
    image("assets/f6-v2407/7_lui.svg"),
  )

  LUI (load upper immediate) is used to build 32-bit constants and uses the U-type format. LUI places the 32-bit U-immediate value into the destination register _rd_, filling in the lowest 12 bits with zeros.
]

LUI（加载高位立即数，Load Upper Immediate）用于构建 32 位常数，采用 U 型指令格式。`lui` 指令将 32 位 U 型立即数写入目的寄存器 `rd`，其中低 12 位填充为 0，高 20 位由指令中的立即数字段提供。

`add` 和 `addi` 都执行 32 位加法，区别仅在于第二个操作数的来源；`lui` 则不需要执行加法，而是将 U 型立即数直接写入目的寄存器。由此可以确定，原有加法器仍可复用，只需要增加操作数与写回数据的选择逻辑。

因此，保留 IFU、GPR 和 PCU 的基本结构，重点修改 IDU、EXU 和 WBU，并在主电路中接入 GPR 的第二个读取端口。

*2. 修改 IDU 指令译码单元*

IDU 需要在原有 `addi`、`jalr` 译码的基础上识别 R 型 `add` 和 U 型 `lui`，并提供相应的寄存器地址和立即数。由于 EXU 和 WBU 都依赖指令类型信号，应当首先完善译码电路。

对于 `add`，除 `opcode = 0x33` 外，还必须满足 `funct3 = 000` 和 `funct7 = 0000000`，以区别其他 R 型运算。使用 Comparator 分别判断各字段，并通过与门生成 `is_add`。对于 `lui`，通过判断 `opcode = 0x37` 生成 `is_lui`。

`add` 是 R 型指令，需要读取第二个源寄存器。因此，使用 Splitter 从 `inst[24:20]` 提取 5 位的 `rs2`，并将其作为 IDU 的新输出。至此，`rd`、`rs1`、`rs2` 均按照 RISC-V 指令格式保留 5 位编码。

`lui` 的不同之处在于它使用 U 型立即数：指令的 `inst[31:12]` 放在结果的高 20 位，低 12 位补 0。使用 Splitter 拼接后得到：

$
  "imm"_U = "inst"[31:12] << 12
$

最后，在 IDU 原有的 I 型立即数通路上增加多路选择器，由 `is_lui` 决定输出 I 型立即数还是 U 型立即数。这样，`addi` 和 `jalr` 所使用的符号扩展逻辑可以继续保留。

#figure(
  image("assets/f6-v2407/7_IDU.svg"),
  caption: [增加 `add`、`lui` 译码及 U 型立即数生成后的 IDU],
) <fig:IDU_add_lui>

*3. 修改 EXU 执行单元*

原来的 EXU 始终计算 `rs1_data + imm`，能够满足 `addi` 和 `jalr`。而 `add` 所需的运算是 `rs1_data + rs2_data`，差别仅在第二个操作数。

由于两条指令使用相同的加法运算，没有必要增加第二个加法器。在原加法器的第二个输入前放置一个 32 位二选一 Multiplexer，D0 连接 IDU 的 `imm`，D1 连接 GPR 的 `rdata2`，选择端连接 `is_add`。

这样执行 `add` 时，加法器读取两个寄存器；执行 `addi` 或 `jalr` 时，仍然读取寄存器和立即数。`jalr_target = add_result & 0xfffffffe` 的计算部分也不需要改动。

#figure(
  image("assets/f6-v2407/7_EXU.svg"),
  caption: [通过操作数选择器复用加法器的 EXU],
) <fig:EXU_add_lui>

*4. 修改 WBU 写回单元*

WBU 的任务是为不同指令选择正确的寄存器写回数据。新增指令后，数据来源分为三类：`add`、`addi` 使用加法结果，`jalr` 使用 `PC + 4`，`lui` 使用 U 型立即数。

因此，将 WBU 原来的二选一 Multiplexer 改为四选一，接入 `add_result`、`pc4` 和 `imm`，再根据 `is_jalr`、`is_lui` 选择正确的写回数据。由于这几个指令类型不会同时有效，它们可以直接用于组合选择信号。

同时，寄存器写使能需要覆盖四条指令：

$
  "wen" = "is_add" or "is_addi" or "is_jalr" or "is_lui"
$

写入 `x0` 时仍由 GPR 自身保证其值恒为 0。

#figure(
  image("assets/f6-v2407/7_WBU.svg"),
  caption: [扩展了数据来源与写使能逻辑的 WBU],
) <fig:WBU_add_lui>

*5. 更新 IFU 并编写测试程序*

`add` 和 `lui` 均按照 `PC + 4` 顺序执行，因此不需要修改 PCU。为了同时检查新增指令和原有指令的协同执行，将以下程序写入 IFU 的 ROM：

```text
0:  12345537   lui  a0,0x12345
4:  000015b7   lui  a1,0x1
8:  00b50633   add  a2,a0,a1
c:  00700693   addi a3,zero,7
10: 00d60733   add  a4,a2,a3
14: 01400067   jalr zero,20(zero)
```

前两条 `lui` 分别生成 `0x12345000` 和 `0x00001000`；第一条 `add` 应得到 `a2 = 0x12346000`。随后通过 `addi` 得到 `a3 = 7`，再执行第二条 `add`，最终应有 `a4 = 0x12346007`。最后一条 `jalr` 跳转到自身，便于观察稳定的最终状态。

#figure(
  image("assets/f6-v2407/7_IFU.svg"),
  caption: [写入 `add`、`lui` 测试指令的 IFU],
) <fig:IFU_add_lui>

*6. 搭建完整的处理器*

各模块修改完成后，主要新增两条数据通路：`IDU.rs2 → GPR.raddr2 → GPR.rdata2 → EXU.rs2_data`，以及 `IDU.imm → WBU.imm`。控制方面，将 `is_add` 分别送到 EXU 和 WBU，将 `is_lui` 送到 WBU。

其余连线沿用上一题的设计：IFU 负责取指，PCU 仍然依据 `is_jalr` 选择下一条 PC；寄存器堆和 PC 使用相同的时钟。通过这样的修改，处理器已经可以在同一条数据通路上执行四种指令。

#figure(
  image("assets/f6-v2407/7_minirv.svg"),
  caption: [支持 `addi`、`jalr`、`add` 和 `lui` 的 minirv],
) <fig:minirv_add_lui>

*7. 验证*

将测试程序放入 ROM，使用 Timing Diagram 观察 PC 和相关寄存器，如@fig:minirv_add_lui_result 所示。

#figure(
  image("assets/f6-v2407/7_result.png"),
  caption: [`add` 与 `lui` 测试程序的运行波形],
) <fig:minirv_add_lui_result>


== RTFM(5)

#question[
  查阅RISC-V手册, 找到 `lw` , `lbu` , `sw` 和 `sb` 这4条指令的编码和相应的功能描述. 手册中还介绍了 `EEI` 和不对齐访存的相关内容, 目前暂不使用, 因此你可以忽略这些内容.
]

`lw`、`lbu`、`sw` 和 `sb` 的编码及功能描述位于 RISC-V 手册的 `2.6. Load and Store Instructions` 中。其中，`lw` 和 `lbu` 采用 I 型编码，`opcode` 均为 `0000011`，`funct3` 分别为 `010` 和 `100`；`sw` 和 `sb` 采用 S 型编码，`opcode` 均为 `0100011`，`funct3` 分别为 `010` 和 `000`。四条指令的编码如下：

#figure(
  i-type-table("0000011", "010", [LW], [`offset[11:0]`]),
  caption: [`lw` 指令格式],
) <tbl:lw>

#figure(
  i-type-table("0000011", "100", [LBU], [`offset[11:0]`]),
  caption: [`lbu` 指令格式],
) <tbl:lbu>

#figure(
  s-type-table("0100011", "010", [SW]),
  caption: [`sw` 指令格式],
) <tbl:sw>

#figure(
  s-type-table("0100011", "000", [SB]),
  caption: [`sb` 指令格式],
) <tbl:sb>

这四条指令的功能表述位于 `2.6. Load and Store Instructions` 中。

#quote-block[
  #figure(
    image("assets/f6-v2407/8_load.svg"),
  )

  #figure(
    image("assets/f6-v2407/8_store.svg"),
  )

  Load and store instructions transfer a value between the registers and memory. Loads are encoded in the I-type format and stores are S-type. The effective address is obtained by adding register _rs1_ to the sign-extended 12-bit offset. Loads copy a value from memory to register _rd_. Stores copy the value in register _rs2_ to memory.

  The LW instruction loads a 32-bit value from memory into _rd_. LH loads a 16-bit value from memory, then sign-extends to 32-bits before storing in _rd_. LHU loads a 16-bit value from memory but then zero extends to 32-bits before storing in _rd_. LB and LBU are defined analogously for 8-bit values. The SW, SH, and SB instructions store 32-bit, 16-bit, and 8-bit values from the low bits of register _rs2_ to memory.
]

加载和存储指令负责在寄存器与内存之间传输数据。加载指令采用 I 型编码，存储指令采用 S 型编码。有效地址由寄存器 _rs1_ 中的值与经过符号扩展的 12 位偏移量相加得到。加载指令将内存中的数据复制到目的寄存器 _rd_，而存储指令则将源寄存器 _rs2_ 中的数据写入内存。

LW 指令从内存中读取一个 32 位的字，并将其写入 _rd_。LH 从内存中读取一个 16 位的半字，将其符号扩展为 32 位后写入 _rd_；LHU 同样读取 16 位数据，但进行零扩展。LB 和 LBU 对 8 位数据的处理方式与 LH 和 LHU 类似，分别进行符号扩展和零扩展。SW、SH 和 SB 则分别将寄存器 _rs2_ 的低 32 位、低 16 位和低 8 位写入内存。

== 实现完整的minirv处理器(2)

#question[
  实现 `lw` 和 `sw` 指令, 然后编写一些简单的指令序列放置到ROM中, 来初步检查你的实现是否正确. 特别地, 你可以用鼠标右键点击RAM组件, 然后通过 `Edit Contents` 在RAM中放置一些数据, 来帮助你测试访存指令的行为.
]

在支持 `add`、`addi`、`jalr` 和 `lui` 的基础上，本阶段需要实现 32 位的内存读取与写入。`lw` 和 `sw` 都通过 `R[rs1] + sext(imm)` 计算有效地址；区别在于 `lw` 将内存数据写回 GPR，而 `sw` 将 GPR 中的数据写入内存。

由于现有 EXU 已经能够完成寄存器与立即数的加法，访存地址可直接复用 `add_result`。因此，只需扩展 IDU 和 WBU，并增加专门负责内存读写的 LSU（Load/Store Unit）。

*1. 修改 IDU 指令译码单元*

`lw` 的编码条件为 `opcode = 0x03`、`funct3 = 010`，`sw` 为 `opcode = 0x23`、`funct3 = 010`。在原有译码电路中增加相应的 Comparator 和与门，得到 `is_lw`、`is_sw`。

两条指令都通过 `R[rs1] + sext(imm)` 计算地址，但立即数格式不同：`lw` 使用 I 型立即数，`sw` 使用 S 型立即数。S 型指令的立即数分布在两个不连续的字段中，需要将 `inst[31:25]` 作为高 7 位、`inst[11:7]` 作为低 5 位拼接，再符号扩展到 32 位：

$
  "imm"_S = "sext"("inst"[31:25] ++ "inst"[11:7])
$

因此，在原来的立即数生成电路中增加 S 型分支，并通过多路选择器区分 I 型、S 型和 U 型立即数。需要注意，`sw` 的 `inst[11:7]` 属于立即数字段，不能将其作为目的寄存器编号使用。

#figure(
  image("assets/f6-v2407/9_IDU.svg"),
  caption: [增加 `lw`、`sw` 译码与 S 型立即数的 IDU],
) <fig:IDU_lw_sw>

*2. 搭建 LSU 访存单元*

新建 LSU 子电路，放置 Logisim 的 RAM，数据位宽设为 32，使用字节使能、独立读写数据总线、上升沿写入以及异步读取。现阶段先采用 `256 × 32` 位 RAM，足够运行这组小规模测试程序。

RISC-V 的访存地址以字节为单位，而当前 RAM 的每一个地址代表一个 32 位字，也就是 4 字节。因此在这个电路中，通过 Splitter 提取 `addr[9:2]` 作为 RAM 的 8 位字地址。对应关系是：CPU 字节地址 `0、4、8` 分别访问 RAM 字地址 `0、1、2`。

考虑到 `lw` 读取不会改变内存状态，RAM 的 `OE` 始终置为有效；`sw` 则需要在时钟上升沿写入，因此将 `is_sw` 与 `not rst` 相与作为写使能。此时写入完整的 32 位字，`BE0` 至 `BE3` 全部置为 1。

最后，LSU 用 `addr` 接收 EXU 计算出的有效地址，`wdata` 接收 GPR 的第二个读数据，`rdata` 输出 RAM 的读取结果。

#figure(
  image("assets/f6-v2407/9_LSU.svg"),
  caption: [支持 32 位加载与存储的 LSU],
) <fig:LSU_lw_sw>

*3. 修改 WBU 写回单元*

`sw` 不需要写回寄存器，`lw` 则需要把 RAM 读出的数据写入 `rd`。因此，在 WBU 原有的写回选择器上接入 `mem_rdata`，并在执行 `lw` 时选择这一数据来源。

寄存器写使能同时加入 `is_lw`：

$
  "wen" = "is_add" or "is_addi" or "is_jalr" or "is_lui" or "is_lw"
$

`sw` 不进入这个表达式，因为它改变的是 RAM，而不是 GPR。

#figure(
  image("assets/f6-v2407/9_WBU.svg"),
  caption: [增加访存数据写回通路的 WBU],
) <fig:WBU_lw_sw>

*4. 修改 IFU 中的测试程序*

测试时需要同时验证读写数据、不同地址的区分以及已有指令是否正常。为了使结果不受 RAM 初始内容影响，程序先利用 `lui` 和 `addi` 构造确定的 32 位常数，再通过 `sw` 写入 RAM，随后执行 `lw` 读取。

```text
0:  12345537   lui  a0,0x12345
4:  67850513   addi a0,a0,0x678
8:  00a02223   sw   a0,4(zero)
c:  00402583   lw   a1,4(zero)
10: 00b50633   add  a2,a0,a1
14: 00c02423   sw   a2,8(zero)
18: 00802683   lw   a3,8(zero)
1c: 01c00067   jalr zero,28(zero)
```

程序先在 `a0` 中构造 `0x12345678`，把它写到字节地址 4，再使用 `lw` 读入 `a1`。如果第一次读写正确，就有 `a1 = a0`。接下来使用 `add` 得到 `0x2468acf0`，将它写到地址 8，再读回 `a3`。这种先写后读的安排，也能顺便验证两个不同的 RAM 字地址是否被正确区分。

将这八条机器码依次放入 IFU，使用 `PC[4:2]` 作为 ROM 多路选择器的选择信号。

#figure(
  image("assets/f6-v2407/9_IFU.svg"),
  caption: [用于验证 `lw` 和 `sw` 的 IFU 测试程序],
) <fig:IFU_lw_sw>

*5. 搭建完整的处理器*

在主电路中加入 LSU，连接 `EXU.add_result → LSU.addr`、`GPR.rdata2 → LSU.wdata`、`LSU.rdata → WBU.mem_rdata`，再将 IDU 的 `is_sw` 送往 LSU，将 `is_lw` 送往 WBU。所有有状态的部件仍使用同一时钟。

因为访存地址也是 `rs1 + imm`，原来的 EXU 不用增加专门的地址加法器；`lw` 和 `sw` 也不改变控制流，PCU 保持不变。主电路继续使用 Tunnel 将数据与控制信号分开布线，减少交叉连线。

#figure(
  image("assets/f6-v2407/9_minirv.svg"),
  caption: [加入 LSU 后的 minirv 处理器],
) <fig:minirv_lw_sw>

*6. 验证*

运行程序后，在 Timing Diagram 中观察到 PC 依次执行地址 `0、4、8、12、16、20、24、28`，最终停留在 28。`is_sw` 和 `is_lw` 也分别在对应的存储、加载指令期间有效。

#figure(
  image("assets/f6-v2407/9_result.png"),
  caption: [`lw`、`sw` 测试的 PC 与寄存器波形],
) <fig:minirv_lw_sw_result>

寄存器的最终结果为 `a0 = a1 = 0x12345678`，`a2 = a3 = 0x2468acf0`。仅检查寄存器还不足以直接观察 RAM 的实际状态，因此进一步通过 `Edit Contents` 查看内存，确认字地址 1 和 2 分别保存了 `0x12345678` 和 `0x2468acf0`。

#figure(
  image("assets/f6-v2407/9_RAM.png"),
  caption: [执行两次 `sw` 后的 RAM 内容],
) <fig:minirv_lw_sw_RAM>

== 实现完整的minirv处理器(3)

#question[
  实现 `lbu` 指令, 并通过一些指令序列来初步检查你的实现是否正确.

  Hint: 你可以先在RAM中放置一个4字节的数据 `0x12345678` , 并通过 `lw` 指令读出它(假设数据位于内存地址 `a` ), 确认读出结果为 `0x12345678`. 然后通过若干条lbu指令分别从内存地址 `a`, `a+1`, `a+2`, `a+3` 中读出数据, 我们预期这些 `lbu` 指令分别读出 `0x78` (对应地址 `a`), `0x56`, `0x34`, `0x12`(对应地址 `a+3` ).
]

在实现 `lw`、`sw` 后，本阶段需要支持无符号字节加载 `lbu`。`lbu` 与 `lw` 采用相同的有效地址计算方式，但只读取指定地址的一个字节，并将该字节零扩展为 32 位写入 GPR。

由于 RAM 仍以 32 位字为读取单位，实现 `lbu` 的关键不是修改存储器本身，而是在原有读数据通路上增加字节选择和零扩展逻辑。该功能可以直接使用已有的 Splitter、Multiplexer 和 Bit Extender 完成。

*1. 修改 IDU 指令译码单元*

`lw` 和 `lbu` 的 `opcode` 都是 `0x03`，但 `funct3` 分别为 `010` 和 `100`。沿用原有比较器，增加 `is_lbu` 的判断，并保留 `is_lw`，让两条加载指令都能使用 I 型立即数。

#figure(
  image("assets/f6-v2407/10_IDU.svg"),
  caption: [能够识别 `lbu` 的 IDU],
) <fig:IDU_lbu>

*2. 修改 LSU 访存单元*

当前 RAM 每次依然读取一个 32 位字。为了确定需要使用其中哪个字节，先使用 Splitter 将读数据分成 `rdata[7:0]`、`rdata[15:8]`、`rdata[23:16]` 和 `rdata[31:24]` 四组 8 位信号，分别送入一个 8 位四选一 Multiplexer。

用访存地址的最低两位 `addr[1:0]` 作为选择信号：`00` 选择最低字节，`01` 选择次低字节，`10` 选择次高字节，`11` 选择最高字节。RAM 本身的字地址仍然由 `addr[9:2]` 决定，两组地址位负责的是不同的事情。

随后，使用 Bit Extender 将选中的 8 位数据零扩展到 32 位。最后在 LSU 的 `rdata` 输出前增加一个 32 位二选一 Multiplexer，以 `is_lbu` 选择完整的 RAM 读数据或零扩展后的字节数据。这样原来的 `lw` 不受影响，`lbu` 也能够共用 LSU 的对外读数据接口。

#figure(
  image("assets/f6-v2407/10_LSU.svg"),
  caption: [增加字节选择与零扩展电路的 LSU],
) <fig:LSU_lbu>

*3. 修改 WBU 写回单元*

`lbu` 和 `lw` 的写回目标都是 `rd`，因此不需要新增一条独立的写回数据线。只需让 WBU 在执行 `lbu` 时，也选择来自 LSU 的 `mem_rdata`，并使能 GPR 写入。原来的运算结果、`lui` 立即数和 `jalr` 返回地址通路均保持不变。

#figure(
  image("assets/f6-v2407/10_WBU.svg"),
  caption: [同时支持 `lw` 和 `lbu` 写回的 WBU],
) <fig:WBU_lbu>

*4. 修改 IFU 中的测试程序*

为了验证四个字节位置是否能够正确选择，测试数据采用题目给出的 `0x12345678`。程序先通过 `sw` 将其写入字节地址 4，再依次从地址 4、5、6、7 执行 `lbu`，使四次读取分别对应同一存储字的四个字节。写入操作安排在读取之前，因此无需依赖 RAM 的初始状态。

```text
0:  12345537   lui  a0,0x12345
4:  67850513   addi a0,a0,0x678
8:  00a02223   sw   a0,4(zero)
c:  00404583   lbu  a1,4(zero)
10: 00504603   lbu  a2,5(zero)
14: 00604683   lbu  a3,6(zero)
18: 00704703   lbu  a4,7(zero)
1c: 01c00067   jalr zero,28(zero)
```

RISC-V 使用小端存储方式，因此 `0x12345678` 在连续字节地址 4 至 7 上依次表示为 `78、56、34、12`。四次 `lbu` 的预期结果分别是 `0x00000078`、`0x00000056`、`0x00000034` 和 `0x00000012`。

将八条指令放入 IFU，继续使用 `PC[4:2]` 选择指令。

#figure(
  image("assets/f6-v2407/10_IFU.svg"),
  caption: [按四个字节位置验证 `lbu` 的测试程序],
) <fig:IFU_lbu>

*5. 搭建完整的处理器*

在 IDU、LSU 和 WBU 之间接入新增的 `is_lbu` 控制信号。GPR 的读写接口以及 EXU 的访存地址计算保持不变，LSU 的 `rdata` 继续连接 WBU 的 `mem_rdata`。

#figure(
  image("assets/f6-v2407/10_minirv.svg"),
  caption: [增加 `lbu` 指令后的 minirv],
) <fig:minirv_lbu>

*6. 验证*

从 Timing Diagram 中可以看到，PC 最终停在 `0x1c`，`is_lbu` 在连续四条字节加载指令期间有效。

#figure(
  image("assets/f6-v2407/10_result.png"),
  caption: [`lbu` 的译码与寄存器运行波形],
) <fig:minirv_lbu_result>

== 实现完整的minirv处理器(4)

#question[
  实现 `sb` 指令, 并通过一些指令序列来初步检查你的实现是否正确.

  Hint: 你可以先在RAM中放置一个4字节的数据 `0x12345678` , 并通过 `lw` 指令读出它(假设数据位于内存地址 `a` ), 确认读出结果为 `0x12345678`. 然后通过若干条 `sb` 指令分别往内存地址 `a+3`, `a+2`, `a+1`, `a+0` 中写入 `0x90` (对应地址 `a+3`), `0xab`, `0xcd`, `0xef` (对应地址 `a`); 写入之前, 可以通过 `addi` 指令配合零号寄存器, 来向目的寄存器写入一个立即数, 从而实现 sISA 中的 `li` 指令的效果. 最后再次通过 `lw` 指令读出新数据, 我们预期读出结果为 `0x90abcdef`.
]

本阶段需要增加字节存储指令 `sb`。`sw` 写入完整的 32 位字，而 `sb` 仅将 `rs2` 的低 8 位写入指定字节地址，同一存储字中的其余三个字节必须保持不变。

现有 RAM 已经提供 `BE0`～`BE3` 四个字节写使能，因此不需要增加新的存储器。实现的关键在于根据 `addr[1:0]` 选择目标字节，并将 `rs2[7:0]` 放置到与字节写使能相对应的数据位置。

*1. 修改 IDU 指令译码单元*

`sb` 与 `sw` 的 `opcode` 均为 `0x23`，但 `funct3` 分别为 `000` 和 `010`。增加比较器和与门，得到 `is_sb` 信号，同时让 `sb` 和 `sw` 共用已经完成的 S 型立即数生成电路。

因此，EXU 依然根据 `R[rs1] + sext(imm_S)` 计算目标地址，而 GPR 的第二个读端口提供需要写入的数据。

#figure(
  image("assets/f6-v2407/11_IDU.svg"),
  caption: [新增 `sb` 译码并复用 S 型立即数的 IDU],
) <fig:IDU_sb>

*2. 修改 LSU 的字节写使能*

对于 32 位 RAM，一个存储字包含四个字节。使用 Decoder 对 `addr[1:0]` 译码，可以得到恰好对应一个字节的写使能：`00` 对应 `BE0 = 1`，`01` 对应 `BE1 = 1`，`10` 对应 `BE2 = 1`，`11` 对应 `BE3 = 1`。

再使用选择逻辑区分 `sw` 与 `sb`：执行 `sw` 时令 `BE3～BE0 = 1111`；执行 `sb` 时，四个字节使能中只有目标位置为 1。RAM 的实际写使能则由 store 指令类型和复位信号控制，使其他指令不会意外修改存储器。

*3. 修改 LSU 的写数据通路*

仅有字节使能还不够。例如执行 `sb a0,7(zero)`，若 `a0 = 0x00000090`，RAM 的 `BE3` 会使能最高字节，但原始写数据的高 8 位为 `00`，直接写入就会得到错误结果。

此处需要同时保证两个条件：一是 `BE0`～`BE3` 与写数据总线的字节位序对应；二是被使能的字节位置能够取得源寄存器的低 8 位。若只完成字节使能，而不调整写数据，高字节位置仍可能被错误写入 0。

为简化写数据选择，使用 Splitter 提取 `wdata[7:0]`，并将其复制到四个字节位置，组成形如 `0x90909090` 的 32 位数据。随后增加一个二选一 Multiplexer：执行 `sw` 时选择原始 `wdata`，执行 `sb` 时选择复制后的数据。这样，无论哪一个 `BE` 引脚有效，被选中的字节都能取得源寄存器的低 8 位。

这一修改没有改变 RAM 读数据及 `lbu` 的选择通路，因此前面实现的加载指令可以继续使用。

#figure(
  image("assets/f6-v2407/11_LSU.svg"),
  caption: [同时支持完整字写入与单字节写入的 LSU],
) <fig:LSU_sb>

*4. 修改 IFU 中的测试程序*

`sb` 和 `sw` 都不写回 GPR，因此 WBU 只需要保留原有逻辑，不必增加新的写回数据来源。

#figure(
  image("assets/f6-v2407/11_WBU.svg"),
  caption: [保持原有写回通路的 WBU],
) <fig:WBU_sb>

测试需要同时检查四个字节写使能及修改前后的完整数据。按照题目的要求，程序先通过 `sw` 写入 `0x12345678`，使用 `lw` 保存原值，再依次修改高地址到低地址的四个字节，最后再次执行 `lw`。将初始化过程放在程序中，可以排除 RAM 初始状态对结果的影响。

```text
0:  12345537   lui  a0,0x12345
4:  67850513   addi a0,a0,0x678
8:  00a02223   sw   a0,4(zero)
c:  00402583   lw   a1,4(zero)
10: 09000513   addi a0,zero,0x90
14: 00a003a3   sb   a0,7(zero)
18: 0ab00513   addi a0,zero,0xab
1c: 00a00323   sb   a0,6(zero)
20: 0cd00513   addi a0,zero,0xcd
24: 00a002a3   sb   a0,5(zero)
28: 0ef00513   addi a0,zero,0xef
2c: 00a00223   sb   a0,4(zero)
30: 00402603   lw   a2,4(zero)
34: 03400067   jalr zero,52(zero)
```

程序先通过 `sw` 得到 `0x12345678`，并将原值保存至 `a1`。后续四次写入依次把存储字变为 `0x90345678`、`0x90ab5678`、`0x90abcd78` 和 `0x90abcdef`。此时由最后一条 `lw` 把完整结果读入 `a2`，就能一次检查四个字节写使能是否都正确工作。

这组程序有 14 条指令，因此 IFU 改用 16 选 1 Multiplexer，选择信号为 `PC[5:2]`。

#figure(
  image("assets/f6-v2407/11_IFU.svg"),
  caption: [自动初始化并验证四次 `sb` 的测试程序],
) <fig:IFU_sb>

*5. 搭建完整的处理器*

在主电路中，将 IDU 输出的 `is_sb` 送入 LSU，用来控制字节写使能和写数据选择。LSU 依旧从 EXU 获取有效地址，从 GPR 的 `rdata2` 获取原始写数据；其余模块沿用已有连线。

#figure(
  image("assets/f6-v2407/11_minirv.svg"),
  caption: [补充 `sb` 后支持八条指令的 minirv],
) <fig:minirv_sb>

*6. 验证*

Timing Diagram 中，PC 依次执行测试程序，最终停在 `0x34`；`is_sb` 在四次字节写入时有效。执行结束后，`a0 = 0x000000ef`、`a1 = 0x12345678`、`a2 = 0x90abcdef`。

#figure(
  image("assets/f6-v2407/11_result.png"),
  caption: [`sb` 的控制信号与寄存器运行波形],
) <fig:minirv_sb_result>

再打开 RAM 的 `Edit Contents`，可以看到字地址 1 最终存储的是 `0x90abcdef`。

#figure(
  image("assets/f6-v2407/11_RAM.png"),
  caption: [四次字节写入后的 RAM 内容],
) <fig:minirv_sb_RAM>

== 在minirv处理器上执行C程序

#question[
  分别加载并运行 `mem.hex` 和 `sum.hex` . 运行指定时间后, 检查处理器的状态, 若PC位于 `halt` 函数附近, 且 `a0` 寄存器为 `0`, 则说明程序运行正确. 两个程序的预期运行时间如下:

  - `mem.hex` - 6000周期
  - `sum.hex` - 6000周期

  如果你发现运行指定时间后, PC位于其他位置, 或 `a0` 寄存器不为 `0`, 则说明程序运行错误. 但由于这个过程中已经运行了上千条指令, 很难发现是哪一条指令执行出错, 因此我们还是推荐你做好上一道必做题的验证工作, 通过一些简单的指令序列来检查你的处理器实现是否正确.
]

在完成八条指令的实现与独立测试后，需要进一步检查处理器能否执行规模更大的程序。本阶段分别运行由 C 程序编译得到的 `mem.hex` 和 `sum.hex`，以验证较长指令序列中的函数调用、内存访问和寄存器写回是否能够协调工作。

与前面逐条判断结果的小规模测试不同，这两项测试以程序结束时的 PC 位置和 `a0` 寄存器数值作为检查依据。为此，需要先调整程序存储器和数据存储器的容量。

*1. 修改 IFU 程序存储器*

原来通过 Constant 和 Multiplexer 构造的 ROM 只适合保存少量测试指令，难以容纳编译生成的完整程序。因此，将 IFU 的指令存储部分替换为 Logisim 的 ROM 组件，数据位宽保持 32 位。

这里需要格外注意地址单位：RISC-V 的 PC 是字节地址，而 ROM 的每个地址代表一个 32 位字，所以 ROM 的地址输入必须跳过 PC 的最低两位。在这一版电路中，ROM 地址宽度设为 24 位，使用 `PC[25:2]` 作为地址。

#figure(
  image("assets/f6-v2407/12_IFU.svg"),
  caption: [改用 ROM 组件保存机器码的 IFU],
) <fig:IFU_c_program>

*2. 扩展 LSU 数据存储器*

C 程序会使用栈，也可能读取静态数据，因此仅仅扩大 ROM 不够。上一阶段 LSU 中的 RAM 只有 8 位字地址，容量为 1 KiB，无法直接满足更大程序的访存需求。

这次将 RAM 的地址位宽扩大为 24 位、数据位宽保持为 32 位，使用 `addr[25:2]` 作为存储字地址。图中的 RAM 已经显示为 `16M × 32`，与 IFU 的 ROM 地址组织方式一致。这样既扩大了可访问的数据和栈空间，也避免了只截取低地址位而造成不同访存地址重叠的问题。`lw`、`lbu`、`sw` 和 `sb` 的读写数据通路本身仍然保持不变。

#figure(
  image("assets/f6-v2407/12_LSU.svg"),
  caption: [为运行较大程序调整存储器配置的 LSU],
) <fig:LSU_c_program>

*3. 加载测试程序*

两份测试程序需要分别运行，不能混合加载。首先将 `mem.hex` 加载到 IFU 的 ROM，并将对应的初始化镜像加载到 LSU 的 RAM，复位后执行测试；随后用 `sum.hex` 分别替换 ROM 和 RAM 的镜像，再次复位并运行。这样可以避免前一个程序对 RAM 的修改影响后一项测试。

在 Logisim 中，通过 ROM、RAM 的 `Edit Contents → Open` 导入对应的 `.hex` 文件。两份程序加载后的 ROM 内容分别如图所示。

#figure(
  image("assets/f6-v2407/12_mem_ROM.png"),
  caption: [加载 `mem.hex` 后的 ROM 内容],
) <fig:mem_rom>

#figure(
  image("assets/f6-v2407/12_sum_ROM.png"),
  caption: [加载 `sum.hex` 后的 ROM 内容],
) <fig:sum_rom>

*4. 验证程序执行结果*

按照题目给出的预期运行时间，两份程序均在运行约 6000 个周期后检查状态。完整通过的条件应同时满足：PC 已进入 `halt` 函数附近，且 `a0`（`x10`）为 0。仅凭寄存器复位后的初始值为 0，无法证明程序执行正确。

当前保存的寄存器截图中，两份程序的 `x10` 均为 `0x00000000`：

#figure(
  image("assets/f6-v2407/12_mem_GPR.png"),
  caption: [`mem.hex` 测试时的 GPR 状态],
) <fig:mem_gpr>

#figure(
  image("assets/f6-v2407/12_sum_GPR.png"),
  caption: [`sum.hex` 测试时的 GPR 状态],
) <fig:sum_gpr>

= 为minirv处理器添加图形显示功能

== 为minirv处理器添加图形显示功能

#question[
  在处理器的数据通路上添加 `RGB Video` 组件. 我们约定, 屏幕像素对应的存储区域是 `[0x20000000, 0x20040000)` .

  添加组件后, 加载并运行 `vga.hex` 程序. 这个程序的预期运行时间是628000周期, 你可能需要等待1~2分钟. 如果你的实现正确, 你将看到程序运行结束时, `RGB Video` 组件中显示"一生一芯"logo.

  我们在2025年11月14日将讲义中的Logisim版本更新到4.0.0, 可以大幅提升仿真效率. 在Logisim 3.8.0中, `vga.hex` 程序需要运行1~2小时, 因此建议你采用新版本的Logisim.
]

在完成寄存器运算、内存访问和程序执行功能后，进一步为 minirv 增加图形输出设备，使处理器能够通过运行 `vga.hex` 在屏幕中显示图像。

这一功能不需要扩展指令集。由于 RISC-V 可以使用内存映射 I/O（Memory-mapped I/O）访问外设，只需为 RGB Video 分配一段地址空间，并根据访存地址决定将 `sw` 的写入操作送往普通 RAM 还是显示设备。实现的重点由此转变为地址译码、像素坐标生成及写使能控制。

*1. 配置 RGB Video 组件*

在主电路中添加 `Input/Output → RGB Video`，将 Cursor 设为 `No Cursor`、Reset Behavior 设为 `Asynchronous`、Color Model 设为 `888 RGB (24 bit)`，宽度和高度都设为 256。

按照题目约定，屏幕映射范围是 `[0x20000000, 0x20040000)`。每个像素占用 4 字节地址空间，因此 `256 × 256` 个像素一共占 `256 × 256 × 4 = 262144` 字节，恰好是 `0x40000`。

屏幕只需要 24 位颜色数据，因而使用源寄存器 `rdata2[23:0]` 作为 RGB 数据；时钟与复位则连接到处理器原有的 `clk` 和 `rst`。

*2. 搭建 MEM_VGA_Adaptor 地址适配模块*

为使主电路中的数据与控制线路更加清晰，新建 `MEM_VGA_Adaptor` 子模块，统一完成屏幕地址范围判断、X/Y 坐标生成及 RAM/VGA 选择信号的输出。

首先比较访存地址是否处于 `[0x20000000, 0x20040000)`。在这一区间内时，访存目标是屏幕；否则默认访问 RAM。由于低 18 位正好覆盖整个屏幕范围，可以直接从地址位中取出坐标：

- `addr[9:2]` 表示 X 坐标；
- `addr[17:10]` 表示 Y 坐标。

例如，`0x20000000` 对应屏幕的 `(0,0)`，而 `0x20000408` 对应 `(2,1)`。这样不需要另外用除法器计算行号与列号。

根据题目的简化约定，屏幕只接受 `sw` 写入，因此屏幕写使能需要同时满足：指令为 `sw`、地址属于屏幕范围、处理器不处于复位状态。

$
  "WE"_"VGA" = "is_sw" and "addr_in_vga_range" and not "rst"
$

此外，还要向 LSU 提供内存区域选择信号 `is_mem`，让普通存储器能够区分当前操作是否应该由 RAM 处理。

#figure(
  image("assets/f6-v2407/13_MEM_VGA_Adaptor.svg"),
  caption: [将访存地址转换为 RAM/VGA 选择与像素坐标的适配模块],
) <fig:MEM_VGA_Adaptor>

*3. 修改 LSU 写使能逻辑*

虽然 RGB Video 的写入已经由 `sw` 和地址范围控制，但如果不修改原来 LSU 的写使能，同一条写屏幕指令仍可能错误地修改 RAM。

因此，在 LSU 原来的 store 写使能逻辑中增加 `is_mem` 判断：

$
  "WE"_"RAM" = ("is_sw" or "is_sb") and "is_mem" and not "rst"
$

只有当前目标属于普通内存时，`sw` 或 `sb` 才能写入 RAM。字节使能及读数据部分继续使用前面实现的电路，原有访存指令不需要重做。

#figure(
  image("assets/f6-v2407/13_LSU.svg"),
  caption: [增加内存映射访问保护的 LSU],
) <fig:LSU_vga>

*4. 加载 vga.hex 程序*

`vga.hex` 包含机器指令以及程序运行时需要的初始化数据。IFU 继续使用 Logisim 的 ROM 组件取指，并将同一份程序镜像加载到 LSU 的 RAM，以供程序访问查找表和图像数据。

当前截图中的 ROM 使用 32 位数据宽度、24 位字地址，取指地址由 `PC[25:2]` 提供；RAM 则使用与地址宽度匹配的字地址位段。无论选择多大的地址空间，都要保证 ROM 和 RAM 的地址转换与实际配置一致，否则 PC 每增加 4 字节时就可能取错下一条指令。

#figure(
  image("assets/f6-v2407/13_IFU.svg"),
  caption: [通过 ROM 加载 `vga.hex` 的 IFU],
) <fig:IFU_vga>

*5. 搭建完整的处理器*

回到 minirv 主电路，将 EXU 的 `add_result` 和 GPR 的 `rdata2` 连接到 `MEM_VGA_Adaptor`。适配模块输出的地址、写数据和 `is_mem` 送往 LSU，坐标、颜色数据和屏幕写使能送往 RGB Video。RGB Video 与 PC、GPR、RAM 共用处理器时钟和复位信号。

到这里，处理器的数据通路已经具有两个不同的写入目标：普通地址写入 RAM，屏幕地址写入 RGB Video。IDU、GPR、EXU、WBU 和 PCU 的基本结构都不需要因显示设备而重新设计。

#figure(
  image("assets/f6-v2407/13_minirv.svg"),
  caption: [加入 RGB Video 和地址适配模块后的 minirv],
) <fig:minirv_vga>

*6. 验证*

完成连接后，加载 `vga.hex` 并运行仿真。从最终保存的运行截图可以看到，RGB Video 显示出了“一生一芯”logo，如@fig:minirv_vga_result 所示。

#figure(
  image("assets/f6-v2407/13_result.png"),
  caption: [minirv 执行 `vga.hex` 后的 RGB Video 显示结果],
) <fig:minirv_vga_result>