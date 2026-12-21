# WinTrash-CN

> **本项目 fork 自 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash)（MIT License），是在其基础上的二次创作，不是原创项目。**
> 上游版权与许可完整保留于 [LICENSE](LICENSE)；衍生声明见 [NOTICE.md](NOTICE.md)；本 fork 变更记录见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。

> **⚠️ 安全软件误报提示：** 部分安全软件（目前已确认有火绒）可能将 `WinTrash.ps1` 在使用 `-ExecutionPolicy Bypass` 运行时启发式误报为 `TrojanDownloader/PS.NetLoader.hc`。这是由 PowerShell 绕过执行策略并执行脚本的行为特征触发的误报，不代表脚本包含病毒代码。请先阅读下方 [安全软件误报说明](#安全软件误报说明)。请仅从本仓库 Releases 下载脚本，不要从不可信第三方下载后直接加入信任区。

Windows 残留清理、注册表清理、卸载残留、垃圾清理、国产软件卸载残留、浏览器扩展清理；  
Windows 应用残留清理工具箱 —— 保持上游「**扫描只读 → 逐项勾选 → 确认 → 备份后清理**」的安全哲学，面向中国用户增强：内置 45 家国产软件残留规则，新增浏览器扩展残留扫描，界面与报告全中文。

![扫描界面](assets/scan.png)


## 目录

- [核心功能与项目定位](#核心功能与项目定位)
- [安全机制与设计原则](#安全机制与设计原则)
- [下载安装](#下载安装)
- [快速开始](#快速开始)
- [交互操作](#交互操作)
- [命令行参数](#命令行参数)
- [扫描能力（20 个模块）](#扫描能力20-个模块)
- [中国软件适配](#中国软件适配)
- [浏览器扩展残留](#浏览器扩展残留)
- [报告与数据文件](#报告与数据文件)
- [自定义国产软件规则](#自定义国产软件规则)
- [安全软件误报说明](#安全软件误报说明)
- [常见问题](#常见问题)
- [许可与署名](#许可与署名)

## 核心功能与项目定位

Windows 上卸载软件常常不干净：注册表键、服务、计划任务、PATH 条目、AppData 目录、防火墙规则、浏览器扩展目录都可能留下来。WinTrash-CN 把这些残留扫出来列成清单，**由你逐项勾选**，确认后才删除，删除前一律先备份。

### 核心能力

- **20 类残留扫描**：覆盖启动项、注册表、环境变量、磁盘目录、快捷方式、安全项、网络、容器等常见残留位置。
- **国产软件专项适配**：内置 **45 家国产软件**残留规则，覆盖腾讯系、办公文档、网盘下载、浏览器、输入法、远程控制、安全软件等。
- **浏览器扩展残留专项**：扫描 Chrome / Edge / Brave / Vivaldi / Opera 等 Chromium 系浏览器与 Firefox 的扩展残留、孤儿扩展目录与旧版本堆积。
- **安全清理流程**：扫描阶段只读 → 逐项勾选 → 影响面预览 → 二次确认 → 删除前强制备份。
- **可回滚**：注册表导出 `.reg`、计划任务导出 `.xml`、PATH 快照、服务/防火墙快照、文件和目录进回收站，并支持 `-Action restore` 从备份恢复。
- **报告与导出**：生成 HTML 扫描报告（逐条附溯源依据），支持 CSV / JSON 导出，便于复核与留档。
- **单文件、无安装、无依赖**：兼容 **Windows PowerShell 5.1** 与 **PowerShell 7+**，界面与报告支持中文。
- **七种界面语言（v1.8.1 起）**：中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文，控制台与 WPF 图形界面同步切换；缺键自动回退中文再回退英文并在控制台提示一次。
- **可配置的自动扫描计划（v1.8.2 起）**：`-Action schedule` 用交互菜单配置频率（每月 / 每周 / 每天）、日期、时间、任务名与是否扫描其他用户；配置存于脚本同目录 `wintrash.schedule.json`。计划任务**永远只跑只读扫描**，不会自动删除任何东西。
- **静默模式（v1.8.2 起）**：`-Action scan -Quiet` 不打印任何界面输出，stdout 只给出一份 JSON，可直接 `| ConvertFrom-Json` 供 CI 或脚本消费；不写 HTML 报告、不写扫描历史、零副作用。
- **图形界面（v1.8.0 起，v1.8.3 起为默认入口）**：直接运行 `.\WinTrash.ps1` 即可打开 WPF GUI，零依赖复用同一扫描引擎，含「扫描结果 / 清理任务 / 备份与恢复 / 忽略列表 / 报告与导出 / 一键体检 / 快照与回滚 / 自动扫描 / 设置」九个视图，支持勾选预览、备份恢复、忽略管理、报告导出、快照对比回滚与图形化配置自动扫描计划；加 `-NoGui` 仍可回到控制台菜单，控制台模式完全不变。
- **一键体检（v1.8.4 起）**：把扫描结果按风险分成三步——基础清理（低风险）、深度清理（中风险）、安全审计（高风险，只提示不建议自动改动）；每步给出项数、占用与可清理数量，GUI 里可一键「清理本步」，命令行等价入口为 `-Action health`。
- **快照对比与回滚中心（v1.8.5 起）**：每次清理前后自动落一份系统状态快照（发现项 + PATH / 服务 / 计划任务 / 防火墙计数），可对比两份快照看新增、消失与保留项；备份批次可「整批回滚」，一键把注册表、计划任务与 PATH 全部还原。命令行等价入口为 `-Action snapshot`。
- **免安装 exe 版本（v1.8.6 起）**：提供 `WinTrash.exe`（双击直接弹图形界面）与 `WinTrash.Cli.exe`（命令行版），均为约 15 KB 的极小启动器，**在自身进程内**加载系统自带 PowerShell 5.1 运行时执行同目录的 `WinTrash.ps1`——不派生 `powershell.exe` 子进程、不带 `-ExecutionPolicy Bypass`、不把脚本解包落盘，因此安全软件误报概率远低于「exe 拉起 powershell」的传统做法。
- **图形界面勾选修复（v1.8.7 起）**：v1.8.6 及之前版本的图形界面里，扫描结果表格逐行点击复选框没有任何反应（只有「全选」「清空」能正确显示勾选状态）；v1.8.7 起已修复，单个或多个条目均可正常勾选，勾选状态、已选条目数与占用统计实时联动。
- **需要管理员权限的项目会主动提示**：服务、计划任务、HKLM 注册表、防火墙、Defender 排除项、多用户扫描等可提权接续。

### 它不做的事

- 不自动删除任何东西（必须你按 Enter 确认并输入 `y`）
- 不改写浏览器配置文件、不碰正在运行的程序数据
- 不上传任何数据、不联网（除你自己触发的检查，且自更新通道在 fork 中已禁用）

单文件 PowerShell 脚本，无安装、无依赖，兼容 **Windows PowerShell 5.1** 与 **PowerShell 7+**。

## 安全机制与设计原则

建议先了解本项目的安全设计，再开始扫描或清理。

1. **扫描阶段完全只读** —— 不会写入磁盘、不修改注册表
2. **人工逐项确认** —— 不做「一键全清」，每一项都由你勾选
3. **删除前强制备份**：每次清理生成 `WinTrashBackups\<时间戳>\`
   - 注册表项 → `regkey_*.reg` / `regval_*.reg`（可用 `reg import` 恢复）
   - 计划任务 → `task_*.xml` + `tasks_manifest.txt`
   - PATH → `PATH_Machine.txt` / `PATH_User.txt`
   - 服务 / 防火墙规则 → `.reg` 与文本快照
   - 全过程日志 → `cleanup.log`
4. **文件和目录进回收站**（`RecycleDir` / `RecycleFile`），可从回收站恢复
5. **超大目录特殊处理** —— 超过 4 GB 的目录会被移入备份目录而非回收站（回收站有配额，超限会被静默永久删除）
6. **失败可回滚** —— `-Action restore` 可从备份恢复

## 下载安装

### 方式一：下载发布版（推荐）

1. 打开 [**Releases**](https://github.com/YukoZ1227/WinTrash-CN/releases/latest) 页面
2. 在最新版本的 **Assets** 中下载以下文件（全部解压到同一目录）：

   | 文件 | 大小 | 说明 |
   |---|---|---|
   | `WinTrash.exe` | 约 15 KB | **图形界面版**，双击即可打开 WPF 界面 |
   | `WinTrash.Cli.exe` | 约 15 KB | **命令行版**，输出直接留在控制台 |
   | `WinTrash.ps1` | 约 612 KB | 脚本本体，两个 exe 都靠它干活，必须放在 exe 同目录 |

3. 放到任意目录（例如 `D:\Tools\WinTrash\`）

> 用 exe 时不需要执行「首次运行前的两步设置」（`Unblock-File` / `Set-ExecutionPolicy`），因为 exe 不走「执行 .ps1 脚本」这条路径。
> 只想要单个文件、不要 exe 的话，也可以只下载 `WinTrash.ps1` 单独使用。

### 方式二：克隆仓库

```powershell
git clone https://github.com/YukoZ1227/WinTrash.git
cd WinTrash
```

仓库根目录的 `WinTrash.ps1` 就是可直接运行的完整脚本。

### 首次运行前的两步设置

从网络下载的文件会被 Windows 标记为「来自其他计算机」，脚本无法直接执行：

```powershell
# 1) 解除文件锁定（在脚本所在目录执行）
Unblock-File .\WinTrash.ps1

# 2) 允许本地脚本运行（只需一次，仅影响当前用户）
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```

> 如果你的策略被组策略锁定无法修改，可临时用 `powershell -ExecutionPolicy Bypass -File .\WinTrash.ps1` 运行。  
> **注意：** `-ExecutionPolicy Bypass` 是部分安全软件启发式规则的重点关注行为，可能触发误报。优先推荐完成上面的 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` 后直接运行 `.\WinTrash.ps1`；若仍被拦截，请阅读 [安全软件误报说明](#安全软件误报说明)。

## 快速开始

### 图形界面（v1.8.0 起，v1.8.3 起为默认入口，推荐普通用户）

```powershell
# v1.8.3 起：直接运行就是图形界面
.\WinTrash.ps1

# 显式指定语言
.\WinTrash.ps1 -Language zh

# 想回控制台菜单
.\WinTrash.ps1 -NoGui

# 等价的显式写法（与 v1.8.2 一致）
.\WinTrash.ps1 -Language zh -Action gui
```

打开 WPF 图形窗口：左侧切换「扫描结果 / 清理任务 / 备份与恢复 / 忽略列表 / 报告与导出 / 一键体检 / 快照与回滚 / 自动扫描 / 设置」九个视图，中间表格逐项勾选，右侧实时显示清理影响面（项数、MB、类别、是否需要管理员），确认弹窗二次确认后才执行删除。「自动扫描」视图用于图形化配置计划任务（频率 / 日期 / 星期 / 时间 / 任务名 / 是否扫描其他用户），与 `-Action schedule` 读写同一份 `wintrash.schedule.json`。「一键体检」视图把扫描结果按风险分成基础清理 / 深度清理 / 安全审计三步，逐步显示项数、占用与可清理数量，并可一键清理所选步骤（安全审计步只给建议，不提供清理按钮）。「快照与回滚」视图列出历次清理前后的系统状态快照，对比最近两份快照的新增 / 消失 / 保留项，并把每个备份批次一键整批回滚（注册表、计划任务、PATH 全部还原）。GUI 与控制台共用同一份扫描引擎和备份目录，无需安装任何组件（PowerShell 5.1 自带 WPF）。中间表格的复选框可逐行勾选：v1.8.7 起勾选单个或多个条目均正常生效（v1.8.6 及之前版本存在逐行点击复选框无响应的问题）。

![WinTrash-CN 图形界面](assets/win-trash-gui-preview.png)

### 控制台交互模式（加 `-NoGui`）

```powershell
.\WinTrash.ps1 -NoGui
```

按提示选择语言（中文）→ 角色（普通用户 / 开发者）→ 菜单功能。

> v1.8.3 起默认入口是图形界面；加 `-NoGui`（或显式 `-Role`）才会进这个控制台菜单。

### 直接扫描并出报告（只读，不删任何东西）

```powershell
.\WinTrash.ps1 -Language zh -Action scan
```

扫描完成后在工作目录生成 `wintrash-report_<时间>.html`，用浏览器打开即可查看分类统计与逐条详情。

### 扫描 + 挑选 + 清理

```powershell
.\WinTrash.ps1 -Language zh -Action clean
```

![清理选择界面](assets/picker.png)

### 建议以管理员身份运行

部分项目（服务、计划任务、HKLM 注册表、防火墙、Defender 排除项、多用户扫描）需要管理员权限。非管理员运行时这些项目会失败或跳过；程序会在删除前主动询问是否提权重开。

## 交互操作

扫描结束后，所有可清理项以复选框列表呈现：

| 按键 | 功能 |
|---|---|
| `↑` `↓` / `PgUp` `PgDn` | 移动光标 |
| `Space` | 选中 / 取消选中 |
| `A` | 全选 |
| `N` | 全部取消 |
| `F` | 按级别筛选（全部 → 高危 → 中危 → 提示） |
| `I` | 永久忽略该项（写入 `wintrash.ignore.json`，以后不再提示） |
| `Enter` | 确认（最后还会问一次 `y/N`） |
| `Esc` | 取消，什么都不做 |

级别配色：**高危 High** 红 / **中危 Medium** 黄 / **提示 Info** 蓝。

## 命令行参数

| 参数 | 取值 | 说明 |
|---|---|---|
| `-Language` | `zh` `en` `vi` `ru` `ja` `ko` `zh-TW` | 界面语言，省略则询问（默认 `zh`，非交互模式为 `vi`） |
| `-Role` | `User` `Developer` | 角色，`Developer` 额外含工具链缓存扫描与开发工具安装 |
| `-Action` | 见下表 | 跳过菜单直接执行 |
| `-Quiet` | 开关 | 仅配合 `-Action scan`：静默扫描，只输出 JSON（v1.8.2 起） |
| `-QuietPath` | 文件路径 | 静默模式额外把 JSON 落盘到该文件（可选） |
| `-ScanOtherUsers` | 开关 | 连其他用户配置文件一起扫（需管理员权限） |
| `-NoGui` | 开关 | 不开图形界面，回到控制台菜单（v1.8.3 起默认开 GUI） |

### `-Action` 动作一览

| 动作 | 作用 |
|---|---|
| `scan` | 全量扫描 20 类残留 + 生成 HTML 报告（**只读**）；加 `-Quiet` 则只输出 JSON |
| `gui` | 打开 WPF 图形界面（v1.8.0 起，零依赖，复用同一扫描引擎；v1.8.3 起为默认入口，含自动扫描计划配置） |
| `health` | 一键体检：扫描后按基础清理 / 深度清理 / 安全审计三步输出风险分组报告（v1.8.4 起，交互时可逐步确认清理） |
| `snapshot` | 快照对比与回滚中心：列出清理前后的系统状态快照、对比最近两份差异，并可整批回滚某个备份批次（v1.8.5 起） |
| `clean` | 扫描 → 逐项勾选 → 备份后清理 |
| `clean-resume` | 供提权后的管理员窗口接续上次勾选（内部使用） |
| `restore` | 从 `WinTrashBackups\<时间>` 恢复（撤销某次清理） |
| `temp` | 清理超过 24 小时的临时文件 |
| `devscan` | 开发者模式：工具链缓存扫描（npm / pip / NuGet / Gradle…） |
| `ram` | 内存清理（温和压缩工作集 / 强力关闭指定应用后清理） |
| `license` | Windows 授权检查（**只读**，检测 KMS / MAS / HWID 等痕迹） |
| `downloads` | 整理下载文件夹（预览分组、可撤销） |
| `schedule` | 配置 / 创建 / 删除自动扫描计划任务（频率、日期、时间、任务名均可配；任务只跑只读扫描） |
| `export` | 只读扫描后导出 `wintrash-findings_*.csv` + `.json`（不上传、不改系统） |
| `ignore-manage` | 管理永久忽略列表：查看 / 按编号移除 / 一键清空 |
| `install-devradar` / `install-claudefy` | 安装上游作者的相关开发工具 |

示例：

```powershell
.\WinTrash.ps1 -Language zh -Role Developer -Action devscan
.\WinTrash.ps1 -Language zh -Action license
.\WinTrash.ps1 -Language zh -Action restore
```

静默模式（只输出 JSON，适合 CI / 脚本）：

```powershell
# stdout 就是一份 JSON，可以直接管道消费
.\WinTrash.ps1 -Language zh -Action scan -Quiet | ConvertFrom-Json

# 同时落盘一份
.\WinTrash.ps1 -Language zh -Action scan -Quiet -QuietPath .\findings.json
```

## 扫描能力（20 个模块）

下表按「**本 fork 增强 → 高频残留 → 注册表与环境变量 → 安全/网络 → 容器**」排列，便于按使用频率阅读；不代表扫描执行顺序。

### 本 fork 增强

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| **国产软件** | **CnVendor** | 国产软件卸载后的目录 / 注册表 / 服务 / 协议残留（本 fork 新增） |
| **浏览器** | **BrowserExt** | 浏览器扩展残留（本 fork 新增） |

### 启动项、卸载与常见残留

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| 启动项 | Startup | Run / RunOnce 注册表项、启动文件夹快捷方式指向已丢失的程序（支持扫描其他用户） |
| 启动项 | Services | 可执行文件已丢失的 Windows 服务 |
| 启动项 | Tasks | 计划任务指向已丢失的可执行文件 |
| 注册表 | Uninstall | 「添加/删除程序」里卸载程序已失效的幽灵条目 |
| 界面 | Shortcuts | 开始菜单 / 桌面里失效的快捷方式 |
| 磁盘 | Folders | 无法匹配任何已安装应用的 AppData / LocalLow / ProgramData 孤儿目录 |

### 注册表与环境变量

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| 注册表 | AppPaths | 失效的 App Paths 注册（自动合并 WOW64 视图） |
| 注册表 | VendorReg | 不匹配任何在装软件的厂商注册表键 |
| 注册表 | Protocols | 指向已丢失程序的 URL 协议处理器 |
| 环境变量 | Path | PATH 中不存在的目录、空条目、重复项（区分系统 / 用户） |
| 环境变量 | EnvVars | 指向已失效路径的环境变量（如残留的 `JAVA_HOME`） |

### 安全与网络

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| 安全 | Defender | 失效的 Defender 排除路径与排除进程（杀毒盲区） |
| 安全 | Certs | 抓包工具（Burp / Fiddler / mitmproxy…）遗留的根证书 |
| 安全 | IFEO | 指向已丢失程序的调试器劫持项 |
| 安全 | NativeMsg | Manifest 或宿主程序已丢失的浏览器原生消息主机注册 |
| 网络 | Firewall | 为已丢失程序创建的防火墙规则 |

### 容器

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| 容器 | Docker | 已卸载 Docker Desktop 残留的数据目录与 WSL 发行版注册 |
| 容器 | WSL | 数据目录丢失的发行版注册、未注册的 `ext4.vhdx`、WSL1 旧目录 |

## 中国软件适配

`CnVendor` 模块内置 **45 家国产软件**的残留规则：

| 类别 | 软件 |
|---|---|
| 腾讯系 | 微信、QQ / TIM、企业微信、腾讯会议、QQ 音乐、QQ 浏览器、腾讯视频、QQ 拼音、腾讯电脑管家、腾讯微云 |
| 办公与文档 | WPS / 金山、金山毒霸、钉钉、飞书 / Lark、语雀、印象笔记、有道云笔记、有道词典、哔哩哔哩 |
| 网盘与下载 | 迅雷、百度网盘、阿里云盘、123 云盘、坚果云 |
| 浏览器 | 搜狗浏览器、傲游、夸克、UC 浏览器、2345 |
| 输入法 | 搜狗输入法、百度输入法 |
| 远程控制 | ToDesk、向日葵 |
| 安全软件 | 360 全家桶、火绒 |
| 其他 | 豆包、剪映、网易云音乐、斗鱼、阿里旺旺、驱动精灵、雷电模拟器、MuMu 模拟器、逍遥模拟器、夜神模拟器 |

**防误删设计**：只有当软件确认已卸载（卸载表查不到 + 安装目录不存在，双重判定）时才报告残留。软件还装着，它的数据目录不会被列出来。

**路径健壮性**：所有涉及系统目录的扫描都不直接读 `%APPDATA%` 这类环境变量，而是按「环境变量 → 已知文件夹 API → 系统默认根」三级解析；解析不出来（例如路径里残留 `%SystemDrive%` 这类 Windows 并不支持的占位符）就跳过该条，绝不当相对路径去探测——避免在某些环境异常的机器上产生假的 `%SystemDrive%` 目录，也避免误报。

规则覆盖四种残留类型：残留目录（进回收站）、注册表项（导出 `.reg` 后删除）、残留服务、失效的 URL 协议注册。

## 浏览器扩展残留

`BrowserExt` 模块扫描 **Chrome / Edge / Brave / Vivaldi / Opera**（Chromium 系）与 **Firefox** 的扩展残留：

| 发现类型 | 判定依据 | 级别 |
|---|---|---|
| 浏览器整体残留 | 浏览器已卸载但 `User Data` 目录还在 | 高危 |
| 孤儿扩展目录 | `Extensions` 下有目录，但配置文件里没有登记 | 高危 |
| 扩展关联数据 | 孤儿扩展对应的 IndexedDB / 本地存储 | 中危 |
| 幽灵登记 | 配置文件有登记，但扩展目录已消失（**只报告，不改配置**） | 中危 |
| 旧版本堆积 | 同一扩展存在多个版本目录，旧版本可清理 | 提示 |

**Firefox**（v1.7.0 起，按 Profile 逐个判定）：

| 发现类型 | 判定依据 | 级别 |
|---|---|---|
| 本体已卸载、数据目录残留 | Firefox 主程序不存在但 `%APPDATA%\Mozilla\Firefox` 整目录仍在 | 高危 |
| 孤儿 `.xpi` / 扩展目录 | `extensions\` 下有文件/目录，但 `extensions.json` 无登记 | 中危 |
| 幽灵登记 | `extensions.json` 登记为 `app-profile`，对应文件缺失（**只报告，不改配置**） | 中危 |
| 安装中断残留 | `extensions\tmp` 非空 | 中危 |
| 孤儿扩展存储 | `storage\` 下 `moz-extension+++<uuid>` 目录无对应登记/UUID | 中危 |

正在运行的 Firefox（`parent.lock` 存在且进程存活）自动跳过该 Profile。

安全约束：**永不改写浏览器的 `Preferences` 文件**（该文件有 HMAC 校验，误写会导致浏览器重置配置）；正在运行中的浏览器 Profile 自动跳过，避免读到中间状态。

## 报告与数据文件

| 文件 / 目录 | 说明 |
|---|---|
| `wintrash-report_<时间>.html` | 扫描报告（分类统计 + 逐条详情与溯源依据，中英双语表头） |
| `WinTrashBackups\<时间戳>\` | 每次清理的备份与日志 |
| `ScanHistory\scan_<时间>.json` | 扫描快照，用于与上次对比（新增 / 消失的项目） |
| `wintrash.ignore.json` | 你按 `I` 永久忽略的项目列表 |
| `wintrash.cn-rules.json` | 可选，自定义国产软件规则（见下节） |

![HTML 报告](assets/report.png)

## 自定义国产软件规则

把 `wintrash.cn-rules.json` 放在脚本同目录，即可整体覆盖内置规则（不需要修改代码）：

```json
{
  "schema": 1,
  "vendors": [
    {
      "vendor": "MyApp",
      "display": "我的软件",
      "presence": {
        "namePatterns": ["我的软件", "MyApp"],
        "folders": ["%ProgramFiles%\\MyApp"]
      },
      "rules": [
        { "type": "folder", "path": "%APPDATA%\\MyApp", "severity": "High" },
        { "type": "registryKey", "hive": "HKCU", "path": "Software\\MyApp", "severity": "High" },
        { "type": "service", "name": "MyAppService", "severity": "High" },
        { "type": "protocol", "name": "myapp", "severity": "Medium" }
      ]
    }
  ]
}
```

字段说明：

- `presence.namePatterns`：卸载表里的软件名正则；命中即认为软件仍安装 → 不报告残留
- `presence.folders`：安装目录，存在即认为仍安装
- `rules[].type`：`folder`（目录）/ `registryKey`（注册表项）/ `service`（服务）/ `protocol`（URL 协议）
- `rules[].severity`：`High` / `Medium` / `Info`
- `rules[].note`：可选，附加到界面说明里的备注

## 安全软件误报说明

### 已知误报：火绒报 `TrojanDownloader/PS.NetLoader.hc`

有用户反馈，在运行本项目时火绒会报告：

```text
病毒名称：TrojanDownloader/PS.NetLoader.hc
病毒路径：<脚本所在目录>\WinTrash.ps1
操作类型：执行
操作结果：已处理，删除文件
操作进程：C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe
操作进程命令行：powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...\WinTrash.ps1 -Language zh -Action scan
```

这属于**启发式误报**，触发点是「PowerShell 使用 `-ExecutionPolicy Bypass` 绕过执行策略并执行 `.ps1` 脚本」这一行为组合，与许多 PowerShell 下载器类恶意软件的典型行为相似。`WinTrash.ps1` 是纯文本 PowerShell 脚本，可自行打开审计；本项目不会自动上传数据，也不会在未确认的情况下删除项目。

### exe 版本也可能被误报：为什么 v1.8.6 换了做法

v1.8.6 之前的 exe 是「把脚本当嵌入资源打包 → 运行时解包落盘 → 派生 `powershell.exe -ExecutionPolicy Bypass` 执行」的常见做法，**这种组合会被安全软件按文件内容静态判定为木马并自动删除**（本机实测被判定为 `Trojan.Win32.Save.a`）。经逐样本二分定位，触发点是两个经典启发式特征：

1. **隐藏窗口**（`ShowWindow(SW_HIDE)` 隐藏自己的控制台）
2. **资源解包落盘**（`GetManifestResourceStream` 读出嵌入资源再写文件）

与「是否引用 PowerShell 运行时」「是否 GUI 程序」「是否 AttachConsole」都无关——干净的宿主基线样本全部存活。v1.8.6 的启动器因此重写为：**不隐藏窗口、不解包资源、不 spawn `powershell.exe`、不带 `Bypass`**，改为在 exe 自身进程内直接加载系统自带 PowerShell 运行时执行同目录脚本；两个 exe 均已实测不被隔离。如果你手上的旧版 exe 被删除，请到 Releases 重新下载 v1.8.6 版本。

### 确认来源可信后再放行

如果你确认 `WinTrash.ps1` 来自本仓库的 [Releases](https://github.com/YukoZ1227/WinTrash/releases/latest) 或你自行克隆并构建的仓库，可以按以下方式处理：

1. **从隔离区恢复文件**：如果文件已被火绒删除，先在火绒隔离区恢复，或重新从本仓库 Releases 下载。
2. **添加信任区（推荐）**：打开火绒主界面 → 右上角菜单 → **信任区** → **添加文件**，选择 `WinTrash.ps1`；也可以直接**添加文件夹**，将脚本所在目录或项目目录加入信任区。
3. **不要关闭实时防护**：不建议为了运行本工具而全局关闭杀毒软件实时防护。优先使用信任区/白名单，范围更小、更安全。
4. **反馈误报**：可将误报日志、脚本版本和火绒病毒库版本提交到火绒官方论坛的「病毒查杀问题反馈」版块，请求人工分析并加入白名单；也欢迎在本仓库 Issues 中反馈，便于汇总。
5. **优先减少 `Bypass` 触发**：如果条件允许，使用 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` 后直接运行 `.\WinTrash.ps1`，而不是长期使用 `-ExecutionPolicy Bypass`。

### 重要安全提醒

- 请只从本仓库 Releases 或你信任的源码构建产物获取 `WinTrash.ps1`。
- 如果你是从第三方下载站、网盘或陌生人处获得的脚本，**不要仅因本 README 的误报说明就直接加入信任区**；请重新从官方仓库下载并比对。
- 任何安全软件误报处理都应建立在「确认文件来源与内容可信」的前提下。

## 常见问题

**Q：提示「无法加载文件，未对文件进行数字签名」？**

先执行 `Unblock-File .\WinTrash.ps1`；若仍报「禁止运行脚本」，执行 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`，或临时用 `powershell -ExecutionPolicy Bypass -File .\WinTrash.ps1`。

**Q：火绒报 `TrojanDownloader/PS.NetLoader.hc`，脚本被删除怎么办？**

这是已知的启发式误报，通常由 `powershell -ExecutionPolicy Bypass -File .\WinTrash.ps1` 这种「绕过执行策略执行 PowerShell 脚本」的行为组合触发。请先确认脚本来自本仓库 Releases；确认可信后，在火绒隔离区恢复文件，并将 `WinTrash.ps1` 或脚本所在目录加入火绒信任区。不要为了运行脚本而关闭实时防护。详细说明见 [安全软件误报说明](#安全软件误报说明)。

**Q：为什么有些项目删除失败？**

服务、计划任务、HKLM 注册表、防火墙规则、Defender 排除项需要管理员权限。请以管理员身份运行，程序在检测到需要提权时会询问是否打开管理员窗口接续。

**Q：误删了怎么恢复？**

- 文件 / 目录：从回收站还原；若已移入备份目录，从 `WinTrashBackups\` 取回
- 注册表：双击对应 `.reg` 文件，或 `reg import` 导入
- 计划任务：`Register-ScheduledTask -Xml (Get-Content task_xxx.xml | Out-String) -TaskName <名字>`
- 一次性回滚：`-Action restore`

**Q：会自动更新吗？**

不会。本 fork 已禁用上游自动更新通道（防止上游单文件覆盖本 fork 的修改）。请关注本仓库的 [Releases](https://github.com/YukoZ1227/WinTrash/releases) 手动更新。

**Q：能扫其他用户的残留吗？**

可以。以管理员身份运行时会询问是否一并扫描其他用户配置文件（AppData、启动项、Run 键、快捷方式）。

**Q：有图形界面吗？**

有（v1.8.0 起）。v1.8.3 起直接运行 `.\WinTrash.ps1` 就是图形界面；也可显式执行 `.\WinTrash.ps1 -Language zh -Action gui`，加 `-NoGui` 回控制台菜单。GUI 基于 WPF，PowerShell 5.1 自带运行库，不需要安装任何东西；控制台模式继续保留，两个入口共用同一份扫描结果格式与 `WinTrashBackups` 备份目录。图形界面现已包含自动扫描计划配置（B3），与命令行 `-Action schedule` 等价；v1.8.4 起还新增「一键体检」视图（C2），与命令行 `-Action health` 等价；v1.8.5 起新增「快照与回滚」视图（C4），与命令行 `-Action snapshot` 等价。v1.8.7 起修复了扫描结果表格逐行点击复选框无响应的问题，勾选单个或多个条目均正常生效。

**Q：有 exe 版本吗？**

有（v1.8.6 起）。Releases 里提供两个约 15 KB 的启动器：`WinTrash.exe` 双击直接弹图形界面，`WinTrash.Cli.exe` 是命令行版（用法与脚本完全一致，例如 `WinTrash.Cli.exe -Language zh -Action scan -Quiet`）。exe 需要和 `WinTrash.ps1` 放在同一目录（脚本本体仍是唯一实现，exe 只是更省事的入口）。exe 在自己进程内跑 PowerShell，不派生 `powershell.exe` 子进程、不带 `-ExecutionPolicy Bypass`，因此比「脚本 + 外部批处理包装」更不容易被安全软件误报。

**Q：支持 Firefox 扩展残留吗？**

支持（v1.7.0 起）。`BrowserExt` 按 Profile 检查 Firefox 的孤儿扩展、幽灵登记与安装中断残留，判定方式与 Chromium 系不同（`.xpi` + `extensions.json` 对照）；正在运行的 Firefox 会跳过该 Profile。

## 许可与署名

本项目为 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash) 的二次创作，遵循 **MIT License**：

- 上游版权：© 2026 HASOFTWARE (hoanganhdev)
- 本 fork 修改部分：© WinTrash-CN contributors

完整许可文本见 [LICENSE](LICENSE)，衍生说明见 [NOTICE.md](NOTICE.md)，本 fork 的全部变更见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。上游原始变更记录保留在 [CHANGELOG.md](CHANGELOG.md)。

致谢上游作者 HASOFTWARE 提供的优秀工具与清晰的安全设计。
