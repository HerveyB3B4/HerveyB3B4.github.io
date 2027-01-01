#import "@cianel/core:0.1.0": doc
#show: doc.with(
  title: "长城杯初赛 WriteUp",
  date: "2026-12-27",
  slug: "great-wall-cup-writeup",
  tags: ("CTF", "Reverse", "Misc", "Crypto"),
  summary: "长城杯七题记录，包含无声回显的日志取证、EC-1000 的双周期音频分离、四道逆向题的程序分析。",
)

#set text(lang: "zh")
#set smartquote(enabled: false)

= 无声回显 — Writeup

#strong[Flag：`flag{EVIDENCE_CHA3N_BEATS_ORACLE_260913}`]

#emph[〔略〕]

== 1. 用遥测锁定真会话

`sysmon_v2.jsonl` 里的可信进程链（WS-FIN-07）：

#table(
  columns: (auto, 1fr),
  table.header([时间], [事件]),
  [01:19:40], [msedge 从 `203.0.113.44` 下载 `EdgeUpdate_KB503.exe`，SHA256 \= `00d8506e…012d2e17`],
  [01:19:49], [powershell 启动该加载器],
  [01:19:53], [生成 `edgehost.fixture`（PID 7348）〔略〕],
  [01:20:00], [PID 7348：`10.26.9.83 → 198.51.100.83:8443`（遥测中唯一的 C2 外联）],
  [01:25:00 起], [PID 7348 的 DNS 外传全部属于 `wsf079c3.3db34139.*.sync.edge-sync-services.net`],
)

pcap 里另有多条 8443 会话和 DNS 流，都没有遥测佐证，是干扰项。

== 2. 加载器里的密钥派生说明

重组 HTTP 响应（6671 字节，哈希与 Sysmon 一致）：

#emph[〔略〕]

== 5. 重组 DNS 并解开 BND2

#emph[〔略〕]

明文是 ZIP，含 `incident_report.txt`、`host_inventory.txt`、`screen_capture.png`。

== 6. 拼接 flag

#image("assets/great-wall-cup/silent-echo-evidence.png", width: 100%, alt: "图 1-1：无声回显 BND2 容器解出的真实截图证据")

报告说明 flag 分两段：

- FLAG-A（截图黄字）：`flag{EVIDENCE_CHA3N_`

- FLAG-B（RGB 逐像素 LSB，格式 `LSB1 | len(2) | data | check(8)`）：`BEATS_ORACLE_260913}`

LSB 末尾 8 字节 `6ef7ef5622a6e8a1` 等于 `sha256(FLAG-A + FLAG-B)` 的前 8 字节，可以确认截图里是 `CHA3N` 而不是 `CHAIN`。

== 假 flag

#table(
  columns: (1fr, 1fr, 1fr),
  table.header([来源], [内容], [排除理由]),
  [DNS `b08a23fa`，C2 `198.51.100.78`，implant `WSF07-9C31A8`], [`flag{Evidence_Chain_Unlocked_260913}`], [同一主机，但 Sysmon 没有对应外联和 DNS 记录],
  [DNS `9bb235ff`，主机 WS-FIN-11], [`flag{Session_Key_Verified_260913}`], [主机不是 WS-FIN-07],
)

`f30ea09f` 和 `3d846232` 两个容器没有解开：现有的三个密码都不匹配，且它们同样没有遥测佐证。

= ARX-ZUC-256 WriteUp

```
flag{f7cdc733-c18f-4d24-a62b-747dc2e46b27}
```

#emph[〔略〕]

= CorrugatedLabyrinth WriteUP

#quote(block: true, quotes: false)[
  附件：`CorrugatedLabyrinth/challenge`（x86-64 PIE，动态链接 libc，无符号） \
  求解脚本：`CorrugatedLabyrinth_solve.py`（标准库 + gcc，直接读 zip）
]

#strong[远程真 Flag]

```
flag{ialilut2hkbmR16G9uiPMHKOPiLhidxH}
```

== 1. 外层：输入、反调试、输出

`main`（`0x1b060`）流程：

#text("1.") `clock_gettime(CLOCK_MONOTONIC_RAW)` 记录起始时间。

#emph[〔略〕]

#text("4.") `read(0, buf, 0x40)`：长度必须是 32，或 33 且最后一字节为 `\n`。

#text("5.") 构建 4 张 S 盒、外层 VM 程序，然后通过“蹦床”调用校验链。

#text("6.") 成功：输出 `"flag{" + 输入 + "}\n"`（字符串都与 `0x2f` 异或存放）；失败：`Verify Failed`。

所以 #strong[flag 就是 `flag{32 字节输入}`]。

#emph[〔略〕]

外层指令共 65 条（`n=65`，各段边界是 `n/2, 12n/16, 13n/16 ...`）。

== 2. 外层 VM（`0x3d2d0`）

#emph[〔略〕]

状态是 8 个 32 位字 `st[0..7]`，初值就是 32 字节输入（小端）。

#emph[〔略〕]

== 3. 微 VM（`B(i)`，`0x3d430`）

#emph[〔略〕]

栈机语义（栈深 32，越界的指令静默跳过〔略〕）：

#table(
  columns: (auto, 1fr, auto, 1fr),
  table.header([op], [作用], [op], [作用]),
  [1], [push C\[a&15\]], [9], [top \>\>\= a&31],
  [2], [push st\[a&7\]], [10], [top \= Sbox\[a&3\] 逐字节代换],
  [3], [st\[a&7\] \= pop], [11], [pop],
  [4/5], [x+y / x\^y], [12], [dup],
  [6], [top - second], [13], [swap],
  [7], [x\*y], [14], [push st\[(ctr+a)&7\]],
  [8], [top \= rol(top, a)], [15], [push a（11 位立即数）],
)

#emph[〔略〕]

= Keeper WriteUp

```
〔略〕
flag{de48b271628ab0c7112aebfe06a0a14a}
```

#emph[〔略〕]

== 1. 两个程序的分工

- `ward.exe` 只是外壳。它读入 32 个字符并转成大写，然后调用两个桩函数：`0x140016c80`（校验）和 `0x140016ca0`（取 flag）。桩函数里只有 `mov rcx, 魔数; int3; ret`。

- `keeper.exe` 以调试器身份启动 ward，在 `0x140001010` 处理这两个 `int3`，算出结果写回 RAX。校验主函数是 `0x140005130`，flag 函数是 `0x140001db0`。

#emph[〔略〕]

== 3. 虚拟机

解出的代码是栈式虚拟机，共 32 个操作码槽位。每条指令的解码依赖上一条已解码的指令、PC 和密钥流。共三段字节码：

#table(
  columns: (auto, 1fr, 1fr),
  table.header([段], [地址], [指令字数]),
  [0], [`0x1400244e0`], [0x2767],
  [1], [`0x140038020`], [0x809],
  [2], [`0x14003c070`], [0xa04],
)

字节码里有大量垃圾运算和恒真谓词。

#emph[〔略〕]

== 6. 验证

- 25 个随机序列号上，代数模型与虚拟机模拟器的全部比较值一致。

- 用 C 程序加载 keeper.exe 映像，直接执行其原始机器码：三段都返回 1，失败标志为 0，flag 函数输出同一个 flag。改动一位后三段都返回 0。

- 没有在 Windows 上完整运行过 keeper.exe（本机是 Linux，没有 Wine）。

= 蜃楼回廊（REV-02）WriteUp

```
flag{0ae7c4d2-bedd-4009-86cf-b69f3e06ddb0}
```

#emph[〔略〕]

#line(length: 100%, stroke: 0.5pt + gray)

== 1. 总览

附件 `loom` 是静态链接、去符号的 x86-64 ELF（非 PIE，虚拟地址减 0x400000 即文件偏移）。用法：

```
./loom <256 位十六进制>      或      ./loom 'flag{<256 位十六进制>}'
```

整体结构：

#emph[〔略〕]

16 关的校验逻辑分别跑在 4 种虚拟机上：

#table(
  columns: (1fr, 1fr),
  table.header([VM], [关卡]),
  [自定义 VM（指令逐条加密）], [0, 4, 10, 15],
  [eBPF], [1, 5, 8, 12],
  [RISC-V RV32IM], [2, 6, 9, 13],
  [WebAssembly], [3, 7, 11, 14],
)

#line(length: 100%, stroke: 0.5pt + gray)

== 2. main 的前置部分

#emph[〔略〕]

=== 2.3 反调试与输入格式

- `argc != 2` 时返回 2。

#emph[〔略〕]

- 参数长度为 0x100 时按十六进制解析（大小写均可）；长度为 0x106 时要求以 `flag{` 开头、第 0x105 字节是 `}`。最终得到 128 字节。

#line(length: 100%, stroke: 0.5pt + gray)

#emph[〔略〕]

== 4. 四种虚拟机

每个 VM 都把 128 字节输入放在内存开头，把关卡自带的数据区放在固定地址：

#table(
  columns: (auto, 1fr, 1fr, 1fr),
  table.header([VM], [字节码格式], [输入 / 数据区地址], [成功条件]),
  [自定义], [`seed u64, code_len u32, data_len u32, code, data`], [0 / 0x100], [执行到 halt，且 `mem64[0x40] == 0`],
  [eBPF], [`code_len u32, data_len u32, code, data`], [0 / 0x100（栈在 0x100000，r10 \= 0x101000）], [`exit` 后 `mem64[0x40] == 0`],
  [RV32IM], [同上], [0x80000000 / 0x80000100（代码在 0，sp \= 0xfff0）], [写 `0xf000000c` 的值累加后为 0，写 `0xf0000010` 时停机],
  [Wasm], [同上（模块头 `\0asm` 版本 1）], [参数指针 / 0x1000], [函数返回 0],
)

自定义 VM 和 RV32 都有 20,000,000 步的执行上限。

=== 4.1 自定义 VM（0x434ac0）

指令定长 8 字节：`op, ra, rc, _, imm32`，16 个 64 位寄存器，外加一个比较标志位。难点在于每条指令都单独加密：

#emph[〔略〕]

操作码：

#table(
  columns: (auto, 1fr, auto, 1fr),
  table.header([op], [含义], [op], [含义]),
  [0], [`ra = imm`], [16], [`ra %= rc`],
  [1], [`ra = rc`], [17], [`ra = rol(ra, rc)`],
  [2/3/4], [`ra = load8/32/64[rc+imm]`], [18], [`ra = mem8[rc + (ra & 0xff)]`（查表）],
  [5/6/7], [`store8/32/64[rc+imm] = ra`], [19], [`ra = gfmul(ra, rc)`，GF(2⁸)/0x11b],
  [8/30], [`ra += rc`], [20], [`flag = ra < rc`],
  [9], [`ra -= rc`], [21], [`if flag: pc = imm`],
  [10/31], [`ra ^= rc`], [22], [`if ra != rc: pc = imm`],
  [11/12], [`&`, `|`], [23], [`pc = imm`],
  [13/14], [`<<`, `>>`], [24], [`ra += imm`],
  [15], [`ra *= rc`], [25–29], [halt],
)

=== 4.2 eBPF（0x437150）

标准 eBPF 指令集，提供 4 个 helper：`call 1/2/3` 是从 r1 指向的地址读 64/32/8 位，`call 4` 是把 r2 写到 `*(u64*)r1`。

=== 4.3 RV32IM（0x433250）

标准 RV32I 加 M 扩展。

=== 4.4 WebAssembly（0x435240）

一个精简的解释器：校验模块头后取代码段里的函数体执行，实现了 i32/i64 的整数运算、load/store、局部变量和控制流指令，足够跑这 4 关（都只有一个函数）。

#emph[〔略〕]

#line(length: 100%, stroke: 0.5pt + gray)

#emph[〔略〕]

= EC-1000 —— XH-80 虚拟机、双周期音频分离与四关拆解

#table(
  columns: (auto, 1fr),
  table.header([项目], [信息]),
  [#strong[题目方向]], [Reverse + Misc / 自研虚拟机 / 音频信号处理 / 可逆位运算],
  [#strong[附件内容]], [`EC-1000/原题/EC1000_linux_x86_64`（静态非 PIE ELF，SHA-256 `83919911…263949e`）、`说明书.txt`、`README.txt`],
  [#strong[核心考点]], [XH-80 预取流水线轨迹提取、双周期 STFT 相干谱减、72 组可逆位运算与幂零倍增求逆、汉典检字],
  [#strong[复现脚本]], [〔略〕、`verify_sample.py`],
  [#strong[四关钥匙]], [`GRFOT5F9` / `芹菜榴莲企鹅酱油蚂蚁骆驼蜡烛` / `367C3DA1D4055E3297D477F376D0B7B0` / `61732-rnoiv-jaio`],
  [#strong[最终 Flag]], [`flag{ec1000_aa35lbt67zucekwjs4ctmoz}`],
)

#quote(block: true, quotes: false)[
  #strong[归并说明]：本文以 `EC-1000-完整WriteUP.md` 为叙事主干，融合了实操版 `WriteUP.md` 中最直观的“第三关前三步正向手算轨迹表”与“末尾四步逆推示例表”，并去掉了与本机强绑定的绝对路径。
]

#strong[EC-1000] 是一道很有复古情怀的逆向题：它把自己伪装成一台 1998 年的「星火 EC-1000 电子词典」，用 #strong[5 个链式固件槽位] 把虚拟机、语音去噪、代数求逆和汉字检索串成一条线：

```text
槽位 0（开机应答码）→ 槽位 1（TAPE.WAV 语音）→ 槽位 2（16B 校准字）→ 槽位 3（汉典检字）→ 槽位 4（真 Flag）
```

静态 `strings` 搜出来的 `flag{...}` 全是诱饵，而且从第二关起#strong[连续输错 5 次就自锁重启]，硬撞和补丁跳转统统无效，只能老老实实一把一把把真钥匙拿全。

== 一、先升维：用五个宿主锚点看穿 XH-80 虚拟机

宿主二进制只是个模拟器，真正跑业务的是内部定制的 32 位微控制器 #strong[XH-80]。不必死磕两百多 KB 的宿主汇编，盯住这五个锚点就能直接站在虚拟指令层看代码：

#table(
  columns: (auto, auto, 1fr),
  table.header([宿主地址], [作用], [使用技巧与避坑]),
  [`0x401f40`], [单步取指与分发], [〔略〕],
  [`0x401400`], [宿主读行（`svc #3`）], [〔略〕],
  [`0x402af0`], [`push` 处理分支], [#strong[预增坑]：分发前 PC 已提前 +4〔略〕],
  [`0x4755e0`], [寄存器组 `R0..R15`], [16 个 32 位小端字连续排布，`R4` 在 `0x4755f0`],
  [`0x46c5e0`], [32 KiB 虚拟 RAM], [`0x8000..0xbfff` 镜像回低 16 KiB；#strong[地址复用坑]：不同槽位会复用同一段虚拟 PC，采样务必标明第几次读行],
)

== 二、第一关：查表抓出开机应答码

仔细读附带的 `说明书.txt` 就能发现捷径：开机应答码直接由机身序列号推导出来——也就是说程序停下来等你输入前，8 位答案早就算好了！

在 `0x401400` 截停开机过程，录下 3,095 条虚拟指令。先验明内存布局：开头往 `0x0200` 写入机身序列号 `ECA1-105D-8B53-5`，紧接着在 `0x0210` 写入 36 字节 Base-36 字符表 `0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ`。随后在虚拟 PC `0x045c` 处的 `ldb r4, [r4]` 精确查表 8 次：

```text
访存地址 : 0x0220  0x022b  0x021f  0x0228  0x022d  0x0215  0x021f  0x0219
读出字节 : 0x47    0x52    0x46    0x4F    0x54    0x35    0x46    0x39
对应字符 :   G       R       F       O       T       5       F       9
```

#quote(block: true, quotes: false)[
  #strong[易错字符提醒]：第 4 位字节是 `0x4F`，也就是大写字母 #strong[`O`]，不是数字 `0`（`0x30`）。
]

第一关钥匙：#strong[`GRFOT5F9`]。输入后槽位 1 解封，在当前目录吐出 `TAPE.WAV`。

== 三、第二关：双周期音频分离，听清最易错的第 6 词

裸听 `TAPE.WAV`（8 kHz / 16-bit 单声道，长约 8.48 s）像菜市场一样嘈杂——三四路人声叠在一起。做完自相关周期检测，伪装瞬间破功：两路最吵的背景人声其实是#strong[短循环录音]，周期分别约 #strong[2.20 s（17,610.6 采样点）] 和 #strong[3.79 s（30,356 采样点）]，唯独语速最慢的目标女声从头到尾不重复！

于是直接上一套干净的三步 DSP 分离管线（`clean_tape.py`）：

+ #strong[`arctanh` 去削波]：原始混音做了软削波，直接按周期相减效果不好。先执行 `x̃[n] = 0.6 · arctanh(clip(x[n]/0.923, -0.998, 0.998))` 恢复线性可加性。

+ #strong[双周期 STFT 相位相干谱减]：以窗长 320、帧移 16、N\_fft \= 512 做高时间分辨率 STFT，按 `(17610.6, 30356, 17610.6)` 连剥三轮。估计背景模板时用逆幅值权重防止目标女声渗入，仅对相位余弦相干度 `c > 0.25` 的时频点执行谱减。

+ #strong[预加重与 30 ms 门控]：一阶预加重 `y[n] = x̂[n] - 0.83 · x̂[n-1]` 拉起被盖住的高频清辅音，再对 7 个目标词段加 30 ms 软门控导出 `听写版.wav`。

#image("assets/great-wall-cup/ec1000-audio.png", width: 100%, alt: "EC-1000 第二关 TAPE.WAV 双周期音频分离前后对比图")

七个双音节词的时间轴如下：

#table(
  columns: (1fr, auto, 1fr, auto),
  table.header([时间（秒）], [词语], [时间（秒）], [词语]),
  [0.59–1.36], [芹菜], [1.64–2.47], [榴莲],
  [2.89–3.56], [企鹅], [3.84–4.58], [酱油],
  [4.87–5.60], [蚂蚁], [5.93–6.70], [#strong[骆驼]],
  [7.04–7.81], [蜡烛], [], [],
)

#quote(block: true, quotes: false)[
  #strong[最容易翻车的第 6 词（5.93–6.70 s）]：背景元音恰好糊住了「驼」字声母 `t` 的送气爆破，降噪不到位极容易听成「烈火」。经去削波、相干谱减和 `0.83` 预加重拉出清辅音轮廓后，可以确凿听清是 #strong[「骆驼」]。
]

第二关钥匙（无空格）：#strong[`芹菜榴莲企鹅酱油蚂蚁骆驼蜡烛`]。过关后屏幕显示第三关目标：

```text
目标: 90AA93AA AE36B620 304A460C CD6B632F
```

== 四、第三关：看着唬人，其实 72 组全可逆

#emph[〔略〕]

喂进一个 16 字节互异探针 `000102030405060708090A0B0C0D0E0F`，观察字节怎么流动。

#table(
  columns: (1fr, auto, auto, auto, auto),
  table.header([虚拟 PC（执行前）], [R4], [R5], [R6], [R7]),
  [`0458`], [`00010203`], [`04050607`], [`08090A0B`], [`0C0D0E0F`],
  [`045C`], [`00010203`], [`04050607`], [`08090A0B`], [`04040404`],
  [`0474`], [`00010203`], [`04050607`], [`0B0A0908`], [`04040404`],
  [`0488`], [`00010203`], [`04050607`], [`85048405`], [`04040404`],
  [`0788`], [`EF231DDF`], [`B7651407`], [`FC964B58`], [`7F096B91`],
)

前三步手算就能把虚张声势彻底拆穿：

+ `0458`：`R7 -= R6`，得 `04040404`；

+ `045C–0478`：用大端写进镜像地址 `0x8f00`，切小端读回，再切回大端——净效果其实就是 #strong[`bswap`]！

+ `047C–0484`：`R6 = rol(R6, R5 & 31)`，左移 7 位得 `85048405`。

整段 204 条虚拟指令里，那些唬人的 `clz`/`ctz`/`popcnt` 全只写了死寄存器 `r8`（共 14 条死代码直接删掉）。

#emph[〔略〕]

不到 1 毫秒倒推完 72 步，得到第三关唯一答案：#strong[`367C3DA1D4055E3297D477F376D0B7B0`]。

== 五、第四关：查《汉典》「饕」字收官

屏幕给出字头 #strong[「饕」]（`U+9955`），`说明书.txt` 早就说了内置检字表与《汉典》一致，直接查条目按 `四角号码-仓颉码-郑码` 拼接：

- 四角号码（完整 5 位）：`61732`

- 仓颉码（小写）：`rnoiv`（第 3 位是字母 #strong[`o`]）

- 郑码（小写）：`jaio`（末位也是字母 #strong[`o`]）

第四关钥匙：#strong[`61732-rnoiv-jaio`]。

== 六、四关汇总与沙箱实测截图

#table(
  columns: (auto, 1fr, 1fr),
  table.header([关卡], [钥匙], [易混淆字符提醒]),
  [1\. 开机应答码], [`GRFOT5F9`], [第 4 位是大写字母 #strong[`O`]，不是 `0`],
  [2\. 语音卡带], [`芹菜榴莲企鹅酱油蚂蚁骆驼蜡烛`], [第 6 词是「#strong[骆驼]」，不是「烈火」],
  [3\. 16B 校准字], [`367C3DA1D4055E3297D477F376D0B7B0`], [无 `0x` 前缀，32 位十六进制],
  [4\. 汉字检字码], [`61732-rnoiv-jaio`], [两处都是小写字母 #strong[`o`]，不是 `0`],
  [#strong[最终 Flag]], [#strong[`flag{ec1000_aa35lbt67zucekwjs4ctmoz}`]], [`aa35` 后是小写字母 #strong[`l`]，不是 `1`],
)

#emph[〔略〕]

#image("assets/great-wall-cup/ec1000-cli.png", width: 100%, alt: "EC-1000 校准验证与 bwrap/GDB 四关通关终端截图")

= Vault WriteUp

```
flag{04ccfa2ba267828e1147c22474543ca1}
```

#emph[〔略〕]

== 1. 总览

附件 `Vault.zip`（110,302 字节）内含单个 PE32+ x64 可执行文件 `vault.exe`（183,296 字节，SHA-256 `485cdbf1696ed17c178dade109862954fdb49ca64082554a06f6579e6ded720a`）。

#table(
  columns: (auto, 1fr),
  table.header([PE 属性], [值]),
  [`ImageBase`], [`0x140000000`],
  [`EntryPoint` RVA], [`0x0040a0`],
  [`SizeOfImage`], [`0x032000`],
  [`DllCharacteristics`], [`0x8120`],
  [静态导入表], [仅 `KERNEL32.dll`（103 个函数，无导出/重定位/延迟导入）],
  [TLS 目录], [`0x029500..0x029528`（`IndexVA=0x14002d5e0`，回调表 `0x14001c3d8 -> {0x140001010, ...}`）],
)

节表布局：

#table(
  columns: (auto, auto, auto, auto, auto, 1fr, auto),
  align: (left, left, right, right, right, left, right),
  table.header([节名], [VA], [VirtualSize], [RawPtr], [RawSize], [Characteristics], [原始熵 (bits/B)]),
  [`.text`], [`0x001000`], [`0x01a200`], [`0x000400`], [`0x01a200`], [`0x60000020`（RX）], [6.6791],
  [`.rdata`], [`0x01c000`], [`0x00fff6`], [`0x01a600`], [`0x010000`], [`0x40000040`（R）], [6.1492],
  [`.data`], [`0x02c000`], [`0x002714`], [`0x02a600`], [`0x000c00`], [`0xc0000040`（RW）], [1.9732],
  [`.pdata`], [`0x02f000`], [`0x001608`], [`0x02b200`], [`0x001800`], [`0x40000040`（R）], [4.7204],
  [`.fptable`], [`0x031000`], [`0x000100`], [`0x02ca00`], [`0x000200`], [`0xc0000040`（RW）], [0.0000],
)

#emph[〔略〕]

`0x16a0` 中的输入归一化逻辑（`0x1717..0x1788`）：调用 `fgets(buf, 0x80, stdin)`，逐字节检查若 `al <= 0x2d` 且位掩码 `0x200100002600` 的第 `al` 位为 `1`，则跳过该字符。被置位的 5 个比特精确对应：

#table(
  columns: (1fr, 1fr, 1fr),
  align: (right, left, left),
  table.header([bit], [十六进制], [字符]),
  [9], [`0x09`], [`\t`],
  [10], [`0x0a`], [`\n`],
  [13], [`0x0d`], [`\r`],
  [32], [`0x20`], [`' '`],
  [45], [`0x2d`], [`'-'`],
)

剩余字符若落在 `'a'..'z'`（`(al - 0x61) <= 0x19`）则减 `0x20` 转大写；最终长度必须恰好为 `16`，否则直接输出 `Invalid serial.` 并返回 `1`。

#line(length: 100%, stroke: 0.5pt + gray)

== 4. 内层 24 操作码 VM 与蜜罐分流

#emph[〔略〕]

=== 4.2 查表初始化 `0x19540` 与 VM 架构 `0x1a0e0`

`0x19540` 动态分配并填充两张 256 项 `u64` 查找表：

- #strong[`[0x2d480]` Base32 逆表 `inv_tbl`]：字母表 `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`（去掉易混淆的 `I/O/0/1`），大小写字母及数字 `2..9` 共 56 个有效字节映射到 `0..31`，其余 200 字节填 `0xff`。

#emph[〔略〕]

=== 4.3 24 个操作码完整映射表（验证自 `0x1a7b7..0x1a908`）

#table(
  columns: (auto, auto, auto, 1fr),
  align: (right, left, left, left),
  table.header([编号], [助记符], [Handler RVA], [语义]),
  [0], [`mov_lo`], [`0x19ad0`], [`r[dst] = imm`（零扩展 32 位）],
  [1], [`or_hi`], [`0x19ae0`], [`r[dst] |= imm << 32`],
  [2], [`load_ser`], [`0x19ab0`], [`r[dst] = serial[r[src] & 0xff]`],
  [3], [`add`], [`0x198c0`], [`r[dst] = (r[dst] + r[src]) mod 2^64`],
  [4], [`sub`], [`0x19c40`], [`r[dst] = (r[dst] - r[src]) mod 2^64`],
  [5], [`imul`], [`0x19b30`], [`r[dst] = (r[dst] * r[src]) mod 2^64`],
  [6], [`xor`], [`0x19ca0`], [`r[dst] ^= r[src]`],
  [7], [`and`], [`0x198e0`], [`r[dst] &= r[src]`],
  [8], [`or`], [`0x19b50`], [`r[dst] |= r[src]`],
  [9], [`shl`], [`0x19c00`], [`r[dst] = (r[dst] << (r[src] & 63)) mod 2^64`],
  [10], [`shr`], [`0x19c20`], [`r[dst] >>= (r[src] & 63)`],
  [11], [`rol`], [`0x19b70`], [`r[dst] = rol64(r[dst], r[src] & 63)`],
  [12], [`ror`], [`0x19b90`], [`r[dst] = ror64(r[dst], r[src] & 63)`],
  [13], [`mov`], [`0x19b20`], [`r[dst] = r[src]`],
  [14], [`dyn_op`], [`0x19b00`], [`mode != 0` 时 `r[dst] += r[src]`，否则 `r[dst] ^= r[src]`],
  table.cell(colspan: 4)[〔略〕],
  [18], [`jeq`], [`0x19980`], [若 `r[dst] == r[src]` 则跳 `target`],
  [19], [`jne`], [`0x19a40`], [若 `r[dst] != r[src]` 则跳 `target`],
  [20], [`jmp`], [`0x199f0`], [无条件跳 `target`],
  table.cell(colspan: 4)[〔略〕],
  [23], [`fail_halt`], [`0x19900`], [`r6 |= 1; halt = 1`],
)

#line(length: 100%, stroke: 0.5pt + gray)

#emph[〔略〕]

== 6. Flag 计算与实测验证

#emph[〔略〕]

得到：

```
flag{04ccfa2ba267828e1147c22474543ca1}
```

在未修改的 `vault.exe`（SHA-256 `485cdbf1696ed17c178dade109862954fdb49ca64082554a06f6579e6ded720a`）上的离线实测结果（`dynamic/final_verify.txt` 与 `dynamic/baseline_probe.txt`）：

#table(
  columns: (1fr, auto, auto, 1fr),
  align: (left, right, right, left),
  table.header([输入], [返回码], [耗时], [stdout]),
  [`0000-0000-0000-0000\n`], [`1`], [0.1582s], [`serial: Invalid serial.\r\n`],
  [〔略〕], [`0`], [0.0767s], [`serial: flag{04ccfa2ba267828e1147c22474543ca1}\r\n`],
  [〔略〕], [`0`], [0.0792s], [`serial: flag{04ccfa2ba267828e1147c22474543ca1}\r\n`],
  [〔略〕], [`1`], [0.0693s], [`serial: Invalid serial.\r\n`],
)

#line(length: 100%, stroke: 0.5pt + gray)

#emph[〔略〕]
