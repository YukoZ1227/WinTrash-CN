# WinTrash-CN — Windows 清理注册表与卸载残留工具箱

**Windows 清理注册表、注册表清理与卸载残留工具箱：覆盖 C盘垃圾清理、卸载残留、AppData 孤儿目录与浏览器扩展残留。扫描只读 → 逐项勾选 → 备份后清理，可回滚。**

面向中国用户增强的 [WinTrash](https://github.com/hasoftware/WinTrash) 分支：内置 **87 家国产软件**残留规则、浏览器扩展清理、WPF 图形界面、7 种界面语言。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-5391FE)](https://github.com/YukoZ1227/WinTrash-CN/releases)
[![Release](https://img.shields.io/badge/Download-Releases-brightgreen)](https://github.com/YukoZ1227/WinTrash-CN/releases/latest)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4)](https://github.com/YukoZ1227/WinTrash-CN/releases/latest)
[![零安装·默认不联网](https://img.shields.io/badge/%E9%9B%B6%E5%AE%89%E8%A3%85-%E9%BB%98%E8%AE%A4%E4%B8%8D%E8%81%94%E7%BD%91-34A853)](https://github.com/YukoZ1227/WinTrash-CN)

> 本项目 fork 自 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash)（MIT License），属二次创作。上游版权见 [LICENSE](LICENSE)，衍生声明见 [NOTICE.md](NOTICE.md)，本 fork 变更见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。

> ⚠️ **安全软件误报提示**：火绒等安全软件可能将 `WinTrash.ps1` 配合 `-ExecutionPolicy Bypass` 运行误报为 `TrojanDownloader/PS.NetLoader.hc`，属 PowerShell 行为特征启发式误报。请仅从本仓库 [Releases](https://github.com/YukoZ1227/WinTrash-CN/releases/latest) 下载；v1.8.6+ 的 exe 已改为进程内加载运行时，不派生 `powershell.exe`、不带 `Bypass`。[详细说明 ↓](#-安全软件误报说明)

![WinTrash-CN 图形界面](assets/win-trash-gui-preview.png)

> **30 秒上手**：① 下载 Releases 里的 `WinTrash-CN-<版本>.zip` 并解压 → ② 双击其中的 `WinTrash.exe` → ③ 点「重新扫描」，在左侧勾选、右栏看清影响面后清理。
> **全程只读扫描 → 配置先备份、文件进回收站 → 可回滚**，扫描与清理全程不联网、不上传、不改浏览器配置（检查更新与打开 GitHub 仓库只在你点击并弹窗确认后进行）。

## 界面一览（v1.9.2 真实截图）

下面 6 张图全部来自本仓库当前版本的实际运行界面（Windows 11，管理员身份运行）。

| 扫描结果 + 清理前影响面 | 一键体检：清洁度评分 |
|---|---|
| ![扫描结果与清理前影响面](assets/demo-scan-results.png) | ![一键体检清洁度评分](assets/demo-health.png) |
| 残留逐条列出，右侧实时汇总「将清理多少项 / 多少 MB / 要不要管理员 / 哪些需管理员」 | 0–100 清洁度评分、扣分明细、最近 12 次扫描趋势、清理战报 |

| C 盘空间分析：点卡片选位置 | 清理前二次确认 |
|---|---|
| ![C 盘空间分析](assets/demo-space.png) | ![清理前确认对话框](assets/demo-confirm.png) |
| 9 处常见占空间位置，点卡片选中即可清理 24 小时前的旧文件 | 动手前最后一次确认：项数、体积、备份目录、还原点选项、文件清单 |

| 规则编辑器：可视化维护厂商规则 | 报告与导出 |
|---|---|
| ![规则编辑器](assets/demo-rules.png) | ![报告与导出](assets/demo-export.png) |
| 87 家国产软件规则可视化增删改，保存前校验，错了能回滚 | HTML / CSV / JSON 三通道导出，每条都能溯源到注册表 / 目录来源 |

---

## 为什么选择 WinTrash-CN

- **22 类残留扫描**：启动项、服务、计划任务、注册表、PATH、防火墙、证书、Docker / WSL 等常见残留位置。
- **国产软件专项适配**：87 家国产软件规则（腾讯系、办公文档、网盘下载、浏览器、输入法、远程控制、安全软件、模拟器等）。
- **浏览器扩展残留清理**：Chrome / Edge / Brave / Vivaldi / Opera 与 Firefox 孤儿扩展、旧版本堆积、幽灵登记。
- **安全清理流程**：只读扫描 → 人工勾选 → 影响面预览 → 二次确认 → 强制备份后删除。
- **可回滚**：注册表导出 `.reg`、计划任务导出 `.xml`、PATH / 服务 / 防火墙配置清单；普通文件与目录进回收站兜底，`WinTrashSnapshots\` 快照仅记录前后状态对比，配置类支持整批回滚。
- **开箱即用**：单文件 PowerShell 脚本，兼容 PS 5.1 / 7+，零依赖；提供 GUI 与 CLI 启动器。
- **高阶工具**：一键体检（`health`，含清洁度评分与趋势）、C 盘空间分析（`space`）、Appx 孤儿目录审计（`appx`）、字体与文件关联审计（`assoc`）、启动项安全审计（`audit`）、厂商规则自检（`rules`）、脱敏诊断包（`diagnose`）、定向厂商报告（`vendor`）、快照对比回滚（`snapshot`）、自动扫描计划（`schedule`）、静默 JSON 输出（`-Quiet`）、便携数据目录（`-DataDir`）、7 种界面语言。

**它不做的事**：不自动删除任何东西；不改浏览器配置；不上传数据、扫描与清理不联网；已禁用上游自动更新，永不自动联网检查或覆盖本地文件。

### 适合谁用

- **刚重装系统 / 换了新电脑**：旧软件卸载后留下的注册表、服务、计划任务、目录，扫一遍就干净。
- **C 盘越来越满**：空间分析直接告诉你 9 处常见缓存里，哪些是真能清的 24 小时前旧文件。
- **国产软件装得多**：87 家国产软件（含模拟器、网盘、输入法、远程控制）有专门规则，不用自己翻目录。
- **浏览器重度用户**：Chrome / Edge / Firefox / Brave / Vivaldi / Opera / 360 / QQ 浏览器扩展残留一起扫。
- **给家人或同事做一次体检**：清洁度评分 + 启动项安全审计，先扫描、再决策，不越权改动。

### 不适合谁

- 想要「一键清干净」的人：本工具没有一键全删，每一项都要你亲自勾选。
- 需要 IT 集中批量运维的人：这是单机工具，没有集中管控与策略下发。
- 只想「立刻腾出几个 G」的人：空间分析只清 24 小时前的旧缓存，不做激进深度清理。

---

## 下载与启动

**运行环境**：Windows 10 / 11（Windows 7 需 PowerShell 5.1，部分界面特性不可用）；内置 Windows PowerShell 5.1 或 PowerShell 7+；约 200 MB 磁盘空间（含备份目录）；**扫描清理全程不联网、不注册、不写系统服务**。

### 推荐：下载 Releases 整包 zip（无需配置执行策略）

前往 [**Releases**](https://github.com/YukoZ1227/WinTrash-CN/releases/latest) 下载整包 **`WinTrash-CN-<版本>.zip`**（如 `WinTrash-CN-1.9.4.2.zip`），解压到一个文件夹后双击 `WinTrash.exe` 即可。zip 内已配齐 3 个必须放在一起使用的文件：

| zip 内文件 | 大小 | 说明 |
|---|---|---|
| `WinTrash.exe` | ~15 KB | **图形界面版**，双击直接打开 WPF 界面 |
| `WinTrash.Cli.exe` | ~15 KB | **命令行版**，输出保留在控制台 |
| `WinTrash.ps1` | ~1 MB | 脚本本体，必须与 exe 同目录（exe 运行时读取它） |

> 使用 exe 无需 `Unblock-File` 或修改执行策略；也可只下载 `WinTrash.ps1` 单文件使用。
> 首次运行会在脚本同目录（若不可写则自动回退 `%LOCALAPPDATA%\WinTrash-CN`）生成 `WinTrashBackups\`（备份）、`WinTrashSnapshots\`（快照）与 `ScanHistory\`（扫描历史），属于正常现象。

### 可选：检查更新与给作者点 Star（每次先问你，用完即断网）

软件**永不自动联网检查更新、永不自动覆盖你的文件**，命令行（CLI）也保持全程零联网。在图形界面里：

- **检查更新**（左侧「设置」→「版本与更新」→「检查更新」）：点击后先弹三选一确认框——
  1. **同意联网检查**：只在这一次向 `api.github.com` 发 **1 次**只读 HTTPS 请求查询最新正式版（带 8 秒超时与 `Connection: close`，不携带任何个人信息），查完**立即关闭 TCP 连接**恢复离线。若有新版会展示更新说明，再让你二选一：**「联网下载更新包」**（精确下载 Release 里的 `WinTrash-CN-<版本>.zip`，优先用 GitHub API 自带 `digest` 校验 SHA256，下载完同样立即断网，只解压到 `WinTrashUpdates\<版本号>\` 暂存目录、绝不覆盖当前文件，并帮你打开暂存文件夹与当前程序目录方便手动替换）或 **「手动跳转更新」**；若无匹配 zip 或缺 SHA256 则只提供网页下载。查询失败/超时也保证连接已关闭，可改用 Releases 网页。
  2. **手动跳转更新**：PowerShell 不发任何网络请求，只调用系统默认浏览器打开 `releases/latest` 页面，由你自己下载。
  3. **取消**：直接关闭，什么都不发生。
- **给作者点 Star**：左侧栏底部常驻「⭐ 给作者点 Star」。点击后先弹轻确认框，确认「打开浏览器」后才交给默认浏览器打开 `https://github.com/YukoZ1227/WinTrash-CN`（这一步 PowerShell 自身不联网；登录 GitHub 后在网页右上角点 Star 即可支持作者）。

### 仅用脚本 / 克隆仓库

```powershell
git clone https://github.com/YukoZ1227/WinTrash-CN.git
cd WinTrash-CN

# 解除网络下载锁定（仅首次）
Unblock-File .\WinTrash.ps1
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser

# 启动图形界面（默认入口）
.\WinTrash.ps1

# 回到控制台菜单
.\WinTrash.ps1 -NoGui
```

> 建议以管理员身份运行，服务、计划任务、HKLM 注册表、防火墙、Defender 排除项、多用户扫描才可完整工作。

---

## 界面与操作

WPF 图形界面包含 11 个视图（侧栏顺序）：**扫描结果 / 清理任务 / 一键体检 / 快照与回滚 / 备份与恢复 / 忽略列表 / 规则 / 空间分析 / 报告与导出 / 自动扫描 / 设置**。表格支持逐行勾选，右侧实时显示清理影响面与溯源依据；扫描结果可按类别 / 严重度 / 厂商筛选。「空间分析」按需统计，不在启动时自动运行。

各视图一句话说明（配图见上方「界面一览」）：

| 视图 | 作用 |
|---|---|
| **扫描结果** | 22 个模块扫出的全部残留，逐条勾选；右栏实时汇总清理影响面 |
| **清理任务** | 清理过程中的队列、进度与逐条结果 |
| **一键体检** | 基础 / 深度 / 安全审计三步分组 + 清洁度评分 + 最近 12 次趋势 + Appx / 字体与文件关联只读审计 |
| **快照回滚** | 清理前后系统状态快照对比，整批回滚 |
| **备份与恢复** | 每次清理的备份批次治理（归档 zip、迁移包、保留策略） |
| **忽略列表** | 永久忽略某些条目，不再重复上报 |
| **规则编辑器** | 可视化维护国产软件规则（内置只读，自定义可改） |
| **空间分析** | 9 处常见占空间位置 + 最大的 20 个文件，点卡片即可清理旧缓存 |
| **报告与导出** | HTML / CSV / JSON 三通道导出 + 一键生成脱敏诊断包，逐条溯源 |
| **自动扫描** | 配置只读自动扫描计划任务（任务永远不会删东西） |
| **设置** | 界面语言、还原点、备份保留策略等偏好 |

- **清理前影响面只在拥有「待清理选择集」的视图显示**：「扫描结果」与「空间分析」显示右栏确认摘要（项数、体积、类别分布、删除方式、是否需要管理员、大项警示）；其余 9 个视图隐藏右栏并把宽度让给主内容，避免和当前视图无关的模块占位。
- 「空间分析」直接**点类别卡片**选中 / 取消（顶部有「全选 / 全不选」），没有旧文件的类别显示为灰色并标注「没有可清理的旧文件」；右栏实时汇总已选类别的旧文件数与体积（不重新扫盘），点「清理选中的旧文件」（悬停按钮可看规则：只清理超过 24 小时没动过的旧文件）才生成清单并进入确认面板。类别路径与「最大的 20 个文件」路径过长时省略显示，鼠标悬停可看完整路径，不再需要横向滚动。
- 「一键体检」的清理本步直接弹出统一确认面板（显示本次待清理条目），**不再改写扫描结果的勾选状态，也不强制跳转回扫描结果**；确认或取消后待清理队列都会清空，避免上次选择串台。

<details>
<summary>查看控制台交互与报告截图（CLI 模式）</summary>

![清理选择界面](assets/picker.png)
![HTML 报告](assets/report.png)
![扫描界面](assets/scan.png)

</details>

控制台交互按键（`-NoGui`）：

| 按键 | 功能 |
|---|---|
| `↑` `↓` / `PgUp` `PgDn` | 移动光标 |
| `Space` | 选中 / 取消 |
| `A` / `N` | 全选 / 全不选 |
| `F` | 按级别筛选 |
| `I` | 永久忽略（写入 `wintrash.ignore.json`） |
| `Enter` | 确认（仍需输入 `y`） |
| `Esc` | 取消退出 |

---

## 安全机制

1. **扫描只读**：不写磁盘、不改注册表。
2. **人工确认**：无「一键全清」，必须逐项勾选并二次确认。
3. **强制备份**：每次清理生成 `WinTrashBackups\<时间戳>\`：
   - 注册表 → `regkey_*.reg` / `regval_*.reg` / `regvals_*.reg`
   - 计划任务 → `task_*.xml` + `tasks_manifest.txt`
   - PATH → `PATH_Machine.txt` / `PATH_User.txt`；PATH 之外的环境变量 → `env_manifest.json`
   - 服务配置 → `service_*.reg` + `services_manifest.json`；防火墙规则 → `firewall_rules_info.txt` + `firewall_rules.json`
   - 全过程日志 → `cleanup.log`
4. **回收站是普通文件的唯一兜底**：文件 / 目录默认送进回收站，备份目录里**没有**它们的副本；**超过 4 GB** 的目录及回收站不可用时的兜底副本才移入备份目录，避免回收站配额静默永久删除。**一旦清空回收站，被删文件/目录无法从快照或一键恢复取回**。
5. **可回滚**：`-Action restore` 恢复备份，或 GUI「备份与恢复 / 快照与回滚」整批还原配置类项目（注册表、计划任务、PATH、环境变量、服务配置与防火墙规则），**回滚不会自动启动服务，也不搬回 `dir_*` / `file_*` 实体副本**；`WinTrashSnapshots\` 只记录清理前后的状态对比，不含文件内容。旧备份批次仍按原方式还原。
6. **扫描更快**：纯文件 / 注册表位置自动 2–4 路并发检查，服务 / 计划任务 / 防火墙等 WMI 位置保持顺序检查；结果与串行一致。如需回退，加 `-NoParallel`。

---

## 扫描能力（22 个模块）

<details>
<summary>展开完整模块列表</summary>

**本 fork 增强**

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| 国产软件 | `CnVendor` | 国产软件卸载后的目录 / 注册表 / 服务 / 协议残留 |
| 浏览器 | `BrowserExt` | Chrome / Edge / Brave / Vivaldi / Opera / Firefox 扩展残留 |
| 浏览器（国产） | `BrowserExt` | 360 安全 / 360 极速 / QQ / 2345 浏览器扩展残留（带防误报保护） |
| 右键菜单 | `ShellExt` | 右键菜单扩展与覆盖图标指向已不存在的 DLL（程序卸载残留） |
| 网络代理 | `NetConfig` | 指向已失效本机端口的系统代理 / PAC 自动代理脚本残留 |

**启动项与常见残留**

| 模块 | 扫描内容 |
|---|---|
| `Startup` | Run / RunOnce、启动文件夹失效快捷方式（支持其他用户） |
| `Services` | 可执行文件丢失的 Windows 服务 |
| `Tasks` | 指向丢失程序的计划任务 |
| `Uninstall` | 卸载程序失效的幽灵卸载条目 |
| `Shortcuts` | 开始菜单 / 桌面失效快捷方式 |
| `Folders` | 无匹配应用的 AppData / LocalLow / ProgramData 孤儿目录 |

**注册表与环境变量**

| 模块 | 扫描内容 |
|---|---|
| `AppPaths` | 失效的 App Paths 注册 |
| `VendorReg` | 不匹配在装软件的厂商注册表键 |
| `Protocols` | 指向丢失程序的 URL 协议处理器 |
| `Path` | PATH 中不存在目录、空条目、重复项 |
| `EnvVars` | 指向失效路径的环境变量 |

**安全与网络**

| 模块 | 扫描内容 |
|---|---|
| `Defender` | 失效的 Defender 排除路径 / 进程 |
| `Certs` | 抓包工具遗留根证书 |
| `IFEO` | 指向丢失程序的调试器劫持项 |
| `NativeMsg` | 宿主丢失的浏览器原生消息主机注册 |
| `Firewall` | 为丢失程序创建的防火墙规则 |

**容器**

| 模块 | 扫描内容 |
|---|---|
| `Docker` | 已卸载 Docker Desktop 残留数据与 WSL 注册 |
| `WSL` | 数据丢失的发行版注册、未注册 `ext4.vhdx`、旧目录 |

</details>

### 国产软件适配（87 家）

- **腾讯系**：微信、QQ / TIM、企业微信、腾讯会议、QQ 音乐、QQ 浏览器、腾讯视频、QQ 拼音、电脑管家、微云
- **办公文档**：WPS / 金山、金山毒霸、钉钉、飞书、语雀、印象笔记、有道云笔记、有道词典、哔哩哔哩
- **网盘下载**：迅雷、百度网盘、阿里云盘、123 云盘、坚果云
- **浏览器**：搜狗浏览器、傲游、夸克、UC、2345
- **输入法**：搜狗输入法、百度输入法
- **远程控制**：ToDesk、向日葵
- **安全软件**：360 全家桶、火绒
- **影音娱乐**：爱奇艺、优酷、芒果 TV、酷狗、酷我、咪咕音乐、喜马拉雅、抖音、快手、小红书、QQ 影音、迅雷影音、斗鱼、哔哩哔哩
- **游戏与加速**：WeGame、米哈游 / 原神、Steam、Epic、网易 UU 加速器、雷电 / MuMu / 逍遥 / 夜神模拟器
- **效率与工具**：腾讯文档、金山文档、思源笔记、格式工厂、万兴喵影、美图秀秀、福昕 PDF、鲁大师、驱动精灵 / 驱动人生
- **远程与云盘**：ToDesk、向日葵、AnyDesk、RustDesk、TeamViewer、Zoom、贝锐蒲公英、天翼云盘、115 网盘
- **厂商管家**：联想电脑管家 / 驱动管理、华为电脑管家 / 应用市场、荣耀电脑管家
- **输入法**：搜狗、百度、讯飞、微信输入法、QQ 拼音
- **其他**：豆包、剪映、网易云音乐、阿里旺旺、京东、拼多多、360 全家桶、火绒

**防误删判定**：卸载表查不到 **且** 安装目录不存在，才报告残留。路径解析采用「环境变量 → 已知文件夹 API → 系统默认根」三级回退，解析失败即跳过，避免产生假路径。

### 规则编辑器（schema v2）

GUI 侧栏「**规则**」视图可在界面里维护 `wintrash.cn-rules.json`：

- 左列：内置厂商（只读）+ 自定义 / 覆盖 / 已禁用项；右列：厂商 ID、显示名、在场判定（`namePatterns` / `folders` / `registryKeys`）与规则表（类型 / Hive / 路径 / 名称 / 严重度 / 备注）。
- 按钮：保存 / 试跑（只读，不写扫描结果、不落盘）/ 转为 v2 / 重新载入 / 新建厂商 / 复制为自定义 / 删除（内置为确认后禁用）/ 启用·禁用 / 增删规则行。
- **schema 2 = 与内置合并**：同名厂商覆盖内置、新厂商追加、`disabled` 数组（或厂商对象 `disabled: true`）禁用内置；保存只写自定义 / 覆盖 / 禁用部分，未编辑的内置项不写盘；需要整份替换可显式写 `"replace": true`。
- **schema 1 只读兼容**：旧「整体替换」文件按旧语义加载，编辑器只读展示并提供「转为 v2」。
- **11 种规则类型**：`folder` / `file` / `registryKey` / `service` / `protocol` / `shortcut` / `envVar` / `firewallRule` / `task` / `fileAssoc` / `shellExt`；`presence.registryKeys` 任一键存在即视为仍安装（跳过清理）。
- 保存前校验厂商 ID、`namePatterns` 正则、`registryKeys` 前缀（`HKCU\` / `HKLM\` / `HKCR\`）、规则必填项与严重度，先写临时文件再原子替换。

### 定向厂商清理（只读报告）

- CLI：`.\WinTrash.ps1 -Language zh -Action vendor -Name 微信`。按厂商 ID、显示名、`namePatterns`（字面片段 + 正则）与规则路径 / 名称匹配；只读报告在场判定与命中项（类型 / 名称 / 目标 / 严重度 / 体积），不清理、不写报告与扫描历史。
- GUI：扫描结果工具栏严重度下拉旁新增「厂商」下拉，仅列出当前结果里出现的厂商，可与其他筛选叠加；每次新扫描重置为「全部厂商」。

### 启动项安全审计（只读、按需）

- 入口：GUI「一键体检」视图的「运行安全审计」按钮，或 CLI `.\WinTrash.ps1 -Action audit`（`-Action health` 末尾也会追加同一段报告）。
- 范围：`Run` / `RunOnce`（HKLM / HKCU，含 WOW6432Node）、当前用户 + 公共启动文件夹 `.lnk`、`Win32_Service`、计划任务全部 Action。
- 8 个风险标签：`UserWritable`（可执行文件在 TEMP / APPDATA / 下载 / 回收站）、`SuspiciousCommand`（`-EncodedCommand` / `-WindowStyle Hidden` / `-ExecutionPolicy Bypass` / `FromBase64String`）、`SystemServiceUserDir`（SYSTEM 服务指向用户可写目录）、`DoubleExtension`、`Hidden`、`RandomName`、`BadSignature`、`SignatureUnchecked`。
- 签名校验只查不在系统目录 / Program Files 且真实存在的 exe（按 exe 去重，总预算 4 秒，超时标「未校验」，不联网做吊销检查）。**只作提示，不提供一键删除**，不替代杀毒软件。

### 备份治理

- 「备份与恢复」视图顶部显示批次数 / 归档数 / 占用 / 保留策略；默认保留**最近 5 份且 30 天内**（任一满足即保留），可在脚本同目录 `wintrash.gui.json` 手改 `"BackupKeep"` / `"BackupDays"`。超出策略的批次只标记「建议清理」，**绝不自动删除**。
- 可把旧批次「归档为 zip」（`WinTrashBackups\<批次名>.zip`，校验条目数等于原文件数后才删除原目录）；可单批删除（二次确认走回收站）；可「导出迁移包」（`WinTrashBackups\WinTrashMigrate_<时间>.zip`，含快照与配置文件，默认不含备份，勾选「同时包含备份」才含；只导出不导入）。

### C 盘空间分析（按需）

- 入口：GUI 侧栏「**空间分析**」视图（位于「规则」与「报告与导出」之间），或 CLI `.\WinTrash.ps1 -Action space`（只读报告）。**不进入默认全量扫描**，点「开始分析」才在后台统计。
- 用大白话列出 9 处常见占空间的位置与最大的 20 个文件：
  - **可以点选清理（仅超过 24 小时没动过的文件）**：我的软件临时文件、Windows 系统临时文件、程序崩溃记录。直接点卡片选中 / 取消，卡片左侧勾选态同步变化；没有可清理旧文件的类别会置灰并提示「没有可清理的旧文件」，不会让人误勾。
  - **只看大小**：系统更新下载包、系统更新共享缓存、图片和图标缩略图、系统安装日志、程序启动预读记录。
  - **只提醒**：休眠文件和旧系统备份（不递归统计体积）。
- 为避免长时间等待，统计最多约 10 秒并有每类文件数上限，超时或超限就标注「下面是已找到的部分结果」。
- 选中卡片后右侧影响面即时汇总将清理的旧文件数、体积与涉及类别（只读统计缓存，不重新扫盘）；点「清理选中的旧文件」（按钮悬停有规则说明，只清 24 小时前的旧文件）才生成文件清单，并必须走既有确认面板与备份 / 回收站管线；**不会自动删除全部文件**，也不影响默认扫描耗时。

### Appx / UWP 孤儿目录审计（只读、按需）

- 入口：GUI「一键体检」视图的「Appx 孤儿目录审计」按钮，或 CLI `.\WinTrash.ps1 -Action appx`。
- 独立按需模块，不加入 `$scanModules`；管理员自动 `Get-AppxPackage -AllUsers`，非管理员降级为当前用户并明确标注结果不完整，枚举失败跳过而不中断。
- `Microsoft.*` / `Windows.*` / `MicrosoftWindows.*` 系统包白名单；对账 `%LOCALAPPDATA%\Packages\<PackageFamilyName>` 列出孤儿目录；发现 `.vhdx` 仅提示（可能是 WSL 数据）。
- **全程只读**：GUI 仅提供「打开目录」供人工核对，不删除 Appx 包或目录。

### 字体与文件关联审计（只读、按需）

- 入口：GUI「一键体检」视图的「字体与文件关联」按钮，或 CLI `.\WinTrash.ps1 -Action assoc`。
- 检查 4 类常见残留：注册表里指向缺失字体文件的登记、用户字体目录里没有登记的孤儿字体、`.ext` 默认 ProgID / 打开命令指向丢失程序、`HKCR\Applications` 与 `OpenWithProgids` 里的失效登记。
- **全程只读**：`UserChoice` 带 Hash 校验，本工具只报告不改写、不删除任何登记项；独立按需模块，不拖慢默认扫描。

### 诊断包与便携数据目录

- **脱敏诊断包**：GUI「报告与导出」视图点「生成诊断包」，或 CLI `.\WinTrash.ps1 -Action diagnose`。自动汇总版本、系统、权限、配置存在性、备份 / 快照 / 历史数量与最近 3 批 `cleanup.log` 尾部，**用户名、计算机名与 `C:\Users\<用户名>` 路径自动脱敏**后打成 zip；不联网、不上传、不含扫描结果，附在 Issue 里即可帮开发者定位问题。
- **便携数据目录**：备份、快照、报告、扫描历史、诊断包与全部配置文件默认写在脚本同目录；脚本放在 `Program Files` 等只读位置时会自动回退 `%LOCALAPPDATA%\WinTrash-CN`，也可用 `-DataDir "D:\WinTrashData"` 显式指定（UAC 提权时自动带到管理员进程）。

### 体检评分、趋势与清理战报

- 「一键体检」顶部显示 0–100 清洁度评分卡、等级（A/B/C/D）与扣分明细（权重公开可解释）：安全审计类 -3/项（上限 25）、其他高危 -2/项（上限 30）、其他中危 -1/项（上限 15）、残留体积 >500 MB 每 500 MB -2（上限 10）、可清理项 >20 每 5 条 -1（上限 10）。CLI `-Action health` 末尾追加同一段报告。
- `ScanHistory\scan_*.json` 扩展 `Count` / `SizeMB` / `High` / `Score`（兼容旧文件，标「旧格式」），GUI 扫描也写历史；体检页展示**最近 12 次趋势**。
- 清理战报按 `cleanup.log` 汇总累计批次数、成功与失败项数，**不估算释放体积**（回收站与重复清理会让体积相加失真）。

### 浏览器扩展残留

- **Chromium 系**：浏览器整体残留（高危）、孤儿扩展目录（高危）、扩展关联数据（中危）、幽灵登记（中危，只报告不改配置）、旧版本堆积（提示）。
- **Firefox**：按 Profile 检查孤儿 `.xpi` / 目录、幽灵登记、安装中断残留、孤儿存储；正在运行的 Profile 自动跳过。
- **国产 Chromium 浏览器**：360 安全浏览器、360 极速浏览器、QQ 浏览器、2345 浏览器。三条防误报保护：`Preferences` 解析不出任何登记时跳过孤儿判定；找不到主程序 exe 不报「浏览器已卸载」（安装路径多变，卸载残留由 `CnVendor` 覆盖）；旧版本堆积判定独立于登记表。
- **安全约束**：永不改写浏览器 `Preferences`（存在 HMAC 校验）。

### 右键菜单与网络代理残留

- **`ShellExt`**：扫描 6 类 `ContextMenuHandlers` 位置（文件 / 目录 / 目录背景 / 所有文件系统对象 / 驱动器 / 文件夹）与 `ShellIconOverlayIdentifiers`（网盘同步覆盖图标）。从 handler → CLSID → `InprocServer32` 取 DLL 路径，仅在 DLL 确实不存在时报告。删除时只删 handler 子键或覆盖图标值，不动 CLSID（可能被多处共用）。覆盖 HKLM 64 位、Wow6432Node、HKCU 三个注册表视图，同名同 DLL 合并。
- **`NetConfig`**：只判定两类可确定的残留——`ProxyEnable=1` 且代理只指向本机回环地址、端口 200ms 探测无响应（提示级别，默认不勾选，文案提示「仍在使用代理软件请保留」）；`AutoConfigURL` 指向不存在的本地 PAC 文件或连不上的本机端口（中危）。不探测任何外网地址。

---

## 命令行速查

```powershell
# 全量只读扫描 + HTML 报告
.\WinTrash.ps1 -Language zh -Action scan

# 扫描并交互清理
.\WinTrash.ps1 -Language zh -Action clean

# 静默扫描，输出 JSON（CI / 脚本）
.\WinTrash.ps1 -Language zh -Action scan -Quiet | ConvertFrom-Json

# 静默扫描并按高危项数量返回退出码：0 未超 / 1 超阈值 / 2 参数或扫描错误
.\WinTrash.ps1 -Language zh -Action scan -Quiet -FailOn high -Threshold 1

# 回退为完全串行扫描
.\WinTrash.ps1 -Language zh -Action scan -NoParallel

# 清理前先创建系统还原点（需管理员，默认关闭）
.\WinTrash.ps1 -Language zh -Action clean -RestorePoint

# 一键体检 / 快照回滚中心 / 自动扫描计划
.\WinTrash.ps1 -Action health
.\WinTrash.ps1 -Action snapshot
.\WinTrash.ps1 -Action schedule

# 定向查看某厂商残留（只读报告）/ 启动项安全审计（只读）
.\WinTrash.ps1 -Language zh -Action vendor -Name 微信
.\WinTrash.ps1 -Language zh -Action audit

# C 盘空间分析（只读报告）/ Appx 孤儿目录审计（只读）
.\WinTrash.ps1 -Language zh -Action space
.\WinTrash.ps1 -Language zh -Action appx

# 字体与文件关联审计 / 厂商规则自检 / 生成脱敏诊断包（均只读）
.\WinTrash.ps1 -Language zh -Action assoc
.\WinTrash.ps1 -Language zh -Action rules
.\WinTrash.ps1 -Language zh -Action diagnose

# 把备份、快照、报告与配置放到指定目录（只读安装位置也适用）
.\WinTrash.ps1 -Language zh -Action scan -DataDir "D:\WinTrashData"
```

### 常用参数

| 参数 | 取值 | 说明 |
|---|---|---|
| `-Language` | `zh` `en` `vi` `ru` `ja` `ko` `zh-TW` | 界面语言（默认 `zh`） |
| `-Role` | `User` `Developer` | 开发者模式含工具链缓存扫描 |
| `-Action` | 见下方折叠表 | 跳过菜单直接执行 |
| `-Quiet` | 开关 | 仅配 `-Action scan`，stdout 仅输出 JSON |
| `-QuietPath` | 文件路径 | 静默模式额外落盘 JSON |
| `-Name` | 关键字 | 仅配 `-Action vendor`：厂商 ID / 显示名 / 名称模式片段或正则 / 规则路径关键字 |
| `-ScanOtherUsers` | 开关 | 扫描其他用户配置文件（需管理员） |
| `-NoGui` | 开关 | 进入控制台菜单 |
| `-DataDir` | 目录路径 | 备份 / 快照 / 报告 / 历史 / 配置的数据目录；省略时脚本同目录可写则用脚本目录，否则回退 `%LOCALAPPDATA%\WinTrash-CN` |
| `-NoParallel` | 开关 | 关闭受限并行扫描，回退全串行（默认开启 2–4 路并发） |
| `-FailOn` | `high` `medium` `any` `score` | 扫描退出码判定依据（默认 `high`）：`high` 高危项、`medium` 高危+中危项、`any` 全部发现项、`score` 健康评分低于阈值；只读，不清理 |
| `-Threshold` | 整数 | `-FailOn` 的阈值：计数类默认 `1`（达到即返回 1），`score` 默认 `90`（最低允许评分，1–100） |

<details>
<summary>展开全部 -Action 动作</summary>

| 动作 | 作用 |
|---|---|
| `scan` | 全量只读扫描 + HTML 报告；配 `-Quiet` 仅输出 JSON |
| `gui` | 打开 WPF 图形界面（默认入口） |
| `health` | 一键体检：基础清理 / 深度清理 / 安全审计三步分组 + 清洁度评分与最近 12 次趋势 / 清理战报；末尾追加启动项安全审计报告 |
| `audit` | 启动项安全审计（只读）：Run/RunOnce、启动文件夹、服务、计划任务的风险标签与命令行 |
| `vendor` | 定向厂商清理（只读报告）：配 `-Name <关键字>` 匹配厂商并列出命中项 |
| `space` | C 盘空间分析（只读报告）：9 类缓存占用 + 最大文件 Top 20，共享 10 秒预算；不清理 |
| `appx` | Appx / UWP 孤儿目录审计（只读）：系统包白名单、`%LOCALAPPDATA%\Packages` 对账、`.vhdx` 仅提示 |
| `assoc` | 字体与文件关联只读审计：缺失字体登记、孤儿字体、失效 ProgID / 打开命令 / Applications / OpenWith；不改写 `UserChoice` |
| `rules` | 厂商规则自检（只读）：列出全部厂商、在场判定、规则数与命中数，不写扫描历史 |
| `diagnose` | 生成脱敏诊断包 zip（只读）：版本 / 系统 / 权限 / 配置 / 最近日志，用户名与计算机名自动隐藏，不上传 |
| `snapshot` | 快照对比与整批回滚中心 |
| `clean` | 扫描 → 勾选 → 备份后清理 |
| `clean-resume` | 提权后接续上次勾选（内部使用） |
| `restore` | 从备份恢复 |
| `temp` | 清理超过 24 小时的临时文件 |
| `devscan` | 工具链缓存扫描（npm / pip / NuGet / Gradle…） |
| `ram` | 内存清理 |
| `license` | Windows 授权检查（只读） |
| `downloads` | 整理下载文件夹（可撤销） |
| `schedule` | 配置自动扫描计划任务（任务永远只读） |
| `export` | 导出 CSV + JSON（只读扫描） |
| `ignore-manage` | 管理永久忽略列表 |
| `install-devradar` / `install-claudefy` | 安装上游相关开发工具 |

</details>

<details>
<summary>自定义国产软件规则（wintrash.cn-rules.json，schema v2 与内置合并）</summary>

将 `wintrash.cn-rules.json` 放在脚本同目录即可**与内置 87 家规则合并**（也可在 GUI「规则」视图里编辑保存）：

```json
{
  "schema": 2,
  "disabled": ["QQ"],
  "vendors": [
    {
      "vendor": "MyApp",
      "display": "我的软件",
      "presence": {
        "namePatterns": ["我的软件", "MyApp"],
        "folders": ["%ProgramFiles%\\MyApp"],
        "registryKeys": ["HKCU\\Software\\MyApp"]
      },
      "rules": [
        { "type": "folder", "path": "%APPDATA%\\MyApp", "severity": "High" },
        { "type": "file", "path": "%LOCALAPPDATA%\\MyApp\\cache.dat", "severity": "Medium" },
        { "type": "registryKey", "hive": "HKCU", "path": "Software\\MyApp", "severity": "High" },
        { "type": "service", "name": "MyAppService", "severity": "High" },
        { "type": "protocol", "name": "myapp", "severity": "Medium" },
        { "type": "shortcut", "path": "%USERPROFILE%\\Desktop\\MyApp.lnk", "severity": "Medium" },
        { "type": "envVar", "hive": "HKCU", "name": "MYAPP_HOME", "severity": "Low" },
        { "type": "firewallRule", "name": "MyApp Rule", "severity": "Medium" },
        { "type": "task", "name": "MyAppUpdate", "path": "\\MyApp\\", "severity": "Medium" },
        { "type": "fileAssoc", "hive": "HKCU", "path": "Software\\Classes\\myapp.file", "severity": "Low" },
        { "type": "shellExt", "hive": "HKLM", "path": "Software\\Classes\\*\\shell\\MyApp", "severity": "Medium" }
      ]
    }
  ]
}
```

- `presence` 为安装判定：任一 `namePatterns`（正则）命中已装软件、任一 `folders` 存在、或任一 `registryKeys`（`HKCU\` / `HKLM\` / `HKCR\` 开头）存在，即视为**仍安装**并跳过该厂商的清理规则。
- 同名厂商覆盖内置、新厂商追加、`disabled` 数组（或厂商对象 `"disabled": true`）禁用内置；保存只写自定义 / 覆盖 / 禁用部分。需要整份替换时显式写 `"replace": true`。
- 旧 `schema: 1` 文件继续按旧「整体替换」语义只读兼容，可在 GUI「规则」视图点「转为 v2」。
- `rules[].type` 支持 `folder` / `file` / `registryKey` / `service` / `protocol` / `shortcut` / `envVar` / `firewallRule` / `task` / `fileAssoc` / `shellExt`；`severity` 为 `High` / `Medium` / `Info`；`hive` 为 `HKLM` / `HKCU` / `HKCR`。

</details>

### 生成的数据文件

以下文件默认写在脚本同目录（或 `-DataDir` 指定目录）；脚本位于只读目录时自动回退 `%LOCALAPPDATA%\WinTrash-CN`：

| 文件 / 目录 | 说明 |
|---|---|
| `wintrash-report_<时间>.html` | 扫描报告（分类统计 + 逐条溯源） |
| `WinTrashBackups\<时间戳>\` | 清理备份与日志；可「归档为 zip」为 `WinTrashBackups\<时间戳>.zip` |
| `WinTrashBackups\WinTrashMigrate_<时间>.zip` | 迁移包（快照 + 配置文件，可选含备份；只导出不导入） |
| `WinTrashSnapshots\` | 清理前后系统状态快照（快照对比与整批回滚） |
| `ScanHistory\scan_<时间>.json` | 扫描快照（用于前后对比；含 `Ids` / `Count` / `SizeMB` / `High` / `Score`，兼容旧格式） |
| `wintrash.ignore.json` | 永久忽略列表 |
| `wintrash.cn-rules.json` | 可选自定义国产软件规则（schema 2 合并 / schema 1 只读兼容） |
| `wintrash.schedule.json` | 自动扫描计划配置 |
| `wintrash.gui.json` | GUI 偏好（窗口、筛选、还原点勾选、`BackupKeep` / `BackupDays` 保留策略） |
| `wintrash-diagnose_<时间>.zip` | 脱敏诊断包（版本 / 系统 / 权限 / 最近日志，反馈问题用） |

---

## ⚠️ 安全软件误报说明

**火绒报 `TrojanDownloader/PS.NetLoader.hc`**  
触发点是 `powershell.exe -ExecutionPolicy Bypass -File WinTrash.ps1` 这一「绕过执行策略执行脚本」的行为组合。脚本为纯文本 PowerShell，可自行审计。

**为什么 v1.8.6+ 的 exe 误报率低**  
旧版 exe「解包资源落盘 + 派生 powershell + Bypass + 隐藏窗口」会被静态判定为木马。v1.8.6 起重写为：**不隐藏窗口、不解包资源、不派生 `powershell.exe`、不带 `Bypass`**，在自身进程内加载系统 PowerShell 运行时执行同目录脚本。

**确认来源可信后的处理步骤**：

1. 仅从本仓库 [Releases](https://github.com/YukoZ1227/WinTrash-CN/releases/latest) 或自行构建的源码获取文件。
2. 若已被删除：先从火绒隔离区恢复，或重新下载。
3. 火绒 → **信任区** → 添加文件 `WinTrash.ps1`（或添加脚本所在文件夹）。
4. **不要关闭实时防护**；建议用 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` 替代长期使用 `Bypass`。
5. 可向火绒论坛提交误报样本，并在本仓库 Issues 汇总。

> 若文件来自第三方下载站、网盘或陌生人，**不要**因本说明直接加入信任区。

---

## 常见问题

<details>
<summary>Q1：提示「未对文件进行数字签名」或「禁止运行脚本」？</summary>

执行 `Unblock-File .\WinTrash.ps1`；仍不行则执行 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`，或临时 `powershell -ExecutionPolicy Bypass -File .\WinTrash.ps1`。

</details>

<details>
<summary>Q2：某些项目删除失败？</summary>

服务、计划任务、HKLM 注册表、防火墙、Defender 排除项需要管理员权限；程序会询问是否提权接续。

</details>

<details>
<summary>Q3：误删了怎么恢复？</summary>

**普通文件 / 目录要从回收站还原**（清空回收站后快照和一键恢复都救不回；仅 >4 GB 目录与兜底副本在 `WinTrashBackups\<时间戳>\` 里，需手动复制回去）；注册表双击 `.reg` 或 `reg import`；计划任务用 `Register-ScheduledTask` 导入 XML；配置类一键恢复用 `-Action restore`（快照本身只做状态对比，不含文件内容）。

</details>

<details>
<summary>Q4：会自动更新或联网吗？</summary>

**不会自动更新，也绝不会在你不知情时联网。** 扫描、清理、体检、空间分析、备份与回滚全程零网络请求。已禁用上游自动更新通道。只有当你在 GUI 里主动点「检查更新」、并在确认框选「同意联网检查」时，才临时向 GitHub 官方接口发 1 次只读请求查版本，查完立即断开连接；下载更新包也需要你再次确认，且只解压到独立暂存目录、校验 SHA256、绝不覆盖正在运行的文件。打开 GitHub 仓库 / 点 Star 同样每次先弹确认框、由你的默认浏览器打开。即使用防火墙完全拦截本软件出站，全部核心功能也不受影响。

</details>

<details>
<summary>Q5：能扫其他用户或 Firefox 扩展吗？</summary>

可以。管理员运行时可扫描其他用户配置文件；`BrowserExt` 自 v1.7.0 起支持 Firefox 按 Profile 检查。

</details>

<details>
<summary>Q6：会不会把我还装着的软件删掉？</summary>

国产软件残留的判定是「卸载表里查不到 **且** 安装目录不存在」两条同时成立才报告；规则编辑器里还能自己加 `namePatterns` / `folders` / `registryKeys` 三个在场判定，命中即视为仍安装并跳过。清理前一定会再确认一次，并生成可回滚的备份。

</details>

<details>
<summary>Q7：必须用管理员运行吗？</summary>

不必须。非管理员也能用，只是 HKLM 注册表、系统服务、计划任务、防火墙规则和多用户配置目录会扫不全，界面顶部会提示「以管理员身份重启」。想扫得更干净时点那个按钮即可。

</details>

<details>
<summary>Q8：为什么扫描要一分钟左右？</summary>

默认全量扫描跑 22 个模块（服务、计划任务、注册表、防火墙证书、浏览器扩展等），本机 932 项约 60 秒，属正常耗时。空间分析、Appx 审计、启动项安全审计都是**按需触发**，不进默认扫描，不拖慢启动。

</details>

---

## 隐私与安全承诺

| 承诺 | 说明 |
|---|---|
| **不联网** | 扫描、清理、体检、空间分析与备份回滚全流程无任何网络请求，不做在线查杀、不做规则云同步 |
| **联网先问你** | 永不自动检查更新；查更新、下载更新、打开 GitHub 仓库每次都弹窗说明并征得同意，单次瞬时联网用完立即断开连接，CLI 保持零联网 |
| **不上传** | 不采集、不上传任何机器信息、文件路径或扫描结果；报告文件只写到本地磁盘 |
| **只读扫描** | 扫描阶段不写磁盘、不改注册表，误操作零成本 |
| **删除前分层兜底** | 配置类每项导出 `.reg` / `.xml` / JSON 清单，普通文件 / 目录进回收站；清空回收站后快照与一键恢复无法还原文件 |
| **无自动更新** | 已禁用上游自动更新通道，只有你手动从 Releases 升级 |
| **无广告无捆绑** | 单文件、零依赖、不注册开机项、不写系统服务 |

> 脚本是纯文本 PowerShell，可自行逐行审计；配置类删除（注册表 / 计划任务 / PATH / 服务 / 防火墙）在 `WinTrashBackups\<时间戳>\` 有逐项导出备份，普通文件 / 目录以回收站兜底，清空回收站后无法从快照或一键恢复取回。

---

## 参与与反馈

- **觉得好用**：给仓库点个 ⭐ Star，让更多人看到国产软件残留清理这件事。
- **发现误报 / 漏报**：开 [Issue](https://github.com/YukoZ1227/WinTrash-CN/issues) 描述软件名与残留路径，或用「规则编辑器」把它做成内置规则提 PR。
- **想要新厂商规则**：按上面《自定义国产软件规则》的格式写 `wintrash.cn-rules.json` 即可，不必改代码。
- **安全软件误报**：见下方《安全软件误报说明》，不要因此关闭实时防护。

---

## 许可与署名

本项目基于 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash) 二次创作，遵循 **MIT License**：

- 上游版权：© 2026 HASOFTWARE (hoanganhdev)
- 本 fork 修改部分：© WinTrash-CN contributors

完整许可见 [LICENSE](LICENSE)，衍生说明见 [NOTICE.md](NOTICE.md)，变更记录见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。

感谢上游作者 HASOFTWARE 提供的优秀工具与安全设计。