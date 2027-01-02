#import "@cianel/core:0.1.0": doc, callout, proof, hr
#import "@cianel/compat:0.1.0": compat-frame
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge
#show: doc.with(
  title: "长城杯初赛 WriteUp",
  date: "2026-12-27",
  updated: "2027-01-02",
  slug: "great-wall-cup-writeup",
  tags: ("CTF", "Reverse", "Misc", "Crypto", "WriteUp"),
  summary: "长城杯初赛七道已解题目（无声回显、ARX-ZUC-256、CorrugatedLabyrinth、Keeper、蜃楼回廊、EC-1000、Vault）的取证、密码与逆向解析。",
)

#set text(lang: "zh")
#set smartquote(enabled: false)

#let c-ink   = rgb("#243447")
#let c-muted = rgb("#64748b")
#let c-blue  = rgb("#2b547e")
#let c-teal  = rgb("#1f6f78")
#let c-amber = rgb("#a65b16")
#let c-red   = rgb("#a13838")

#let f-blue  = rgb("#eef4fb")
#let f-teal  = rgb("#edf7f6")
#let f-amber = rgb("#fdf5ea")
#let f-red   = rgb("#fcedec")
#let f-gray  = rgb("#f5f6f8")

#let diag(body) = compat-frame(dark_mode: "auto", inline_div: true)[
  #set text(
    font: ("Noto Sans CJK SC", "Noto Sans SC", "Source Han Sans", "Microsoft YaHei"),
    size: 8.5pt,
    fill: c-ink,
  )
  #show raw: set text(font: ("Maple Mono", "JetBrains Mono", "Consolas"), size: 7.5pt)
  #body
]

#let bx(pos, body, accent: c-blue, bg: f-blue, stroke-dash: none, ..extra) = node(
  pos,
  pad(x: 4pt, y: 1pt, align(center, body)),
  stroke: if stroke-dash != none { (paint: accent, thickness: 0.9pt, dash: stroke-dash) } else { 0.9pt + accent },
  fill: bg,
  corner-radius: 5pt,
  inset: 5pt,
  ..extra,
)

#let grp(enclose-nodes, accent: c-muted, bg: rgb("#f8fafc"), ..extra) = node(
  enclose: enclose-nodes,
  stroke: (paint: accent.lighten(25%), thickness: 0.75pt, dash: "dashed"),
  fill: bg,
  corner-radius: 7pt,
  inset: 8pt,
  snap: -1,
  layer: -1,
  ..extra,
)

= 无声回显：Sysmon 遥测溯源与 BND2 隐写取证

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Misc / 应急响应 / 主机日志与流量联合取证],
  [附件内容], [`无声回显.zip`（含 `incident_c2_v2.pcap`、`sysmon_v2.jsonl`）],
  [复现环境], [`无声回显_solve.py`（仅依赖 Python 3 标准库，约 4 秒）],
  [最终 Flag], [`flag{EVIDENCE_CHA3N_BEATS_ORACLE_260913}`],
)

做带抓包和主机日志的取证题，最容易犯的错就是一上来扎进 Wireshark 里按端口筛流量。这道题里目的端口为 8443 的记录光在 `WS-FIN-07` 上就有 33 条，另外还有好几条长得差不多的 DNS 外传流，甚至埋了两个能解出假 Flag 的完整诱饵分支。真正的破局原则只有一条：以端点遥测 `sysmon_v2.jsonl` 为唯一信任根，没有出现在可信进程链里的网络连接和域名一概当成干扰项。

整体证据链和密钥派生关系如@fig:silent-echo-chain 所示。

#figure(
  diag(diagram(
    spacing: (14mm, 8mm),
    edge-stroke: 0.85pt + c-ink,
    bx((1, 0), [*Sysmon 信任根* \ #text(7.5pt, fill: c-muted)[`ProcessGuid` 过滤诱饵]], accent: c-ink, bg: f-gray, name: <sys>),
    bx((0, 1), [HTTP 加载器 \ $H[16:32]$], accent: c-teal, bg: f-teal, name: <http>),
    bx((1, 1), [异常 NTP \ $"NTP"[0:16]$], accent: c-teal, bg: f-teal, name: <ntp>),
    bx((2, 1), [有效 DNS \ $"TTL"[0:16]$], accent: c-teal, bg: f-teal, name: <dns>),
    bx((1, 2), [$"seed" = "NTP" plus.o "TTL" plus.o H$ \ #text(7.5pt, fill: c-amber)[校验 `seed_ok`]], accent: c-amber, bg: f-amber, name: <seed>),
    bx((0, 3), [PBKDF2 ($n=17968$) \ `bk` → 7 帧 C2], accent: c-blue, bg: f-blue, name: <c2>),
    bx((1, 3), [DNS 268 分片 \ BND2 → ZIP], accent: c-teal, bg: f-teal, name: <bnd>),
    bx((2, 3), [截图 + RGB LSB \ SHA-256 校验], accent: c-amber, bg: f-amber, name: <flg>),
    edge(<sys>, <http>, "-|>", stroke: 0.8pt + c-muted),
    edge(<sys>, <ntp>, "-|>", stroke: 0.8pt + c-muted),
    edge(<sys>, <dns>, "-|>", stroke: 0.8pt + c-muted),
    edge(<http>, <seed>, "-|>", stroke: 0.85pt + c-teal),
    edge(<ntp>, <seed>, "-|>", stroke: 0.85pt + c-teal),
    edge(<dns>, <seed>, "-|>", stroke: 0.85pt + c-teal),
    edge(<seed>, <c2>, "-|>", stroke: 0.85pt + c-amber, label: text(7.5pt, fill: c-amber)[爆破], label-side: right, label-sep: 4pt),
    edge(<c2>, <bnd>, "-|>", stroke: 0.85pt + c-blue, label: text(7.5pt, fill: c-blue)[口令]),
    edge(<bnd>, <flg>, "-|>", stroke: 0.85pt + c-teal),
  )),
  caption: [无声回显：Sysmon 信任根证据链与密钥派生],
) <fig:silent-echo-chain>

== 用 ProcessGuid 锁定真实进程链

从文件创建事件（EventID 11）出发按 `UtcTime` 排序，可以在目标主机 `WS-FIN-07` 上拉出一条首尾衔接的执行链。这里刻意使用 `ProcessGuid` 而不是单纯的 `PID` 来关联后续事件，可以有效避免进程号复用带来的归属误判。

#table(
  columns: (auto, auto, 1fr),
  table.header([时间（UTC）], [EventID], [事件与关键锚点]),
  [`01:19:40.000`], [11], [`msedge` 从 `203.0.113.44` 下载 `EdgeUpdate_KB503.exe`，SHA-256 为 `00d8506e…012d2e17`],
  [`01:19:49.000`], [1], [`powershell` 启动该加载器，确认下载文件确实执行],
  [`01:19:53.000`], [1], [拉起 `edgehost.fixture`（PID `7348`）],
  [`01:19:53.200`], [13], [写入注册表 `EdgeTelemetry\Cfg\seed_ok = 0x58ae5316a0c63900`],
  [`01:19:55.000`], [22], [发出第 1 条 DNS 查询（早于 8443 连接建立）],
  [`01:20:00.010`], [3], [外联 `10.26.9.83 -> 198.51.100.83:8443`（遥测中唯一的 C2 会话）],
  [`01:25:00` 起], [22], [约五分钟后集中发出 269 条 DNS 查询，均属于 `wsf079c3.3db34139.*.sync.edge-sync-services.net`],
)

这里有两个容易漏包的时间细节：第一条 DNS 查询发生在 C2 连接建立前 5 秒，而真正密集的数据外传发生在 `01:25:00` 到 `01:25:49.247`。如果只盯着下载前后一分钟切流量，会把整段 BND2 容器数据漏得干干净净。下面这段统计脚本可以直接从原始压缩包里核验事件计数：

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

print(len(events), len(host), len(related))   # 2689  882  273
print(Counter(e["EventID"] for e in related)) # {22: 270, 1: 1, 13: 1, 3: 1}
print(Counter(e["UtcTime"][11:16] for e in dns))
```

在 2,689 条日志里，882 条属于 `WS-FIN-07`，其中 273 条属于 `edgehost.fixture`：进程创建、注册表写入和网络连接各 1 条，DNS 查询 270 条。至此，33 条候选 8443 会话直接收敛到唯一的 `198.51.100.83:8443`。

== 加载器配置与密钥派生协议

按 TCP 序列号重组 `203.0.113.44:80 -> 10.26.9.83` 的 HTTP 响应体，得到 6,671 字节的加载器，完整 SHA-256 与 Sysmon 记录完全一致。文件内部藏着两处关键信息：

1. `CONFIG-BEGIN` 标记内的 Base64 配置解码出 `campaign_id = FIN-EMBER-260913`（派生密钥时统一转小写 `fin-ember-260913`）。旁边的 `ROLLBACK-CONFIG` 写着 `FIN-EMBER-DECOY`，那是故意干扰视线的诱饵。
2. 文件偏移 `3786` 处嵌入了一段 zlib 压缩数据，解压后直接给出了完整的密钥派生与帧加密注释：

```text
seed   = NTP[0:16] ^ TTL[0:16] ^ H[16:32]       校验 sha256(seed)[0:8] == seed_ok
bk     = PBKDF2-SHA256(campaign.lower(), "incident-c2-bootstrap-v2" + seed, n, 32)
         其中迭代轮数 n ∈ [16000, 20000)
prk    = HMAC-SHA256(bk, implant_id || client_nonce || server_nonce)
sk     = HMAC-SHA256(prk, "incident-c2-session" || 0x01)
fk     = HMAC-SHA256(k, head[4:8] || sha256(上一帧))
cipher = plain ^ HMAC-SHA256(fk, nonce || u32be(i))
tag    = HMAC-SHA256(sk, head || cipher)        k：帧类型 type 1/2 用 bk，其余用 sk
bundle : material = PBKDF2-SHA256(bundle_password, salt, bundle_iter, 64)
```

这套设计把种子材料拆散在可执行文件哈希、NTP 请求头和 DNS 应答 IP 头三个彼此独立的协议层里，迫使分析者把主机日志与多层网络包交叉印证。

== 还原 seed、爆破轮数与解密 C2 会话

合成 16 字节 `seed` 所需的三路输入如下：

- *`NTP[0:16]`*：目标主机发往 UDP 123 的请求中，存在两条发送时间戳（偏移 `40..48`）明显异常的报文，其高 2 字节在全网仅出现 1 次。按出现顺序拼接得 `cc4f8a7581d64db7` 与 `2ce5213edf4d3b73`。
- *`TTL[0:16]`*：真 DNS 会话序号 `0..15` 应答包的 IP 头 TTL 低字节。这里埋了一个细节陷阱：序号 `0` 和序号 `11` 各混入了一个域名自带 CRC32 校验失败的伪造分片（TTL 均为 `120`）。如果写代码时图省事直接 `parts[seq] = data`，后到的坏包会覆盖正确分片，导致最终拼出的字节与 arrival order 绑定。必须先验 CRC，再保留有效副本。
- *`H[16:32]`*：加载器 `EdgeUpdate_KB503.exe` 完整 SHA-256 的后 16 字节。

三者逐字节异或得 `seed = a915f4298587db9be4618dd88a5dc43b`，其 SHA-256 前 8 字节为 `58ae5316a0c63900`，与注册表 `seed_ok` 逐字节一致。

在 PBKDF2 轮数 `n` 未知但区间仅为 $[16000, 20000)$ 的前提下，直接用多进程并行枚举这 4,000 个候选。以首帧解密结果是否为合法 JSON 对象（以 `{"` 开头且以 `}` 结尾）为判据，立即命中 *$n = 17968$*。解出前两帧获取 `implant_id`、`client_nonce` 与 `server_nonce` 后即可派生会话密钥 `sk`，全部 7 帧的 HMAC-SHA256 标签均验证通过：

- 帧 1：`WS-FIN-07` 上线，植入体 ID `WSF07-9C31A7`，用户 `FIN\lchen`。
- 帧 2：服务端响应 `accepted` 与 `server_nonce`。
- 帧 4–5：创建计划任务 `EdgeTelemetryCheck` 实现持久化。
- 帧 7：返回容器口令与迭代次数：

```json
{"action":"collect","bundle_iter":25000,"bundle_password":"Maple!Harbor#5323","exit_code":0,"output":"inventory.txt"}
```

== 重组 DNS 分片并解包 BND2 容器

将真会话剔除伪造包后的 268 个有效 DNS 分片按序号升序拼接，注意区分三个容易混淆的计数：270 是进程 DNS 查询总数，269 是集中外传时段的查询数，16 是参与 `TTL` 拼种子的前缀序号范围，268 则是有效重组分片数。Base32 解码（补齐 `=`）后得到 6,353 字节的 `BND2` 容器。

调用 `PBKDF2-SHA256("Maple!Harbor#5323", salt, 25000, 64)` 生成 64 字节密钥材料 `material`：

- 后 32 字节 `material[32:64]` 作为 HMAC-SHA256 密钥，整包认证标签校验通过。
- 前 32 字节 `material[0:32]` 作为解密密钥。加载器注释没有写明容器层采用何种流密码，实测其结构与 C2 帧一致，仍为 `HMAC-SHA256(key, nonce || u32be(i))` 计数器密钥流。

解密后得到标准 ZIP 归档，内含 `incident_report.txt`、`host_inventory.txt` 和 `screen_capture.png`。

== 双段 Flag 拼接与 SHA-256 像素校验

报告写明真正的 Flag 被拆成两段存放在同一张截图 @fig:silent-echo-evidence 中：

#figure(
  image("assets/great-wall-cup/silent-echo-evidence.png", width: 100%),
  caption: [无声回显：BND2 容器解出的原始屏幕截图证据],
) <fig:silent-echo-evidence>

- *FLAG-A*（截图第 8 行黄色文字）：`flag{EVIDENCE_CHA3N_`。复现脚本 `无声回显_solve.py` 会直接从同一张图里已知的灰色命令行字符（`CMD.EXE`、`Microsoft Windows` 等）学习点阵字形，自动识别出 `flag{EVIDENCE?C?A3N?`，再对极少数未出现过的字形枚举匹配。
- *FLAG-B*（RGB 逐像素最低有效位隐写）：按光栅顺序读取每个像素 R、G、B 三通道的 LSB（每像素 3 比特），解析格式为 `LSB1 | len(2 字节大端) | data | check(8 字节)`，得到 20 字节正文 `BEATS_ORACLE_260913}`。整个结构共 $4 + 2 + 20 + 8 = 34$ 字节即 272 比特，按每像素 3 比特计算需要读取到第 91 个像素（最后一个像素仅取前 2 位，不可整像素盲截）。

最稳妥的一环在于 `LSB` 末尾自带 8 字节校验值 `6ef7ef5622a6e8a1`。把两段原样拼接计算 SHA-256：

```python
from hashlib import sha256

part_a = b"flag{EVIDENCE_CHA3N_"
part_b = b"BEATS_ORACLE_260913}"
check = bytes.fromhex("6ef7ef5622a6e8a1")
assert sha256(part_a + part_b).digest()[:8] == check
print((part_a + part_b).decode("ascii"))
```

摘要前 8 字节严格吻合，彻底排除把 `CHA3N` 误看成 `CHAIN` 的风险。

== 假 Flag 对照与复现验证

#table(
  columns: (auto, 1fr, 1fr),
  table.header([来源], [内容], [排除依据]),
  [`b08a23fa`], [`flag{Evidence_Chain_Unlocked_260913}`（C2 `198.51.100.78`，implant `WSF07-9C31A8`）], [虽来自同主机，但编号末位差一字符，且 Sysmon 无对应外联与 DNS 记录],
  [`9bb235ff`], [`flag{Session_Key_Verified_260913}`（主机 `WS-FIN-11`）], [主机不是目标 `WS-FIN-07`],
  [`f30ea09f` / `3d846232`], [未解开], [现有三个口令均不匹配，且无遥测记录佐证],
)

一键复现脚本的终端输出如@fig:silent-echo-cli 所示，全程约 4 秒即可完成遥测筛选、bad CRC 剔除、`seed` 校验、C2 解密与最终哈希闭环。

#figure(
  image("assets/great-wall-cup/silent-echo-cli.png", width: 100%),
  caption: [无声回显：纯标准库脚本命令行一键复现与校验输出],
) <fig:silent-echo-cli>

#hr()

= ARX-ZUC-256：带权 LWE 格攻击与短轮数线性消元

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Crypto / 侧信道格攻击 / ARX 流密码代数分析],
  [附件内容], [`ARX-ZUC-256.zip`（含 `题目.md` 算法规范、`data.json` 数据文件，无二进制）],
  [复现环境], [`ARX-ZUC-256_solve.py`（Python 3 标准库 + 运行时 `gcc` 编译内嵌 C，约 20 秒）],
  [完整密钥], [`fe84400012b0c8b5375c1a48df864f628bb7f32877beeefc68cfb7cf735b84b8`],
  [最终 Flag], [`flag{f7cdc733-c18f-4d24-a62b-747dc2e46b27}`],
)

这是一道非常清爽的密码学题，没有逆向混淆壳，直接把算法规范和数据摊在桌面上。未知的 32 字节密钥 $K$ 天然被拆成两场独立战斗：`i % 4 != 3` 的 24 个字节藏在带权模线性功耗采样 `power_leak` 里，靠格基约化捞回来；`i % 4 == 3` 的 8 个字节（64 比特）藏在两条提前中断初始化的短轮数轨迹 `fault_traces` 里，靠代数消元加分段穷举收尾。双路径整体框架见@fig:arx-zuc-pipeline。

#figure(
  diag(diagram(
    spacing: (18mm, 9mm),
    edge-stroke: 0.85pt + c-ink,
    bx((0.5, -0.65), [*32 字节密钥 $K$* \ #text(7.5pt, fill: c-muted)[$x_i = (K[i] << 24) | (D[i] << 8) | "iv"[i]$]], accent: c-ink, bg: f-gray, name: <k>),
    node((0, 0.85), text(7.5pt, weight: "bold", fill: c-teal)[左路 · 24B（`power_leak`）], stroke: none, fill: none, inset: 3pt, name: <lh>),
    bx((0, 1.5), [去毛刺 + 消权 $w_i^(-1) mod 2897$], accent: c-teal, bg: f-teal, name: <l1>),
    bx((0, 2.5), [69 维 Kannan + LLL → $u$], accent: c-teal, bg: f-teal, name: <l2>),
    bx((0, 3.5), [SHAKE256 解出 24 字节], accent: c-teal, bg: f-teal, name: <l3>),
    grp((<lh>, <l1>, <l2>, <l3>), accent: c-teal, bg: rgb("#f6fbfa"), name: <gl>),
    node((1, 0.85), text(7.5pt, weight: "bold", fill: c-blue)[右路 · 8B（`fault_traces`）], stroke: none, fill: none, inset: 3pt, name: <rh>),
    bx((1, 1.5), [消去 $F$：$x_(t+32) = op("lfsr")(S_t) plus.o z_t plus.o x_(t+1)$], accent: c-blue, bg: f-blue, name: <r1>),
    bx((1, 2.5), [$t=3,2$ 过滤 + C 枚举 $x_32$], accent: c-blue, bg: f-blue, name: <r2>),
    bx((1, 3.5), [双轨求交 → 补齐 8 字节], accent: c-blue, bg: f-blue, name: <r3>),
    grp((<rh>, <r1>, <r2>, <r3>), accent: c-blue, bg: rgb("#f6f9fd"), name: <gr>),
    bx((0.5, 4.85), [*合并 32B 密钥* \ #text(7.5pt, fill: c-amber)[16 轮主密钥流验通 → Flag]], accent: c-amber, bg: f-amber, name: <out>),
    edge(<k>, (name: "gl", anchor: "north"), "-|>", stroke: 0.85pt + c-teal, label: text(7.5pt, fill: c-teal)[$i mod 4 != 3$], label-side: right, label-sep: 6pt, label-pos: 0.48),
    edge(<k>, (name: "gr", anchor: "north"), "-|>", stroke: 0.85pt + c-blue, label: text(7.5pt, fill: c-blue)[$i mod 4 = 3$], label-side: left, label-sep: 6pt, label-pos: 0.48),
    edge(<l1>, <l2>, "-|>", stroke: 0.85pt + c-teal),
    edge(<l2>, <l3>, "-|>", stroke: 0.85pt + c-teal),
    edge((name: "gl", anchor: "south"), <out>, "-|>", stroke: 0.85pt + c-teal),
    edge(<r1>, <r2>, "-|>", stroke: 0.85pt + c-blue),
    edge(<r2>, <r3>, "-|>", stroke: 0.85pt + c-blue),
    edge((name: "gr", anchor: "south"), <out>, "-|>", stroke: 0.85pt + c-blue),
  )),
  caption: [ARX-ZUC-256：双路径 32 字节密钥恢复框架],
) <fig:arx-zuc-pipeline>

== 密码本体与状态装载

初始状态由 32 个 32 位字 $x_0, x_1, dots, x_31$ 构成，其中 $D[i]$ 是公开的 16 位常数，`iv[i]` 公开：

$ x_i = (K[i] << 24) | (D[i] << 8) | "iv"[i], quad i = 0, 1, dots, 31 $

因此全部 32 个未知密钥字节都规规矩矩落在对应状态字的最高字节（bits `24..31`）。记第 $t$ 步的滑窗状态为 $S_t = (x_t, x_(t+1), dots, x_(t+31))$，状态更新和输出规则为：

$ w_t = F(S_t), quad x_(t+32) = op("lfsr")(S_t) plus.o w_t, quad z_t = w_t plus.o x_(t+1) quad (t >= R) $

#callout(title: "与标准 ZUC 的细微差异", type: "note")[
  本题在*输出轮*同样执行 `lfsr(S) ^ w` 更新状态，而真实 ZUC 工作模式在输出阶段不再异或 $W$。实现时必须严格依照题面公式，最终主密钥流 `16/16` 字逐字吻合也验证了这一点。
]

其中非线性函数 $F$ 与线性反馈 $op("lfsr")$ 定义如下：

```python
def F(s):
    a = (s[31] + s[29]) & M32
    b = rotl(s[27], 7) ^ rotl(s[25], 11)
    c = (a + b) & M32
    d = rotl(s[23], 13) ^ s[21]
    e = (c + d) & M32
    f = rotl(s[19], 17) ^ s[17]
    g = (e + f) & M32
    return g ^ rotl(s[15], 3)

def lfsr(s):
    v = s[0] ^ (s[0] << 8)
    for i in range(1, 32):
        r = i % 4
        if r == 1:   v ^= s[i] >> 8
        elif r == 2: v ^= s[i] << 16
        elif r == 3: v ^= s[i] >> 16
        else:        v ^= s[i] << 8
    v &= M32
    return v or M32
```

== 侧信道部分：带权 LWE 与 Kannan 嵌入

首先根据 `telemetry` 三冗余电压采样剔除 `max - min >= 25` 的 8 条电源毛刺故障行，索引为 `[14, 16, 18, 27, 34, 36, 44, 46]`，保留其余 48 条正常行。

接着用 `SHAKE256(b"ARX-ZUC-256/pwr_mat|" + iv, 56*32*2 + 48*4)` 展开矩阵与洗牌键：前 `1792` 个小端 `uint16` 对素数 $q = 2897$ 取模，行优先排列为 $A[56][32]$；后 `48` 个小端 `uint32` 作为 Fisher-Yates 洗牌键。

#callout(title: "踩坑复盘：题面权重顺序与实际代码不一致", type: "warning")[
  题面写明权重多重集是 `[1,2,4,8,16,32,64,128] * 6`，直接按这种交错顺序洗牌送入 LLL，约出的最短向量范数在 `300` 以上，与随机格没有区别。我们先在自己构造的已知权重样本上跑通格攻击，确认嵌入与 LLL 本身没有 bug，再并行测试“2 种初始顺序 × 10 种洗牌写法 × 2 种矩阵布局”，才锁定真正与出题端一致的写法：先 `sorted(...)` 按值分组，再做标准 Fisher-Yates！
]

```python
w = sorted([1, 2, 4, 8, 16, 32, 64, 128] * 6)   # [1]*6 + [2]*6 + ... + [128]*6
for i in range(47, 0, -1):
    j = keys[i] % (i + 1)
    w[i], w[j] = w[j], w[i]
```

将 48 个权重依次分配给 48 条正常行。每条正常观测满足 $b_i equiv A_i dot u + w_i epsilon_i (mod 2897)$，其中秘密 $u in [-2, 2]^32$，误差 $epsilon_i in {plus.minus 1, plus.minus 2}$。由于 $q = 2897$ 为素数，每行两端同乘 $w_i^(-1) mod q$ 即可把大权重彻底消掉，化为极干净的标准 LWE：$b'_i equiv A'_i dot u + epsilon_i (mod q)$。

取前 36 行构造维数为 $32 + 36 + 1 = 69$ 的 Kannan 嵌入格基：

$ B = mat(
  I_32, A'^T, 0;
  0, q dot I_36, 0;
  0, -b', 1
) $

目标短向量 $(u, -epsilon, 1)$ 的欧氏范数大约只有 `12`，而该格的高斯启发式预期最短长度约 `130`，相差一个数量级。浮点 Gram-Schmidt 版 LLL 一趟约化便得到：

```text
u = [1,-1,2,0,-2,1,-2,-1,-2,0,2,2,0,0,-1,1,0,2,2,-2,-1,2,1,-1,-1,1,-2,2,1,1,0,-1]
```

把 $u$ 代回全部 48 条正常行校验，残差全部精确落在 $plus.minus w_i$ 或 $plus.minus 2 w_i$，验证权重与 $u$ 无误。随后计算 `SHAKE256(b"ARX-ZUC-256/keyload|" + iv + bytes(v & 0xff for v in u), 24)` 与 `key_partial_enc` 异或，填回 `i % 4 != 3` 的位置：

```text
fe 84 40 ??  12 b0 c8 ??  37 5c 1a ??  df 86 4f ??
8b b7 f3 ??  77 be ee ??  68 cf b7 ??  73 5b 84 ??
```

== 毛刺轨迹部分：消去 F 后的五步剥皮

剩余 8 个未知字节 $k_3, k_7, k_11, k_15, k_19, k_23, k_27, k_31$（64 比特）全部位于 $x_(4j+3)$ 的最高字节。题面提示可用位级 SAT/XOR 建模求解，但在没有安装 Z3 的环境下，盯住输出轮的两个方程就能打得更利落——两式都含有同一个非线性项 $w_t$，直接异或即可把 $F$ 彻底消去：

$ x_(t+32) = op("lfsr")(S_t) plus.o z_t plus.o x_(t+1) quad (t >= 2) $

这条恒等式完全不含 $F$，在 $op("GF")(2)$ 上纯线性。顺着它拆解，64 比特未知空间被五步切成了几秒钟就能跑完的流水线：

1. *$x_33$ 只依赖 $x_32$*：在 $x_33 = op("lfsr")(S_1) plus.o F(S_1)$ 中，未知字 $x_(4j+3)$ 在 $S_1$ 里恰好位于 `i % 4 == 2`（执行 `<< 16`），最高字节的密钥直接被 32 位截断扔掉；而 $F(S_1)$ 只读取偶下标字和 $x_32$。于是给定 $x_32$ 就能唯一算出 $x_33$。
2. *$t = 3$ 给出 16 比特过滤并解出 $k_3, K_"all"$*：$F(S_3)$ 只涉及 $x_34, x_32$ 与已知偶下标字，可先算出常数 $C_3 = (z_3 plus.o x_4 plus.o op("rotl")(x_18, 3)) - b_3 - d_3 - f_3$，使 $x_34 + x_32 equiv C_3 (mod 2^32)$。另一方面，由消去 $F$ 的线性式得：
   $ x_34 = op("lfsr")(S_2) plus.o z_2 plus.o x_3 = "已知项" plus.o (x_32 << 16) plus.o (x_33 >> 16) plus.o (K_"all" << 16) plus.o (k_3 << 24) $
   其中 $K_"all" = k_3 plus.o k_7 plus.o dots.c plus.o k_31$（在 $S_2$ 中它们位于 `i % 4 == 1`，做 `>> 8`，仅以异或和现身）。低 16 位完全不含密钥，形成对 $x_32$ 的 16 比特硬过滤；高 16 位直接读出 $k_3$ 与 $K_"all"$。
3. *$t = 2$ 的低 24 位解出 $k_27$*：在 $F(S_2)$ 中，$k_31, k_23, k_19$ 处于加数最高字节，只影响高 8 位；唯有 `rotl(x27, 11)` 会把 $k_27$ 移至 bits `3..10`。枚举 $k_27$（256 种）检查低 24 位即可完成强力过滤。内嵌 C 程序枚举 $2^32$ 个 $x_32$（每条轨迹约 3.5 秒），轨迹 0 仅剩 `10` 个候选，轨迹 1 仅剩 `40` 个候选 `(x32, x33, k3, K_all, k27)`。
4. *双轨迹求交并补齐 $(k_31, k_23, k_19, k_15)$*：两条轨迹共享同一密钥，要求 `(k3, K_all, k27)` 严格相等。在 C 模式 2 中枚举 $2^24$ 种 `(k31, k23, k19)`，同时校验两条轨迹 $t = 2$ 的完整 32 位输出；命中后再枚举 $k_15$ 校验 $x_32 = op("lfsr")(S_0) plus.o F(S_0)$（此处 $op("lfsr")(S_0)$ 同样只依赖密钥字节的异或，无需提前分离 $k_7, k_11$）。
5. *最后 8 比特收官*：由 $k_11 = K_"all" plus.o ("其余 6 字节") plus.o k_7$ 枚举 $k_7$ 的 256 种取值，完整重算两条 2 轮轨迹。最终仅存唯一密钥，代回主向量 `iv` 后 16 轮主密钥流 `16/16` 字全部吻合。

最终解密 `flag = flag_enc ^ SHAKE256(key, len(flag_enc))` 得 `flag{f7cdc733-c18f-4d24-a62b-747dc2e46b27}`。实测运行截图如@fig:arx-zuc-cli 所示。

#figure(
  image("assets/great-wall-cup/arx-zuc-cli.png", width: 100%),
  caption: [ARX-ZUC-256：带权 LWE 约化、分段穷举与 16 轮主密钥流校验截图],
) <fig:arx-zuc-cli>

#hr()

= CorrugatedLabyrinth：密钥分叉微虚拟机与状态塌缩碰撞

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Reverse / 嵌套虚拟机 / 状态塌缩碰撞],
  [附件内容], [`CorrugatedLabyrinth/challenge`（Linux x86-64 PIE，动态链接 libc，无符号，329,848 B）],
  [有效 32B 输入], [`05fd4819cbbdc3747aeed5216edd5fb5`（本地回显：`flag{05fd4819cbbdc3747aeed5216edd5fb5}`）],
  [远程真 Flag], [`flag{ialilut2hkbmR16G9uiPMHKOPiLhidxH}`],
)

初看瓦楞迷宫（`CorrugatedLabyrinth`），架势摆得挺足：48 轮嵌套虚拟机、跨 `fork` 管道通信、动态 RWX 加密蹦床，还有两张合计 4,352 个函数的庞大诱饵表。可把内层微虚拟机拆开一看，全题的幽默感就露出来了——解码器更新滚动密钥时竟然比编码器多加了一个指令位置 `+ p`。从第 2 条指令开始，精心编写的模板程序就彻底退化成一段由密钥决定的随机乱码，疯狂执行写常量、右移 31 位、乘 0 之类的大幅度丢信息操作，把 256 位状态压成一团皱折的“瓦楞”。

既然程序自己就把信息丢光了，我们也就没必要逆推原答案，直接把问题转化成“找一个能撞进同一塌缩窗口的 32 字节输入”，搜索复杂度立刻从 $2^128$ 暴跌到约 $2^30$。核心机制与窗口塌缩过程见@fig:corrugated-collapse。

#figure(
  diag(diagram(
    spacing: (11mm, 9mm),
    edge-stroke: 0.85pt + c-ink,
    bx((0.3, 0), [编码器 \ $+ "op" + "arg"$], accent: c-teal, bg: f-teal, name: <enc>),
    bx((1.5, 0), [解码器 \ $+ "op" + "arg" + p$], accent: c-red, bg: f-red, name: <dec>),
    bx((2.7, 0), [伪随机栈指令 \ 丢弃前序信息], accent: c-amber, bg: f-amber, name: <rand>),
    node((1.5, 0.9), text(7.5pt, weight: "bold", fill: c-muted)[三轮塌缩窗口 `[16, 18]`（仅需命中 2 个 15 位自由密钥 + `input[0]='0'`）], stroke: none, fill: none, inset: 1pt, name: <wh>),
    bx((0, 1.55), [第 15 轮末 \ #text(7.5pt, fill: c-red)[8 字全污染]], accent: c-red, bg: f-red, name: <r15>),
    bx((1, 1.55), [第 16 轮后 \ #text(7.5pt, fill: c-blue)[`s0,s4,s6` 置常]], accent: c-blue, bg: f-blue, name: <r16>),
    bx((2, 1.55), [第 17 轮后 \ #text(7.5pt, fill: c-amber)[`s2` 置常]], accent: c-amber, bg: f-amber, name: <r17>),
    bx((3, 1.55), [第 18 轮末 \ #text(7.5pt, fill: c-teal)[全常量 → $T$]], accent: c-teal, bg: f-teal, name: <r18>),
    grp((<wh>, <r15>, <r16>, <r17>, <r18>), accent: c-muted, bg: rgb("#f8fafc")),
    edge(<enc>, <dec>, "-|>", stroke: 0.85pt + c-red, label: text(8pt, fill: c-red)[$!=$]),
    edge(<dec>, <rand>, "-|>", stroke: 0.85pt + c-red, label: text(7.5pt, fill: c-red)[$p >= 1$]),
    edge(<r15>, <r16>, "-|>", label: text(7.5pt)[$k_16$]),
    edge(<r16>, <r17>, "-|>", label: text(7.5pt)[$k_17$]),
    edge(<r17>, <r18>, "-|>", label: text(7.5pt)[$k_18$]),
  )),
  caption: [CorrugatedLabyrinth：密钥分叉与 `[16, 18]` 状态塌缩窗口],
) <fig:corrugated-collapse>

== 外层流程、反调试与 RWX 蹦床

`main`（`0x1b060`）先走完标准防调试流程：

1. `clock_gettime(CLOCK_MONOTONIC_RAW)` 记录起点，总耗时超过 `5` 秒即判负。
2. 两组 `pipe2` + `fork`：子进程读父进程 8 字节，检查父/子 `/proc/<pid>/status` 中 `TracerPid` 后回写异或值，父进程核对回写值与子进程退出码。
3. `0x3cb40`：`getenv` 检查 `LD_PRELOAD`、`LD_AUDIT` 等 8 个环境变量；`uname` 要求 `machine == "x86_64"`；`getrandom` 必须返回满 16 字节。
4. `read(0, buf, 0x40)` 要求输入长度为 `32`，或 `33` 且末字节为 `\n`。
5. 初始化 4 张 S 盒与外层 VM 程序，经 6 个动态解密的 RWX “蹦床”（`0x3cfa0` / `0x3ccc0`）串联执行校验链。
6. 成功则输出 `"flag{" + 输入 + "}\n"`（字符串均与 `0x2f` 异或存放）；失败输出 `Verify Failed`。

蹦床只是被 `blob1[key&63] ^ blob2[key&63] ^ key` 异或加密并带 FNV 校验的间接调用桩（等价于 `endbr64; mov rax, <target>; push rax; call rax; pop rcx; ret`），`key` 取值不影响控制流。实际调用链为：

```text
slot0 -> 0x3db30 : fork，子进程执行外层指令 [0, 32)，管道回传 32B 状态 + 密钥 + FNV 校验
slot1 -> 0x3df00 : 父进程执行 [32, 48)
slot2 -> 0x3dfc0 : [48, 52)
slot3 -> 0x3e080 : [52, 56)
slot4 -> 0x3e140 : [56, 60)
slot5 -> 0x3ca60 : [60, 65) 之后调用比较函数 0x3ca00 返回结果
```

`0x47560`（256 个）与 `0x47d60`（4,096 个）两张“比较函数表”以及 `0x3e250`/`0x3e260` 全是诱饵，控制开关 `[0x50040]` 从未被写入。

== 初始字节序与尾指令陷阱

32 字节输入按小端序切分为 8 个 32 位状态字 `st[0..7]`。动手分析前习惯先拿 `00 01 ... 1F` 做一次离线字节序核验：

```python
from struct import pack, unpack

sample = bytes(range(32))
words = unpack("<8I", sample)
assert words[0] == 0x03020100 and words[7] == 0x1F1E1D1C
assert pack("<8I", *words) == sample
```

外层 VM（`0x3d2d0`）指令宽 16 位，`op = w & 0xf`、`arg = w >> 4`，滚动密钥更新 `k = (k * 0x45d9f3b + op + arg) & 0xffff`（编解码对称）。前 63 条指令（`pc = 0..62`）固定为：

```python
for i in range(48):
    B(i)                                        # op 0xb：第 i 轮内层微程序
    if i % 4 == 3:
        Cmix(i)                                 # op 0xc：st[x] ^= st[(x+1)&7] + i + 0x2c4a7d31
    if i % 16 == 15:
        Dmix()                                  # op 0xd：st[x] = rol(st[x] ^ (st[(x+3)&7]+0x4f3c1d92), x+11)
```

比较函数 `0x3ca00` 仅比对 128 位对半折叠值：`st[i] ^ st[i+4] == T[i]`（`i = 0..3`），其中 `T = [0x8d98b6ed, 0x79f76a52, 0x28f0e22e, 0xf7056b9c]`（位于 `0x46a90`）。

#callout(title: "尾指令陷阱：pc = 63, 64 明文写入", type: "warning")[
  在 `main` 地址 `0x1b92a` 处，出题人直接明文写入了 `0x000f000e`（原意是 `CMP` 与 `END`），却忘了与滚动密钥异或。解释器读取这两条时仍按 `raw ^ k` 解码，导致结果取决于首字节 `input[0]`：在 94 个可打印 ASCII 首字节（`0x21..0x7e`）里，59 个会解出停机或空操作（如 `'0'` 解出 `op = 15` 立即停机），另外 35 个（约 37%）会在第 47 轮后误执行一次额外混合，把原本凑对的状态砸坏。固定 `input[0] = '0'` 即可彻底避开。
]

== 内层微 VM：差一个 `+ p` 与 16 个操作码

每轮 `B(i)`（`0x3d430`）先用 `key = (st[i&7] ^ i ^ 0x9e3779b9) & 0xffff` 编码一段 144 条指令的栈机程序（8 组 × 18 条，可用 `group, offset = divmod(i, 18)` 定位，对比相邻轮内不同状态字时固定 `offset` 间隔 18 条取指），再解码执行。比较两边的密钥更新式：

- 编码（`0x3d470`）：`w[p] = ((arg << 5) | op) ^ k;  k = (k * 0x45d9f3b + op + arg) & 0xffff`
- 解码（`0x3d770`）：`v = w[p] ^ k;  k = (k * 0x45d9f3b + op + arg + p) & 0xffff`

正是多出的指令位置 `p`，自 `p = 1` 起将程序彻底洗成伪随机栈机字节码（栈深 32，越界静默跳过，op `0` 及 `16..31` 为空操作）。有效操作码如下：

#table(
  columns: (auto, 1fr, auto, 1fr),
  table.header([op], [语义], [op], [语义]),
  [`1`], [`push C[a&15]`], [`9`], [`top >>= a&31`],
  [`2`], [`push st[a&7]`], [`10`], [`top = Sbox[a&3]` 逐字节代换],
  [`3`], [`st[a&7] = pop`], [`11`], [`pop`],
  [`4 / 5`], [`x + y` / `x ^ y`], [`12`], [`dup`],
  [`6`], [`top - second`], [`13`], [`swap`],
  [`7`], [`x * y`], [`14`], [`push st[(ctr+a)&7]`],
  [`8`], [`top = rol(top, a)`], [`15`], [`push a`（11 位立即数）],
)

还有两个关键细节：
- `key` 的第 15 位在编解码两次异或中互相抵消，因此每个 `i & 3` 仅存在 $2^15 = 32,768$ 种不同微程序。
- 跨进程 `fork` 后子进程跑完前 25 轮（`0..24`），父进程副本中的 `ctr` 从 0 重新计数，故第 25 轮起 `ctr = i - 25`。

常量表 `C[16]` 位于 `0x3f0a0`，4 张 S 盒种子在 `0x1b677` / `0x1b6a2`。用 `LD_PRELOAD` 挂钩导出的第 25 轮和第 47 轮真实状态与 C 模型逐字一致。

== 状态塌缩窗口与 OpenMP 前向碰撞

统计随机输入路径发现，约 70% 的路径在第 47 轮结束时完全不依赖初始输入，只取决于走过的微程序序列。进一步定义*塌缩窗口* `[a, R]`：固定第 `a..R` 轮里少数“自由轮密钥”即可把 8 个状态字彻底洗白为常量。随机路径中最小自由密钥数的分布如下：

#table(
  columns: (auto, 1fr),
  table.header([最少自由密钥数], [随机路径占比]),
  [1 个], [约 9%],
  [2 个], [约 24%],
  [3 个], [约 19%],
)

用字级污点追踪（1 bit/word）配合预计算依赖表剪枝搜索：1 个自由密钥无解；2 个自由密钥在 *`a = 16`* 处直接命中：

- 第 16 轮（`ka = 0x6e86`）：将 `st[0], st[4], st[6]` 全部覆写为常量 `0x478dde6e`，不触碰 `st[1]`。
- 第 17 轮（`kj = 0x34a2`）：读取未改动的 `st[1]`，将 `st[2]` 覆写为常量 `0x3838c54d` 并锁死第 18 轮密钥 `0x3ce6`。
- 第 18 轮结束：8 个状态字污点归零，固定塌缩为 `478dde6e f58f3c80 e1e1e1e1 9d7ac79d 59595959 000005b9 478dde6e 72ff5a67`。
- 第 47 轮结束：自然收敛至折叠目标 `8d98b6ed 79f76a52 28f0e22e f7056b9c == T`。

于是实现阶段只需寻找满足以下 3 个条件的任意 32 字节输入：

1. `input[0] == '0'`（避开尾指令陷阱）；
2. 进入第 16 轮时 `(st[0] ^ 16 ^ 0x9e3779b9) & 0x7fff == 0x6e86`；
3. 进入第 17 轮时 `(st[1] ^ 17 ^ 0x9e3779b9) & 0x7fff == 0x34a2`。

用死代码消除后的 SSA IR 将微程序编译为直线无栈指令表，配合 C++20 + OpenMP（16 线程 + 32 路软件预取 `__builtin_prefetch`）在十六进制字符集随机搜索，在 672M 候选时命中有效输入 `05fd4819cbbdc3747aeed5216edd5fb5`（Ryzen 9 7940H 耗时 3 分 48 秒）。由于此路径的最终输出仅依赖第 16 轮前 30 个比特，校验函数是多对一映射，出题人最初的 32 字节原串在信息论上已被丢弃，无法从二进制唯一还原。

#callout(title: "远程 TLS 交互避坑", type: "tip")[
  直接用 `printf '...' | ncat --ssl ...` 会在写完后立即关闭 stdin 发送 EOF，导致 `ncat --ssl` 来不及读回显就报 `Ncat: Input/output error.`。改用交互式连接后再输入，或用 Python `ssl` 保持通道读完响应即可。
]

@fig:corrugated-remote 展示了服务端返回的真实 Flag，@fig:corrugated-cli 为本地三重校验实测截图。

#figure(
  image("assets/great-wall-cup/corrugated-remote.png", width: 100%),
  caption: [CorrugatedLabyrinth：远程 TLS 服务验证并返回真 Flag],
) <fig:corrugated-remote>

#figure(
  image("assets/great-wall-cup/corrugated-cli.png", width: 100%),
  caption: [CorrugatedLabyrinth：本地模型与原版 `challenge` 三重校验输出],
) <fig:corrugated-cli>

#hr()

= Keeper：双进程异常桩与可逆宽移位寄存器

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Reverse / Windows 双进程调试壳 / 链式解密 VM / 对称结构逆推],
  [附件内容], [`Keeper.zip`（含 `keeper.exe` 与 `ward.exe`）],
  [复现环境], [`keeper_solve.py`（仅 Python 3 标准库，不运行附件程序，约 2 秒）],
  [合法序列号], [`FB3639F552EC442F8D108337D2F01CE4`],
  [最终 Flag], [`flag{de48b271628ab0c7112aebfe06a0a14a}`],
)

`Keeper` 是一场配合严密的“双簧”：单独运行 `ward.exe` 只能看到两个光秃秃的 `mov rcx, 魔数; int3; ret` 桩函数；真相是 `keeper.exe` 以调试器身份启动 `ward.exe`，接管断点异常后把真正的校验和 Flag 派生结果写回 `RAX`。看起来披着环境绑定、自解密代码区、32 槽链式解密 VM 和 82 次带密钥置换的厚重外壳，拆开后核心算法其实只需要枚举 *1 个字节（256 次）*就能唯一倒推。架构见@fig:keeper-arch。

#figure(
  diag(diagram(
    spacing: (14mm, 8mm),
    edge-stroke: 0.85pt + c-ink,
    node((0, 0), text(7.5pt, weight: "bold", fill: c-blue)[双进程调试壳], stroke: none, fill: none, inset: 1pt, name: <gh1>),
    bx((0, 0.7), [`ward.exe` \ 输入与 `int3` 桩], accent: c-teal, bg: f-teal, name: <ward>),
    bx((0, 2.15), [`keeper.exe` \ $K_0$ 解密三段 VM], accent: c-blue, bg: f-blue, name: <keep>),
    grp((<gh1>, <ward>, <keep>), accent: c-blue, bg: rgb("#f6f9fd"), name: <g1>),
    node((2.25, 0), text(7.5pt, weight: "bold", fill: c-teal)[可逆代数倒推（仅 256 次枚举）], stroke: none, fill: none, inset: 1pt, name: <gh2>),
    bx((1.65, 0.7), [第 0 段（12 轮） \ 枚举 $g = mono("0xc0")$], accent: c-teal, bg: f-teal, name: <s0>),
    bx((2.85, 0.7), [第 1 段（10 轮） \ 零搜索 `unst1`], accent: c-blue, bg: f-blue, name: <s1>),
    bx((2.85, 2.15), [第 2 段（10 轮） \ `unst2` 复核 $g$], accent: c-amber, bg: f-amber, name: <s2>),
    bx((1.65, 2.15), [8 轮 `unfeistel` \ 唯一序列号], accent: c-ink, bg: f-gray, name: <uf>),
    grp((<gh2>, <s0>, <s1>, <s2>, <uf>), accent: c-teal, bg: rgb("#f6fbfa"), name: <g2>),
    edge(<ward>, <keep>, "-|>", bend: 30deg, stroke: 0.85pt + c-red, label: text(7.5pt, fill: c-red)[`int3`], label-side: left, label-sep: 4pt),
    edge(<keep>, <ward>, "-|>", bend: 30deg, stroke: 0.85pt + c-teal, label: text(7.5pt, fill: c-teal)[`RAX`], label-side: left, label-sep: 4pt),
    edge((name: "g1", anchor: "east"), (name: "g2", anchor: "west"), "--|>", stroke: 0.85pt + c-muted, label: text(7.5pt, fill: c-muted)[化简], label-side: left, label-sep: 5pt),
    edge(<s0>, <s1>, "-|>", stroke: 0.85pt + c-teal),
    edge(<s1>, <s2>, "-|>", stroke: 0.85pt + c-blue),
    edge(<s2>, <uf>, "-|>", stroke: 0.85pt + c-amber),
  )),
  caption: [Keeper：双进程异常分发与三段可逆倒推],
) <fig:keeper-arch>

== 双进程分工与日志对齐

#table(
  columns: (auto, 1fr, 1fr),
  table.header([阶段], [`ward.exe`（外壳）], [`keeper.exe`（调试器主逻辑）]),
  [输入], [读取 32 字符并统一转大写（跳过空白与 `-`）], [等待调试事件],
  [校验], [调用桩 `0x140016c80` 触发首次 `int3`], [在 `0x140001010` 分派至 `0x140005130` 校验并写回 `RAX`],
  [输出], [调用桩 `0x140016ca0` 触发二次 `int3`], [分派至 `0x140001db0` 计算 Flag 并写回 `RAX`],
)

比对双进程记录时，应按「读取原文、转大写、校验返回、输出返回」四个时刻对齐（例如 `aB09` 转成 `AB09` 后再作为同一输入索引），避免把格式转换误判为不同样本。

== 环境密钥 $K_0$ 与诱饵分支

`keeper.exe` 使用如下环境密钥锁定受保护代码区（`0x1400216e0..0x140022000`）与三段虚拟机字节码：

$ K_0 = op("fold")(8 "个环境值") plus.o op("hash")("keeper .text 跳过加密区") plus.o op("hash")("ward .text") $

8 个环境值由 `0x140003ba0` 采集，期望值加密存放在 `0x140023460`，异或解出为 `[0x1000, 0x9, 0x57, 0x8664, 0x0, 0x6, 0x1, 0x10000]`（依次对应页大小、CPU 架构、两个 API 错误码、机器类型、是否 WOW64、模块基址匹配标志、分配粒度）。

用 $K_0$ 派生的类 ChaCha 64 位流密码（10 个双轮）解密 `0x1400216e0..0x140022000` 后，哈希与程序内置常数 `0xc0ab41ab26c15e07` 完全吻合，确认 $K_0 =$ `0xad66cad60a494780`。若程序检测到调试、补丁或环境异常，会把全局标志 `0x140069af0` 置为 `1`，切到一套诱饵字节码与常量表；静态分析必须走该标志为 `0` 的主分支。

== 链式解密 VM 与可逆置换

解密后的代码是一个拥有 32 个操作码槽位的栈式虚拟机，每条指令字按 `bc[pc] ^ H(prev, pc) ^ ks[...]` 依赖上一条已解码指令动态解密。三段字节码分布如下（合计 14,708 个指令字；注意“指令字数”不等于运行时“执行步数”，分支和循环会影响步数统计）：

#table(
  columns: (auto, auto, auto, 1fr),
  table.header([段号], [起始地址], [字数（hex / dec）], [负责校验]),
  [`0`], [`0x1400244e0`], [`0x2767` / 10,087], [`t59`、`t74` 中的 6 个字节],
  [`1`], [`0x140038020`], [`0x809` / 2,057], [`t56`、`t74` 中的 5 个字节],
  [`2`], [`0x14003c070`], [`0xa04` / 2,564], [`t71` 的 4 个字节与 `t56` 高字节],
)

经过符号追踪剥离恒真谓词与垃圾运算后，VM 实际只调用 `0x1400015b0` 的 6 类核心系统调用：吸收字节（`absorb`）、取初始密钥（`key`）、查常量（`const`）、查小表（`tab`）、带密钥 64 位可逆置换（`perm`，`0x140003520`，共调用 `0x52 = 82` 次）与状态比较（`cmp`）。其中 `Perm(X, Y, r)` 为三轮 SPN 结构（S 盒 + 奇数乘 + `x ^= x >> 56` + 加法），每一步均可精确求逆。

== 代数模型与 256 次枚举唯一倒推

化简后的完整校验逻辑分为四步：

1. 将 32 位十六进制序列号按小端拆为 4 个 32 位字 `W[0..3]`，用固定键组 `G0` 执行 8 轮类 Twofish 的 Feistel，得到 16 字节中间状态 `(t59, t56, t74, t71)`。
2. *第 0 段*（12 轮，状态 `5 × 64` 位）：密钥仅依赖 `t56` 最高字节 `g`（1 字节！），将 `s0a`（6 字节）经双射 `h1` 移入后再将重排后的 `s0b`（6 字节）经 `h2` 移入。
3. *第 1 段*（10 轮，状态 `4 × 64` 位）：密钥由第 0 段还原的 `t59(4B) + t74低(2B)` 派生，处理 `s1a/s1b`（各 5 字节，双射 `a1/a2`）。
4. *第 2 段*（10 轮，状态 `6 × 64` 位）：密钥由 `t74高(2B) + t56低(3B)` 派生，处理 `s2a/s2b`（各 5 字节，双射 `b1/b2`，包含 `t56` 最高字节）。

由于每段每轮移出的旧字节来自已知初始密钥 `k.key(...)`，且置换严格可逆，求解流程异常干脆：

1. 枚举 `g ∈ [0, 255]`，对第 0 段比较常量调用 `unst0` 倒推 12 轮并检查回溯初态是否等于 `k.key(0) << 64`。256 次中*唯一命中 `g = 0xc0`*，且 `s0a/s0b` 重复移入自检完全吻合，同时解出 `t59` 全部 4 字节和 `t74` 低 2 字节。
2. 零搜索调用 `unst1` 倒推第 1 段，初态校验通过，得到 `t74` 高 2 字节和 `t56` 低 3 字节。
3. 零搜索调用 `unst2` 倒推第 2 段，初态校验通过，第 5 字节 `b[4]` 再次精准复核等于 `0xc0`，同时解出 `t71` 全部 4 字节。
4. 执行 `unfeistel((t59, t56, t74, t71))`，唯一还原序列号 `FB3639F552EC442F8D108337D2F01CE4`。

== 交叉验证与复现截图

核对时没有只看“最终通不通过”，而是按「段号、段内比较序号、左右操作数」逐项比对：在 25 组随机序列号上，代数模型与 VM 模拟器的全部比较值逐项一致。同时在 Linux 上编写 C 加载器直接映射 `keeper.exe` 映像并调用原始机器码：三段均返回 `1`、失败标志为 `0`、Flag 函数输出同一结果；任意改动 1 位后三段全返回 `0`（受限于分析机无 Wine 环境，未在 Windows 上完整运行双进程外壳，如实说明）。终端复现如@fig:keeper-cli 所示。

#figure(
  image("assets/great-wall-cup/keeper-cli.png", width: 100%),
  caption: [Keeper：纯标准库脚本求解与三段字节码哈希校验截图],
) <fig:keeper-cli>

#hr()

= 蜃楼回廊（REV-02）：四核异构 VM 与十六关密码阵

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Reverse + Crypto / 四核异构虚拟机 / 综合密码学],
  [附件内容], [`mirage/loom`（Linux x86-64 静态链接、去符号、非 PIE ELF，1,054,896 B）与 `AUDIT_NOTE.log`],
  [复现环境], [`solve.py --run`（仅 Python 3 标准库，完整求解 + 原程序实测约 25.8 秒）],
  [最终 Flag], [`flag{0ae7c4d2-bedd-4009-86cf-b69f3e06ddb0}`],
)

如果前面几道题是单体 Boss，蜃楼回廊就是一座十六关密码学游乐场：输入 `256` 位十六进制字符（实为 128 字节，切成 16 段 × 8 字节），分别喂进自定义加密 VM、eBPF、RISC-V RV32IM 和 WebAssembly 四种异构虚拟机。幸运的是整条结构是链式 HMAC 校验——哪怕个别关卡存在多解，下一关的 HMAC-SHA256 也会帮你把唯一预期解干净挑出来。整体架构见@fig:mirage-pipeline。

#figure(
  diag(diagram(
    spacing: (10mm, 10mm),
    edge-stroke: 0.85pt + c-ink,
    bx((0, 0), [派生 $"key"_i$ \ 前序 + `salt`], accent: c-teal, bg: f-teal, name: <key>),
    bx((1, 0), [HMAC 门禁 \ 裁决多解], accent: c-blue, bg: f-blue, name: <mac>),
    bx((2, 0), [`ChaCha'` 解密 \ `mode = i & 3`], accent: c-amber, bg: f-amber, name: <cc>),
    bx((3, 0), [异构 $"VM"_i$ \ 求 8B 答案], accent: c-ink, bg: f-gray, name: <vm>),
    node((1.5, 0.95), text(7.5pt, weight: "bold", fill: c-muted)[四核异构虚拟机（共 16 关）], stroke: none, fill: none, inset: 1pt, name: <vh>),
    bx((0, 1.55), [自定义 VM \ 关 0, 4, 10, 15], accent: c-blue, bg: f-blue, name: <v0>),
    bx((1, 1.55), [eBPF \ 关 1, 5, 8, 12], accent: c-teal, bg: f-teal, name: <v1>),
    bx((2, 1.55), [RV32IM \ 关 2, 6, 9, 13], accent: c-amber, bg: f-amber, name: <v2>),
    bx((3, 1.55), [Wasm \ 关 3, 7, 11, 14], accent: c-red, bg: f-red, name: <v3>),
    grp((<vh>, <v0>, <v1>, <v2>, <v3>), accent: c-muted, bg: rgb("#f8fafc"), name: <vg>),
    edge(<key>, <mac>, "-|>"),
    edge(<mac>, <cc>, "-|>"),
    edge(<cc>, <vm>, "-|>"),
    edge(<vm>, <key>, "--|>", bend: -26deg, stroke: 0.8pt + c-muted, label: text(7.5pt, fill: c-muted)[串入第 $i+1$ 关], label-side: right),
    edge(<vm>, (<vm>, "|-", (name: "vg", anchor: "north")), "--|>", stroke: 0.85pt + c-muted),
  )),
  caption: [蜃楼回廊：链式 HMAC 验证与四核异构 VM],
) <fig:mirage-pipeline>

== 外层脱壳、三重掩码与 `.crost` 容器

`loom` 非 PIE（虚拟地址减 `0x400000` 即文件偏移），前置部分包含三层机制：

1. *反调试*：`argc != 2` 返回 `2`；检查 `/proc/self/status` 的 `TracerPid` 并调用 `ptrace(PTRACE_TRACEME)`，触发则打印 `traced\n` 返回 `2`。分析全程采用静态逆向 + 自定义 C 加载器，完全绕开调试器检测。
2. *三重掩码常量*：所有常量表均存三份，运行时按 `"value" = (a ^ b) + (a ^ c)` 还原（借由 `(a^b)+2(a&b)` 伪装加法）：
   - `0x4b56a0`：`mirage_corridor`；`0x4b5696`：`mac`；`0x4b5687`：`flag{`；`0x4b5658`：`access granted!`；`0x4b5640`：`traced\n`。
   - `0x4b5800` / `0x4b5860`：标准 SHA-256 的 IV 与 K（已用素数平方根/立方根重新核对）。
   - `0x4b57d0`：`ChaCha'` 初始常量 `243f6a88 85a308d3 13198a2e 03707344`（$pi$ 小数位），双轮数表 `[6, 8, 10, 12]`，四组 QR 旋转量 `[16,12,8,7]`、`[15,11,9,5]`、`[13,17,7,11]`、`[11,19,5,13]`。
3. *句柄表混淆*：256 槽函数指针表 `0x50fb40` 按 `idx(id) = ((id ^ 0x9335c35c) + 0xc517da04) & 0xff` 打乱，每个句柄入口还有几百字节类 TEA 死循环（结果仅异或进死全局变量 `0x510310`）。去除噪音后仅剩 HMAC（`0x436db0`）、自定义 `ChaCha'`（`0x405a50`）与 4 个 VM 解释器。

`.crost` 段（`0x4d1c20`，长 `0xfafa`）布局为：`+0x10` Flag nonce（12B）、`+0x20` Flag tag（16B）、`+0x30` Flag 密文（42B）、`+0x5a` 起连续 16 条关卡记录 `(salt[16], nonce[12], len[4], tag[16], ct[len])`。`ChaCha'`（mode = `i & 3`）仅把第 0 个常量字替换为 `((mode+1) * 0x9e3779b9) ^ 0x243f6a88`，并按 mode 切换轮数与旋转量。

校验切片时要注意区分 8 字节当前段与 128 字节完整输入区，第 `i` 段覆盖偏移 `8i .. 8i+7`（例如第 8 段始于 `0x40`），且从第 8 关起不再遵循 `stage % 4` 轮换（第 8 关是 eBPF，第 10 关才是自定义 VM）。

== 四种异构虚拟机规格

#table(
  columns: (auto, auto, 1fr, 1fr),
  table.header([VM], [容器头], [输入 / 数据区基址], [成功判据]),
  [自定义 VM], [`seed(8), cs(4), ds(4)`], [`0` / `0x100`], [执行至 `halt` 且 `mem64[0x40] == 0`],
  [eBPF], [`cs(4), ds(4)`], [`0` / `0x100`（栈 `0x100000`，`r10=0x101000`）], [`exit` 后 `mem64[0x40] == 0`],
  [RV32IM], [`cs(4), ds(4)`], [`0x80000000` / `0x80000100`（`sp=0xfff0`）], [写 `0xf000000c` 累加为 `0`，写 `0xf0000010` 停机],
  [Wasm], [`cs(4), ds(4)`], [参数指针 / `0x1000`], [单函数体返回 `0`],
)

自定义 VM（`0x434ac0`）与 RV32IM 均有 `20,000,000` 步上限。自定义 VM 定长 8 字节（`op, ra, rc, _, imm32`），16 个 64 位寄存器加 1 比较标志位，难点在于*每条指令单独加密*：由 `x = mix(pc ^ seed)` 做 Fisher-Yates 洗牌生成 256 字节表 `T`，再以 `code[pc+k] ^ T[(mix(x) >> 7) & 0xff]` 解密（`seed` 最高位为 1 时换用另一套 `mix` 常数）。

#proof(title: "展开自定义 VM 完整操作码表（op 0..31）")[
  #table(
    columns: (auto, 1fr, auto, 1fr),
    table.header([op], [语义], [op], [语义]),
    [`0`], [`ra = imm`], [`16`], [`ra %= rc`],
    [`1`], [`ra = rc`], [`17`], [`ra = rol(ra, rc)`],
    [`2 / 3 / 4`], [`ra = load8/32/64[rc + imm]`], [`18`], [`ra = mem8[rc + (ra & 0xff)]`（查表）],
    [`5 / 6 / 7`], [`store8/32/64[rc + imm] = ra`], [`19`], [`ra = gfmul(ra, rc)`，$op("GF")(2^8) \/ mono("0x11b")$],
    [`8 / 30`], [`ra += rc`], [`20`], [`flag = ra < rc`],
    [`9`], [`ra -= rc`], [`21`], [`if flag: pc = imm`],
    [`10 / 31`], [`ra ^= rc`], [`22`], [`if ra != rc: pc = imm`],
    [`11 / 12`], [`ra &= rc` / `ra |= rc`], [`23`], [`pc = imm`],
    [`13 / 14`], [`ra <<= rc` / `ra >>= rc`], [`24`], [`ra += imm`],
    [`15`], [`ra *= rc`], [`25–29`], [`halt`],
  )
]

eBPF（`0x437150`）提供 4 个 helper：`call 1/2/3` 从 `r1` 读 64/32/8 位，`call 4` 将 `r2` 写入 `*(u64*)r1`。RV32IM（`0x433250`）为标准指令集，代码段 `0x200` 处含 `GAEW` 标记与列缩放表。Wasm（`0x435240`）实现单函数模块所需的 `i32`/`i64` 算术、访存、局部变量与控制流指令。

== 十六关总览与四大专题拆解

#table(
  columns: (auto, auto, 1fr, auto, auto),
  table.header([关], [VM], [题型], [8 字节答案（hex）], [耗时]),
  [`0`], [CVM], [两轮 $op("GF")(2^8)$ SPN], [`e3e55ab3cb505799`], [`0.08s`],
  [`1`], [eBPF], [12 轮 Feistel], [`5c649a4ed1a4782c`], [`0.02s`],
  [`2`], [RV32], [带列缩放小秘密 LWE（$q=65497, 40 times 36$）], [`f85732085e7b7f92`], [`8.41s`],
  [`3`], [Wasm], [模 $251^3$ 二次方程组（272 解陷阱）], [`39d593001460c300`], [`0.00s`],
  [`4`], [CVM], [可逆 64 位混合 + 整除筛选], [`092ebffb87000000`], [`0.01s`],
  [`5`], [eBPF], [双 32 位 HNP（$mod 2^127 - 1$）], [`c84318b419e9c2f4`], [`0.02s`],
  [`6`], [RV32], [带列缩放小秘密 LWE（$q=65497, 48 times 44$）], [`9e8400c36221f773`], [`8.19s`],
  [`7`], [Wasm], [双重背包（低密度，全整数 LLL）], [`294ccd8c6acc7a75`], [`0.19s`],
  [`8`], [eBPF], [`[14, 8]` Reed-Solomon 纠错（$<= 3$ 错）], [`9830ba91ff260dbb`], [`0.17s`],
  [`9`], [RV32], [LPN 噪声奇偶学习（ISD 信息集译码）], [`d7f2f554618ac50c`], [`0.04s`],
  [`10`], [CVM], [模 $2^20$ 非线性方程组（Hensel 提升）], [`c546a48a5f652f04`], [`0.00s`],
  [`11`], [Wasm], [64 位半素数分解（高 50 位掩码已知）], [`dbed974615ef9746`], [`0.02s`],
  [`12`], [eBPF], [$2^k$ 列缩放 LWE（$q=65521, 52 times 48$）], [`9fd300e3c67b31d3`], [`8.32s`],
  [`13`], [RV32], [字节 S 盒 + 64 位 HNP（$mod 2^127 - 1$）], [`b16044a827879822`], [`0.01s`],
  [`14`], [Wasm], [模 $65521$ 六次多项式 + 前 112B 哈希校验], [`bc3800007efc0000`], [`0.13s`],
  [`15`], [CVM], [模 $1000003$ 小解 LLL + 前 120B 哈希校验], [`228fcd82a39ce1c1`], [`0.19s`],
)

=== 专题一：可逆对称原语（Stage 0 / 1 / 4）

- *Stage 0（两轮 SPN）*：在 $op("GF")(2^8) \/ mono("0x11b")$ 上执行 `S[x ^ k0] -> M1*y ^ c1 -> S[z ^ k1] -> M2*y ^ c2 == t`。从目标反向做高斯消元求逆矩阵并查逆 S 盒即得唯一解。
- *Stage 1（12 轮 Feistel）*：`(L, R) -> (R, L ^ k ^ (R >> 13) ^ rol7(Sbytes(R ^ k)))`，从终态反向执行 12 轮即可，无需轮函数可逆。
- *Stage 4（可逆混合 + 整除）*：加常数、乘奇数、右移异或与循环左移 `rol(x, 17)` 串联；奇数乘法乘模 $2^64$ 逆元、右移异或倍增/迭代还原。解出 `x = 0x87fbbf2e09`，附加校验要求 `+0x00` 处 28 个 `u64` 至少 16 个被 `x` 整除，实测命中 `18/28`。

=== 专题二：格密码家族（Stage 2 / 6 / 12、5 / 13、7 / 15）

- *LWE 三关（Stage 2 / 6 / 12）*：前 32 列秘密 $s_j in {0..3}$（每字节 4 个 2 比特，低位在前），其余列已知，残差 $|e_i| <= 4$。Stage 2/6 缩放表在代码段 `0x204`；Stage 12 以 $2^(k_j) mod 65521$ 缩放（由列号与 `lddw` 种子 `0xf19766cd` 哈希生成）。移项后做对称中心化 $u = 2s - 3 in {plus.minus 1, plus.minus 3}$，取前 24 行构造 57 维 Kannan 嵌入格基：
  $ mat(q dot I_m, 0, 0; A^T, 2 dot I_32, 0; 2t - 3 sum A, 0, 4) $
  短向量 $(-2e, 2u, 4)$ 由浮点 LLL 数秒内约出，再代回全部行验证。
- *隐藏数问题 HNP（Stage 5 / 13）*：满足 $(x dot K_r mod (2^127 - 1)) >> 64 == T_r$。令 $x = x' + 2^31$（Stage 5）或 64 位 $Y$（Stage 13，前置字节 S 盒），把移位丢弃的低 64 位视作误差，构造 4 维（取 2 条方程）或 5 维（取 3 条方程）嵌入格，用全整数 LLL 约化还原。
- *双重背包（Stage 7）与模 $1000003$ 小解（Stage 15）*：Stage 7 两组 57 位整数和同时命中目标，同样中心化 $u = 2c - 3$ 建全整数 LLL；Stage 15 把 8 字节拆成 16 个 4 比特数 $n_j in [0..15]$，做 $u = 2n - 15$ 中心化并给前 8 列乘权重 $2^10$ 强制同余误差为 `0`，25 维全整数 LLL 一次出解。

=== 专题三：纠错码与噪声学习（Stage 8 / 9）

- *Stage 8（`[14, 8]` RS 码）*：在 $op("GF")(2^8) \/ mono("0x11d")$ 上给定 14×8 生成矩阵 $H$，允许至多 3 处不等。该码最小距离 7、最大纠错能力 3，解严格唯一。遍历 $binom(14, 8) = 3003$ 种行组合解方程组并核对剩余行错误数 `<= 3`（0.17s）。
- *Stage 9（LPN + ISD）*：1,024 条 `(mask, bit)` 记录允许奇偶校验出错数 `< 161`（实测仅出错 55 条，噪声率约 5.4%）。信息集译码（ISD）的做法很直白：随机抽样凑满 64 个线性无关主元做 $op("GF")(2)$ 高斯消元，只要手气好这 64 行恰好无错，解出的 `x` 就是真解（0.04s 撞中）。

=== 专题四：数论、多项式与前缀哈希（Stage 3 / 10 / 11 / 14）

- *Stage 3（模 $251^3$ 二次方程组）*：消元得模 $P =$ `0xf14a83` $= 251^3$ 的四次多项式。先模 251 穷举根再逐位 Hensel 提升，得唯一模根 `x = 9688377`。由于 VM 全用不溢出的 `u64` 计算，加上任意 $P$ 的整数倍均满足本关（共 $ceil(2^32 / P) = 272$ 解），由第 4 关 HMAC 裁决出 $x < P$ 的预期解。
- *Stage 10（模 $2^20$ 非线性方程组）*：输入高 4 位为 0，拆成三个 20 位块 `(a, b, c)`。由于模 2 时雅可比矩阵恰好是单位阵，从最低位起每位仅试 8 种组合，逐位 Hensel 提升瞬解。
- *Stage 11（64 位半素数分解）*：要求 `x * y == 0x13777094cfb2f7f7`、`x < y` 且 `x & 0xffffc000 == 0x4697c000`，穷举低 14 位得 `0x4697eddb * 0x4697ef15`（注意 `x` 为较小因子）。
- *Stage 14（六次多项式 + 前缀哈希）*：模 `65521` 的首一 6 次多项式 6 个根为 `{1277, 1641, 12646, 14524, 31352, 64638}`，唯一满足 `y = 56694 + 21889 * x` 仍为根的是 `x = 14524, y = 64638`。同时该关首次校验前 112 字节输入的 FNV 旋转哈希（`h = rotl((h ^ chunk) * 0x100000001b3, 13)`，初值 `0xcbf29ce484222325`），Stage 15 校验前 120 字节，反向印证了前面所有多解关的选解完全正确。

#callout(title: "五个最容易踩的实战坑", type: "warning")[
  1. *多解关卡必须交给下一关 HMAC 裁决*（Stage 3 有 272 解，Stage 11 因子不可填反）。
  2. *合数模数勿套有限域求根*：$P = 251^3$ 是素数幂，先模 251 求根再逐层提升。
  3. *Stage 14 线性系数别读反*：`+0x1c` 是一次项系数，`+0x20` 是常数项。
  4. *浮点 LLL 死循环*：Stage 12 出现 $mu approx -0.5000000000000006$ 时，若用 `round(mu) != 0` 会无限来回翻转；放宽为 $eta$-尺寸约化 `abs(mu) > 0.501` 即可根治。
  5. *大整数格必须用全整数 LLL*：背包（约 $2^57$）与 127 位 HNP 会超出 IEEE-754 `double` 53 位尾数精度，必须切至 Cohen 算法 2.6.7 全整数 LLL。
]

完整 256 位载荷与实测运行截图（@fig:mirage-cli）：

```text
e3e55ab3cb505799 5c649a4ed1a4782c f85732085e7b7f92 39d593001460c300
092ebffb87000000 c84318b419e9c2f4 9e8400c36221f773 294ccd8c6acc7a75
9830ba91ff260dbb d7f2f554618ac50c c546a48a5f652f04 dbed974615ef9746
9fd300e3c67b31d3 b16044a827879822 bc3800007efc0000 228fcd82a39ce1c1
```

#figure(
  image("assets/great-wall-cup/mirage-cli.png", width: 100%),
  caption: [蜃楼回廊：16 关自动求解与未修改原版 `loom` 实测截图],
) <fig:mirage-cli>

#hr()

= EC-1000：XH-80 虚拟机、双周期音频分离与四关拆解

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Reverse + Misc / 自研虚拟机 / 音频信号处理 / 可逆位运算],
  [附件内容], [`EC1000_linux_x86_64`（静态非 PIE ELF，SHA-256 `83919911…263949e`）、`README.txt`、GBK 编码 `说明书.txt`],
  [四关钥匙], [`GRFOT5F9` / `芹菜榴莲企鹅酱油蚂蚁骆驼蜡烛` / `367C3DA1D4055E3297D477F376D0B7B0` / `61732-rnoiv-jaio`],
  [最终 Flag], [`flag{ec1000_aa35lbt67zucekwjs4ctmoz}`],
)

这题复古感拉满，把自己伪装成一台 1998 年的「星火 EC-1000 电子词典」，用 5 个链式固件槽位把虚拟机追踪、语音分离、位运算求逆和《汉典》检字串在一起。二进制里直接 `strings` 搜到的 `flag{...}` 全是诱饵，且从第二关起连续输错 5 次就自锁重启，老老实实逐关拿钥匙才是正道。总览见@fig:ec1000-slots。

#figure(
  diag(diagram(
    edge-stroke: 0.85pt + c-ink,
    bx((0cm, 0cm), [*槽位 0* \ Base-36 查表], accent: c-blue, bg: f-blue, name: <c0>),
    bx((3.0cm, 0cm), [*槽位 1* \ 双周期 STFT], accent: c-teal, bg: f-teal, name: <c1>),
    bx((6.0cm, 0cm), [*槽位 2* \ 72 组位逆], accent: c-amber, bg: f-amber, name: <c2>),
    bx((9.0cm, 0cm), [*槽位 3* \ 《汉典》检字], accent: c-red, bg: f-red, name: <c3>),
    bx((12.0cm, 0cm), [*槽位 4* \ 输出 Flag], accent: c-teal, bg: f-teal, name: <c4>),
    bx(
      (6.0cm, 1.9cm),
      [*XH-80 宿主统一锚点* \ #text(7.5pt, fill: c-muted)[`0x401f40` 取指 · `0x401400` 读行 · `0x4755e0` 寄存器 · `0x46c5e0` RAM]],
      accent: c-ink,
      bg: f-gray,
      name: <xh>,
    ),
    edge(<c0>, <c1>, "-|>"),
    edge(<c1>, <c2>, "-|>"),
    edge(<c2>, <c3>, "-|>"),
    edge(<c3>, <c4>, "-|>"),
    edge(<xh>, <c2>, "--|>", stroke: 0.8pt + c-muted, label: text(7pt, fill: c-muted)[统一驱动], label-side: right, label-sep: 4pt),
  )),
  caption: [EC-1000：五槽位链式固件解锁流程],
) <fig:ec1000-slots>

== 宿主五个锚点与 XH-80 避坑

真正跑业务逻辑的是内置 32 位微控制器 XH-80。盯住下面五个宿主锚点就能直接站在虚拟指令层看代码，不必死磕两百多 KB 宿主汇编：

#table(
  columns: (auto, auto, 1fr),
  table.header([宿主地址], [作用], [使用技巧与避坑]),
  [`0x401f40`], [单步取指与分发], [带 1 级预取解密流水线；断在此处时 `[0x475650]` 已是明文指令，`[0x47564c]` 是当前虚拟 PC],
  [`0x401400`], [宿主读行（`svc #3`）], [截断“开机到首次输入”，或配合 GDB `ignore` 跳过前两关],
  [`0x402af0`], [`push` 处理分支], [*预增坑*：分发前 PC 已提前 `+4`，拦 `0x0460` 时断点条件必须写 `*(unsigned int *)0x47564c == 0x0464`],
  [`0x4755e0`], [寄存器组 `R0..R15`], [16 个 32 位小端字连续排布，`R4` 位于 `0x4755f0`],
  [`0x46c5e0`], [32 KiB 虚拟 RAM], [`0x8000..0xbfff` 镜像回低 16 KiB；不同槽位复用同一段虚拟 PC，采样务必标注第几次读行],
)

== 第一关：Base-36 查表抓出开机应答码

`说明书.txt` 交代开机应答码由机身序列号现场算出来——也就是说停下来等你输入前，8 位答案早就计算好了。在 `0x401400` 截停开机录下 3,095 条虚拟指令：`0x0200` 写入序列号 `ECA1-105D-8B53-5`，紧接着 `0x0210` 写入 36 字节表 `0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ`。随后在虚拟 PC `0x045c` 处的 `ldb r4, [r4]` 精确查表 8 次：

```python
alphabet = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
reads = [0x220, 0x22B, 0x21F, 0x228, 0x22D, 0x215, 0x21F, 0x219]
answer = "".join(alphabet[address - 0x210] for address in reads)
assert answer == "GRFOT5F9"
```

第 4 次读取 `0x0228` 得字节 `0x4F`，即大写字母 *`O`*（数字 `0` 为 `0x30`）。输入 `GRFOT5F9` 后程序写出 `TAPE.WAV`。

== 第二关：自相关测周期与双周期 STFT 相干谱减

`TAPE.WAV` 为 8 kHz / 16-bit 单声道，长约 8.48 秒。裸听像菜市场一样嘈杂，但做完归一化自相关检测就能戳穿背景人声的伪装——两路最吵的干扰其实是短循环录音，只有语速最慢的目标女声从头到尾不重复。

直接用 FFT 计算去直流并按重叠区间能量归一化的自相关，再在两个峰附近做三点抛物线插值估计小数延迟（如果把短周期粗暴取整为 `17611`，平移三次就会累积约 `1.2` 采样点误差，破坏相位相干性）：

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
    corr /= np.maximum(np.sqrt(e[n - k] * (e[n] - e[k])), 1e-12)
    for lo, hi in [(2.1, 2.3), (3.7, 3.9)]:
        left, right = round(lo * fs), round(hi * fs)
        i = left + np.argmax(corr[left:right])
        a, b, c = corr[i - 1:i + 2]
        delta = 0.5 * (a - c) / (a - 2 * b + c) if a + c != 2 * b else 0
        yield i + delta
```

实测两路背景周期分别为 *`17610.6` 采样点（约 `2.2013 s`）*和 *`30356` 采样点（约 `3.7945 s`）*。据此搭建三步 DSP 分离管线：

1. *`arctanh` 去软削波*：对限幅后的归一化信号执行 $tilde(x)[n] = 0.6 dot op("arctanh")(op("clip")(x[n] \/ 0.923, -0.998, 0.998))$，恢复近似线性可加性。
2. *双周期 STFT 相位相干谱减*：窗长 320（40 ms）、帧移 16（2 ms）、$N_"fft" = 512$，按 `(17610.6, 30356, 17610.6)` 连剥三轮。线性插值保留小数平移量；以逆幅值加权平均邻近周期频谱估计背景 $B$（降低目标女声渗入）；仅对相位余弦相干度 `c > 0.25` 的时频点减去 $B$。
3. *一阶预加重与 30 ms 软门控*：执行 $y[n] = hat(x)[n] - 0.83 dot hat(x)[n-1]$ 拉起被掩蔽的高频清辅音，再对 7 个目标词段加 30 ms 淡入淡出。

#proof(title: "展开双周期 STFT 相干谱减完整 NumPy 实现")[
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
        out[i:i + 320] += frame
        norm[i:i + 320] += w * w
    return (out / np.maximum(norm, 1e-8))[160:160 + len(x)]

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
    gate[a - len(fade):a] = fade
    gate[b:b + len(fade)] = fade[::-1]
y *= gate
y /= max(np.max(np.abs(y)), 1e-8)
with wave.open("clean.wav", "wb") as dst:
    dst.setparams((1, 2, 8000, 0, "NONE", ""))
    dst.writeframes((y * 30000).astype("<i2").tobytes())
```
]

分离前后波形与时频谱对比见@fig:ec1000-audio。七个双音节词的时间轴如下：

#figure(
  image("assets/great-wall-cup/ec1000-audio.png", width: 100%),
  caption: [EC-1000：原始波形、双周期分离后波形与时频谱（橙色区间为最易错的第 6 词）],
) <fig:ec1000-audio>

#table(
  columns: (auto, 1fr, auto, 1fr),
  table.header([时间（秒）], [词语], [时间（秒）], [词语]),
  [`0.59–1.36`], [芹菜], [`1.64–2.47`], [榴莲],
  [`2.89–3.56`], [企鹅], [`3.84–4.58`], [酱油],
  [`4.87–5.60`], [蚂蚁], [`5.93–6.70`], [*骆驼*],
  [`7.04–7.81`], [蜡烛], [], [],
)

第 6 词（`5.93–6.70 s`）最容易翻车：背景元音刚好糊住「驼」字声母 `t` 的送气爆破，降噪不到位极易听成「烈火」。经过去削波、相干谱减与 `0.83` 预加重拉出清辅音轮廓后，可以确凿听清为「*骆驼*」。去空格提交第二关钥匙：`芹菜榴莲企鹅酱油蚂蚁骆驼蜡烛`。

== 第三关：剔除死代码与 72 组全可逆位运算

第三关要求输入 16 字节校准字，使变换结果等于 `90AA93AA AE36B620 304A460C CD6B632F`。用 `ignore 1 2` 跳过前两关，喂入 16 字节互异探针 `000102030405060708090A0B0C0D0E0F`，观察寄存器变化：

#table(
  columns: (auto, 1fr, 1fr, 1fr, 1fr),
  table.header([虚拟 PC], [R4], [R5], [R6], [R7]),
  [`0458`], [`00010203`], [`04050607`], [`08090A0B`], [`0C0D0E0F`],
  [`045C`], [`00010203`], [`04050607`], [`08090A0B`], [`04040404`],
  [`0474`], [`00010203`], [`04050607`], [`0B0A0908`], [`04040404`],
  [`0488`], [`00010203`], [`04050607`], [`85048405`], [`04040404`],
  [`0788`], [`EF231DDF`], [`B7651407`], [`FC964B58`], [`7F096B91`],
)

前三步手算就能看穿虚张声势：`0458` 为 `R7 -= R6`；`045C–0478` 用大端写镜像地址 `0x8f00` 再切小端读回，净效果等价于 `bswap`；`047C–0484` 为 `R6 = rol(R6, R5 & 31)`（左移 7 位）。注意要区分*样本验证末态*（`EF231DDF ... 7F096B91`）与*正式目标*（`90AA93AA ... CD6B632F`）。

整段 204 条虚拟指令里，所有唬人的 `clz`、`ctz`、`popcnt` 全只写了死寄存器 `r8`（共 14 条死代码直接剔除）。剩余逻辑干净归约为 *72 组严格双射算子*（样本轨验证 `72/72` 零误差）：

- *模 $2^32$ 加减（14 组）*：反向直接反号。
- *对合置换与循环移位（`xor`/`swap`/`bswap`/`rev16`/`rbit` 共 28 组，`rol` 10 组）*：对合再做一次即还原，`rol` 配 `ror`。
- *3 组奇数乘法模逆*：`0x835e196b <-> 0xd1074b43`、`0x79107165 <-> 0x0321586d`、`0xe356bb25 <-> 0x0c82e8ad`。
- *移位异或的幂零倍增（11 组）*：32 位逻辑移位在特征 2 下为幂零算子，倍增即可精确求逆：
  $ (I plus.o S)^(-1) = (I plus.o S)(I plus.o S^2)(I plus.o S^4) dots.c quad ("直至移位距离" >= 32) $
- *无干扰条件分支 `select`（6 组）*：每处检测的源寄存器 `src` 与被改写的 `dst` 互不相同，判定比特执行前后不变，倒推时直接读当前 `src` 即可知道原分支。

从目标末态往回倒推的最后四步非常清爽：

#table(
  columns: (auto, 1fr, 1fr),
  table.header([虚拟 PC], [正向操作], [逆推还原]),
  [`0784`], [反转 `R5` 的 32 比特], [再反转：`AE36B620 -> 046D6C75`],
  [`0780`], [`R6 ^ 0x67D3BAF8`], [再异或：`304A460C -> 5799FCF4`],
  [`0774`], [`R4 += R5`], [减当前 `R5`：`90AA93AA - 046D6C75 = 8C3D2735`],
  [`076C`], [交换 `R7` 与 `R5`], [再交换：`R5 = CD6B632F, R7 = 046D6C75`],
)

不到 1 毫秒倒推完 72 步，得到唯一校准字：`367C3DA1D4055E3297D477F376D0B7B0`。

== 第四关：检字码与四关通关截图

第四关字头为「*饕*」（`U+9955`），按 `说明书.txt` 指定的《汉典》检字表按 `四角号码-仓颉码-郑码` 拼接：完整 5 位四角号码 `61732`、小写仓颉码 `rnoiv`（第 3 位为字母 `o`）、小写郑码 `jaio`（末位为字母 `o`），拼成 `61732-rnoiv-jaio`。

在 `bwrap` 隔离沙箱内现场调用 GDB 提取开机应答码，驱动未修改原版 ELF 连过四关的截图如@fig:ec1000-cli 所示。

#figure(
  image("assets/great-wall-cup/ec1000-cli.png", width: 100%),
  caption: [EC-1000：72 组校准样本核验与 `bwrap`/GDB 四关通关终端截图],
) <fig:ec1000-cli>

#hr()

= Vault：自解密壳、蜜罐 VM 与 $O(1)$ 闭式逆推

#table(
  columns: (auto, 1fr),
  table.header([属性], [内容]),
  [题目方向], [Reverse / Windows PE32+ x64 / 自解密壳 / 反调试 / VM 蜜罐 / 代数逆推],
  [附件内容], [`Vault.zip`（含 `vault.exe`，183,296 B，SHA-256 `485cdbf1696ed17c178dade109862954fdb49ca64082554a06f6579e6ded720a`）],
  [复现环境], [`solve.py --run`（仅 Python 3 标准库，约 0.18 秒求解 + 原版 `vault.exe` Oracle 实测）],
  [合法序列号], [`VJ4D-6LRC-UEAX-X64B`（标准化：`VJ4D6LRCUEAXX64B`）],
  [最终 Flag], [`flag{04ccfa2ba267828e1147c22474543ca1}`],
)

`Vault` 把 Windows 逆向里常见的防护原语几乎堆了个遍：TLS 回调环境绑定、挂起线程篡改上下文、DACL 收权、4 个看门狗线程、VEH 异常接管 `int3`、QPC 单步计时、32 槽动态洗牌 VM，甚至还贴心准备了一份“解出来也能通过”的假字节码蜜罐。然而等 16 轮 VM 算法彻底抬升出来后，反杀来得非常干脆：表面上每轮左移都会挤丢 `r7` 最高字节（15 轮共缺 120 比特），顺着比特依赖一查，这 15 个字节竟然*全是与用户输入无关的固定常量*——整道题瞬间从 80 位搜索塌缩成零分支 $O(1)$ 一步倒推。

== PE 布局与 `.data` 补零区边界陷阱

`vault.exe` 映像基址 `0x140000000`，入口 RVA `0x0040a0`，`SizeOfImage = 0x032000`，`DllCharacteristics = 0x8120`，静态导入仅 `KERNEL32.dll`（103 函数），TLS 目录位于 `0x029500..0x029528`（回调表 `0x14001c3d8 -> {0x140001010, ...}`，索引 VA `0x14002d5e0`）。各节布局如下：

#table(
  columns: (auto, auto, auto, auto, auto, 1fr, auto),
  align: (left, left, right, right, right, left, right),
  table.header([节名], [VA], [VirtualSize], [RawPtr], [RawSize], [属性], [熵]),
  [`.text`], [`0x001000`], [`0x01a200`], [`0x000400`], [`0x01a200`], [`0x60000020`（RX）], [`6.6791`],
  [`.rdata`], [`0x01c000`], [`0x00fff6`], [`0x01a600`], [`0x010000`], [`0x40000040`（R）], [`6.1492`],
  [`.data`], [`0x02c000`], [`0x002714`], [`0x02a600`], [`0x000c00`], [`0xc0000040`（RW）], [`1.9732`],
  [`.pdata`], [`0x02f000`], [`0x001608`], [`0x02b200`], [`0x001800`], [`0x40000040`（R）], [`4.7204`],
  [`.fptable`], [`0x031000`], [`0x000100`], [`0x02ca00`], [`0x000200`], [`0xc0000040`（RW）], [`0.0000`],
)

核对文件偏移时要留心两个易错点：其一，`.text` 与 `.rdata` 的 `RVA - RawPtr` 差值分别为 `0xC00` 与 `0x1A00`，不可混用；其二，`.data` 节内存长 `0x2714` 而磁盘仅存 `0xC00` 字节，剩余 `0x1B14` 字节由加载器补零。若对 RVA `0x2CC00` 盲套公式，会误读到下一节 `.pdata` 的起点 `0x2B200`：

```python
def data_offset(rva):
    delta = rva - 0x2C000
    if not 0 <= delta < 0x2714:
        raise ValueError("RVA 不在 .data 节内")
    return 0x2A600 + delta if delta < 0xC00 else None

assert data_offset(0x2C000) == 0x2A600
assert data_offset(0x2CBFF) == 0x2B1FF
assert data_offset(0x2CC00) is None   # 已落入补零区，不可映射到 .pdata
```

完整四幕防御架构与双 Blob 蜜罐分流见@fig:vault-arch。

#figure(
  diag(diagram(
    spacing: (11mm, 8mm),
    edge-stroke: 0.85pt + c-ink,
    bx((0, 0.5), [TLS + 辅助原语 \ 绑定环境键 $g$], accent: c-blue, bg: f-blue, name: <s1>),
    bx((1, 0.5), [自解密壳 + 反调试 \ 释出内层 VM], accent: c-amber, bg: f-amber, name: <s2>),
    bx((2, 0), [*Blob 1（真）* \ 1,898 条指令], accent: c-teal, bg: f-teal, name: <b1>),
    bx((2, 1), [*Blob 2（蜜罐）* \ 509 条指令], accent: c-red, bg: f-red, name: <b2>),
    bx((3, 0), [`r15d` 裁决 \ 派生真 Flag], accent: c-teal, bg: f-teal, name: <ok>),
    bx((3, 1), [`eax` 丢弃 \ 假解无效], accent: c-red, bg: f-red, stroke-dash: "dashed", name: <drop>),
    edge(<s1>, <s2>, "-|>"),
    edge(<s2>, <b1>, "-|>", stroke: 0.85pt + c-teal),
    edge(<s2>, <b2>, "--|>", stroke: 0.85pt + c-red),
    edge(<b1>, <ok>, "-|>", stroke: 0.85pt + c-teal, label: text(7.5pt, fill: c-teal)[`r15d`]),
    edge(<b2>, <drop>, "--|>", stroke: 0.85pt + c-red, label: text(7.5pt, fill: c-red)[`eax`]),
  )),
  caption: [Vault：四幕防御架构与双 Blob 蜜罐分流],
) <fig:vault-arch>

== 第一幕：输入归一化、TLS 环境绑定与三辅助原语

`0x16a0` 调用 `fgets(buf, 0x80, stdin)`，用位掩码 `0x200100002600` 跳过 5 个比特对应的字符（bit `9` `\t`、bit `10` `\n`、bit `13` `\r`、bit `32` `' '`、bit `45` `'-'`），将 `'a'..'z'` 转大写，严格要求剩余长度恰好为 `16`。

全局所有解密、校验、VM 内部与 Flag 派生均复用同一个由 `g = [0x2cb48]` 参数化的 64 位双射混合器 `mix_18d0(x, g)`（VM 内部副本位于 `0x19fe0`）：

```python
def mix_18d0(x, g):
    x ^= x >> ((((g ^ 2) << 1) ^ g) & 0x3f)
    x = (x * ((g ^ (g << 5) ^ 0x8583dd7fdfc0b673) & M64)) & M64
    x = rol64(x, (g ^ (g << 4) ^ 0xfffffff5) & 0x3f)
    x ^= x >> ((g ^ (g << 2) ^ 3) & 0x3f)
    x = (x * ((g ^ (g << 6) ^ 0x7fe7cebf06c68303) & M64)) & M64
    x ^= x >> ((g ^ (g << 3) ^ 0x1d) & 0x3f)
    return (x ^ ((g ^ (g << 7) ^ 0x97dc2a34078a7127) & M64)) & M64
```

- *TLS 回调 `0x1010` / `0x1060`*：向线程 TLS 槽 `[+4]` 写入魔数 `0x5a17`（供壳确认回调未被跳过）；对 Blob 1（`0x1c4b0`，`0x3b58 = 15,192 B = 1,899 qwords`）求哈希得静态键 `g = [0x2cb48] = 0xde265dadcce037ba`；再依次混入 `PEB+0x02`（`0`）、`PEB+0xbc`（`0`）、`KUSER_SHARED_DATA.NtMajorVersion`（`10`）、`dwPageSize`（`0x1000`）和 `wProcessorArchitecture`（`9`），在非调试 Win10/11 x64 上得 `[0x2cb40] = 0x31f37572a6854d12`。
- *`0x1a30()`（SEH 除零检测）*：执行 `0x1234 / 0`，过滤器 `0x1ad30` 返回 `0xc0000094c0000094`。
- *`0x1a70()`（只读节自校验）*：哈希 `.text`、`.rdata`、`.pdata`（跳过加密区 `[0x19540, 0x1ad20)` 与 IAT `[0x1c000, 0x1c340)`），产出 `buf16 = (0x5e829ce65ca5fe3e, 0x36e4c14acc657c37)`。
- *`0x1200()`（挂起线程与错误码）*：以挂起状态创建入口 `0x1000` 的线程，检查 5 项 `GetThreadContext` 条件（全过 `r13 = 0x1f`），注入 `R12 = 0xa593f5097e39bf1e` 后取退出码 `0x978ccc79`；拼接 `CloseHandle(0)` 错误码 `6` 与 `LoadLibraryA` 失败码 `126` 为 `0x60000007e`；混入 `ret_1a30` 经 `mix_18d0` 得 `0x7bbedde7a300a7c7`。

== 第二幕：自解密壳与立体反调试

自解密壳 `0x1490` 解出 `seed_r15 = 0x2267ab12d9994262` 与步长 `0xeb59f528f99507b7`，就地解密 `.text` 尾部 `0x19540..0x1ad20`（`0x17e0 = 6,112 B = 764 qwords`）。校验字节哈希等于明文存根 `0x1ad20()` 返回的 `0xb064fee7ac73a077` 且 TLS 槽等于 `0x5a17` 后，恢复 `PAGE_EXECUTE_READ` 并拷干净副本至堆 `[0x2e6e8]`（`decrypted_19540.bin`，SHA-256 `f5ac0bef…36800d71`，Capstone 反汇编 `1,505` 条指令，入口 `0x1a730`）。

同时部署四层立体防线：
1. *动态 API 解密（`0x2740`）*：以 `.data[0x2c000]` 的 `0xb8b7aa4db8ddfb04` 解码 9 个 `ntdll` / `kernelbase` 函数（`NtQueryInformationProcess`、`NtOpenProcessToken`、`NtQueryInformationToken`、`NtSetInformationToken`、`NtQuerySecurityObject`、`NtSetSecurityObject`、`NtQueryObject`、`WaitOnAddress`、`WakeByAddressAll`）。
2. *DACL 收权与 4 个看门狗（`0x1cf0` / `0x24b0`）*：收紧进程/线程与 `TokenDefaultDacl` 权限并降权外部句柄（注：编码 `0x22c` 即 SID `556`，疑似作者误写 Administrators `544 = 0x220`），每 2,000 ms 巡检一次。程序无网络、注册表、子进程或写盘行为。
3. *存根检验与线程隐藏（`0x1a500` / `0x19e20`）*：验证系统调用存根未被 Hook，调用 `ThreadHideFromDebugger(0x11)`，核对 `ProcessDebugPort`、`ProcessDebugFlags`、`Dr0..Dr3/Dr7` 与堆备份逐 qword 一致性。
4. *VEH 接管与 QPC 计时（`0x1a570`）*：捕获单步异常置篡改标志 `[0x2d59c] = 1`；捕获 `0xcc` 时，若匹配内嵌 `trap`（`0x19c95`）则 `Rip += 1` 执行仿射变换并翻转 `mode`，若是外部软断点则从堆备份还原并置篡改标志；单条 VM 指令间隔超 `freq / 1000`（约 1 ms）累计 `>= 3` 次同样判定被调试。

== 第三幕：双字节码蜜罐与 24 操作码 VM

`.rdata` 中紧邻两段高熵字节码：

#table(
  columns: (auto, auto, auto, auto, 1fr),
  table.header([名称], [RVA 范围], [指令数], [校验哈希], [实际角色]),
  [Blob 1], [`0x1c4b0..0x20008`], [`1,898`], [`0x311530aae9ab2697`], [*真校验器*：返回值存 `r15d`，决定 `0x1acea` 最终成败],
  [Blob 2], [`0x20010..0x21000`], [`509`], [`0xa14677268c66f5cd`], [*蜜罐诱饵*：无论成败都跑一遍，返回值在 `0x1acae` 直接丢弃],
)

#callout(title: "蜜罐实锤", type: "warning")[
  Blob 2 仅做 16 次掩码常量比对，解出的假序列号 `E5MY-GXQ3-ZTWJ-BFPQ` 在 Blob 2 中 `pass = 1`（`pc = 443`），在真正的 Blob 1 中却直接 `pass = 0`（`pc = 1683`）。不追踪 `0x1a730` 返回哪个寄存器很容易在这个诱饵上白忙一场。
]

`0x19540` 初始化两张 256 项 `u64` 表：Base32 逆表 `inv_tbl`（字母表 `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`，剔除 `I/O/0/1`）与 Fisher-Yates 双射 S 盒 `sbox`（种子 `0xe834c44eeaf72b14`）。VM（`0x1a0e0`）含 8 个 64 位寄存器 `r0..r7`、滚动状态 `acc`（初值 `0xab7106b69c71800a`）与 32 槽动态映射表 `[0x2d2c0]`，每步取指解密 `q = code[pc] ^ mix((step * STEP_MUL + acc) & M64)`，跳转目标为 `mix((0x6aafea5340ea7a8c ^ imm) & M64) % n_insns`。

#proof(title: "展开 Vault 内层 VM 24 个操作码完整映射表（0x1a7b7..0x1a908）")[
  #table(
    columns: (auto, auto, auto, 1fr),
    align: (right, left, left, left),
    table.header([ID], [助记符], [Handler RVA], [语义]),
    [`0`], [`mov_lo`], [`0x19ad0`], [`r[dst] = imm`（零扩展 32 位）],
    [`1`], [`or_hi`], [`0x19ae0`], [`r[dst] |= imm << 32`],
    [`2`], [`load_ser`], [`0x19ab0`], [`r[dst] = serial[r[src] & 0xff]`],
    [`3`], [`add`], [`0x198c0`], [`r[dst] = (r[dst] + r[src]) mod 2^64`],
    [`4`], [`sub`], [`0x19c40`], [`r[dst] = (r[dst] - r[src]) mod 2^64`],
    [`5`], [`imul`], [`0x19b30`], [`r[dst] = (r[dst] * r[src]) mod 2^64`],
    [`6`], [`xor`], [`0x19ca0`], [`r[dst] ^= r[src]`],
    [`7`], [`and`], [`0x198e0`], [`r[dst] &= r[src]`],
    [`8`], [`or`], [`0x19b50`], [`r[dst] |= r[src]`],
    [`9`], [`shl`], [`0x19c00`], [`r[dst] = (r[dst] << (r[src] & 63)) mod 2^64`],
    [`10`], [`shr`], [`0x19c20`], [`r[dst] >>= (r[src] & 63)`],
    [`11`], [`rol`], [`0x19b70`], [`r[dst] = rol64(r[dst], r[src] & 63)`],
    [`12`], [`ror`], [`0x19b90`], [`r[dst] = ror64(r[dst], r[src] & 63)`],
    [`13`], [`mov`], [`0x19b20`], [`r[dst] = r[src]`],
    [`14`], [`dyn_op`], [`0x19b00`], [`mode != 0` 加，否则异或],
    [`15`], [`tbl_load`], [`0x19c60`], [`imm & 1` 查 `sbox`，否则查 `inv_tbl`],
    [`16`], [`trap`], [`0x19c90`], [触发 `int3`，VEH 执行仿射乘 `0x0d993bcc7f51db8b` 并翻转 `mode`],
    [`17`], [`mix_acc`], [`0x19910`], [`acc = mix(r[dst] ^ acc)`],
    [`18`], [`jeq`], [`0x19980`], [`r[dst] == r[src]` 跳 `target`],
    [`19`], [`jne`], [`0x19a40`], [`r[dst] != r[src]` 跳 `target`],
    [`20`], [`jmp`], [`0x199f0`], [无条件跳 `target`],
    [`21`], [`swap_h`], [`0x19bb0`], [重映射 `active[r[dst]&31] = base[r[src]&31]`],
    [`22`], [`check_halt`], [`0x19930`], [`r6==0` 且 `imm/dst/src` 匹配 `acc` 置 `passed=1` 并停机],
    [`23`], [`fail_halt`], [`0x19900`], [`r6 |= 1; halt = 1`],
  )
]

== 第四幕：16 轮双射抬升与 $O(1)$ 闭式逆推

跨 30 组随机合法 Base32 输入做动态追踪与强翻分支测试，确认全部 16 次 `mix_acc`、81 次 `swap_h` 和前 16 条条件分支均与输入无关（尾声 `acc` 恒为 `0x3d81d23d888a14bb`）；19 次 `trap` 中仅 4 次（`#8/#13/#15/#17`）作用于活动状态 `(r3, r7)`；`r6` 恒为 `0`。尾声 `pc = 1655` 的唯一成功条件为：

$ r_3 = mono("0xdf2dd4908790554a") quad "且" quad r_7 = mono("0x718cbbb2b968c74c") $

（另一条把 `r7` 与 `0x9b2b9ea9fede29b0` 比较的假分支同样是死诱饵。）初始状态为 `r3 = 0x9ad0a01e2ffa83ce`、`r7 = 0x47b696878ffd0184`。每轮先执行 `shift_in(r3, r7, S[v[i]])`（`r3 = (r3 << 8) | S[v[i]]`，`r7 = (r7 << 8) | (r3 >> 56)`），再应用双射 `F_i`（仿射常量 `C_AFF = [0x767d52956fd5017f, 0xe31f9d72bbdfcfa3, 0x03dbaa0d0d40442b, 0x9e40925dafa2b8ce]`，乘子 `0x0d993bcc7f51db8b`）：

#proof(title: "展开 Blob 1 完整 16 轮抬升双射方程（R0..R15）")[
  #table(
    columns: (auto, 1fr),
    table.header([轮], [变换 `F_i(r3, r7)`（均在 `mod 2^64` 下）]),
    [`R0`], [`r7 ^= 0x68d932f1cdcadaa6; r3 ^= 0x3bbae6c6401e7015; r3 ^= r3>>23; r3 ^= 0x12e38b5f3f30b922`],
    [`R1`], [`r7 = s_lo(r7)^0xdbbca7f61ba6a05f; r3 ^= r3>>28; r3 ^= r3>>41`],
    [`R2`], [`r7 = s_lo(s_lo(r7)); r3 = s_lo(r3); r3 ^= r3>>44; r7 ^= r7>>43`],
    [`R3`], [`r7 ^= r7>>45; r3 = s_lo(r3)^0x36765dbad2fd67b0; r7 = s_lo(r7); r3 ^= r3>>35`],
    [`R4`], [`r7 ^= r7>>17; r3 ^= r3>>20; r3 ^= 0xe84d9dbcee071e1c`],
    [`R5`], [`r7 ^= 0x9172f39e0f64e818; r3 = s_lo(r3^0x9025ea89bd51920b); r7 ^= r7>>44; r7 = s_lo(r7); r3 ^= r3>>35`],
    [`R6`], [`r3 ^= r3>>9; r7 = s_lo(r7^0xa7088c297d6e4774); r3 ^= r7>>27; r7 ^= r7>>45; r7 = s_lo(r7)`],
    [`R7`], [`r7 ^= 0xd3fe08481744ea39; r3 = (r3*0x6f138faf9d62f5b7)^r7; r3 = affine(r3, C_AFF[0])`],
    [`R8`], [`r3 = rol64(r3,38); r3 ^= r3<<36; r3 += 0x73d94c051dac44b6; r3 *= 0x01c2ecb67a0b056d; r3 = s_lo(r3)`],
    [`R9`], [`r3 -= 0xf7c88179f3f9eed7; r3 ^= 0x9f8f242f0cc128f4; r3 *= 0x25e324f997a3fab7; r3 = rol64(r3,8)`],
    [`R10`], [`r3 ^= r7>>28; r3 = affine(r3, C_AFF[1]); r3 = s_lo(r3); r3 += 0xacd5f54f52113d8d; r7 ^= r7>>20; r3 ^= r3>>14`],
    [`R11`], [`r3 = s_lo(r3); r7 ^= r7>>47; r3 ^= r3>>8; r3 = s_lo(r3); r7 = s_lo(r7)`],
    [`R12`], [`r3 *= 0xa5adf243173ae031; r3 = affine(r3, C_AFF[3]); r3 ^= r7; r3 ^= r3>>5; r7 = s_lo(r7); r3 ^= r7>>1`],
    [`R13`], [`r3 = ror64(r3,54); r3 ^= 0x6c55ccebe1eddf62; r3 ^= 0x354d08a62ab3447e; r3 ^= r3>>45; r3 -= 0x5b60dbb285a38176; r3 ^= r7`],
    [`R14`], [`r3 -= 0x753dfb23b8750d2c; r3 ^= r7; r3 *= 0x587bda20643e0c57; r3 ^= r3>>16`],
    [`R15`], [`r7 ^= r7>>43; r7 = affine(r7, C_AFF[1]); r3 ^= r7; r3 *= 0x9a514f76bdcc0c6b; r7 *= 0x36dc3db7909267d5`],
  )
]

为什么这 16 轮完全不需要搜索？比特传播阻断证明见@fig:vault-o1：

#figure(
  diag(diagram(
    spacing: (13mm, 12.5mm),
    edge-stroke: 0.85pt + c-ink,
    bx((0, 0), [R0–R6 \ 污染止于 bit 55], accent: c-teal, bg: f-teal, name: <p0>),
    bx((1, 0), [R7 出口 \ $r_7^((7))$ 恒定], accent: c-blue, bg: f-blue, name: <p1>),
    bx((2, 0), [R8–R10 \ 高 40 位恒定], accent: c-amber, bg: f-amber, name: <p2>),
    bx((3, 0), [R11–R14 \ 移出 5B 恒定], accent: c-red, bg: f-red, name: <p3>),
    bx((0, 1.15), [*初态 $(r_3, r_7)$* \ 唯一序列号], accent: c-teal, bg: f-teal, name: <init>),
    bx((1.5, 1.15), [$F_i^(-1)$ + `unshift` \ 15 个 `top_r7` 常量], accent: c-blue, bg: f-blue, name: <inv>),
    bx((3, 1.15), [*终态 $(r_3, r_7)$* \ 校验目标], accent: c-ink, bg: f-gray, name: <tgt>),
    edge(<p0>, <p1>, "-|>"),
    edge(<p1>, <p2>, "-|>"),
    edge(<p2>, <p3>, "-|>"),
    edge(<tgt>, <inv>, "-|>", stroke: 1pt + c-blue, label: text(7.5pt, fill: c-blue)[$i=15..0$], label-side: right, label-sep: 4pt),
    edge(<inv>, <init>, "-|>", stroke: 1pt + c-blue, label: text(7.5pt, fill: c-blue)[$O(1)$], label-side: right, label-sep: 4pt),
    edge(<p1>, <inv>, "--|>", stroke: 0.75pt + c-muted),
    edge(<p3>, <inv>, "--|>", stroke: 0.75pt + c-muted),
  )),
  caption: [Vault：16 轮比特传播阻断与 $O(1)$ 闭式逆推],
) <fig:vault-o1>

1. *`R0..R7` 的 `r7` 严格恒定*：在 `R0..R6` 中，`r3` 只做 `shift_in` 左移 8 位、`s_lo`、异或和右移，没有任何向上位进位或左移的操作。`S[v[0]]` 到 `R6` 末最多只到达 bits `48..55`，永远爬不到 `r3 >> 56`；而在 `R7` 里 `r3` 的乘法与仿射发生在 `shift_in` 之后，`r7` 已先固定。故 `r7_out[7] = 0xdd04bccab5e724b9` 对任意输入恒定不变。
2. *`R8..R14` 被移出的 5 个高字节仅由 `r7_out[7]` 决定*：`R8/R9` 没碰 `r7`；三次移位后，`R10` 只执行 `r7 ^= r7 >> 20`（高位向低位异或），所以 `r7_out[10]` 的高 40 位（bits `24..63`）依然不受输入影响；`R11..R14` 仅修改低 17 位和低 8 位，故依次移出的 5 个最高字节恰好是 `((r7_7 << 24) ^ ((r7_7 << 24) >> 20))` 的高 5 字节。

全部 15 个“看似丢失”的最高字节 `top_r7[0..14]` 全为已知常量：

```text
[0xde, 0x94, 0x09, 0xd9, 0xc6, 0x41, 0x4e, 0xdd, 0x04, 0xbc, 0xca, 0xb5, 0xeb, 0x8f, 0xe7]
```

只需从终态出发按 `i = 15..0` 逐轮执行 $F_i^(-1)$ 并带入 `top_r7[i-1]` 做 `unshift`：

```python
def unshift(r3_in, r7_in, top_r7_byte):
    v_i     = S_INV[r3_in & 0xff]
    prev_r3 = ((r3_in >> 8) | ((r7_in & 0xff) << 56)) & M64
    prev_r7 = ((r7_in >> 8) | ((top_r7_byte & 0xff) << 56)) & M64
    return prev_r3, prev_r7, v_i
```

零分支、零搜索直接回到初始常量 `INIT_R3` / `INIT_R7`（同时证明全空间解唯一），解出索引向量 `v = [19, 8, 26, 3, 28, 10, 15, 2, 18, 4, 0, 21, 21, 28, 26, 1]`，即唯一序列号 `VJ4D-6LRC-UEAX-X64B`。

== Flag 派生与原版实测

校验通过后，`0x16a0`（`0x17e5..0x1872`）将标准化 16 字节序列号按小端拆为 `(s_lo, s_hi)`，连续调用两次 `mix_18d0` 并与由 `g` 派生的常量 `c0 = 0x8416be0de5d1fcbc`、`c1 = 0xa609c9eeba463293`、`c2 = 0x60a0ff2fc22dec66` 异或，输出 `flag{04ccfa2ba267828e1147c22474543ca1}`。在未修改原版 `vault.exe` 上的四组实测结果如下：

#table(
  columns: (1fr, auto, auto, 1fr),
  align: (left, right, right, left),
  table.header([输入], [返回码], [耗时], [stdout]),
  [`0000-0000-0000-0000\n`], [`1`], [`0.1582s`], [`serial: Invalid serial.`],
  [`VJ4D6LRCUEAXX64B\n`], [`0`], [`0.0767s`], [`serial: flag{04ccfa2ba267828e1147c22474543ca1}`],
  [`VJ4D-6LRC-UEAX-X64B\n`], [`0`], [`0.0792s`], [`serial: flag{04ccfa2ba267828e1147c22474543ca1}`],
  [`VJ4D-6LRC-UEAX-X64C\n`], [`1`], [`0.0693s`], [`serial: Invalid serial.`],
)

纯标准库复现脚本摘要输出（含双 Blob 校验、VM 模拟与正反双用例 Oracle 验证）：

```text
vault.exe  : 183296 B sha256=485cdbf1696ed17c178dade109862954fdb49ca64082554a06f6579e6ded720a
g_2cb48    : 0xde265dadcce037ba
g_2cb40    : 0x31f37572a6854d12 (Win10/11 x64 non-debugged defaults)
0x19540..  : 6112 B hash=0xb064fee7ac73a077 == r12 [OK]
Blob 1 VM  : 1898 insns hash=0x311530aae9ab2697 [OK]
Blob 2 VM  : 509 insns hash=0xa14677268c66f5cd [OK] decoy=E5MYGXQ3ZTWJBFPQ (B2 pass=1, B1 pass=0)
VM verify  : pass=1 steps=1314 pc=1684 r6=0x0 r3=0xdf2dd4908790554a r7=0x718cbbb2b968c74c
Serial     : VJ4D-6LRC-UEAX-X64B (VJ4D6LRCUEAXX64B)
Flag       : flag{04ccfa2ba267828e1147c22474543ca1}
Elapsed    : 0.178s
[Oracle] PASS (0.589s)
  + VJ4D-6LRC-UEAX-X64B -> rc=0 stdout='serial: flag{04ccfa2ba267828e1147c22474543ca1}'
  - VJ4D-6LRC-UEAX-X64C -> rc=1 stdout='serial: Invalid serial.'
```
