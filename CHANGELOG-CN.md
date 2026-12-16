# Changelog（WinTrash-CN fork）

版本号方案：自 v1.6.0 起使用独立语义化版本（`MAJOR.MINOR.PATCH`）；v1.5.0 之前曾用 `<上游版本>+cn.<n>`。上游变更见上游原文 `CHANGELOG.md`。

## [1.8.1] - 2026-12-16

完成设计文档 §6.2 B 档中的 **B5：多语言补全（日 / 韩 / 繁体中文）**。界面语言从 4 种扩展到 7 种，控制台与 WPF 图形界面同步。

### 新增

- **三套新语言**：日本語（`ja`）、한국어（`ko`）、繁體中文（`zh-TW`）加入控制台 i18n（每种 156 键，与 `en` 键集完全一致）与 WPF GUI 文案（每种 105 条界面文案 + 21 个分类名）。
- **统一语言运行时**（`src/10-i18n/i18n.ps1` 末尾）：`$script:LangOrder` / `$script:LangNames` 统一维护语言清单，`Get-LangCode` 归一化语言码（`zh-tw` / `zh_Hant` → `zh-TW`，`ja-JP` → `ja`，`ko-KR` → `ko`，`zh-cn` → `zh`），`Get-LangTable` 返回已合并回退的完整表，`Write-LangFallbackNotice` 在控制台提示一次。
- **回退策略明确**：缺键先回退中文、再回退英文，保证界面永不为空；未知语言代码回退中文并提示一次「无法识别的语言代码」。
- **GUI 语言切换数据驱动**：设置视图的语言下拉改为按 `$script:LangOrder` 生成，不再硬编码 4 项；`Get-GuiLangLabel` 按当前语言翻译 20 个扫描分类名，`Get-GuiKindLabel` 复用 i18n 的删除方式表。
- **中日韩字体回退**：新增 `Get-GuiFontStack`，日语走 Meiryo UI / Yu Gothic UI / MS Gothic，韩语走 Malgun Gothic / Gulim，繁体中文走 Microsoft JhengHei UI；等宽字体（路径、目标列）同样按语言切换。
- **向导语言菜单**：交互式向导的语言选择改为数据驱动 7 项，中文置顶；`-Language` 参数的取值扩展为 `vi en zh ru ja ko zh-TW`。

### 验证

- 7 种语言的 i18n 表各 156 键、GUI 表各 105 键 + 21 分类名，键集与 `en` 逐一相同，无缺失、无多余、无重复。
- 本机仅有 Pester 3.4.0 且 PowerShell Gallery 不可达，无法安装 Pester 5；新增 `build/_minipester.ps1`（最小 Pester 5 兼容测试台）离线跑通仓库测试：`total=79 passed=79 failed=0`（新增 3 条 B5 断言：7 语言键集一致、LangOrder 与 i18n 表一一对应、归一化表键集完整、语言码归一化）。
- 功能自测：`Get-LangCode` 归一化、`Get-LangTable` 缺键回退与未知码回退、GUI 文本/分类名/字体栈按语言切换、XAML 解析均通过。
## [1.8.0] - 2026-12-15

完成设计文档 §6.2 C 档首项 **C1：WPF 图形界面**，并修复一处防火墙扫描性能问题。

### 新增

- **C1 WPF GUI（`-Action gui`）**：零依赖单文件图形界面（Windows PowerShell 5.1 自带 PresentationFramework，无需安装任何组件），同进程复用现有 20 个扫描模块，控制台版全部能力保持不变。界面含五个视图：
  - **扫描结果**：DataGrid 展示级别 / 名称 / 类别 / 目标 / 溯源（B2）/ 大小 / 删除方式，支持搜索、按级别筛选、按类别 chip 过滤、行内复选框；右侧 **B4 影响面预览面板实时联动**（勾选即汇总项数、MB、类别分布、删除方式分布、管理员权限需求、大项警示）。
  - **备份与恢复**：列出 `WinTrashBackups\` 备份目录，一键恢复（注册表 `.reg` 导入、计划任务 XML 回建、PATH 快照还原）。
  - **忽略列表**：查看 / 移除 / 清空永久忽略条目（与 `wintrash.ignore.json` 共用同一份数据）。
  - **报告与导出**：直接导出 HTML / CSV / JSON 三种报告。
  - **设置**：界面语言切换（中 / 英；越 / 俄界面文案回退英文，扫描引擎输出仍走原四语 i18n），应用后自动重开窗口。
  - 后台 runspace 执行扫描与清理，界面不卡顿并带进度遮罩；非管理员勾选了需提权项时，自动写入 `pending-clean.json` 并以 `RunAs` 重启窗口接续清理。
- 交互菜单（向导模式）新增「打开图形界面（WPF GUI）」入口。

### 修复

- **防火墙扫描在规则缺失 exe 的机器上极慢**：原实现对每条缺失 exe 的规则单独调用一次 `Get-NetFirewallRule`（852 条时约 10 分钟，实测 100 条 68.5 秒）。改为懒加载全量规则哈希表后按 `InstanceID` 一次查表，同机扫描降至约 6 秒，发现数量不变（852 条）。

### 验证

- 构建产物 400128 字节，PowerShell 5.1 Parser 0 错误；wt-smoke 回归全通过（v1.7.0 的 B1/B2/B4 断言、CSV 9 列、Firefox 解析器均无回归）。
- 真机 GUI 验证（UI Automation）：窗口 1340×820 正常渲染；全量扫描 921 项 / 164 MB / 57.1 秒；全选后影响面面板正确汇总「已选 902 项 · 约 164 MB」并标出 870 项需管理员；五个视图切换、确认弹窗（含备份说明与条目清单）、级别下拉、类别 chips 均正常。

## [1.7.0] - 2026-12-02

完成设计文档 §6.2 B 档中的三项：**B1 Firefox 扩展残留、B2 卸载残留溯源报告、B4 清理前影响面预览**（B3 / B5 / B6 留待后续）。

### 新增

- **B1 Firefox 扩展残留扫描**：`BrowserExt` 模块现在同时覆盖 Firefox，按 Profile 逐个检查 `%APPDATA%\Mozilla\Firefox\Profiles\<p>\`：孤儿 `.xpi` / 解包扩展目录（磁盘有、`extensions.json` 无登记）、`extensions\tmp` 安装中断残留、幽灵登记（登记为 `app-profile` 但文件缺失，只报告不改配置）、孤儿 `moz-extension+++<uuid>` 存储；Firefox 本体已卸载但整个数据目录仍在时整体报告。`parent.lock` 存在且 Firefox 进程存活时跳过该 Profile。
- **B2 卸载残留溯源报告**：`Add-Finding` 新增 `Source` 字段，BrowserExt / CnVendor / Uninstall / Services / AppPaths / Startup 各扫描点标注判定依据（如「卸载表键: …」「服务键: …」「extensions.json 无此登记: …」「在场判定: …」「目录最后写入 yyyy-MM-dd」）；HTML 报告明细表新增「溯源 Trace [B2]」列，CSV 新增「溯源 Trace」列（8→9 列），JSON 新增 `source` 字段。
- **B4 清理前影响面预览**：主清理流程勾选后、删除前先展示「将清理 N 项 | 约 X MB」、按类别与删除方式分布、是否需要管理员、大于 1 GB 大项警示及前 5 条溯源依据样例，回车后才开始清理。

### 验证

- 构建产物 303584 字节，PowerShell 5.1 Parser 0 错误。
- Firefox 解析器单测通过（extensions.json `addons` 映射、prefs.js `extensions.webextensions.uuids` 提取）；真实机 Firefox 扫描 9 条发现。
- CSV 9 列 / JSON `source` / HTML 溯源列 / B4 预览渲染全部验证正常。

## [1.6.1] - 2026-12-01

### 修复

- **`Expand-SafePath` 在占位符可展开时仍会拼出垃圾路径**：原实现先 `ExpandEnvironmentVariables`、再检查是否残留 `%`。在 CI（`windows-latest`）这类 `%ProgramFiles(x86)%` 正常存在的机器上，`C:\Users\x\%ProgramFiles(x86)%\a.exe` 被展开成 `C:\Users\x\C:\Program Files (x86)\a.exe` —— 展开后已无 `%`，防护被绕过。现改为**展开前**先判定「占位符不在路径开头就直接判不可解析」，与变量是否存在无关。
- **两条测试断言依赖本机环境**：`%SystemDrive%` 在 CI runner 上是有效变量，原断言「`%SystemDrive%` 必须展开失败」在 CI 必然失败。改用确实不存在的变量名 `%WinTrashDefinitelyNotAVariable%`，并补充「占位符在路径中段、且变量存在时仍必须返回 `$null`」的回归断言。

### 验证

- 在「所有标准环境变量都存在」的 CI 等价环境中：12 项路径断言全部通过。
- 在本机原环境（`$env:APPDATA` 等为空）中：同一批断言全部通过，20 个扫描模块无回归（914 条发现）。
- 构建产物 284342 字节，PowerShell 5.1 Parser 0 错误。

## [1.6.0] - 2026-12-01

首个独立语义化版本。相比 v1.5.0-cn.6c，本版完成设计文档 §6.2 的 **A 档五项**，并做了一轮路径健壮性加固。

### 新增

- **A1 国产软件规则 15 → 45 家**：规则包扩到 45 家厂商（企业微信 / 腾讯会议 / QQ 音乐 / QQ 浏览器 / 腾讯视频 / 腾讯电脑管家 / QQ 拼音 / 腾讯微云 / 网易云音乐 / 哔哩哔哩 / 剪映 / 搜狗输入法 / 搜狗浏览器 / 百度输入法 / 有道词典 / 有道云笔记 / 印象笔记 / 语雀 / 火绒 / 金山毒霸 / 2345 全家桶 / 驱动精灵 / 傲游 / 夸克 / UC 浏览器 / 坚果云 / 阿里旺旺 / 斗鱼 / 逍遥模拟器 / 夜神模拟器 等）。
- **修正 5 家厂商的「在场判定」缺陷（A1 的一部分）**：钉钉 / 飞书 / 阿里云盘 / 123 云盘 / 豆包 原先把 **数据目录** 也当作安装目录来判定「软件还在」，而数据目录正是要清理的对象 —— 于是这几个厂商的规则永远命中不了（死规则）。现改为「安装目录存在 或 卸载表 DisplayName 命中」才判定在场，数据目录只作清理目标。
- **A2 扫描结果导出**：新增 `-Action export`，只读扫描后输出 `wintrash-findings_yyyyMMdd_HHmm.csv`（8 列，Excel 可直接打开，UTF-8 BOM）与 `.json`（含 tool / version / host / isAdmin / categories 汇总），便于存档、比对与上报。
- **A3 管理员自检**：启动后常驻一行权限提示（`-Action` 直跑与菜单两个入口都有）；非管理员时明确说明将被跳过的扫描面（服务 / 计划任务 / 全机注册表 / 防火墙 / Defender 排除项 / 其他用户配置）。
- **A4 忽略列表管理器**：新增 `-Action ignore-manage`，列出 `wintrash.ignore.json` 里已永久忽略的条目，可按编号移除，也可一键清空，不必再手改 JSON。
- **A5 报告增强**：HTML 报告新增 ① 按类别占比饼图（纯 CSS `conic-gradient`，无外部资源、离线可用）② 明细按类别折叠（`<details>`，首个分类默认展开）③ 深色模式（`prefers-color-scheme`）④ 副标题显示运行权限。

### 修复

- **忽略列表读取在 PowerShell 5.1 下返回嵌套数组（上游遗留缺陷）**：`Get-IgnoreList` 写成 `return @(Get-Content … | ConvertFrom-Json)`，在 PS 5.1 里会把整个数组包成一个 `System.Object[]` 元素，导致 `@(Get-IgnoreList)` 只有 1 项 —— 清理界面的忽略过滤与忽略列表管理器都读到错的条目数。改为先把管道结果赋给变量，再 `return @($变量)` 返回扁平数组。
- **忽略列表写回不再产生重复项**：`Save-IgnoreList`（A4）写回时按顺序去重，避免同一 id 被写入多次。
- **JSON 导出改为 UTF-8 带 BOM**：PowerShell 5.1 的 `Get-Content -Raw` 按 ANSI 解码无 BOM 文件，会把中文读成乱码并让 `ConvertFrom-Json` 直接报错。
- **环境变量缺失或异常时不再崩、也不再凭空造目录（路径健壮性）**：新增 `Expand-SafePath` 与 `Get-SafeFolderPath` 两个 helper。

  `Expand-SafePath`：展开 `%VAR%` 后若仍残留未展开占位符（典型如 `%SystemDrive%` —— Windows 并不支持这个变量，`ExpandEnvironmentVariables` 会原样返回它）一律判为不可解析并返回 `$null`，绝不把带占位符的字符串当相对路径交给 `Test-Path` / `Get-ChildItem`；占位符出现在路径中段（安装程序写坏的快捷方式）同样判不可解析，避免把绝对根拼进路径中段产生更离谱的假路径。

  `Get-SafeFolderPath`：不信任 `$env:`，按「环境变量 → 已知文件夹 API（`[Environment]::GetFolderPath`）→ 系统默认根」三级解析 `AppData` / `LocalAppData` / `ProgramData` / `ProgramFiles` / `ProgramFiles(x86)` / `UserProfile` / `SystemRoot`。

  已接入 17 处扫描点：Path、EnvVars、AppPaths、Shortcuts、Firewall、Defender（排除路径 / 排除进程）、NativeMsg、Tasks、Folders、Docker、WSL、BrowserExt、devscan（15 条工具链缓存 + 提权判定）、CnVendor（在场判定 + 目录规则）、flows（临时目录 / Downloads）、license、`Resolve-CommandPath`。

### 验证

- 本机（Windows 10 / PowerShell 5.1）实测：CnVendor 命中 13 条残留，逐条比对卸载表与安装目录，**0 误报**；已安装的 微信 / QQ / WPS / 百度网盘 / 夸克 / 搜狗输入法 / 360 / MuMu 等均被正确抑制。
- 全量扫描 20 个模块跑通，共 914 条发现；`-Action export` 端到端产出 CSV（8 列、带 BOM）/ JSON（total=914、categories=8）/ HTML（饼图 + 8 个折叠分组 + 深色模式），三种输出均可解析。
- 路径健壮性针对性验证（构造 `$env:APPDATA` / `$env:USERPROFILE` / `$env:ProgramFiles` / `$env:ProgramData` 全为空的环境）：修复前 Folders / Docker / WSL / BrowserExt 四个模块直接抛 `无法将参数绑定到参数“Path”，因为该参数是空值`；修复后 20 个模块全部跑完，无一报错。
- `%SystemDrive%` 类路径一律判不可解析，工作目录不再产生 `%SystemDrive%\ProgramData\Microsoft\Windows\Caches\...` 假目录树（该现象已实证为 PowerShell 5.1 在 `ProfileList\ProgramData=%SystemDrive%\ProgramData` 的机器上的宿主行为，并非本工具写入 —— 裸跑 `powershell -Command "exit 0"` 同样复现，cmd.exe 不复现）。
- 断言：A 档 19 项 + 路径健壮性 14 项，共 33 项全部通过；构建产物 283 KB，PowerShell Parser 0 错误。

## [1.5.0+cn.6] - 2026-11-30

### 新增
- **Logo 加 CN 品牌标识**：启动横幅渲染为 `HASOFTWARE CN`（新增 C / N 点阵字形）；窗口宽度不足时自动退回 `HASOFTWARE`，不影响窄终端。
- **中文优先**：语言菜单「中文」置顶为 1；未指定 `-Language` 时默认 `zh`（原默认 `vi`）。
- **非管理员权限提示**：非管理员运行 `scan` / `clean` 时，扫描前与扫描结束各提示一次——说明服务/计划任务/系统注册表/防火墙/Defender/其他用户资料等位置会被跳过或无法访问，并给出「右键 PowerShell → 以管理员身份运行」的具体做法。四语言同步。
- **设计文档转正式版**：`docs/需求设计文档-v0.1.md` → `docs/设计文档.md`（v1.0 正式版），新增 §6 后续拓展规划（A/B/C/D 四档共 20 项，含成本与风险评估）与 §7 里程碑交付记录。

### 修复
- **全盘扫描刷红色报错**：无权限目录（如 `C:\WINDOWS\system32\config\systemprofile\...\WindowsApps`）会让 `Test-Path` 抛 `Access is denied`，`-ErrorAction` 无效、控制台被红色报错刷屏。新增 `Test-PathSafe` 助手（try/catch 包裹，区分「不存在」与「无权限」），应用于 Path / EnvVars / Defender 三个模块；**「无法访问」不再被误判为「死链」**，同时消除噪音。

### 验证
- 构建产物 247727 字节；PowerShell 解析 0 错误；四语言包键完全一致；20 模块冒烟通过。
- `Test-PathSafe` 实测：systemprofile 路径返回 `denied=True`（不报错、不误报），不存在的路径返回 `exists=False, denied=False`。

### 修复（用户实测反馈）
- **Logo 渲染崩溃**：`HASOFTWARE CN` 里的空格没有对应字形，`$glyphs[' ']` 返回 `$null`，索引时抛 `NullArray`（每行一次、共 5 次红色报错，Logo 中间缺一段）。已补 `' ' = @('     ', ...)` 空格字形，并增加兜底：任何未知字符按空格处理（`if ($null -eq $g) { $g = $glyphs[' '] }`），杜绝同类崩溃。
- 非交互模式（输出重定向）的简版横幅同步改为 `=== HASOFTWARE CN ===`。
- 验证方式改为「从构建产物提取字形表 + 跑真实渲染循环」：空格键存在、5 行各 78 字符、渲染错误 0。

## [1.5.0+cn.5] - 2026-11-30

### 修复
- **Pester 用例与实现脱节**：`tests/WinTrash.Tests.ps1` 仍断言「恰好 18 个扫描模块」，v1.5.0+cn.4 增加 BrowserExt / CnVendor 后测试必然失败；已改为断言 20 个并新增两个模块的存在性检查。

### 修改（本地化收尾）
- **授权检查的法律提示按语种本地化**：中文包改为引用《著作权法》第五十三条、《计算机软件保护条例》第二十四条与《刑法》第二百一十七条；越南语 / 英语 / 俄语包原先硬绑越南法令（NĐ 131/2013、NĐ 341/2025、越南盾罚款），已改为中立表述「依你所处司法辖区的知识产权法处理」，避免对非越南用户给出错误法律信息。
- 中文购买引导修正：`microsoft.com/vi-vn` → `microsoft.com`；「几美元」→「几十元的『企业版永久激活』」；补充 OEM 随机版说明。
- 中文更新提示 `UpdateWhatsNew` 的「（越南语）」改为「（中文）」，与实际输出一致。

### 验证
- 构建产物 243944 字节；PowerShell 解析 0 错误；20 模块冒烟通过。
- 全量动作回归（`-Language zh`）：`scan`（903 findings / 344s）、`license`、`temp`、`restore`、`devscan`、`ram` 六个入口全部跑通，控制台输出均为中文。

## [1.5.0+cn.4] - 2026-11-30

### 新增
- **CnVendor 中国软件残留扫描（M3 起，新增第 19 个扫描模块）**：内置 15 家国产软件规则包（微信 / QQ·TIM / 钉钉 / 飞书 / WPS·金山 / 迅雷 / 百度网盘 / 阿里云盘 / 123 云盘 / ToDesk / 向日葵 / 豆包 / 雷电模拟器 / MuMu 模拟器 / 360 系），数据驱动、无需改代码即可扩展；支持用脚本同目录的 `wintrash.cn-rules.json` 整体覆盖内置规则。
  - 判定采用「应用是否仍安装」前置检查：卸载表 DisplayName 正则 + 安装目录存在性，二者都不命中才判定为已卸载残留，避免把在装软件的数据目录当残留误删。
  - 规则类型：残留目录（`RecycleDir` 走备份/回收站）、注册表项（`RegKey` 导出备份）、残留服务（`Service`）、失效 URL 协议（`ProtocolKey`）。
  - 与既有模块去重：目标路径已被 Folders / VendorReg 等模块上报（含父子前缀关系）或同名服务/协议已上报时跳过，不产生重复条目。
- **BrowserExt 浏览器扩展残留扫描（新增第 20 个扫描模块）**：Chrome / Edge / Brave / Vivaldi / Opera 的 `User Data` 下，比对 `Preferences` 登记的扩展与 `Extensions` 目录实际存在，输出四类发现：整目录型残留（浏览器已卸载）、孤儿扩展目录（有目录无登记）、幽灵登记（有登记无目录，只报告不改写）、旧版本堆积（Info）。
  - 只读 `Preferences`：v1 永不改写该文件（Chromium 有 HMAC 校验，误写会导致浏览器重置配置），幽灵登记仅报告。
  - 运行中的浏览器 Profile 自动跳过（`lockfile` / `SingletonLock` + 进程存活检测），避免清理正在使用的扩展数据。
  - 孤儿扩展的关联存储（`Local Extension Settings`、IndexedDB）一并识别，随扩展目录清理。

### 变更
- 扫描模块数 18 → 20：四语言 `MenuScan` 文案、文件头文档、`$scanModules` 注册表、`build/manifest.json` 同步更新。
- 构建产物由 `build/merge.ps1` 按新 manifest 合并，仍为单文件 `WinTrash.ps1`。

### 说明
- 两个新模块均为只读扫描，命名与严重度沿用上游体系（High / Medium / Info），所有删除动作仍走「人工勾选 → 备份 → 清理」管线。
- 规则包中的路径/服务/协议名统一走环境变量展开与存在性检查，未命中的规则静默跳过。

## [1.5.0+cn.3] - 2026-11-27

### 修改
- **扫描发现条目全面汉化（M2b）**：19 个扫描模块 + 开发环境扫描（`40-scan`、`45-dev`、`70-extras/license`、`50-remove`）共 39 处发现条目的 Name/Detail 文案由越南语硬编码改为中文，覆盖 Path / Tasks / WSL / Docker / Certs / Defender / Firewall / Folders / IFEO / NativeMsg / EnvVars / Protocols / Services / Shortcuts / Startup / Uninstall / VendorReg / AppPaths / devscan / license 等模块；报告详情列与控制台明细均已中文化。
- 错误与提示文案汉化：移除流程 throw 消息、reg import 失败提示、自更新校验消息、非交互用法说明。
- 四语言包 `NoteVi` 提示更新为「发现条目的技术详情已汉化为中文」。

### 说明
- 文案保留英文术语与命令/路径原文（WSL distro、docker system prune 等），面向中国用户的直读体验。
- 上一版（`1.5.0+cn.2`）已知限制已全部处理完毕。

## [1.5.0+cn.2] - 2026-11-27

### 修改
- HTML 报告框架中英双语化（`Export-HtmlReport`）：页面语言 `zh-CN`，标题、副标题、汇总/详情表头、严重度徽章改为中英双语（类别 Category / 高危 High / …）。报告文件名与数据结构不变。
- 扫描进度行文案 i18n 化：原「phát hiện」为越南语硬编码，新增语言包 key `Found`（vi/en/zh/ru 四包同步添加），控制台扫描进度随所选语言显示。
- 四语言包 `NoteVi` 提示文案更新：报告框架已双语，发现条目的技术详情仍为越南语（来自上游扫描模块）。

### 已知限制（下一提交处理）
- 18 个扫描模块的发现条目 Name/Detail 文案仍为越南语硬编码（上游内容），在报告详情列与控制台明细中可见；计划在 `1.5.0+cn.3` 逐模块汉化。

## [1.5.0+cn.1] - 2026-11-27

### 新增
- 合规文件：NOTICE.md（衍生声明）、本文件（fork 变更记录）；README 首屏 fork 署名。
- 设计文档 `docs/需求设计文档-v0.1.md`：三大方向（中国适配 / 模块化 / BrowserExt）设计与验收标准。

### 修改
- **禁用上游自更新通道**（设计文档 §6.1）：`$script:UpdateRawBase` 置空；`Test-UpdatePrompt` 在基址为空时直接跳过并提示「fork 版暂无更新通道」。原因：上游更新会用上游单文件覆盖本仓库根目录脚本，导致 fork 修改丢失。fork 建立自己的发布通道后将基址指向 fork raw 地址即可恢复。

### 重构（零行为变更）
- 源码按功能切分为 `src/` 模块树（00-header / 10-i18n / 20-ui / 30-core / 40-scan / 45-dev / 50-remove / 60-flows / 70-extras / 80-main），`build/merge.ps1` 按显式清单合并为根目录 `WinTrash.ps1`。
- 切分与合并经字节级一致性验证：合并产物 = 上游源码 + fork 头部横幅（自更新补丁区域除外）。
- 保留上游 Pester 用例原样并通过；根目录产物沿用上游文件名 `WinTrash.ps1` 以保持 tests/ 与 CI 路径兼容。
