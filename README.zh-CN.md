# Qwen4-35B-FP8 on Windows 11 ARM64 — 原生 TensorFold 引擎

[English](README.md) · **简体中文**

**长话短说 —— 用发布包，无需构建工具链**

1. 下载[`发布包`](https://github.com/edisonchan/Qwen4-35B-FP8-RTX-Spark/releases/tag/v2026.12.12)，解压到 **`Program Files` 之外**的目录（引擎会在自己旁边写 `logs\` 和 `.state\`）。
2. 双击 `menu.bat`（首次运行会自动从 `.env.example_windows` 创建 `.env`）。还没有模型文件？按 **4** —— 它会
   询问模型文件放哪里（默认值取自 `.env`），并实测时延，在 Hugging Face / ModelScope 里替你选源下载。
   已有模型文件？按 **4** 指向该目录即可，选择会写回 `.env`，**1** 就能找到它。
3. 按 **1**。当它报服务就绪，API 就在 `http://127.0.0.1:8888/v1` 应答。

想从源码构建？[从源码构建](#从源码构建) · 细节与坑：[从发布包快速开始](#从发布包快速开始)。

---

**`Qwen/Qwen4-35B-A3B-FP8`** 的 TensorFold（`flashnext`）通道原生 Windows ARM64 移植。不用
Docker、不用 WSL、不用 Linux 容器：一个为 `sm_121` 编译的 `tensorfold-native.exe`，直接从本地
目录读取 safetensors 模型文件。

- **单进程、单端口**，OpenAI 兼容 API：`http://127.0.0.1:8888/v1`。
- **4 路并发**，每路 524288 token 窗口，fp8 KV 缓存（已实测；更高并发未验证）。
- **加载约 92 秒**（本设备）；内建 MTP 投机草稿（`DRAFTS=1`）。
- **Vision** 已启用（`--vision`，最多 50 张图），走原生 ARM64 解码库。
- **可重建**：引擎由随包的 `TensorFold/` 源码树 + 三个带锚点的平台补丁 + `prepare.ps1` 构建脚本产出。

本 fork 上游的 Linux / Docker 配方原样保留在 [README.upstream.md](README.upstream.md)。

本仓库是 [`MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark`](https://github.com/MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark)
（Apache-2.0，© 2026 MiaAI-Lab）的移植，已 fork 到
[`edisonchan/Qwen4-35B-FP8-RTX-Spark`](https://github.com/edisonchan/Qwen4-35B-FP8-RTX-Spark)，
并基于 Ash Hart 的 TensorFold 引擎。所有上游作者均在 [NOTICE.md](NOTICE.md) 中致谢——模型、
引擎与配方是他们的工作，不是本 fork 的。

---

## 环境要求

| | |
|---|---|
| 系统 | Windows 11 ARM64 |
| GPU | NVIDIA GB10 级（`sm_121`）—— RTX Spark / DGX Spark；CUDA 13.x 驱动；显存与主机内存共享 |
| 主机内存 | 统一内存；本部署以启动时约 72 GiB 工作集验证（`MEM_NEED_GIB=72`） |
| Shell | PowerShell 5.1 或 7（`powershell.exe` 即可） |
| 磁盘 | 约 56 GiB 模型文件 + 约 200 MiB 运行时 + 构建暂存 |
| 可选（从源码构建） | Zig 0.17.0（aarch64-windows）、VS2022 Build Tools（含 ARM64 工具）、CUDA 13.4 toolkit（`nvcc`）、git |

脚本本身不安装任何东西。

## 从发布包快速开始

发布包是一个开箱即用的目录：`tensorfold-native.exe`（Windows ARM64）、vision DLL、脚本和文档。
不需要 Zig、不需要 CUDA toolkit、不需要 Visual Studio——只要驱动。

1. 把发布包解压到 **`Program Files` 之外**的任意目录（引擎会在同级写 `logs\` 与 `.state\`，并且
   需要对自己目录的写权限）。
2. 双击 `menu.bat`。菜单默认英文，按 **6** 切换为中文（或用 `-Lang zh` 启动）；PowerShell 5.1 和 7 下都能跑：
   - **1** 启动服务——询问 MTP / DFlash2 / 跟随 `.env`；**2** 停止；**3** 重启（同样询问）；
   - **4** 下载模型文件（询问模型文件放哪里，默认取自 `.env`；实测时延自动选 Hugging Face / ModelScope，
     重跑即断点续传）；**5** 查看状态（引擎 / 模型文件 / 服务 / API）；
   - **6** 切换语言（中文 / English）。
3. 服务报就绪后菜单即回到提示符（本设备约 90–100 秒）。

更喜欢命令行？同样的动作是：

```powershell
.\scripts\download-model.ps1 -Source auto -TargetDir D:\models\Qwen4-35B-A3B-FP8  # 模型文件，下一次
.\start.ps1                      # 启动；跟随 .env；已在运行则不做任何事
.\start.ps1 restart              # 用当前 .env 设置重启
.\start-mtp.ps1                  # 同上，但本次调用强制内建 MTP 草稿
.\start-dflash2.ps1              # 同上，但本次调用强制外部 DFlash2 草稿模型
.\stop.ps1                       # 停止
```

模型文件用菜单选项 **4** 获取，或见下文[获取模型文件](#获取模型文件)。

## 从源码构建

只有需要自己产出引擎时才走这条路——发布包已含引擎。此路径需要[环境要求](#环境要求)里的工具链。

1. `.env` 会在首次运行时自动从 `.env.example_windows` 创建（菜单或任意脚本都会触发）；编辑它，填好模型文件与工具链路径：

   ```ini
   MODEL_DIR=D:\models\Qwen4-35B-A3B-FP8
   ZIG=D:\building\zig-aarch64-windows-0.17.0\zig.exe
   NVCC=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4\bin\nvcc.exe
   VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvarsarm64.bat
   ```

2. 构建（vision 依赖 + 工具链预检 + 平台补丁 + 原生构建）：

   ```powershell
   .\scripts\prepare.ps1
   ```

3. 启动：

   ```powershell
   .\start.ps1
   ```

   `start.ps1` 会检查参数、旧服务、端口与可用内存，把 `tensorfold-native serve …` 作为带独立隐藏
   控制台的原生进程启动，在 `/v1/models` 上探测就绪，并在 vision 开启时跑一次真实图片冒烟。本机
   大约 90–100 秒报就绪。

### 调用

```powershell
curl.exe http://127.0.0.1:8888/v1/chat/completions `
  -H "Content-Type: application/json" `
  -d '{"model":"Qwen4-35B-FP8","messages":[{"role":"user","content":"用三条要点解释 Blackwell cluster split-K。"}],"max_tokens":256}'
```

服务名 `Qwen4-35B-FP8`。绑定为可被局域网访问的地址时，它就是 `http://<本机IP>:8888/v1`。

### 获取模型文件

检查点不随包发布。请从官方仓库自取并接受其许可：

```powershell
hf download Qwen/Qwen4-35B-A3B-FP8 --max-workers 4
```

然后把 `MODEL_DIR` 指向该目录。（与上游 Linux 配方的 `hf download` 行一致。）

也可以让本移植代劳：菜单选项 **4** 会询问目标目录（默认取 `.env` 的 `MODEL_DIR`；自定义答案会
写回 `.env`），按实测定时延在 Hugging Face 与 ModelScope 之间选源，重跑自动断点续传。单独调用：

```powershell
.\scripts\download-model.ps1 -Source auto -TargetDir D:\models\Qwen4-35B-A3B-FP8
```

## 配置

优先级：**进程环境变量 → `.env` → 内置默认值**。`.env` 只用正则解析，不会被执行。默认值在
`scripts/config.ps1`；本部署用到的变量：

| 变量 | 默认 | 说明 |
|---|---|---|
| `MODEL_DIR` | — | 本地 `Qwen4-35B-A3B-FP8` 模型文件目录（因机器而异） |
| `SERVED_NAME` | `Qwen4-35B-FP8` | API 服务的名字 |
| `HOST` / `PORT` | `0.0.0.0` / `8888` | 监听地址与端口 |
| `CONTEXT` | `524288` | 每路 512K token 窗口（最高支持 `1048576`） |
| `PARALLEL` | `4` | 并发路数（Linux 配方在 128 GB 上默认 16；本机以 4 验证） |
| `KV_DTYPE` | `fp8` | KV 缓存精度 |
| `MAX_TOKENS` | `8192` | 单次回复上限 |
| `TEMPERATURE` / `TOP_P` / `TOP_K` | `0.6` / `0.95` / `20` | 采样默认 |
| `THINKING` | `1` | 暴露推理通道 |
| `DRAFTS` | `1` | 投机草稿开启（默认 MTP） |
| `DFLASH` | `0` | 外部 DFlash2 草稿模型——**默认关闭**；`start-dflash2.ps1` 对单次调用强制开启 |
| `DFLASH_DIR` | — | DFlash2 草稿模型检查点目录（`DFLASH=1` 时必需） |
| `VISION` / `VISION_MAX_IMAGES` | `1` / `50` | 多模态 vision 支持 |
| `MEMORY_RESERVE_GIB` | `2` | 统一内存余量保留 |
| `MEM_NEED_GIB` / `MEM_FLOOR_GIB` | `72` / `8` | 启动内存门禁（见下） |
| `ZIG` / `NVCC` / `VCVARS` | — | 工具链路径（因机器而异） |
| `TF_REPO` | 引擎上游 | `prepare.ps1` 拉取的 TensorFold 引擎仓库——请设为你信任的上游 |
| `DRY_RUN`、`FOREGROUND`、`MEM_CHECK`、`WAIT_TIMEOUT`、`STOP_TIMEOUT` | | 脚本行为 |

所有 `TENSORFOLD_*`、`TF_FLASHNEXT_*`、`TF_QMMF_*` 变量（无论来自环境还是 `.env`）都会传给引擎。

### `start.ps1` 的行为

与上游 `start.sh` 对齐：对每个值做正则校验、用 `start.lock` 防止并发启动、**在停旧服务之前**先让
引擎自检参数、内存门禁、在 `/v1/models` 上探测就绪，并在报就绪前跑一次真实 vision 冒烟。日志写到
`.state\server.out.log` / `.err.log`；`stop.ps1` 在停任何东西前校验 PID **和命令行**，并给对方
`STOP_TIMEOUT` 秒优雅退出。

草稿模式是单次调用的选择。`start.ps1` 跟随 `.env`（`DRAFTS` / `DFLASH`）；`start-mtp.ps1` 与
`start-dflash2.ps1` 是薄包装，对单次调用强制 `-DraftMode mtp` / `-DraftMode dflash2`——`config.ps1`
的入口清空会清掉环境里设置的 `DFLASH`，所以模式以参数传递。两种模式互斥：引擎拒绝
`--mtp-confidence` 与 `--drafter` 同用，DFlash2 是取代 MTP 而非叠加。`start-dflash2.ps1` 按上游
Linux 配方的 DFlash2 设置传参：`DFLASH_DIR` 指向的草稿模型、`TF_FLASHNEXT_TAP=6`、
`TF_FLASHNEXT_DECODE_GRAPH=0`。

### 环境免污染（双向）

`scripts/config.ps1` 在读 `.env` **之前**先清空每一个配方、引擎与 CUDA 系变量，所以构建或启动绝不
会继承别的项目的环境；并且整个进程环境在 `config.ps1` 加载前快照，在每条退出路径的 `finally` 里
原样交还。跑完脚本的 shell 与进来时完全一致。单次运行旋钮（`DRY_RUN`、`FOREGROUND`、`MEM_CHECK`、
`WAIT_TIMEOUT` 等）能挺过这次清空。

## 内存与加载

**有意设置的内存门禁。** 与某些移植不同，`start.ps1` 确实会把可用统一内存与所需预算
（`MEM_NEED_GIB`，本机默认 72）作比较，空间不够就拒绝启动——因为放不进 KV 池的启动会在烧完一整轮
检查点读取之后死在加载中途。`MEM_CHECK=0` 可强行启动；内存读数不可用时门禁自行跳过。真正的预算是
引擎自己的启动行：

```text
model 37.82 GiB; 4 streams at once, the engine's own at a 524288-token window (7.69 GiB, in the
model's), 3 more taking 6363 pages of 256 rows (23.03 GiB) as they need them, 24 MiB fixed each,
of 63.2 GiB left after a 2.0 GiB reserve; prompts in passes of up to 4352 rows, a 16.2 GiB prompt
cache; own glue kernels
```

本机加载耗时 **约 92 秒**。草稿用内建 MTP（`DRAFTS=1`）；`DFLASH=0` 让 DFlash2 草稿模型默认保持
关闭——`start-dflash2.ps1` 可按次选用（见[已知边界](#已知边界)）。

## 平台补丁（W1 / W2 / W3）

三处最小化、带锚点的改动，让引擎能在 `aarch64-windows` 上编译运行。**没有一处触碰运行时推理
代码。** `prepare.ps1` 把它们作为"恰好一次"的替换来套用；锚点不唯一即拒绝执行，绝不猜测。

- **W1 —— `zig/build/cuda.zig`。** 用 `if (target.result.os.tag != .windows)` 把 `tf-muse` 工具的
  构建 guard 起来。它的 rank 传输是 POSIX TP 会话（int fd、`/dev/shm`、RDMA verbs），Windows 不
  提供；服务不需要它。
- **W2 —— `zig/src/platform/optional_libraries.zig`。** libwebp 的 Windows 模块是
  `webpdecoder.dll`，而非 Linux 加载器期望的 `.so` soname。
- **W3 —— `zig/src/**.zig`（诊断时钟）。** 诊断时钟调用 `std.c.clock_gettime`，其 `clockid_t` 在
  Windows 上是 `void`。把它们改走 `@import("sys")`——Linux 上就是 `std.c`（no-op），Windows 上用
  Win32 背书的 `win_c` 表面（`QueryPerformanceCounter`）。35 个文件、87 处，仅诊断。

## Vision 依赖供给

引擎通过三个**可选的原生 ARM64** 库来服务图片与结构化输出，在首个请求时加载，每个都钉死版本：

| 库 | 版本钉 |
|---|---|
| `turbojpeg.dll` | libjpeg-turbo **3.1.4.1** |
| `webpdecoder.dll` | libwebp **1.6.0** 解码器（`WebPGetDecoderVersion() == 0x010600`） |
| `tfgrammar.dll` | TensorFold 语法（`tfg_*` 导出） |

`prepare.ps1` 在构建前按四阶段供给：**detect**（SHA256 等于钉版的已部署文件原样不动；
`vision-libs.lock.json` 让重跑零工作）、**acquire**（项目编解码缓存 → 本地血缘 → 网络；获取到的
一切按其 SHA256 入缓存，绝不重复下载）、**verify**（钉版 SHA256 + 引擎受限加载器查找的每个导出 +
引擎自己强制的版本门）、**persist**（记入 `third_party\optional-libs\vision-libs.lock.json`）。
库落在项目自有的 `third_party\optional-libs`，绝不进 `TensorFold\dist`。`VISION=0` 可完全跳过图片。

## 从源码构建

```powershell
.\scripts\prepare.ps1            # vision 依赖 + 工具链预检 + 补丁 + 构建
```

`prepare.ps1` 预检确切的 Zig / `nvcc` / `vcvarsarm64` 版本，幂等地把 W1/W2/W3 套用到 `TensorFold/`，
然后用 `zig build native -Dsm=121 -Dstrip=true -Dnvcc=<nvcc> --prefix TensorFold\dist
--cache-dir .build\zig-cache` 构建，产出
`TensorFold\dist\native\bin\tensorfold-native.exe`。开关：`-Clean`（完整重建）、`-DryRun`（只打印
计划、不改任何东西）、`-VisionOnly`、`-SkipVision`、`-KeepLogs`。构建的真相在 `.build\native.err`；
脚本会 grep 其中的 `error:` 并在命中时失败。`dist/` 归用户所有——脚本只让 `zig build` 把产物写进
那里。

## 验证（本设备实测）

- **构建**：原生构建 337 秒干净完成；`.build\native.err` 不含 `error:`；`tensorfold-native.exe`
  为 84,154,880 字节。
- **版本**：`tensorfold-native --version` → `1.3.8`，exit 0。
- **加载 + 服务**：`start.ps1` 约 **92 秒**加载检查点并在 `http://0.0.0.0:8888/v1` 服务；
  `/v1/models`、`/health`、`/metrics` 返回 200。
- **Vision**：已启用（`--vision`，最多 50 张图）；一次真实图片请求可往返。
- **吞吐**：已按上游配方自己的基准方式（SparkDash：decode prose/code ×1–×4、prefill 1K–256K、
  quality 与 tool-eval）在两种草稿模式下实测——见下文「基准测试结果」一节。

## 基准测试结果（SparkDash，本设备实测）

在本 RTX Spark（GB10，`sm_121`，统一内存）上，针对服务中的 `Qwen4-35B-FP8` 端点，用 SparkDash
实测——524288 token 上下文、fp8 KV、`temperature=0.7`、`top_k=20`、thinking on。两种草稿模式都
覆盖：内置 **MTP** 草稿（`DRAFTS=1`，默认）与外部 **DFlash2** 草稿模型（`start-dflash2.ps1`）。
下表逐格转录每个 SparkDash 面板最后一次运行的结果（面板图见下方「SparkDash 面板」），并排给出
[README.upstream.md](README.upstream.md)（© 2026 MiaAI-Lab）中的上游 DGX Spark 参考数据。投机解码
吞吐随 `temperature=0.7` 下的草稿接受率逐跑波动。上游表格还包含 ×8/×16 并发；本移植为
`PARALLEL=4`，故未测那些行。

### 解码吞吐——prose（`MTP` vs. 可选 `DFlash2`）

| 并发 | MTP 聚合（/流） | MTP TTFT | DFlash2 聚合（/流） | DFlash2 TTFT |
|---|---|---|---|---|
| **×1** | **96.6 tok/s** *(96.6/str)* | 34 ms | 81.9 tok/s *(81.9/str)* | 39 ms |
| **×2** | **126.3 tok/s** *(64.4/str)* | 48 ms | 104.2 tok/s *(52.8/str)* | 57 ms |
| **×4** | **171.0 tok/s** *(46.2/str)* | 81 ms | 153.0 tok/s *(42.4/str)* | 96 ms |

上游参考——1× DGX Spark（[README.upstream.md](README.upstream.md)，© 2026 MiaAI-Lab）：

| 并发 | MTP 聚合（/流） | MTP TTFT | DFlash2 聚合（/流） | DFlash2 TTFT |
|---|---|---|---|---|
| **×1** | 70.9 tok/s *(70.9/str)* | 83 ms | **79.4 tok/s** *(79.4/str)* | 93 ms |
| **×2** | **107.8 tok/s** *(58.0/str)* | 133 ms | 104.6 tok/s *(53.8/str)* | 140 ms |
| **×4** | **155.1 tok/s** *(41.0/str)* | 222 ms | 146.2 tok/s *(39.6/str)* | 234 ms |

### 解码吞吐——code（`MTP` vs. 可选 `DFlash2`）

| 并发 | MTP 聚合（/流） | MTP TTFT | DFlash2 聚合（/流） | DFlash2 TTFT |
|---|---|---|---|---|
| **×1** | 112.5 tok/s *(112.5/str)* | 32 ms | **122.8 tok/s** *(122.8/str)* | 37 ms |
| **×2** | **170.7 tok/s** *(88.5/str)* | 47 ms | 169.0 tok/s *(91.0/str)* | 52 ms |
| **×4** | **219.8 tok/s** *(62.1/str)* | 79 ms | 195.6 tok/s *(50.3/str)* | 95 ms |

上游参考——1× DGX Spark（[README.upstream.md](README.upstream.md)，© 2026 MiaAI-Lab）：

| 并发 | MTP 聚合（/流） | MTP TTFT | DFlash2 聚合（/流） | DFlash2 TTFT |
|---|---|---|---|---|
| **×1** | 85.0 tok/s *(85.0/str)* | 131 ms | **86.1 tok/s** *(86.1/str)* | 136 ms |
| **×2** | 111.5 tok/s *(61.1/str)* | 194 ms | **148.7 tok/s** *(80.0/str)* | 198 ms |
| **×4** | 156.7 tok/s *(44.1/str)* | 321 ms | **172.7 tok/s** *(49.2/str)* | 345 ms |

### Prefill 吞吐——4K 至 256K 上下文（`MTP` vs. 可选 `DFlash2`）

| 上下文 | Prompt tokens | MTP Prefill（TTFT） | DFlash2 Prefill（TTFT） |
|---|---|---|---|
| **4K** | ~4,143 | 6,558.3 tok/s *(723 ms)* | **6,633.8 tok/s** *(719 ms)* |
| **8K** | 8,242 | 6,359.6 tok/s *(1.39 s)* | **6,547.6 tok/s** *(1.35 s)* |
| **16K** | ~16,432 | 6,365.9 tok/s *(2.67 s)* | **6,561.6 tok/s** *(2.60 s)* |
| **32K** | ~32,817 | 6,244.5 tok/s *(5.35 s)* | **6,488.7 tok/s** *(5.15 s)* |
| **64K** | ~65,584 | 6,106.6 tok/s *(10.83 s)* | **6,370.9 tok/s** *(10.39 s)* |
| **128K** | 131,118 | 5,873.8 tok/s *(22.41 s)* | **6,153.0 tok/s** *(21.40 s)* |
| **256K** | ~262,195 | 5,444.6 tok/s *(48.25 s)* | **5,727.6 tok/s** *(45.87 s)* |

上游参考——1× DGX Spark（[README.upstream.md](README.upstream.md)，© 2026 MiaAI-Lab）：

| 上下文 | Prompt tokens | MTP Prefill（TTFT） | DFlash2 Prefill（TTFT） |
|---|---|---|---|
| **4K** | ~4,145 | **6,534.8 tok/s** *(757 ms)* | 6,443.8 tok/s *(764 ms)* |
| **8K** | 8,243 | 5,707.8 tok/s *(1.57 s)* | **5,775.9 tok/s** *(1.55 s)* |
| **16K** | ~16,430 | 5,387.6 tok/s *(3.17 s)* | **5,550.6 tok/s** *(3.08 s)* |
| **32K** | ~32,820 | 5,288.7 tok/s *(6.33 s)* | **5,377.7 tok/s** *(6.22 s)* |
| **64K** | ~65,585 | 4,939.8 tok/s *(13.40 s)* | **5,064.7 tok/s** *(13.07 s)* |
| **128K** | 131,121 | 4,802.7 tok/s *(27.42 s)* | **4,953.1 tok/s** *(26.59 s)* |
| **256K** | ~262,195 | 4,526.9 tok/s *(58.04 s)* | **4,654.9 tok/s** *(56.45 s)* |

这些数字在 prefill 全部行、以及解码 12 个可比格中的 11 格上与上游 DGX Spark 参考相当或更高。

### SparkDash 面板（最后一次运行）

| | MTP | DFlash2 |
|---|---|---|
| 解码——prose | ![MTP prose 解码](results/mtp/prose.png) | ![DFlash2 prose 解码](results/dflash2/prose.png) |
| 解码——code | ![MTP code 解码](results/mtp/code.png) | ![DFlash2 code 解码](results/dflash2/code.png) |
| Prefill 1K–256K | ![MTP prefill](results/mtp/prefill.png) | ![DFlash2 prefill](results/dflash2/prefill.png) |
| Quality | ![MTP quality](results/mtp/quality.png) | ![DFlash2 quality](results/dflash2/quality.png) |
| Tool-eval 基准 | ![MTP tool eval](results/mtp/tool_eval_bench.png) | ![DFlash2 tool eval](results/dflash2/tool_eval_bench.png) |

## 已知边界

- **没有 CUDA 图片解码。** 引擎没有 `nvjpeg` 路径；vision 解码在 CPU 上走随包的 ARM64 编解码库。
  这是上游引擎行为，不是移植缺陷。
- **DFlash2 可选，但默认不是它。** `start-dflash2.ps1`（或 `-DraftMode dflash2`）按上游 Linux 配方
  的设置（tap 6、关闭 decode graph）启动 DFlash2 草稿模型；默认仍是 MTP。DFlash2 路径已与 MTP 一起
  跑分（见下文「基准测试结果」一节）。Looped 递归深度与 Cyber-Frost 变体仍是上游选件，本移植既不
  验证也不关闭。
- **工具链路径因机器而异。** `ZIG`、`NVCC`、`VCVARS` 与 `MODEL_DIR` 必须在 `.env` 里按机器设置。
- **补丁锚点对版本敏感。** W1/W2/W3 锚定在特定的 `TensorFold/` 源码状态；若随包引擎移动，锚点必须
  重新校验（`prepare.ps1` 会显式失败而非猜测）。
- **Windows PowerShell 5.1。** 脚本面向 Windows PowerShell 5.1；它们采用 UTF-8 带 BOM + 纯 CRLF，
  以保证 5.1 正确解码。

## 不包含的内容

- 约 56 GiB 的检查点绝不随包发布。请自取 `Qwen/Qwen4-35B-A3B-FP8` 并接受其许可。
- Docker 构建/运行档与 1M 上下文的 KV 配置属于上游 Linux 配方，不在本移植范围。
- 不含任何 GPLv2+ 的 FFmpeg/x264/x265/vmaf 二进制。引擎的可选运行时 DLL 仅限非 copyleft 组件
  （turbojpeg、libwebp、xgrammar 语法），各自按其宽松许可。

## 许可与声明

上游配方及其脚本为 **Apache License 2.0**（© 2026 MiaAI-Lab），在 [LICENSE](LICENSE) 中原样保留。
引擎为 TensorFold（© TensorFold 贡献者）；模型为 Qwen 团队的 `Qwen/Qwen4-35B-A3B-FP8`。本移植所做
的改动列于本 README 与 [NOTICE.md](NOTICE.md)。上游 README 逐字保留在
[README.upstream.md](README.upstream.md)。
