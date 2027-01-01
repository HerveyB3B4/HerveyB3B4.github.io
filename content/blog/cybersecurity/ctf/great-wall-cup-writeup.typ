#import "@cianel/core:0.1.0": doc
#show: doc.with(
  title: "长城杯 WriteUp",
  date: "2026-12-27",
  tags: ("CTF", "Reverse", "Misc", "Crypto"),
  summary: "长城杯七题记录，包含无声回显的日志取证、EC-1000 的双周期音频分离、四道逆向题的程序分析和各题最终 flag。",
)

#set text(lang: "zh")

以下七题均附比赛时取得的最终 flag。无声回显和 EC-1000 详写取证、信号处理及校验过程。其余逆向题着重分析程序结构和执行记录，省略涉及密码保护的求解步骤。ARX-ZUC-256 仅收录结果。

= 无声回显

附件里有一份主机日志 `sysmon_v2.jsonl` 和一份流量包 `incident_c2_v2.pcap`。先用日志确认进程，再到流量包中找对应的连接。仅在 `WS-FIN-07` 上，目的端口为 8443 的记录就有 33 条，按端口筛选还不够。

== 用 ProcessGuid 关联事件

从文件创建事件开始，按 `UtcTime` 排序。浏览器写入 `EdgeUpdate_KB503.exe` 后，PowerShell 启动了该文件。随后出现的 `edgehost.fixture` 对应 PID 7348。找到它的进程创建事件后，按 `ProcessGuid` 关联后续记录，可以避免 PID 复用带来的误判。

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([时间（UTC）], [EventID], [事件]),
    [01:19:40.000], [11], [Edge 写入 `EdgeUpdate_KB503.exe`],
    [01:19:49.000], [1], [PowerShell 启动下载的程序],
    [01:19:53.000], [1], [创建 `edgehost.fixture`，PID 为 7348],
    [01:19:53.200], [13], [该进程写入注册表],
    [01:19:55.000], [22], [发出第一条 DNS 查询],
    [01:20:00.010], [3], [建立目的端口为 8443 的连接],
    [01:25:00.000–01:25:49.247], [22], [集中发出 269 条 DNS 查询],
  ),
  caption: [WS-FIN-07 的进程与网络事件],
)

这里有两个容易混淆的时间点。第一条 DNS 查询发生在连接建立之前，真正密集的查询出现在约五分钟后。只截取下载前后一分钟的流量，会漏掉后面整组数据。

下面的代码直接读取原始压缩包，按主机、进程实例和事件类型统计。

```python
import json
from collections import Counter
from zipfile import ZipFile

with ZipFile("无声回显.zip") as z:
    events = [json.loads(line) for line in z.read("sysmon_v2.jsonl").splitlines()
              if line.strip()]

host = [e for e in events if e["Computer"] == "WS-FIN-07"]
proc, = [e for e in host if e["EventID"] == 1
         and e["Image"].endswith(r"\edgehost.fixture")]
related = [e for e in host if e["ProcessGuid"] == proc["ProcessGuid"]]
dns = [e for e in related if e["EventID"] == 22]

print(len(events), len(host), len(related))
print(Counter(e["EventID"] for e in related))
print(Counter(e["UtcTime"][11:16] for e in dns))
```

2 689 条日志里，882 条属于目标主机，其中 273 条属于该进程。进程创建、注册表写入和网络连接各 1 条，另外 270 条都是 DNS 查询。这样就能把 33 条候选连接缩小到 1 条，再按时间、源地址、目的地址和端口与抓包记录核对。

== 核对分片

针对携带分片的那组 DNS 记录，先按序号分组，再校验 CRC。序号 `0` 和 `11` 各有一个校验失败的副本。此处若直接用 `parts[seq] = data` 存储，后一条会覆盖前一条，结果就取决于分片到达顺序。

保留校验通过的副本，再检查序号 `0` 至 `15` 是否连续。这里要区分三个数，270 是进程的 DNS 查询总数，269 是集中查询时段的记录数，16 是这一组需要核对的序号数。把查询总数当作分片数，后面的长度就对不上了。

== 从图片核对两段结果

记录中的报告把结果分成两部分。第一部分直接印在截图上，第二部分藏在像素里。先记下黄色文字 `flag{EVIDENCE_CHA3N_`，其中 `3` 的字形很容易误读成 `I`，这个位置先留到最后核对。

第二部分按像素顺序取 RGB 三个通道各自的最低位。每个像素提供 3 比特，拼成字节后，开头四个字节应当是 `LSB1`。后面依次是 2 字节长度、正文和 8 字节校验值。这里可以用文件头检查位序，读不到 `LSB1` 时先检查通道顺序和字节内的高低位顺序。

这份记录的正文是 `BEATS_ORACLE_260913}`，共 20 字节。整个结构占 `4 + 2 + 20 + 8 = 34` 字节，即 272 比特。按每像素 3 比特计算，需要读到第 91 个像素，最后一个像素只用前两位。直接读满 91 个像素会多出一位，截取时以结构中的长度为准。

把截图文字与正文按原样拼接，中间不要加换行。计算 SHA-256，取摘要的前 8 个字节，与图片中的校验值逐字节比较。

```python
from hashlib import sha256

part_a = b"flag{EVIDENCE_CHA3N_"
part_b = b"BEATS_ORACLE_260913}"
check = bytes.fromhex("6ef7ef5622a6e8a1")
assert sha256(part_a + part_b).digest()[:8] == check
print((part_a + part_b).decode("ascii"))
```

校验通过，截图中对应的字符是数字 `3`。这里取的是 8 个原始字节，写成十六进制正好是 16 个字符。上面展开了主机取证和图片校验两部分，中间的加密数据恢复过程省略。

*最终 flag*　`flag{EVIDENCE_CHA3N_BEATS_ORACLE_260913}`

= ARX-ZUC-256

这道题属于 Crypto。附件包含题目说明和 `data.json`，记录了侧信道测量与故障轨迹两类数据。这里保留比赛结果，略去密钥恢复过程。

*最终 flag*　`flag{f7cdc733-c18f-4d24-a62b-747dc2e46b27}`

= CorrugatedLabyrinth

== 从输入字节还原初始状态

程序把 32 字节输入按小端序分成 8 个无符号 32 位字。先固定一个容易检查的样本，把输入偏移、状态字编号和组号对应起来。用连续的字节 `00 01 02 … 1F` 做离线字节序检查，开头四字节表示 `0x03020100`，最后四字节表示 `0x1F1E1D1C`。

```python
from struct import pack, unpack

sample = bytes(range(32))
words = unpack("<8I", sample)
assert words[0] == 0x03020100
assert words[7] == 0x1F1E1D1C
assert pack("<8I", *words) == sample
```

这个样本只用来检查内存布局。若第一项读成了 `0x00010203`，从第一轮开始就会出现偏差，后面再对指令也找不到原因。

== 两层虚拟机的执行记录

附件 `challenge` 是一个 Linux ELF64 程序。外层虚拟机以 16 位为一个指令字，内层采用栈机模型。两层都有各自的指令编号，记录时需要同时保留外层轮次和内层指令下标。

内层每轮执行 144 条指令。按每 18 条一组拆开，恰好得到 8 组，分别对应 8 个状态字。设内层指令下标从 0 开始，用 `group, offset = divmod(i, 18)` 就能确定该指令属于哪一组、位于组内的哪个位置。

#figure(
  table(
    columns: (1fr, 1fr, 1fr),
    table.header([指令下标], [分组], [组内下标]),
    [0–17], [0], [0–17],
    [18–35], [1], [0–17],
    [36–53], [2], [0–17],
    [54–71], [3], [0–17],
    [126–143], [7], [0–17],
  ),
  caption: [内层虚拟机的指令下标示例],
)

以相邻的下标 53 和 54 为例，前者是第 2 组的末条指令，后者已经进入第 3 组。对比同一轮内各状态字的处理过程，应该固定组内下标，比较相隔 18 条的指令。对比不同轮次时，则固定组号和组内下标。

== 区分本地回显与远程结果

本地程序校验通过后，会把输入的 32 个字符原样放进 `flag{…}`。因此本地输出能说明这组输入通过了校验，却不能据此确定平台接受的 flag。比赛记录里保留了两份输出，最终提交的是服务端返回的那一份。

*最终 flag*　`flag{ialilut2hkbmR16G9uiPMHKOPiLhidxH}`

= Keeper

== 两个进程各做了什么

`ward.exe` 读取 32 个字符，统一转换为大写，再依次请求校验和输出。两个调用点都很短，只看这个进程，找不到与返回值对应的计算过程。

另一个程序 `keeper.exe` 以调试器身份启动 `ward.exe`。当后者触发断点事件时，前者接收事件并计算结果，将返回值写回 `RAX`。把这两个进程的记录按事件顺序放在一起，一次调用的输入和返回值就对应上了。

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header([阶段], [ward.exe], [keeper.exe]),
    [输入], [读取字符并统一大小写], [等待调试事件],
    [校验], [触发第一处断点事件], [计算校验结果并返回],
    [输出], [校验通过后请求输出], [处理第二次请求并返回内容],
  ),
  caption: [Keeper 的双进程事件顺序],
)

== 把两个进程的记录对齐

对一次输入，按「读取原文、统一大小写、校验返回、输出返回」四个时刻记录结果。比如输入里的 `aB09` 经处理变成 `AB09`，长度仍为 4。对照两份记录时需要比较转换后的内容，否则同一次输入也会被误判成两个不同样本。

虚拟机的三段指令流分别包含 `0x2767`、`0x809`、`0xA04` 个指令字，换成十进制是 10 087、2 057、2 564。这里的单位是指令字。三段合计 14 708 个指令字，统计时不要把它当成执行步数。分支可能跳过某些指令，循环也可能反复执行同一条指令。

实际比较时用「段号、该段内第几次比较、左右操作数」标识一条记录。例如两份记录都执行到了第三次比较，但左操作数已经不同，此时应回看第二次比较与第三次比较之间的状态变化。若其中一份记录少了一次比较，则要先核对前一个分支的执行路径。

== 验证虚拟机模型

`keeper.exe` 内部使用栈式虚拟机，指令分发表有 32 个槽位。验证时，分别记录解释器和简化模型每次比较用到的值，再按执行顺序逐项核对。

如果只比较程序最终是否接受输入，两个实现都返回失败也会被记成一致。逐项比较能把差异定位到第一次出现偏差的位置。比赛记录中用 25 组随机序列号做了对照，两套实现的所有比较值都一致。

*最终 flag*　`flag{de48b271628ab0c7112aebfe06a0a14a}`

= 蜃楼回廊

== 输入长度与关卡分组

`AUDIT_NOTE.log` 中的「256 位十六进制」指 256 个十六进制字符。每两个字符对应一个字节，所以程序读入的是 128 字节。共 16 关，每关对应 16 个十六进制字符，也就是 8 字节。

这里有两个不同的长度。8 字节是某一关对应的输入片段，128 字节是虚拟机接收的完整输入区。只把当前片段放入虚拟机，后续读到的其他位置就会与原程序不一致。

#figure(
  table(
    columns: (auto, 1fr, auto, auto),
    table.header([虚拟机], [关卡编号（从 0 开始）], [输入起点], [数据区起点]),
    [自定义 VM], [0、4、10、15], [`0`], [`0x100`],
    [eBPF], [1、5、8、12], [`0`], [`0x100`],
    [RV32IM], [2、6、9、13], [`0x80000000`], [`0x80000100`],
    [WebAssembly], [3、7、11、14], [参数传入的指针], [`0x1000`],
  ),
  caption: [蜃楼回廊的关卡分组和内存布局],
)

前 8 关恰好按四种虚拟机轮换。从编号 8 开始，`stage % 4` 就不再可靠。第 8 关使用 eBPF，第 10 关才是自定义 VM。两者的输入起点和数据区起点恰好相同，光看地址还区分不出来。

== 核对容器长度与内存布局

自定义 VM 的头部多一个 8 字节字段，后面是两个 4 字节长度字段。其余三类的头部直接从两个长度字段开始。读取代码段和数据段之前，先核对容器总长度。

```text
自定义 VM                 16 + code_len + data_len
eBPF / RV32IM / Wasm       8 + code_len + data_len
```

再看运行时地址。前三类的数据区起点都比输入起点高 `0x100` 字节，输入区本身占 `0x80` 字节，两者之间还有 `0x80` 字节的间隔。Wasm 的输入地址从参数传入，需要单独记录。

== 按虚拟机类型检查输入

用 `00 01 02 … 7F` 这 128 个互不相同的字节做布局测试。编号为 `i` 的片段应覆盖从 `8 × i` 到 `8 × i + 7` 的八个字节。编号 8 的片段从 `0x40` 开始，编号 15 的片段应以 `0x7F` 结束。这样一次检查就能分清十六进制字符串下标和字节下标。

```python
raw = bytes(range(128))
encoded = raw.hex()
parts = [bytes.fromhex(encoded[i:i+16]) for i in range(0, 256, 16)]
assert len(parts) == 16 and all(len(p) == 8 for p in parts)
assert parts[8] == raw[0x40:0x48]
assert b"".join(parts) == raw
```

接下来分别核对四种执行环境。

- *自定义 VM* 每条指令占 8 字节，前四字节为操作码、两个寄存器字段和一个保留字节，后四字节为立即数。解释器维护 16 个 64 位寄存器和一个比较标志。保留字节也占空间，读立即数时要算进去。
- *eBPF* 把输入和栈分开放置。栈区起点为 `0x100000`，初始 `r10` 为 `0x101000`，两者相差 4 KiB。栈内偏移和输入区偏移要分别记录。
- *RV32IM* 代码从地址 0 开始，输入位于 `0x80000000`。若输入区的字节偏移为 64，虚拟地址应为 `0x80000040`。映射到宿主数组时要先减去对应区域的基址。
- *WebAssembly* 四个模块各有一个函数。模块头从 `00 61 73 6D` 开始，版本为 1。输入指针由参数传入，执行时分别记录局部变量、操作数栈和线性内存。函数参数中的地址不能当作文件偏移。

题目给出的成功判据包括程序输出 `access granted`、随后打印 flag，以及退出码为 `0`。三者一起核对，可以排除仅通过参数格式检查的情况。

*最终 flag*　`flag{0ae7c4d2-bedd-4009-86cf-b69f3e06ddb0}`

= EC-1000

题目模拟了一台使用 XH-80 微控制器的电子词典。`说明书.txt` 采用 GBK 编码，里面给出了机身序列号的用途、磁带接口的采样格式，以及最后一关检字表的数据来源。

== 第一关　开机应答码

应答码由机身序列号确定。开机记录中，序列号 `ECA1-105D-8B53-5` 后面是一张包含 36 个字符的表，按数字 `0–9`、大写字母 `A–Z` 排列。把八次查表读出的字节按 ASCII 解释。

```text
字节    47  52  46  4F  54  35  46  39
字符     G   R   F   O   T   5   F   9
```

字符表从 `0x0210` 开始。用每次读取的地址减去表首，就得到字符下标。第一次读取 `0x0220`，下标是十进制 16，越过前十个数字后对应字母 `G`。第四次读取 `0x0228`，下标为 24，对应字母 `O`。

```python
alphabet = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
reads = [0x220, 0x22B, 0x21F, 0x228, 0x22D, 0x215, 0x21F, 0x219]
answer = "".join(alphabet[address - 0x210] for address in reads)
assert answer == "GRFOT5F9"
```

第四个字节是 `0x4F`，对应大写字母 `O`。数字 `0` 的编码才是 `0x30`。输入 `GRFOT5F9` 后，程序在当前目录写出 `TAPE.WAV`。

== 第二关　分离两路循环人声

录音长约 8.48 秒，采样率 8 kHz，16 位单声道。题目要求听写语速最慢的女声说出的七个双音节词，最终输入 14 个汉字。

对波形做自相关，根据两处峰值估计出两路背景人声的周期，分别约为 17 610.6 和 30 356 个采样点。除以采样率，得到 2.2013 秒和 3.7945 秒。

*用自相关估计背景周期*

设采样序列为 `x`。向右移动 `k` 个采样点后，只有 `N - k` 个点重叠。直接比较内积会让短延迟占优势，所以先去掉直流分量，再用两个重叠区间各自的能量做归一化。计算时把信号补零到至少 `2N - 1` 点，避免末尾绕回开头产生额外相关峰。

下面的函数接收单声道浮点采样数组。先在整条相关曲线上找峰，再取两个峰附近的区间做三点抛物线插值，估计非整数延迟。两个搜索区间是针对这段录音选的。

```python
import numpy as np

def period_peaks(samples, fs=8000):
    x = np.asarray(samples, dtype=float)
    x = x - x.mean()
    n = len(x)
    size = 1 << (2 * n - 1).bit_length()
    spec = np.fft.rfft(x, size)
    corr = np.fft.irfft(abs(spec) ** 2, size)[:n]
    e = np.r_[0.0, np.cumsum(x * x)]
    k = np.arange(n)
    norm = np.sqrt(e[n-k] * (e[n] - e[k]))
    corr /= np.maximum(norm, 1e-12)
    for lo, hi in [(2.1, 2.3), (3.7, 3.9)]:
        left, right = round(lo * fs), round(hi * fs)
        i = left + np.argmax(corr[left:right])
        a, b, c = corr[i-1:i+2]
        delta = 0.5 * (a - c) / (a - 2*b + c) if a + c != 2*b else 0
        yield i + delta
```

整数峰给出大致位置，插值用来细化延迟。以短周期为例，直接取 17 611 点，平移三次就会累积约 1.2 个采样点的误差。后面还要比较相位，所以这里保留小数。

以第六个词为例，向前平移一个短周期，背景中同一句话会再次出现，目标女声念的词却已经变了。利用这种重复性，可以从相邻周期估计背景。短周期含有小数部分，平移时用线性插值保留它，避免每轮都按整数点截断。

+ *还原混音幅度。* 录音经过软削波。先将 16 位采样值归一化，再对限幅后的信号做反双曲正切变换，减小非线性失真对相减结果的影响。
+ *估计重复成分。* 短时傅里叶变换使用 320 点窗、16 点帧移和 512 点 FFT，对应 40 毫秒窗长、2 毫秒帧移。对相隔整数个周期的频谱按幅度倒数加权，降低某一次出现的强语音对背景估计的影响。
+ *按相位筛选。* 设当前频谱为 `X`，背景估计为 `B`。两者的相位差余弦超过 0.25 时才减去 `B`。按短周期、长周期、短周期的顺序处理三次。
+ *增强辅音。* 做一阶预加重 `y[n] = x[n] - 0.83 × x[n-1]`，然后在七个词的边界做 30 毫秒淡入淡出。

#figure(
  image("assets/great-wall-cup/ec1000-audio.png", width: 100%, alt: "EC-1000 原始波形、分离后的波形与时频谱，橙色区域为第六个词"),
  caption: [EC-1000 原始波形、分离后的波形与时频谱，橙色区域为第六个词],
)

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header([序号], [起止时间（秒）], [词语]),
    [1], [0.59–1.36], [芹菜],
    [2], [1.64–2.47], [榴莲],
    [3], [2.89–3.56], [企鹅],
    [4], [3.84–4.58], [酱油],
    [5], [4.87–5.60], [蚂蚁],
    [6], [5.93–6.70], [*骆驼*],
    [7], [7.04–7.81], [蜡烛],
  ),
  caption: [语音卡带的七个词及时间区间],
)

第六个词最容易听成「烈火」。单独回放 5.93 至 6.70 秒，注意第二个音节开头的送气声，可以辨认出「驼」的声母 `t`。按题意去掉空格和标点，输入 `芹菜榴莲企鹅酱油蚂蚁骆驼蜡烛`。

下面用 NumPy 实现上述处理。`suppress` 每次只处理一个周期，输出长度与原始录音相同，因此三次处理都可以沿用同一组时间坐标。

```python
import wave
import numpy as np

def suppress(x, period):
    centers = np.arange(0, len(x), 16)
    pos = centers[:, None] + np.arange(-160, 160)
    w = np.hanning(320)
    t = np.arange(len(x))

    def spectrum(shift):
        frames = np.interp(pos + shift, t, x, left=0, right=0)
        return np.fft.rfft(frames * w, n=512)

    X = spectrum(0)
    total = np.zeros_like(X)
    weight = np.zeros_like(X.real)
    m = int(len(x) / period)
    for k in range(-m, m + 1):
        if k == 0:
            continue
        offset = k * period
        ok = (centers + offset >= 160) & (centers + offset <= len(x) - 160)
        Z = spectrum(offset)
        a = ok[:, None] / (np.abs(Z) + 1e-8)
        total += a * Z
        weight += a

    B = total / (weight + 1e-8)
    coherence = (X * B.conj()).real / (np.abs(X) * np.abs(B) + 1e-8)
    Y = X - np.where(coherence > 0.25, B, 0)
    frames = np.fft.irfft(Y, n=512)[:, :320] * w
    out = np.zeros(len(x) + 320)
    norm = np.zeros_like(out)
    for i, frame in zip(centers, frames):
        out[i:i+320] += frame
        norm[i:i+320] += w * w
    return (out / np.maximum(norm, 1e-8))[160:160+len(x)]

with wave.open("TAPE.WAV", "rb") as src:
    assert (src.getframerate(), src.getnchannels(), src.getsampwidth()) == (8000, 1, 2)
    raw = np.frombuffer(src.readframes(src.getnframes()), dtype="<i2") / 32768

x = 0.6 * np.arctanh(np.clip(raw / 0.923, -0.998, 0.998))
for period in (17610.6, 30356, 17610.6):
    x = suppress(x, period)

y = x.copy()
y[1:] -= 0.83 * x[:-1]
segments = [(0.59, 1.36), (1.64, 2.47), (2.89, 3.56), (3.84, 4.58),
            (4.87, 5.60), (5.93, 6.70), (7.04, 7.81)]
gate = np.zeros_like(y)
fade = np.linspace(0, 1, round(0.03 * 8000))
for start, end in segments:
    a, b = round(start * 8000), round(end * 8000)
    gate[a:b] = 1
    gate[a-len(fade):a] = fade
    gate[b:b+len(fade)] = fade[::-1]
y *= gate
y /= max(np.max(np.abs(y)), 1e-8)
with wave.open("clean.wav", "wb") as dst:
    dst.setparams((1, 2, 8000, 0, "NONE", ""))
    dst.writeframes((y * 30000).astype("<i2").tobytes())
```

== 第三关　校准字与字节序

程序要求输入 16 字节的校准字，经过校准变换后应得到以下四个 32 位字。

```text
90AA93AA  AE36B620  304A460C  CD6B632F
```

先用 `00 01 02 … 0F` 作为样本，每个字节都不同，便于观察高低字节的顺序。初始时 `R5 = 04050607`，取低 5 位得到循环移位量 7。前几步的寄存器变化如下。

#figure(
  table(
    columns: (1fr, auto, auto),
    table.header([操作], [R6], [R7]),
    [初始值], [`08090A0B`], [`0C0D0E0F`],
    [R7 减去 R6], [`08090A0B`], [`04040404`],
    [R6 按大端写入，按小端读回], [`0B0A0908`], [`04040404`],
    [R6 循环左移 7 位], [`85048405`], [`04040404`],
  ),
  caption: [校准样本的寄存器变化],
)

第三行里，内存的四个字节仍然是 `08 09 0A 0B`，但小端读回时 `08` 成了最低字节。这一段等价于一次 32 位字节交换。后面的循环左移也要限制在 32 位内，否则高位会保留下来。

*手算前三步并核对结果*

第一步的减法是 `0x0C0D0E0F - 0x08090A0B = 0x04040404`。接着把 `R6` 的字节顺序翻转，得到 `0x0B0A0908`。循环左移时，保留在低 32 位的部分是 `0x85048400`，从高位移出的部分是 `0x05`，把它放回低位后得到 `0x85048405`。

```python
r5, r6, r7 = 0x04050607, 0x08090A0B, 0x0C0D0E0F
mask = (1 << 32) - 1
r7 = (r7 - r6) & mask
r6 = int.from_bytes(r6.to_bytes(4, "big"), "little")
shift = r5 & 31
r6 = ((r6 << shift) | (r6 >> (32 - shift))) & mask
assert (r6, r7) == (0x85048405, 0x04040404)
```

样本验证和题目验证要分开看。连续字节样本的末态为 `EF231DDF B7651407 FC964B58 7F096B91`，作用是核对程序的执行记录。正式校准字的目标是本节开头的 `90AA93AA … CD6B632F`。把样本的末态拿去跟正式目标比较，四个字都会不一致。

比赛记录将校准过程归并为 72 组操作，以同一份样本逐组核对寄存器状态。截图中的 `72/72` 表示这 72 组都与样本一致。通过程序校验的输入是 `367C3DA1D4055E3297D477F376D0B7B0`，按 32 个十六进制字符连续输入。

== 第四关　检字码

屏幕给出的字是「饕」。按说明书指定的《汉典》检字表，四角号码为 `61732`，仓颉码为 `rnoiv`，郑码为 `jaio`。保留完整的五位四角号码，将后两项转为小写，按题目给出的顺序拼成 `61732-rnoiv-jaio`。

#figure(
  image("assets/great-wall-cup/ec1000-cli.png", width: 100%, alt: "EC-1000 校准样本验证与四关运行结果"),
  caption: [EC-1000 校准样本验证与四关运行结果],
)

*最终 flag*　`flag{ec1000_aa35lbt67zucekwjs4ctmoz}`

= Vault

== 文件偏移与相对虚拟地址

`vault.exe` 是一个 64 位 PE 文件。对照文件里的字节和运行时记录时，先区分文件偏移、相对虚拟地址（RVA）和虚拟地址（VA）。文件偏移从文件开头计算，RVA 从映像基址计算。

#figure(
  table(
    columns: (auto, 1fr, 1fr, 1fr),
    table.header([节名], [文件偏移起点], [RVA 起点], [文件中的长度]),
    [`.text`], [`0x0400`], [`0x1000`], [`0x1A200`],
    [`.rdata`], [`0x1A600`], [`0x1C000`], [`0x10000`],
  ),
  caption: [Vault 的部分 PE 节表],
)

对节内有文件数据对应的位置，先计算节内偏移，再加上该节的文件起点。

```text
节内偏移 = RVA - VirtualAddress
文件偏移 = PointerToRawData + 节内偏移
```

取两个节开头往后 `0x20` 字节的位置分别计算。

- `.text` 中，RVA 为 `0x1020`，文件偏移为 `0x420`，差值是 `0xC00`。
- `.rdata` 中，RVA 为 `0x1C020`，文件偏移为 `0x1A620`，差值是 `0x1A00`。

两个位置的节内偏移完全相同，地址差值却相差 `0xE00`。如果从头到尾沿用第一组换算关系，进入只读数据节后就会读错位置。

== 处理文件中没有对应字节的地址

只看 `.text` 和 `.rdata` 还会漏掉一种情况。`.data` 的起始 RVA 为 `0x2C000`，内存长度为 `0x2714`，但文件里从 `0x2A600` 开始只存了 `0xC00` 字节。两者相差 `0x1B14` 字节。这一段由加载器在内存里补零。

举例来说，RVA 为 `0x2CBFF` 的位置对应文件偏移 `0x2B1FF`。再往后一个字节，RVA 到了 `0x2CC00`，已经落入补零区。如果继续套前面的公式，会得到 `0x2B200`，而这个文件偏移正好是下一节 `.pdata` 的起点。读出的内容看似正常，实际已经串到另一个节了。

下面用三个边界值检查换算。区间统一采用左闭右开，`None` 表示有内存地址但没有对应的原始文件字节。

```python
def data_offset(rva):
    delta = rva - 0x2C000
    if not 0 <= delta < 0x2714:
        raise ValueError("RVA 不在 .data 节内")
    return 0x2A600 + delta if delta < 0xC00 else None

assert data_offset(0x2C000) == 0x2A600
assert data_offset(0x2CBFF) == 0x2B1FF
assert data_offset(0x2CC00) is None
```

这一步也解释了为什么磁盘文件和运行中的内存不能直接逐字节比较。遇到差异，先确认该地址是否有原始文件字节，再讨论程序运行后是否写过这个位置。

== 区分宿主代码与虚拟机指令

程序包含宿主层和一套有 24 个操作码的虚拟机。宿主层的指令地址可以通过 PE 节表映射回文件，虚拟机的程序计数器则表示字节码内的位置。两者记录在同一列时，数值接近也可能指向完全不同的内容。

对照执行记录时，将宿主 RVA、字节码所属的数据块、虚拟机 PC 分列记录。同一个处理函数可能执行多次，区分这些调用还需要看当时所在的数据块和虚拟机 PC。最后以程序实际输出的完整字符串为准。

*最终 flag*　`flag{04ccfa2ba267828e1147c22474543ca1}`
