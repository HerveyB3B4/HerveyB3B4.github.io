#import "@cianel/core:0.1.0": doc
#import "@local/ysyx:0.1.0": ysyx-setup, question, tip-block
#show: doc.with(
  title: "F3 数字逻辑电路基础",
  date: "2026-08-25",
  order: 1,
  tags: ("YSYX/F阶段", "数字电路", "Logisim",),
  summary: "从晶体管搭出基础门电路、组合逻辑、全加器、锁存器与触发器的完整实验记录。",
)
#show: ysyx-setup

#tip-block[
  请使用白天模式阅读本章节

  在黑夜模式下, 图片的显示将难以识别, 建议使用白天模式进行阅读.
]

= 通过晶体管搭建门电路

== 或非门和或门

=== 分析门电路

#question[
  尝试分析以下门电路的行为和功能.

  #image("assets/f3/1.png")
]

分别分析四组输入下各晶体管的导通状态，可得@tbl:or_gate 所示的真值表。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    align: (center, center, center, center, center, center, center),
    table.header([A], [B], [P1], [P2], [N1], [N2], [Y]),
    [0], [0], [导通], [导通], [截止], [截止], [1],
    [0], [1], [导通], [截止], [截止], [导通], [0],
    [1], [0], [截止], [导通], [导通], [截止], [0],
    [1], [1], [截止], [截止], [导通], [导通], [0],
  ),
  caption: [或非门电路的行为],
) <tbl:or_gate>

只有 $A$ 和 $B$ 同时为 $0$ 时，输出 $Y$ 才为 $1$，因此

$ Y = overline(A) dot overline(B) = overline(A + B) $

该电路实现的是*或非门（NOR）*。

=== 或门的晶体管结构

#question[
  以下是或门的逻辑符号, 尝试画出或门的晶体管结构.

  #image("assets/f3/2.png")
]

在或非门输出端连接一个非门，即可得到或门，其晶体管结构如@fig:or_gate 所示。

#figure(
  image("assets/f3/2_OR_gate.svg"),
  caption: [或门的晶体管结构],
) <fig:or_gate>

== 异或门

=== 用其他门电路搭建异或门

#question[
  尝试在Logisim中用上文提到的门电路搭建一个异或门. 搭建后, 通过仿真检查你的方案是否正确.

  实现正确后, 计算你的方案使用了多少个晶体管.
]

异或门在两个输入不同时输出 $1$，其逻辑表达式为 $A plus.o B = A overline(B) + overline(A) B$。据此搭建的电路如@fig:xor_gate_1 所示。

#figure(
  image("assets/f3/3_XOR_gate_1.svg"),
  caption: [异或门的门级实现方案一],
) <fig:xor_gate_1>

图中使用 $2$ 个非门、$2$ 个与门和 $1$ 个或门，共需

$ 2 times 2 ("NOT gate") + 2 times 6 ("AND gate") + 1 times 6 ("OR gate") = 22 "个" $

=== 寻找更优的搭建方案

#question[
  不考虑全定制电路, 尝试寻找一种晶体管数量最少的方案来实现异或门, 并在Logisim中测试你的方案是否正确.

  Hint: 有一种方案只需要使用14个晶体管, 因此最优方案的晶体管数量应不多于14个.
]

根据异或运算的定义，可将其写为

$ A plus.o B = (A + B) dot overline(A B) $

利用双重否定和德·摩根定律，可进一步化简为

$
  A plus.o B & = overline(overline((A + B) dot overline(A B))) \
             & = overline(overline(A + B) + A B)
$

据此使用以下三个逻辑门：

- $X = overline(A + B)$：使用一个 NOR 门，共 $4$ 个晶体管。

- $Y = A B$：使用一个 AND 门，共 $6$ 个晶体管。

- $Z = overline(X + Y)$：使用一个 NOR 门，共 $4$ 个晶体管。

共使用 $4 + 6 + 4 = 14$ 个晶体管，电路如@fig:xor_gate_2 所示。


#figure(
  image("assets/f3/4_XOR_gate_2.svg"),
  caption: [异或门的门级实现方案二],
) <fig:xor_gate_2>

=== 在晶体管层次搭建异或门

#question[
  下图是异或门的一种实现, 尝试分析其行为.

  #image("assets/f3/5.png")
]

按四组输入分析晶体管的导通状态，输出依次为 $0,1,1,0$，符合异或门的真值表，如@tbl:xor_gate 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    align: (center, center, center, center, center, center, center),
    table.header([A], [B], [P1], [N1], [P2], [N2], [P3], [N3], [Y]),
    [0], [0], [导通], [截止], [截止], [截止], [截止], [导通], [0],
    [0], [1], [导通], [截止], [截止], [截止], [导通], [截止], [1],
    [1], [0], [截止], [导通], [导通], [截止], [截止], [截止], [1],
    [1], [1], [截止], [导通], [截止], [导通], [截止], [截止], [0],
  ),
  caption: [全定制异或门电路的行为],
) <tbl:xor_gate>

=== 设计同或门

#question[
  还有另一种操作是"同或"操作, 当输入A和B相同时, 结果为`1`, 否则为`0`. 同或操作可以认为是异或操作结果的取反.

  尝试在Logisim中用上文提到的门电路搭建一个同或门. 搭建后, 通过仿真检查你的方案是否正确.
]

同或门在两个输入相同时输出 $1$。记 $dot.o$ 为同或运算，则

$ A dot.o B = A B + overline(A) dot overline(B) $

利用德·摩根定律，可得

$ A dot.o B = A B + overline(A + B) $

再利用双重否定和德·摩根定律，有

$
  A dot.o B & = overline(overline(A B + overline(A + B))) \
            & = overline(overline(A B) dot (A + B))
$

据此使用以下三个逻辑门：

- $X = overline(A B)$：使用一个 NAND 门，共 $4$ 个晶体管。

- $Y = A + B$：使用一个 OR 门，共 $6$ 个晶体管。

- $Z = overline(X dot Y)$：使用一个 NAND 门，共 $4$ 个晶体管。

共使用 $4 + 6 + 4 = 14$ 个晶体管，电路如@fig:nxor_gate_1 所示。


#figure(
  image("assets/f3/6_NXOR_gate_1.svg"),
  caption: [同或门的门级实现],
) <fig:nxor_gate_1>

=== 在晶体管层次搭建同或门

#question[
  尝试用最少数量的晶体管搭建一个同或门.

  Hint: 有一种方案只需要使用6个晶体管, 因此最优方案的晶体管数量应不多于6个.
]

从晶体管层次出发，可以使用一个反相器、一组受输入控制的互补晶体管和一个传输门实现同或门，共使用 $6$ 个晶体管，如@fig:nxor_gate_2 所示。

#figure(
  image("assets/f3/7_NXOR_gate_2.svg"),
  caption: [同或门的全定制电路],
) <fig:nxor_gate_2>

= 门电路的面积评估

== 考虑对等设计原则的门电路面积评估

=== 计算其他门电路的面积

#question[
  在满足对等设计原则的情况下, 分析与门, 或非门, 或门, 传输门的面积.
]

- 与门可由与非门和非门串接实现，归一化面积为：

  ```
  #T(and) = #T(nand) + #T(not) = 6 + 2 = 8
  ```

- 或非门的上拉网络由两个 pMOS 串联构成。为使最坏情况下的上拉和下拉导通能力近似相当，应将每个串联 pMOS 的宽度加倍，归一化面积为：

  ```
  #T(nor) = #T(P1) + #T(P2) + #T(N1) + #T(N2) = 2 + 2 + 1 + 1 = 6
  ```

- 或门可由或非门和非门串接实现，归一化面积为：

  ```
  #T(or) = #T(nor) + #T(not) = 6 + 2 = 8
  ```

- 传输门由一个 pMOS 和一个 nMOS 并联组成。按本题使用的最小尺寸估算，其归一化面积为 `#T(transmission gate) = 2`。

=== 分析异或门

#question[
  对于以下的异或门实现, 是否满足对等设计原则?

  #image("assets/f3/5.png")
]

不满足对等设计原则。当 `A=1`、`B=0` 时，输出通过单个 pMOS 上拉；当 `A=1`、`B=1` 时，输出通过两个串联的 nMOS 下拉。两条通路的等效导通电阻不同，需要调整晶体管尺寸，才能使驱动能力近似对等。

== 多输入的门电路

=== 多输入与非门的面积

#question[
  假设与非门的输入数量为N, 考虑从门电路和从晶体管这两个层次搭建N输入与非门的方案. 尝试分别推导出这两种搭建方案的面积.
]

按最小尺寸晶体管的归一化面积计算，设输入数量 $N >= 2$：

- 从门电路层次搭建，由 $N - 2$ 个与门和一个与非门组成：

  ```
  #T(nandN) = (N-2)#T(and) + #T(nand) = 8N - 10
  ```

- 从晶体管层次直接搭建，将 $N$ 个 nMOS 串联、$N$ 个 pMOS 并联。为满足对等设计原则，每个串联 nMOS 的宽度取 $N$ 倍：

  ```
  #T(nandN) = N * 1 + N * N = N * (N + 1)
  ```

= 进位计数法

== 八进制计数法

=== 八进制(octal)计数法

#question[
  在计算机中, 有的场景也会使用八进制, 其原理和十六进制类似, 感兴趣的同学可以自行推导八进制和十进制之间, 以及  方法.
]

- 八进制与十进制之间的转换

  - 十进制转八进制采用“除 $8$ 取余、逆序排列”的方法：依次得到的余数从低位到高位排列。

  - 八进制转十进制采用按权展开法。对于 $n$ 位八进制数 $a_(n-1)a_(n-2) dots a_1 a_0$，其十进制数值为：

$ sum_(i=0)^(n-1) a_i times 8^i = a_(n-1) times 8^(n-1) + a_(n-2) times 8^(n-2) + dots.c + a_1 times 8 + a_0 $

- 八进制和二进制之间的转换

  每 $3$ 位二进制数对应 $1$ 位八进制数；不足 $3$ 位时可在最高位左侧补 $0$，对应关系如@tbl:bin_oct 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr),
    align: center,
    table.header([八进制数], [二进制数], [八进制数], [二进制数]),
    [0], [000], [4], [100],
    [1], [001], [5], [101],
    [2], [010], [6], [110],
    [3], [011], [7], [111],
  ),
  caption: [八进制与二进制数转换表],
) <tbl:bin_oct>

= 通过门电路搭建基本组合逻辑电路

== 译码器

=== 搭建2-4译码器

#question[
  尝试在Logisim中用门电路搭建一个2-4译码器, 它有2位输入, 4位输出. 搭建后, 通过仿真检查你的方案是否正确.

  Logisim中也直接提供了译码器等现成的元件, 但我们还是要求大家使用门电路来搭建它们, 从而更好地学习数字电路的基本原理.
]

使用非门和与门实现 $2$ 位输入到 $4$ 路独热输出的转换，电路如@fig:Decoder_2to4 所示。

#figure(
  image("assets/f3/12_Decoder_2To4.svg"),
  caption: [2-4 译码器的门电路实现],
) <fig:Decoder_2to4>

=== Logisim中的子电路功能

#question[
  译码器在后续的数字电路设计中会经常用到, 为了避免用户重复设计相同的电路, Logisim提供了子电路功能, 相应电路只需要设计一次, 后续即可反复实例化. 具体操作方式请阅读官方手册中的`Subcircuits(子电路)`部分.

  学习如何使用Logisim的子电路功能后, 尝试将你设计的译码器封装成子电路.
]

将译码器封装为子电路，并用输出引脚（Pin）代替探针（Probe），便于后续复用，如@fig:Decoder_2to4_subcircuit 所示。

#figure(
  image("assets/f3/13_Decoder_2To4.svg"),
  caption: [2-4 译码器的 Logisim 子电路],
) <fig:Decoder_2to4_subcircuit>

=== 译码器的扩展

#question[
  3-8译码器有3位输入, 8位输出. 尝试实例化若干个2-4译码器(具体数量交给你的思考), 并添加少量门电路, 从而实现3-8译码器的功能. 搭建后, 通过仿真检查你的方案是否正确.

  在Logisim中, 模块的输入信号和输出信号通常连接到一些输入或输出元件, 通过这些元件的状态, 可以得知输入信号或输出信号的当前值. 如果你想了解中间信号的当前值, 可以使用元件库提供的`Probe(探针)`元件, 你可以在Logisim元件库的`Wiring(线路)`类别下找到它, 具体使用方式请RTFM.
]

使用两个 2-4 译码器生成两组译码信号，再通过最高位控制对应输出组，即可得到 3-8 译码器，如@fig:Decoder_3to8 所示。

#figure(
  image("assets/f3/14_Decoder_3To8.svg"),
  caption: [使用 2-4 译码器搭建的 3-8 译码器],
) <fig:Decoder_3to8>

=== 搭建七段数码管译码器

#question[
  尝试在Logisim中通过门电路搭建一个七段数码管译码器, 它有4位输入和8位输出, 分别与拨码开关和七段数码管相连. 七段数码管译码器支持十进制数字的显示, 即当输入对应0-9时, 七段数码管显示对应的数字; 对于其他输入, 七段数码管只显示小数点. 搭建后, 通过仿真检查你的实现是否正确.

  Hint:

  - 七段数码管元件可在元件库中找到, 实例化后, 可以通过将鼠标指针悬停在元件的端口上, 来查看该端口的功能描述.
  - 可以先用n选1译码器生成一组独热码, 然后再通过一层或门来分别决定每个发光二极管在哪些输入的情况下应该点亮.
]

先产生输入为 $0$～$9$ 时的独热信号，再通过或门组合各段的点亮条件；输入为 $10$～$15$ 时，仅点亮小数点。电路如@fig:7SegmentDisplay_DEC 所示。

#figure(
  image("assets/f3/15_7SegmentDisplay_DEC.svg"),
  caption: [使用门电路搭建的十进制七段数码管译码器],
) <fig:7SegmentDisplay_DEC>

=== 搭建七段数码管译码器(2)

#question[
  尝试在Logisim中通过门电路搭建一个支持十六进制数字的七段数码管译码器. 和上述的十进制数字相比, 当输入对应10-15时, 七段数码管分别显示A, b, C, d, E, F. 搭建后, 通过仿真检查你的实现是否正确.
]

先搭建 4-16 译码器，产生 $16$ 路独热信号，如@fig:Decoder_4To16 所示。

#figure(
  image("assets/f3/16_Decoder_4To16.svg"),
  caption: [使用门电路搭建的 4-16 译码器],
) <fig:Decoder_4To16>

再根据各段的点亮条件组合输出，使输入为 $10$～$15$ 时分别显示 A、b、C、d、E、F，如@fig:7SegmentDisplay_HEX 所示。

#figure(
  image("assets/f3/16_7SegmentDisplay_HEX.svg"),
  caption: [使用门电路搭建的十六进制七段数码管译码器],
) <fig:7SegmentDisplay_HEX>

== 编码器

=== 搭建编码器

#question[
  尝试在Logisim中通过门电路搭建一个16-4编码器, 它有16位输入和4位输出, 分别与拨码开关和七段数码管译码器相连, 使得编码器的输出结果通过十六进制数字显示在七段数码管中. 搭建后, 通过仿真检查你的实现是否正确.
]

在仅有一路输入为 $1$ 的前提下，使用或门将 $16$ 路独热信号编码为 $4$ 位二进制编号，电路如@fig:Encoder_16to4 所示。

#figure(
  image("assets/f3/17_Encoder_16To4.svg"),
  caption: [使用门电路搭建的 16-4 编码器],
) <fig:Encoder_16to4>

连接拨码开关与七段数码管译码器后，得到如@fig:Encoder_16to4_Test 所示的测试电路。

#figure(
  image("assets/f3/17_main.svg"),
  caption: [使用门电路搭建的 16-4 编码器的测试电路],
) <fig:Encoder_16to4_Test>

=== 搭建4-2优先编码器

#question[
  根据上述真值表, 尝试列出每一位输出的逻辑表达式. 然后尝试在Logisim中通过门电路搭建一个4-2优先编码器. 搭建后, 通过仿真检查你的方案是否正确.

  实现后, 对比4-2编码器和4-2优先编码器所需的门电路数量.
]

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    table.header(
      table.cell(colspan: 4)[输入], table.cell(colspan: 2)[输出],
      [$A_3$], [$A_2$], [$A_1$], [$A_0$], [$Y_1$], [$Y_0$],
    ),
    [0], [0], [0], [1], [0], [0],
    [0], [0], [1], [X], [0], [1],
    [0], [1], [X], [X], [1], [0],
    [1], [X], [X], [X], [1], [1],
    [0], [0], [0], [0], [X], [X],
  ),
  caption: [4-2 优先编码器真值表],
) <tbl:Priority_Encoder_4to2_TruthTable>

根据@tbl:Priority_Encoder_4to2_TruthTable，优先选择编号最高的有效输入，可得：

$ Y_1 = A_3 + A_2 $
$ Y_0 = A_3 + overline(A_2) dot A_1 $

按上述表达式搭建的 4-2 优先编码器如@fig:Priority_Encoder_4to2 所示。

#figure(
  image("assets/f3/18_Priority_encoder_4To2.svg"),
  caption: [Logisim 实现的 4-2 优先编码器],
) <fig:Priority_Encoder_4to2>

对于只允许独热输入的普通 4-2 编码器，有 $Y_1=A_2+A_3$、$Y_0=A_1+A_3$，使用 $2$ 个或门即可实现。图中的优先编码器使用 $1$ 个非门、$1$ 个与门和 $2$ 个或门，共 $4$ 个门电路。

按本教程的归一化面积估算，普通编码器为 $2 times 8 = 16$，优先编码器为 $2 + 8 + 2 times 8 = 26$。优先编码器面积较大，但能够处理多个输入同时为 $1$ 的情况；全零输入时，其输出编码不代表有效位置。

=== 优先编码器的扩展

#question[
  16-4优先编码器有16位输入, 4位输出. 尝试实例化若干个4-2优先编码器, 并添加少量门电路, 从而实现16-4优先编码器的功能. 然后将16-4优先编码器与拨码开关和七段数码管译码器相连, 使其输出结果通过十六进制数字显示在七段数码管中. 搭建后, 通过仿真检查你的实现是否正确.
]

将 $16$ 位输入分成四组，先确定最高有效输入所在的组，再确定组内位置。组号作为输出高两位，组内编号作为输出低两位。

- 每组包含 $4$ 位输入，分组范围如@tbl:priority_encoder_16to4_partition 所示：

  #figure(
    table(
      columns: (1fr, 1fr),
      align: center,
      table.header([分组], [范围]),
      [0], [$A_0 ~ A_3$],
      [1], [$A_4 ~ A_7$],
      [2], [$A_8 ~ A_11$],
      [3], [$A_12 ~ A_15$],
    ),
    caption: [16-4 优先编码器分组范围对应表],
  ) <tbl:priority_encoder_16to4_partition>

- 每组使用一个 4-2 优先编码器得到组内编号，记为 $Q_0$～$Q_3$，如@fig:Priority_encoder_16To4_partition 所示。

  #figure(
    image("assets/f3/19_Priority_encoder_16To4_partition.png"),
    caption: [使用 4-2 优先编码器实现的 16-4 优先编码器 - 求解组内优先级],
  ) <fig:Priority_encoder_16To4_partition>

- 对第 $1$～$3$ 组分别求或，得到有效标志 $V_1$～$V_3$；再取反得到空组标志 $N_1$～$N_3$：

  $
    V_1 & = A_4 or A_5 or A_6 or A_7 \
    V_2 & = A_8 or A_9 or A_10 or A_11 \
    V_3 & = A_12 or A_13 or A_14 or A_15 \
    N_1 & = overline(V_1) \
    N_2 & = overline(V_2) \
    N_3 & = overline(V_3)
  $

其中，$V_i=1$ 表示该组存在有效输入，$N_i=1$ 表示该组为空，电路如@fig:Priority_encoder_16To4_VN 所示。

#figure(
  image("assets/f3/19_Priority_encoder_16To4_VN.png"),
  caption: [使用 4-2 优先编码器实现的 16-4 优先编码器 - 判断分组是否存在有效输入],
) <fig:Priority_encoder_16To4_VN>

- 对于输出低两位：

  第 $2$ 组仅在第 $3$ 组为空时有效；第 $1$ 组要求第 $2$、$3$ 组均为空；第 $0$ 组要求第 $1$～$3$ 组均为空。

  将空组标志复制为两位掩码，对各组的组内编号进行屏蔽，再将结果按位或，得到低两位 $Y_L$：

  $
    R_3 & = Q_3 \
    R_2 & = Q_2 and {N_3, N_3} \
    R_1 & = Q_1 and {N_2, N_2} and {N_3, N_3} \
    R_0 & = Q_0 and {N_1, N_1} and {N_2, N_2} and {N_3, N_3} \
    Y_L & = R_3 or R_2 or R_1 or R_0
  $

  电路如@fig:Priority_encoder_16To4_YL 所示。

  #figure(
    image("assets/f3/19_Priority_encoder_16To4_YL.png"),
    caption: [使用 4-2 优先编码器实现的 16-4 优先编码器 - 输出低两位],
  ) <fig:Priority_encoder_16To4_YL>

- 对于高两位，将 4 位组有效信号设为 $A_0=0$、$A_1=V_1$、$A_2=V_2$、$A_3=V_3$，再用一个 4-2 优先编码器得到组号，如@fig:Priority_encoder_16To4_YH 所示。

  #figure(
    image("assets/f3/19_Priority_encoder_16To4_YH.png"),
    caption: [使用 4-2 优先编码器实现的 16-4 优先编码器 - 输出高两位],
  ) <fig:Priority_encoder_16To4_YH>

组合上述模块，即可得到如@fig:Priority_Encoder_16to4 所示的 16-4 优先编码器。

#figure(
  image("assets/f3/19_Priority_encoder_16To4.svg"),
  caption: [使用 4-2 优先编码器实现的 16-4 优先编码器],
) <fig:Priority_Encoder_16to4>

测试电路如@fig:Priority_Encoder_16to4_Test 所示。

#figure(
  image("assets/f3/19_main.svg"),
  caption: [使用门电路搭建的 16-4 优先编码器的测试电路],
) <fig:Priority_Encoder_16to4_Test>

=== 前导0和前导1的计数

#question[
  计算机有时候需要计算一个数据的"前导0"的数量, 即需要计算该数据的二进制表示的高位有多少个连续的0. 假设数据的位宽是16位, 那么对于数据16392, 其二进制表示是0b0100000000001000, 因此前导0的数量为1.

  类似可定义"尾随0", 即数据的二进制表示的低位有多少个连续的0. 同样以数据16392为例, 其尾随0的数量为3. 类似可定义"前导1"和"尾随1".

  思考一下, 如何通过优先编码器快速计算它们?
]

将 $16$ 位输入接入 16-4 优先编码器，利用其输出的最高有效位位置计算连续 $0$ 或 $1$ 的数量：

- 前导 $0$：按正常位序连接。设编码器输出最高位 $1$ 的位置为 $P$，则结果为 $15-P$。
- 尾随 $0$：将输入位序反转，使原最低位具有最高优先级。设反向接线后的编码结果为 $P$，则结果同样为 $15-P$。
- 前导 $1$、尾随 $1$：先将输入逐位取反，再分别按上述方法计算。

对于有效输入，$15-P$ 等价于对 4 位编码结果按位取反。全零和全一输入需要单独检测，因为连续 $0$ 或 $1$ 的数量可能为 $16$，最终计数结果应采用至少 $5$ 位。
== 多路选择器

=== 搭建1位2选1选择器

#question[
  尝试在Logisim中通过门电路搭建一个1位2选1选择器. 搭建后, 通过仿真检查你的方案是否正确.
]

用一个非门、两个与门和一个或门实现选择功能：`S=0` 时输出 `D0`，`S=1` 时输出 `D1`，电路如@fig:Mux_1bit_2to1 所示。

#figure(
  image("assets/f3/21_Mux_1bit_2to1.svg"),
  caption: [使用门电路搭建的 1 位 2 选 1 选择器],
) <fig:Mux_1bit_2to1>

=== 搭建3位4选1选择器

#question[
  尝试画出3位4选1选择器的电路结构图, 然后在Logisim中通过门电路搭建一个3位4选1选择器. 搭建后, 通过仿真检查你的方案是否正确.

  Hint:

  如果你不理解"3位4选1选择器"的含义, 你需要先仔细阅读上文对"1位2选1选择器"的说明

  对于数据中的每一位, 都可以复用n选1译码器生成的选择信号进行选择
]

3 位 4 选 1 选择器根据两位选择信号，从四组 3 位数据中选出一组输出。其输入与输出如下：

- 对于输入：

  - 数据端共有 $4 times 3 = 12$ 位输入，记为：

  #align(
    center,
    table(
      columns: (auto, auto, auto, auto),
      stroke: none,
      table.header([], table.vline(), [第 1 位], [第 2 位], [第 3 位]),
      table.hline(),
      [第 1 路], [$D_00$], [$D_01$], [$D_02$],
      [第 2 路], [$D_10$], [$D_11$], [$D_12$],
      [第 3 路], [$D_20$], [$D_21$], [$D_22$],
      [第 4 路], [$D_30$], [$D_31$], [$D_32$],
    ),
  )

  - 控制端共有 $log_2(4) = 2$ 位输入，记为 $S_0$、$S_1$。

- 对于输出：

  输出为 $3$ 位，记为 $Y_0$、$Y_1$、$Y_2$。

复用 2-4 译码器产生四路选择信号，再分别对每位数据进行与或组合，电路如@fig:Mux_3bit_4to1 所示。

#figure(
  image("assets/f3/22_Mux_3bit_4To1.svg"),
  caption: [使用门电路搭建的 3 位 4 选 1 选择器],
) <fig:Mux_3bit_4to1>

=== 搭建可切换进位计数制的七段数码管

#question[
  通过5个拨码开关和1个七段数码管, 实现如下功能: 其中4个拨码开关当作数据输入, 剩下1个拨码开关作为进位计数制的选择, 当选择信号为`0`时, 七段数码管以十进制方式显示数据; 当选择信号为`1`时, 七段数码管以十六进制方式显示数据. 在输入数据为10-15时, 两种显示方式有所不同.
]

将 4 位数据输入和模式选择信号封装为显示切换模块，主电路如@fig:21_main 所示。

#figure(
  image("assets/f3/23_main.svg"),
  caption: [可切换进位计数制的七段数码管的主电路图],
) <fig:21_main>

分别生成十进制和十六进制模式下的八路数码管控制信号，再通过八个 1 位 2 选 1 选择器切换显示模式，如@fig:SegmentDisplay_Switcher 所示。

#figure(
  image("assets/f3/23_SegmentDisplay_Switcher.svg"),
  caption: [使用 1 位 2 选 1 选择器实现的显示方式转换模块],
) <fig:SegmentDisplay_Switcher>

两种显示模式复用前面搭建的译码器，相关电路如下。

#figure(
  image("assets/f3/23_Decoder_4To16.svg"),
  caption: [4-16 译码器],
)

#figure(
  image("assets/f3/23_BIN2DEC_Segment.svg"),
  caption: [以十进制方式显示数据的模块实现],
)

#figure(
  image("assets/f3/23_BIN2HEX_Segment.svg"),
  caption: [以十六进制方式显示数据的模块实现],
)

== 比较器

=== 搭建比较器

#question[
  尝试在Logisim中通过门电路搭建一个4位比较器, 然后通过两组拨码开关对比两组数据是否相等, 若相等, 则点亮一个LED灯. 搭建后, 通过仿真检查你的方案是否正确.
]

将两组 4 位输入逐位同或，再对四路结果进行与运算：只有 4 位全部相等时，输出才为 $1$。电路如@fig:IsEqual 所示。

#figure(
  image("assets/f3/24_IsEqual.svg"),
  caption: [4 位比较器],
) <fig:IsEqual>

连接两组拨码开关和 LED 后，得到如@fig:Test_IsEqual 所示的测试电路。

#figure(
  image("assets/f3/24_TestIsEqual.svg"),
  caption: [4 位比较器],
) <fig:Test_IsEqual>

== 加法器

=== 搭建1位全加器

#question[
  尝试列出1位全加器的真值表, 并在Logisim中通过门电路搭建一个1位全加器. 搭建后, 通过仿真检查你的方案是否正确.
]

1 位全加器有三个输入和两个输出，真值表如@tbl:FullAdder-truth-table 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr),
    table.header(
      table.cell(colspan: 3)[输入], table.cell(colspan: 2)[输出],
      [$A$], [$B$], [$C_("in")$], [$S$], [$C_("out")$],
    ),
    [0], [0], [0], [0], [0],
    [0], [0], [1], [1], [0],
    [0], [1], [0], [1], [0],
    [0], [1], [1], [0], [1],
    [1], [0], [0], [1], [0],
    [1], [0], [1], [0], [1],
    [1], [1], [0], [0], [1],
    [1], [1], [1], [1], [1],
  ),
  caption: [1 位全加器真值表],
) <tbl:FullAdder-truth-table>

根据真值表，和位 $S$ 与进位 $C_("out")$ 的表达式为：

$
  S = A plus.o B plus.o C_("in") \
  C_("out") = (A dot B) + (C_("in") dot (A plus.o B))
$

按上述表达式搭建的电路如@fig:1bit-FullAdder 所示。

#figure(
  image("assets/f3/25_1bit_Full_Adder.svg"),
  caption: [使用门电路搭建的 1 位全加器],
) <fig:1bit-FullAdder>

=== 搭建1位全加器(2)

#question[
  尝试实例化若干个半加器, 并添加少量门电路, 从而实现一个1位全加器. 搭建后, 通过仿真检查你的方案是否正确.
]

半加器实现 $S=A plus.o B$、$C=A B$，电路如@fig:1bit-HalfAdder 所示。

#figure(
  image("assets/f3/26_1bit_Half_Adder.svg"),
  caption: [使用门电路搭建的1位半加器],
) <fig:1bit-HalfAdder>

将两个半加器串联，再通过一个或门合并进位输出，即可得到 1 位全加器，如@fig:1bit-FullAdder-2 所示。

#figure(
  image("assets/f3/26_1bit_Full_Adder.svg"),
  caption: [使用 2 个 1 位半加器和 1 个或门搭建的 1 位全加器],
) <fig:1bit-FullAdder-2>

=== 搭建4位加法器

#question[
  尝试在Logisim中通过门电路搭建一个4位加法器, 用七段数码管按十六进制显示加法器的两个输入和结果, 并用一个LED灯指示加法结果是否产生进位. 搭建后, 通过仿真检查你的方案是否正确.
]

将四个 1 位全加器级联，低位进位依次传入高位，得到 4 位行波进位加法器，如@fig:4bit-FullAdder 所示。

#figure(
  image("assets/f3/27_4bit_Full_Adder.svg", width: 60%),
  caption: [使用 4 个 1 位全加器搭建的 4 位全加器],
) <fig:4bit-FullAdder>

将两个输入和 4 位和数连接至十六进制显示电路，并使用 LED 指示最高位进位，测试电路如@fig:25_main 所示。

#figure(
  image("assets/f3/27_main.svg", width: 80%),
  caption: [4 位全加器测试电路],
) <fig:25_main>

= 整数的机器级表示

== 原码(sign-and-magnitude)

=== 搭建4位减法器

#question[
  根据4位加法器的设计思路, 尝试在Logisim中通过门电路搭建一个4位减法器, 用七段数码管按十六进制显示减法器的两个输入和结果, 并用一个LED灯指示减法结果是否产生借位. 搭建后, 通过仿真检查你的方案是否正确.
]

先搭建 1 位半减器，其真值表如@tbl:HS-truth-table 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr),
    table.header(
      table.cell(colspan: 2)[输入], table.cell(colspan: 2)[输出],
      [$X$], [$Y$], [$D$], [$B_("out")$],
    ),
    [0], [0], [0], [0],
    [0], [1], [1], [1],
    [1], [0], [1], [0],
    [1], [1], [0], [0],
  ),
  caption: [半减器的真值表],
) <tbl:HS-truth-table>

根据真值表，可得差位 $D$ 和借位 $B_("out")$ 的表达式：

$
  D = X plus.o Y \
  B_("out") = overline(X) dot Y
$

半减器电路如@fig:1bit-HalfSubtractor 所示。

#figure(
  image("assets/f3/28_Half_Subtractor.svg"),
  caption: [Logisim 中使用门电路实现的半减器],
) <fig:1bit-HalfSubtractor>

参考全加器的结构，使用两个半减器和一个或门可搭建 1 位全减器，如@fig:1bit-FullSubtractor 所示。

#figure(
  image("assets/f3/28_Full_Subtractor.svg"),
  caption: [Logisim 中使用半减器实现的 1 位全减器],
) <fig:1bit-FullSubtractor>

将四个全减器级联，使低位借位传入高位，得到 4 位减法器，如@fig:4bit-FullSubtractor 所示。

#figure(
  image("assets/f3/28_Full_Subtractor_4bit.svg"),
  caption: [Logisim 中使用 1 位全减器实现的 4 位减法器],
) <fig:4bit-FullSubtractor>

将输入、差值和最终借位分别连接至七段数码管和 LED，测试电路如@fig:28_main 所示。

#figure(
  image("assets/f3/28_main.svg"),
  caption: [Logisim 中使用 1 位全减器实现的 4 位减法器],
) <fig:28_main>

=== 搭建4位原码加法器

#question[
  理解原码加法器的工作原理后, 尝试用加法器, 减法器和多路选择器等部件, 在Logisim中搭建一个4位原码加法器. 为了显示符号位, 你可以额外实例化一个七段数码管, 结果为负数时显示负号`-`, 否则不显示. 搭建后, 通过仿真检查你的方案是否正确.
]

设两个 4 位原码输入为 $A$、$B$，输出为 $R$，其结构如@fig:SignMag_Adder_4bit_Input 所示。

#figure(
  image("assets/f3/29_SignMag_Adder_4bit_Input.png"),
  caption: [4 位原码加法器的输入],
) <fig:SignMag_Adder_4bit_Input>

将输入拆分为最高位的符号位和其余三位的数值位，按以下规则计算：

- 两数同号时，数值位相加，符号位保持不变。

- 两数异号时，用较大的绝对值减去较小的绝对值，结果符号取绝对值较大者的符号。

分别用加法器计算 $Z=|A|+|B|$，用两个减法器计算 $X=|A|-|B|$、$Y=|B|-|A|$。通过计算 $X$ 时的借位判断 $|A|<|B|$。

用输入符号位的异或结果判断两数是否异号，并与借位组成两位选择信号 $M$。

标志位和加减法器如@fig:SignMag_Adder_4bit_Preparation 所示。

#figure(
  image("assets/f3/29_SignMag_Adder_4bit_Preparation.png"),
  caption: [4 位原码加法器的数值位和标志位计算],
) <fig:SignMag_Adder_4bit_Preparation>

分别使用 4 位 4 选 1 和 1 位 4 选 1 选择器选择结果数值位与符号位，如@fig:Mux_4bit_4to1 和@fig:Mux_1bit_4to1 所示。

#figure(
  image("assets/f3/29_Mux_4bit_4to1.svg"),
  caption: [4 位 4 选 1 选择器],
) <fig:Mux_4bit_4to1>

#figure(
  image("assets/f3/29_Mux_1bit_4to1.svg"),
  caption: [1 位 4 选 1 选择器],
) <fig:Mux_1bit_4to1>

选择规则见@tbl:SignMag_Adder_4bit_Compute，对应电路如@fig:SignMag_Adder_4bit_Compute 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, auto),
    table.header([标记位], [选择的符号位], [选择的数值位], [原因]),
    [$M$ = `00`], [`SignA`], [$Z$], [同号，绝对值相加],
    [$M$ = `01`], [`SignA`], [$Z$], [同号，绝对值相加],
    [$M$ = `10`], [`SignA`], [$X$], [异号且 $|A| >= |B|$，取 $A$ 的符号位],
    [$M$ = `11`], [`SignB`], [$Y$], [异号且 $|A| < |B|$，取 $B$ 的符号位],
  ),
  caption: [符号位和数值位选择对应表],
) <tbl:SignMag_Adder_4bit_Compute>

#figure(
  image("assets/f3/29_SignMag_Adder_4bit_Compute.png"),
  caption: [符号位和数值位选择电路],
) <fig:SignMag_Adder_4bit_Compute>

组合上述模块，可得到如@fig:SignMag_Adder_4bit 所示的原码加法器。这里采用 1 位符号位和 4 位数值位输出，以容纳两个三位数值相加后的进位；当结果数值为 $0$ 时，通过非零检测将符号位清零，避免显示负零。

#figure(
  image("assets/f3/29_SignMag_Adder_4bit.svg"),
  caption: [Logisim 实现 4 位原码加法器],
) <fig:SignMag_Adder_4bit>

== 反码 (one\'s complement)

=== 搭建4位反码加法器

#question[
  尝试按照上述思路, 在Logisim中搭建一个4位反码加法器. 搭建后, 通过仿真检查你的方案是否正确.
]

对于 4 位反码，数值位与符号位逐位异或，可转换为原码。通过“反码转原码—原码加法—原码转反码”的过程，得到如@fig:OnesComp_Adder_4bit_Convert 所示的转换法电路。需要注意，图中为了保留数值相加后的进位，采用了 4 位输入、5 位结果输出，因此它是扩展位宽的实现，而非严格固定 4 位输出的反码加法器；如果只保留 4 位结果，还需要考虑反码表示范围及溢出问题。

#figure(
  image("assets/f3/30_OnesComp_Adder_4bit_Convert.svg"),
  caption: [反码加法器——转换法],
) <fig:OnesComp_Adder_4bit_Convert>

=== 搭建4位反码加法器(2)

#question[
  事实上, 我们只需要在RCA所得结果的基础上做一些微小的调整, 就能得到正确的反码加法结果. 观察3位反码的计算, 尝试找出反码计算结果时结果出现偏差的规律, 然后根据这一规律, 在RCA的基础上添加相应电路, 从而用更简单的方法搭建出4位反码加法器. 搭建后, 通过仿真检查你的方案是否正确.
]

固定 4 位反码加法采用循环进位法：先对两个 4 位输入作普通二进制加法，再将最高位进位加回结果的最低位。电路如@fig:OnesComp_Adder_4bit_RCA 所示。计算结果应按 4 位反码解释，反码中的 $+0$ 和 $-0$ 均表示零；若数学结果超出 4 位反码的表示范围，还需要另行检测溢出。

#figure(
  image("assets/f3/31_OnesComplement_Adder_RCA.svg"),
  caption: [反码加法器——循环进位法],
) <fig:OnesComp_Adder_4bit_RCA>

== 溢出检测

=== 检测补码加法是否发生溢出

#question[
  将上述真值表补充完整, 尝试列出溢出条件的逻辑表达式. 然后在Logisim中在4位加法器的基础上添加溢出判断逻辑. 添加后, 通过仿真检查你的方案是否正确.
]

在固定位宽的补码加法中，只有两个操作数同号而结果符号相反时才会发生溢出：两个非负数相加得到负数，或两个负数相加得到非负数。

补码加法溢出检测真值表如@tbl:Overflow_TruthTable 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    table.header(
      table.cell(colspan: 3)[输入], table.cell(colspan: 3)[输出],
      [$A_(n-1)$], [$B_(n-1)$], [$C_(n-1)$], [$C_n$], [$S_(n-1)$], [溢出],
    ),
    [0], [0], [0], [0], [0], [否],
    [0], [0], [1], [0], [1], [*是*],
    [0], [1], [0], [0], [1], [否],
    [0], [1], [1], [1], [0], [否],
    [1], [0], [0], [0], [1], [否],
    [1], [0], [1], [1], [0], [否],
    [1], [1], [0], [1], [0], [*是*],
    [1], [1], [1], [1], [1], [否],
  ),
  caption: [补码加法溢出检测真值表],
) <tbl:Overflow_TruthTable>

设 `OF` 为溢出标志位。根据真值表可得以下等价表达式：

$
  "OF" & = overline(A_(n-1)) dot overline(B_(n-1)) dot S_(n-1) + A_(n-1) dot B_(n-1) dot overline(S_(n-1)) \
  "OF" & = overline(A_(n-1)) dot overline(B_(n-1)) dot C_(n-1) + A_(n-1) dot B_(n-1) dot overline(C_(n-1)) \
  "OF" & = C_(n-1) plus.o C_n
$

使用最高位的输入进位与输出进位进行异或判断，电路如@fig:Overflow 所示。

#figure(
  image("assets/f3/32_4bit_Full_Adder_Overflow.svg"),
  caption: [带溢出检测的 4 位加法器],
) <fig:Overflow>

= 时序逻辑电路

== SR锁存器

=== 搭建SR锁存器

#question[
  尝试在Logisim中通过门电路搭建一个SR锁存器. 搭建后, 通过仿真检查你的方案是否正确.

  由于手工操作时, 无法通过一次点击直接将两个拨码开关从 `11` 变成 `00` . 为了触发亚稳态, 你可以在SR锁存器前额外增加若干与门, 让另一个拨码开关同时控制这些与门的其中一个输入端, 这样就可以通过这一个拨码开关来让SR锁存器的两个输入端同时变成 `0` 了. 如果你成功触发了亚稳态, Logisim会在窗口底部显示 `Oscillation apparent` 的信息. 此时仿真将无法继续, 你需要通过Logisim的菜单重置仿真.
]

将两个或非门交叉耦合，构成高电平有效的 SR 锁存器，如@fig:SR_Latch 所示。`S=1` 时置位，`R=1` 时复位，两个输入均为 `0` 时保持原值；`S=R=1` 为禁止状态。

#figure(
  image("assets/f3/33_SR_Latch.svg"),
  caption: [Logisim 中通过门电路搭建的 SR 锁存器],
) <fig:SR_Latch>

=== 用与非门搭建的SR锁存器

#question[
  上文介绍的SR锁存器是用或非门搭建的, 事实上也可以将或非门换成与非门, 这种结构的锁存器称 $overline("SR")$ 为锁存器. 尝试列出 $overline("SR")$ 锁存器的真值表, 并分析其行为.
]

将两个与非门交叉耦合，构成低电平有效的 SR 锁存器，如@fig:NSR_Latch 所示。

#figure(
  image("assets/f3/34_NSR_Latch.svg"),
  caption: [Logisim 中通过门电路搭建的低电平有效 SR 锁存器],
) <fig:NSR_Latch>

其真值表如@tbl:NSR_Latch_TruthTable 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr),
    align: center,
    table.header(table.cell(colspan: 2)[输入], [输出]),
    table.header([`NS`], [`NR`], [`Q`]),
    [0], [0], [禁止],
    [0], [1], [1],
    [1], [0], [0],
    [1], [1], [保持],
  ),
  caption: [$overline("SR")$ 锁存器的真值表],
) <tbl:NSR_Latch_TruthTable>

按输入组合分析其行为：

+ 当 `NS=1, NR=0` 时，下方与非门的输出恒为 `1`，上方与非门的行为与反相器一致。此时 `Q=0, NQ=1`，故 $overline("SR")$ 锁存器将存储的值更新为 `0`。

+ 当 `NS=0, NR=1` 时，上方与非门的输出恒为 `1`，下方与非门的行为与反相器一致。此时 `Q=1, NQ=0`，故 $overline("SR")$ 锁存器将存储的值更新为 `1`。

+ 当 `NS=1, NR=1` 时，两个与非门的行为均与反相器一致。此时 $overline("SR")$ 锁存器等效于交叉耦合的两个反相器，存在两个稳定状态，因此能够保持之前存储的值。

+ 当 `NS=0, NR=0` 时，两个与非门的输出均恒为 `1`，即 `Q=1, NQ=1`。此时两个输出不再互补，无法表示有效的存储信息，因此该输入组合属于禁止状态。若随后两个输入同时变为 `1`，最终的输出状态可能受到门电路传播延迟等因素影响，无法保证恢复到原来的状态，并且在特定条件下可能出现亚稳态。

== D锁存器

=== 分析D锁存器的行为

#question[
  尝试根据电路结构图列出真值表, 分析D锁存器的行为.

  #image("assets/f3/35.png")
]

- D 锁存器的真值表如@tbl:D_Latch_TruthTable 所示。

#figure(
  table(
    columns: (1fr, 1fr, 1fr),
    align: center,
    table.header(table.cell(colspan: 2)[输入], [输出]),
    table.header([`D`], [`WE`], [`Q`]),
    [0], [0], [保持],
    [0], [1], [0],
    [1], [0], [保持],
    [1], [1], [1],
  ),
  caption: [D 锁存器的真值表],
) <tbl:D_Latch_TruthTable>

根据真值表，当 `WE=0` 时，`S=R=0`，SR 锁存器保持原值；当 `WE=1` 时，有 `S=D`、`R=~D`，因此 `D=0` 时复位，`D=1` 时置位，输出 `Q` 跟随输入 `D`。

由于置位信号与复位信号不会同时为 $1$，该结构避免了 SR 锁存器的禁止输入状态。

=== 分析D锁存器的行为(2)

#question[
  下图是D锁存器的另一种实现方式, 尝试分析其行为.

  #image("assets/f3/36.png")
]

该结构使用低电平有效的置位、复位信号：

- 当 `WE=0` 时，$overline(S)=overline(R)=1$，锁存器保持原值。
- 当 `WE=1` 时，$overline(S)=overline(D)$、$overline(R)=D$。因此，`D=0` 时复位，`D=1` 时置位，输出 `Q` 跟随输入 `D`。

两个控制信号不会同时为 $0$，因此不会进入禁止输入状态。

=== 搭建D锁存器

#question[
  尝试在Logisim中通过门电路搭建一个D锁存器. 搭建后, 通过仿真检查你的方案是否正确.
]

分别通过高电平有效的 SR 锁存器、低电平有效的 SR 锁存器和传输门实现 D 锁存器，如@fig:D_Latch_SR、@fig:D_Latch_NSR 和@fig:D_Latch 所示。

#figure(
  image("assets/f3/35_D_Latch_SR.svg"),
  caption: [Logisim 中通过 SR 锁存器搭建的 D 锁存器],
) <fig:D_Latch_SR>

#figure(
  image("assets/f3/35_D_Latch_NSR.svg"),
  caption: [Logisim 中通过 $overline("SR")$ 锁存器搭建的 D 锁存器],
) <fig:D_Latch_NSR>

#figure(
  image("assets/f3/35_D_Latch.svg"),
  caption: [Logisim 中通过传输门搭建的 D 锁存器 #footnote[在 Logisim 仿真中，若锁存器尚未初始化且 `WE=0`，两个反相器构成的闭合反馈回路可能因初始状态不确定，导致 `Q` 在传播计算过程中反复翻转，无法收敛到稳定状态，进而触发 Logisim 的 `Oscillation apparent` 错误。]],
) <fig:D_Latch>

=== 搭建带复位功能的D锁存器

#question[
  尝试为D锁存器添加一个用于复位的输入端和复位功能. 当复位信号有效时, D锁存器中存放的值将变为`0`.
]



增加高电平有效的复位输入 `RST`，使其优先于写使能 `WE`，分别修改三种 D 锁存器实现。

- 对于@fig:D_Latch_SR 的实现，复位时强制 `S=0`、`R=1`。原逻辑为

  $
    R & = overline(D) and "WE" \
    S & = D and "WE"
  $

  加入复位后为

  $
    R prime & = (overline(D) and "WE") or "RST" \
    S prime & = (D and "WE") and overline("RST")
  $

  对应电路如@fig:D_Latch_RST_SR 所示。

  #figure(
    image("assets/f3/36_D_Latch_RST_SR.svg"),
    caption: [Logisim 中通过 SR 锁存器搭建的带复位功能的 D 锁存器],
  ) <fig:D_Latch_RST_SR>

- 对于@fig:D_Latch_NSR 的实现，复位时强制 $overline(S)=1$、$overline(R)=0$。原逻辑为

  $
    overline(S) & = overline(D and "WE") \
    overline(R) & = overline(overline(S) and "WE")
  $

  加入复位后为

  $
    overline(S) prime & = overline(D and "WE") or "RST" \
    overline(R) prime & = overline(overline(S) and "WE") and overline("RST")
  $

  对应电路如@fig:D_Latch_RST_NSR 所示。

  #figure(
    image("assets/f3/36_D_Latch_RST_NSR.svg"),
    caption: [Logisim 中通过低电平有效的 SR 锁存器搭建的带复位功能的 D 锁存器],
  ) <fig:D_Latch_RST_NSR>

- 对于@fig:D_Latch 的传输门实现，在复位时强制写入 $0$，并打开输入传输门：

  $
    D prime & = D and overline("RST") \
       "EN" & = "WE" or "RST" \
      "NEN" & = overline("EN")
  $

  对应电路如@fig:D_Latch_RST 所示。

  #figure(
    image("assets/f3/36_D_Latch_RST.svg"),
    caption: [Logisim 中通过传输门搭建的带复位功能的 D 锁存器 #footnote[若锁存器尚未初始化且 `RST=0`、`WE=0`，反馈回路可能无法在 Logisim 仿真中收敛，进而触发 `Oscillation apparent` 错误。可先通过复位信号初始化锁存器。]],
  ) <fig:D_Latch_RST>


=== 用D锁存器实现位翻转功能

#question[
  实例化一个带复位功能的D锁存器, 并将其输出取反后作为输入. 我们预期看到D锁存器的输出将在`0`和`1`之间反复变化, 但你应该在仿真过程中看到`Oscillation apparent`的信息, 请分析原因.
]

在电路中，将带复位功能的 D 锁存器的输出 `Q` 经过非门取反后连接到输入 `D`，得到如@fig:D_Latch_Toggle 所示的电路。

#figure(
  image("assets/f3/37_D_Latch_Toggle.svg"),
  caption: [Logisim 中通过 D 锁存器实现位翻转],
) <fig:D_Latch_Toggle>

当 `RST=0`、`WE=1` 时，D 锁存器处于透明状态，输出 `Q` 会跟随输入 `D`。由于 $D=overline(Q)$，输出变化后又会经反相反馈触发下一次变化，形成无稳定逻辑解的组合反馈环。

Logisim 的事件传播因此无法收敛，出现 `Oscillation apparent`。这一现象来自透明锁存器的反馈环，并不意味着它能像触发器一样稳定地按时钟翻转。

== D触发器

=== 搭建D触发器

#question[
  尝试在Logisim中通过门电路搭建一个D触发器. 搭建后, 将时钟端口与一个按钮相连, 按钮的按下和释放分别会产生高低电平, 因此点击一次按钮可产生一个脉冲, 以此来充当时钟信号. 尝试长按按钮, 来观察主从式D触发器的工作过程.
]

由两个使能相反的 D 锁存器组成主从式 D 触发器，如@fig:D_Flip_Flop 所示。`clk=0` 时主锁存器透明、从锁存器保持；`clk=1` 时主锁存器保持、从锁存器透明。因此，输出只在时钟上升沿完成更新。

#figure(
  image("assets/f3/38_D_Flip_Flop.svg"),
  caption: [Logisim 中通过门电路搭建的主从式 D 触发器],
) <fig:D_Flip_Flop>

== 搭建带复位功能的D触发器

#question[
  尝试为D触发器添加一个用于复位的输入端和复位功能. 当复位信号有效时, D触发器中存放的值将变为 `0` .
]

将主、从锁存器都替换为带复位功能的 D 锁存器，并共用高电平有效的 `RST`，实现不依赖时钟沿的复位，如@fig:D_Flip_Flop_RST 所示。

#figure(
  image("assets/f3/39_D_Flip_Flop_RST.svg"),
  caption: [Logisim 中通过门电路搭建的带复位功能的 D 触发器],
) <fig:D_Flip_Flop_RST>

=== 用D触发器实现位翻转功能

#question[
  实例化一个带复位功能的D触发器, 并将其输出取反后作为输入. 我们预期看到D触发器的输出将在 `0` 和 `1` 之间反复变化. 尝试和上文D锁存器的结果进行对比.
]

将 D 触发器的输出 `Q` 取反后反馈至输入 `D`，如@fig:D_Flip_Flop_Toggle 所示。

#figure(
  image("assets/f3/40_D_Flip_Flop_Toggle.svg"),
  caption: [Logisim 中通过 D 触发器实现位翻转],
) <fig:D_Flip_Flop_Toggle>

在 `RST=0` 时，每个时钟上升沿使 `Q` 取反一次。由于两次时钟沿之间输出保持不变，因此不会出现透明锁存器中的持续反相反馈。

=== 搭建下降沿触发的D触发器

#question[
  上文的主从式D触发器是上升沿触发的, 尝试搭建一个下降沿触发的D触发器. 搭建后, 通过仿真检查你的方案是否正确.
]

调整时钟反相器的位置，使主锁存器在 `clk=1` 时透明，从锁存器在 `clk=0` 时透明，即可在下降沿更新输出，如@fig:D_Flip_Flop_Falling 所示。

#figure(
  image("assets/f3/41_D_Flip_Flop_Falling.svg"),
  caption: [Logisim 中通过门电路搭建的下降沿触发 D 触发器],
) <fig:D_Flip_Flop_Falling>

=== 搭建带使能端的D触发器

#question[
  尝试在Logisim中通过D触发器和若干电路, 搭建一个带使能端的D触发器. 搭建后, 通过仿真检查你的方案是否正确.
]

用两个与门、一个或门和一个非门实现输入选择：`EN=1` 时在上升沿写入 `D`，`EN=0` 时反馈原输出并保持状态，即

$
  D prime = ("EN" and D) or (overline("EN") and Q)
$

电路如@fig:D_Flip_Flop_EN 所示。

#figure(
  image("assets/f3/42_D_Flip_Flop_EN.svg"),
  caption: [Logisim 中通过门电路搭建的带使能端的 D 触发器],
) <fig:D_Flip_Flop_EN>

== 寄存器

=== 搭建4位寄存器

#question[
  尝试在Logisim中通过D触发器搭建一个4位的寄存器, 具备复位功能. 搭建后, 尝试从拨码开关向寄存器写入4位数据, 并将寄存器的输出接到七段数码管进行显示.
]

将四个带复位功能的 D 触发器并联使用，共用时钟和复位端，构成 4 位寄存器，如@fig:Register_4bit 所示。

#figure(
  image("assets/f3/43_Register_4bit.svg"),
  caption: [Logisim 中通过 D 触发器搭建的带复位功能的 4 位寄存器],
) <fig:Register_4bit>

用拨码开关设置 4 位输入，按钮产生时钟脉冲，寄存器输出接至七段数码管译码电路，测试连接如@fig:TestRegister 所示。

#figure(
  image("assets/f3/43_TestRegister.svg"),
  caption: [Logisim 中 4 位寄存器的测试电路],
) <fig:TestRegister>

=== 搭建4位计数器

#question[
  通过上述4位寄存器和之前搭建的加法器, 实现一个4位计数器, 每次时钟到来时, 寄存器中的值加1, 加到最大值时重新从 `0` 开始. 在Logisim中, 你可以通过元件库中的 `Wiring(线路)` 类别下的 `Constant(常数)` 元件实例化一个常数, 具体使用方式请RTFM.
]

将寄存器输出送入 4 位加法器的 `A` 端，设置 `B=0`、`Cin=1`，再把和位 `S` 反馈至寄存器输入。每次时钟上升沿计数值加 $1$，由于只保留低 4 位，计数器按 $0$～$15$ 循环，如@fig:Counter_4bit 所示。

#figure(
  image("assets/f3/44_Counter_4bit.svg"),
  caption: [使用 4 位寄存器和 4 位加法器搭建的 4 位计数器],
) <fig:Counter_4bit>

=== 设计数列求和电路

#question[
  尝试通过寄存器和加法器, 计算出 `1+2+...+10` 的结果. 为了容纳计算结果, 你可以考虑实现8位的寄存器和加法器.
]

先将两个 4 位寄存器并联扩展为 8 位寄存器，再将两个 4 位加法器通过进位级联扩展为 8 位加法器，如@fig:Register_8bit 和@fig:Full_Adder_8bit 所示。

#figure(
  image("assets/f3/45_Register_8bit.svg"),
  caption: [Logisim 中通过 4 位寄存器搭建的 8 位寄存器],
) <fig:Register_8bit>

#figure(
  image("assets/f3/45_Full_Adder_8bit.svg"),
  caption: [Logisim 中通过 4 位加法器搭建的 8 位加法器],
) <fig:Full_Adder_8bit>

使用 4 位计数器生成累加值，8 位寄存器在每个时钟上升沿累加计数器的旧值。由于两个寄存器共用时钟，因此在计数器达到 $11$ 时关闭写使能，最终得到 $0+1+dots.c+10=55$，电路如@fig:Accumulator_1_to_10 所示。

#figure(
  image("assets/f3/45_Accumulator_1_to_10.svg"),
  caption: [Logisim 中通过寄存器和加法器搭建的数列求和电路],
) <fig:Accumulator_1_to_10>

=== 实现电子时钟
#question[
  利用寄存器和七段数码管, 实现一个电子时钟, 具备"分"和"秒"的功能.

  Hint: 使用 `Clock(时钟)` 元件可以自动产生时钟信号, 无需像按钮那样手动点击. 你可以在Logisim元件库的 `Wiring(线路)` 类别下找到它, 具体使用方式请RTFM.
]

先用与门、或门和非门构成 4 位二选一选择器：`S=0` 时输出 `D0`，`S=1` 时输出 `D1`，如@fig:Mux_4bit_2to1 所示。

#figure(
  image("assets/f3/46_Mux_4bit_2to1.svg"),
  caption: [Logisim 中通过门电路搭建的 4 位二选一选择器],
) <fig:Mux_4bit_2to1>

再将 4 位寄存器、加法器、比较器和选择器组合成可配置计数上限的模块。只有使能输入有效时才更新计数；当计数值等于上限且使能有效时，向下一级输出进位，并在随后的有效时钟上升沿清零，如@fig:SubClock 所示。

#figure(
  image("assets/f3/46_SubClock.svg"),
  caption: [Logisim 中可设置计数上限的计数模块],
) <fig:SubClock>

最后级联四个计数模块，分别表示秒个位、秒十位、分个位和分十位，计数上限依次设为 $9$、$5$、$9$、$5$，实现 `00:00`～`59:59` 的循环显示，如@fig:DigitalClock 所示。若要与真实时间一致，还需将有效计数时钟设为每秒一个上升沿。

#figure(
  image("assets/f3/46_main.svg"),
  caption: [Logisim 中通过寄存器和七段数码管搭建的电子时钟],
) <fig:DigitalClock>
