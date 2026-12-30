# Changelog（WinTrash-CN fork）

版本号方案：自 v1.6.0 起使用独立语义化版本（`MAJOR.MINOR.PATCH`）；v1.5.0 之前曾用 `<上游版本>+cn.<n>`。上游变更见上游原文 `CHANGELOG.md`。

## [1.9.4.1] - 2026-12-30

主题「可选更新与社区入口（E4）」：在不改变「扫描清理不联网」底线的前提下，提供**每次先问、单次瞬时联网、用完立即断开**的可选更新检查，以及侧栏点 Star 入口与整包 zip 发布形态。
> 版本号说明：本版在 `v1.9.4` 之后使用四段补丁号 `1.9.4.1`（`1.9.4.1 > 1.9.4`）。软件内版本比较统一补齐四段再比较，因此从 `v1.9.4` 检查更新能正确识别 `v1.9.4.1` 为新版，且不会把已安装 `1.9.4.1` 的用户降级到远端 `v1.9.4`。

### 新增

- **E4 可选更新检查（`src/70-extras/selfupdate.ps1`、`src/70-extras/gui.ps1`）**
  - 入口在 GUI 左侧「设置」→「版本与更新」→「检查更新」；永不后台自动检查、不记住联网授权。
  - 每次点击弹三选一确认框：① 同意联网查版本（先说明「只查询一次，查完立即断开连接」）② 手动跳转更新（不联网，用浏览器打开 Releases 页）③ 取消。
  - 单次瞬时联网：`Get-WtLatestReleaseInfo` → `Invoke-WtHttpGetOnce` 用 `HttpWebRequest` 仅请求 `https://api.github.com/repos/YukoZ1227/WinTrash-CN/releases/latest`，带 `WinTrash-CN` User-Agent、8 秒超时、TLS 1.2、`KeepAlive = $false`（`Connection: close`），`finally` 立即 `Close()` 响应与流并恢复 TLS 设置；不留 `WebSession`、不轮询、不重试、不起常驻进程。
  - 查到新版后再由用户二选一：「联网下载更新包」或「手动跳转更新」（用浏览器打开 Releases 页自行下载）。下载同样单次瞬时联网、用完即断；只精确下载 `WinTrash-CN-<版本>.zip`，SHA256 优先取 GitHub API 资产自带 `digest`，缺失时再读一次 `SHA256SUMS.txt` 兜底，两者都没有则不代下载。
  - 下载只到独立暂存目录 `WinTrashUpdates\<版本号>\`（位于 `Get-WtDataDir` 下）解压并打开文件夹，**绝不覆盖运行中的文件**；`Expand-WtSafeZip` 逐条校验解压路径前缀防 Zip Slip 路径穿越；资产 URL 与仓库页面 URL 均过白名单（仅允许本仓库 HTTPS 地址）。Release 无匹配 zip 时只给「手动跳转更新」并提示。
  - GUI 查询与下载均走独立后台 runspace（`Start-GuiBackground`），结果经队列回主线程更新界面，不卡窗口；窗口关闭时清理任务。
- **去 GitHub 点 Star**：侧栏底部新增常驻「⭐ 给作者点 Star」按钮；点击后先弹轻确认框，确认后用系统默认浏览器打开 `https://github.com/YukoZ1227/WinTrash-CN`（PowerShell 本身不发请求）。
- **整包发布打包脚本 `build/package-release.ps1`**：一键执行 `merge.ps1` + 编译两个 exe + 打平铺 zip（内含 `WinTrash.exe`、`WinTrash.Cli.exe`、`WinTrash.ps1`，不多套一层目录）+ 校验 zip 根级条目 + 生成 `SHA256SUMS.txt`，输出到 `dist\`（已加入 `.gitignore`）。

### 变更

- 版本号升至 `1.9.4.1`（`VERSION`、`src/00-header.ps1`）。
- CLI 保持零联网：删除旧 `Test-UpdatePrompt` 每次启动打印的「fork 版暂无更新通道」提示，改为静默返回 `$false`；同时移除不再使用的覆盖式 `Invoke-SelfUpdate` / `Get-RemoteVersion` / `Get-RemoteChangelog`（`Get-ChangelogForUpdate` 保留）。
- 设置页「版本与更新」卡片按用户反馈只保留「检查更新」（移除「打开本仓库」按钮，仓库入口保留侧栏 Star）；更新弹窗各处的「打开 Releases 页」按钮统一更名为「手动跳转更新」，弹窗文案与 7 种语言同步。
- **一键体检「清理本步」改为先复查再清理**：点击后不再直接弹出「确认清理」面板，而是自动勾选本步全部可清理项并跳转到「扫描结果」视图，由用户复查、手动取消不需要的项目后再点「清理选中项…」执行；7 语言提示文案同步更新。
- **自动提权进入管理员模式前补全纯提示**：普通用户确认清理且所选项目含需管理员权限项时，先显示居中提示「即将进入管理员模式 / 部分清理需要管理员权限（N 项），即将进入管理员模式，会弹出 Windows 权限确认」，约 2.2 秒后自动触发 UAC，无需用户再确认；同时把用户复查后的完整勾选集写入 `pending-clean.json`，管理员窗口沿用同一批选择，避免丢掉非管理员项。7 语言新增 `ElevateNoticeTitle` 并更新 `ElevateAsk`。
- 文案口径从「不联网」精确化为「默认不联网 / 扫描与清理全程不联网」：README 徽章改为「零安装·默认不联网」（顺手修掉旧徽章「安装不装」怪措辞），30 秒上手、「它不做的事」、运行环境、隐私承诺表（新增「联网先问你」一行）与 FAQ Q4 同步；README 中 6 处误指 `YukoZ1227/WinTrash` 的旧链接全部改为 `YukoZ1227/WinTrash-CN`（上游 `hasoftware/WinTrash` 声明保留不动），README 第 1、3 行一字未动。
- 7 语言 `GuiText` 键数 `315 → 362`（每语言新增 47 个更新 / Star / 弹窗 / 错误 / 提权提示 / 停止清理键，i18n 不变）。
- 测试累计新增 20 条 v1.9.4.1 回归（版本解析比较、URL 白名单、Release JSON 解析、zip 选择与 SHA256 提取、暂存路径、无 zip / 无哈希离线拒绝且不建目录、Zip Slip 防护、HTTP 单次断开源码断言、7 语言新键齐全、打包脚本 AST、体检清理复查流程、提权提示、取消令牌、真实清理安全停止与逐项日志落盘、`.jsonl` 回滚兼容、Firewall 批量查询结构与确认页口径）；更新 3 处版本断言、`GuiText` 键数断言与 1 条旧体检行为断言。

### 体验与可靠性改进（清理可停止 / 提速 / 口径讲清）

- **清理过程可安全停止 + 逐项增量落盘（`src/50-remove/removal.ps1`、`src/70-extras/rollback.ps1`、`src/70-extras/gui.ps1`）**
  - 清理进度遮罩新增「停止清理」按钮；点击后仅置 `CancellationTokenSource` 取消令牌、按钮置灰显示「正在安全停止…」，后台 `foreach` 在**每项开始前**检查取消，当前项做完即停，绝不在单项中途强杀；已请求停止时不再执行延迟 PATH 改写。
  - 已完成项保留、不自动回滚；未完成项不写 `pending-clean.json`、不自动续跑，终态弹独立「清理已停止」窗口（已完成 X / 未完成 Y / 备份目录）并写 `post-clean` 快照，下次重新扫描复查即可。
  - `cleanup.log` 改为每项完成立即追加；服务 / 防火墙 / 环境变量三类结构化清单改为逐条追加 `.jsonl`、收尾汇总成既有 `.json`；`Get-WtBackupManifest` 在汇总 `.json` 不存在时自动回退读 `.jsonl`，即使直接叉掉进程也不丢已处理项的回滚数据。
- **Firewall 批量查询 + 逐条删除（`src/50-remove/removal.ps1`）**：进入循环前一次性批量取回全部 `Get-NetFirewallRule` 与三类 Filter（Application / Port / Address），按规则名缓存命中；删除仍逐条执行，保住逐项取消检查点与逐项记账。批量缓存不可用时保留原有逐条查询兜底；`reg.exe export`、`.reg` / `.xml` / `PATH_*.txt` 格式与串行顺序不变。
- **确认弹窗与 README 口径讲清「回收站是普通文件唯一兜底」**：7 语言 `GuiText.ConfirmNote` 改为两句话——文件与目录默认送入回收站，清空回收站后无法从快照或一键恢复取回；超过 4 GB 的目录及回收站不可用时的兜底副本在备份目录；注册表 / 计划任务 / PATH / 服务 / 防火墙规则另有导出备份可整批回滚。同步修正 README 第 577 行「所有删除动作都能在备份目录找到对应备份」的错误表述，以及第 20、49、176–177 行、FAQ Q3 与隐私承诺表口径。

### 修复

- **GUI 基础清理整批失败（PowerShell 5.1 `ConvertFrom-Json` 顶层数组嵌套）**：`Start-GuiCleanJob` 把待清理项序列化为 JSON 数组传给后台 runspace，PS 5.1 的 `ConvertFrom-Json -InputObject` 会把顶层数组包成**单个 `System.Object[]`**，原写法 `@(ConvertFrom-Json -InputObject $FindingsJson)` 因此只得到 1 个元素（内含全部 866 项）；`Remove-SelectedFindings` 把整批当成一个 finding，`Category` / `Name` 插值成超长拼接串，`RemoveData.PSPath` 含空值触发 `无法将参数绑定到参数“Path”，因为该参数是空值。`，最终弹窗显示「成功 0 项，失败 1 项」、`cleanup.log` 只有 1 行超长 `FAIL`。
  - 修复 `src/70-extras/gui.ps1` 的 `GuiCleanRunspaceScript`，改用 `ConvertFrom-Json -InputObject $FindingsJson | ForEach-Object { $_ }` 展开管道；同步修复同类的 `pending-clean.json` 提权续跑读取（`gui.ps1`、`src/60-flows/flows.ps1`）与 `Get-IgnoreList`（`src/30-core/findings.ps1`）。
  - `Remove-SelectedFindings`（`src/50-remove/removal.ps1`）入口增加防御性扁平化：遇到嵌套数组先展开再逐项清理，避免任何调用方未展开时整批失败。
  - 新增 3 条回归测试覆盖 JSON 数组往返展开、嵌套数组传入 `Remove-SelectedFindings` 的逐项处理，以及所有数组读取点使用 `ForEach-Object` 展开的静态断言。

### 验证

- 单测：minipester `total=285 passed=285 failed=0`；合并产物 `WinTrash.ps1` AST 0 错误；`GuiText` 7 语言均 362 键；XAML XML 合法，214 个控件名与 210 个 `$refNames` 引用全部匹配。
- 联网与断网实测：本机真实调用 `Get-WtLatestReleaseInfo` 查到远端 `v1.9.4`（3 个散装资产、自带 `digest`），请求结束 500ms 后本进程到 443 端口的 `Established` TCP 连接数为 **0**；非白名单 `http://127.0.0.1:1/...` 在选包阶段即拒绝、零联网；本地 `HttpListener` 验证流式下载 + SHA256 比对 + 安全解压通过。
- GUI 冒烟：真实 WPF 运行并用 UI Automation `invoke()` 触发设置页按钮，三选一弹窗、Star 轻确认、打开仓库轻确认均按预期打开/取消关闭（冒烟时点「取消」，未点「打开浏览器」、未发联网请求；「打开本仓库」按钮与其轻确认在冒烟后按用户反馈移除）。
- 打包验证：`build/package-release.ps1` 全流程跑通，产出 `dist\WinTrash-CN-1.9.4.1.zip`（3 个平铺条目）与 `dist\SHA256SUMS.txt`。
- 未验证 / 未覆盖：GitHub 线上带 zip 资产的完整「下载 → SHA256 → 解压暂存」端到端链路（需先发布带 zip 的 Release）；本机未安装 PSScriptAnalyzer 与 Pester 5+（由 CI 执行）；git 提交 / 打 tag / 上传 Release 由用户手动完成。

## [1.9.4] - 2026-12-29

主题「性能 + 安全闭环」：**M11 受限并行扫描**、**M6 回滚闭环补全**、**E6 `-FailOn` / `-Threshold` 退出码**。默认扫描仍是原有 22 个模块；只读、逐项勾选、强制备份、可回滚、不联网、不一键全清的底线不变。

### 新增

- **M11 受限并行扫描（`src/40-scan/_registry.ps1`、`src/60-flows/flows.ps1`）**
  - `$scanModules` 以 `Serial = $true` 标记 7 个 WMI / 服务 / 系统级模块（Services、Tasks、Firewall、Defender、Docker、WSL、CnVendor）保持串行；其余 15 个纯文件 / 注册表模块在 2–4 路并发 runspace 中执行，按 CPU 自动限流。
  - `Get-WtScanModuleGroups` / `Get-WtParallelWorkerCount` 纯函数分组与限流；`Invoke-ParallelScanBatch` 用共享 `ConcurrentQueue` 动态分发，worker 内 dot-source 合并脚本并各自写 `$script:findings`，主线程合并并过滤空项，队列残留时串行补跑。
  - 默认开启并行，新增 `-NoParallel` 回退全串行；并行池初始化异常自动降级串行。
- **M6 回滚闭环补全（`src/70-extras/rollback.ps1`、`src/50-remove/removal.ps1`、`src/70-extras/snapshot.ps1`、`src/60-flows/flows.ps1`、`src/70-extras/gui.ps1`）**
  - 新增统一回滚核心 `Invoke-WtBackupRollbackCore`，CLI `-Action restore`、`-Action snapshot`、GUI「恢复备份」与「回滚中心」共用。
  - 清理时追加三份结构化备份清单：`services_manifest.json`（启动类型 / 可执行路径 / 依赖）、`firewall_rules.json`（方向 / 动作 / 端口 / 程序 / 配置文件等）、`env_manifest.json`（PATH 之外环境变量条目）；回滚时分别用 `sc.exe create/config`、`New-NetFirewallRule`、`RegistryKey.SetValue` 还原，**不自动拉起服务**。
  - 旧备份目录没有新清单时，仍按 `.reg` / 计划任务 / PATH 原逻辑回滚，完全兼容。
- **E6 `-FailOn` / `-Threshold` 退出码（`src/00-header.ps1`、`src/70-extras/quiet.ps1`、`src/80-main/main.ps1`）**
  - 新增 `-FailOn high|medium|any|score`（默认 `high`）与 `-Threshold`（计数类默认 1，score 默认 90 表示允许的最低评分）；`0` = 未超阈值，`1` = 达到 / 超过阈值，`2` = 参数或扫描错误。
  - `Test-QuietFailArgs` / `Get-QuietThreshold` / `Get-QuietFailCode` 纯函数；`-Quiet` 仍只输出一份 JSON、零副作用，扫描错误写 stderr 不污染 stdout。

### 变更

- 版本号升至 1.9.4（`VERSION`、`src/00-header.ps1`）；`build/manifest.json` 新增 `src/70-extras/rollback.ps1`。
- 7 语言文案键数不变（GuiText 315、i18n 290）。
- 测试新增 12 条 v1.9.4 回归（E6 4 条、M11 3 条、M6 5 条）；更新版本断言与诊断包版本断言。

### 验证

- 单测：minipester `total=262 passed=262 failed=0`；合并产物 `WinTrash.ps1` AST 0 错误。
- 并串行一致性：同一机器 `-Action scan -Quiet` 并行 934 项 vs `-NoParallel` 934 项，ID 集合逐条完全一致。
- 提速实测：1.9.3 串行基线 74.3 s；1.9.4 并行 54.0–61.3 s，`-NoParallel` 64.8 s（约 20%–27% 提速，依机器负载波动）。
- 退出码实测：`-FailOn high -Threshold 100000` → 0；默认 high → 1；`-FailOn bad` / `-Threshold 0` / `-Quiet -Action health` → 2。
- 未验证：管理员权限下真实防火墙规则 / 服务清理后的完整回滚、真实桌面逐项点击、exe 重新打包；git 提交 / 打 tag / 上传由用户手动完成。

## [1.9.3] - 2026-12-29

主题「易用与覆盖」：**E7 `-DataDir` 便携数据目录**、**E5 脱敏诊断包**、**E8 厂商规则扩充至 87 家与 `-Action rules` 自检**、**M5 字体 / 文件关联只读审计**。默认全量扫描仍只跑原有 22 个模块，耗时与 v1.9.1 持平；新模块按需、只读、不联网、不改写 `UserChoice`。

### 新增

- **E7 `-DataDir` 便携数据目录（`src/00-header.ps1`）**
  - 新增 `Get-WtDataDir` 统一解析数据根目录：显式 `-DataDir` > 脚本同目录（可写探针检测）> `%LOCALAPPDATA%\WinTrash-CN` 自动回退；解决脚本放在 `Program Files` 等只读位置时报写入失败的问题。
  - 备份、快照、报告、扫描历史、诊断包、忽略列表、自定义规则、计划任务配置与 GUI 偏好全部跟随数据目录；GUI 与控制台两处 UAC 提权均把 `-DataDir` 传给管理员进程，避免提权后数据目录不一致。
- **E5 `-Action diagnose` 脱敏诊断包（`src/70-extras/diagnose.ps1`）**
  - 新增 `Hide-WtSensitiveText` / `Get-WtDiagnoseInfo` / `Format-WtDiagnoseText` / `New-WtDiagnosePackage` / `Invoke-FlowDiagnose`：收集版本、系统、权限、语言、配置存在性、备份 / 快照 / 历史数量与最近 3 批 `cleanup.log` 尾部，打 zip（`diagnose.txt` + `system.json`）。
  - 用户名、计算机名与 `C:\Users\<用户名>`（含正斜杠形式）自动替换为 `<user>` / `<computer>`；不联网、不上传、不含扫描结果。GUI「报告与导出」页新增「生成诊断包」卡片。
- **E8 规则扩充 45 → 87 家 + 自检（`src/40-scan/CnVendor.ps1`）**
  - 按设计文档候选清单新增 42 家厂商：抖音、快手、小红书、爱奇艺、优酷、芒果 TV、酷狗、酷我、咪咕音乐、讯飞 / 微信输入法、鲁大师、驱动人生、联想 / 华为 / 荣耀电脑管家、WeGame、UU 加速器、天翼云盘、115、腾讯 / 金山文档、思源笔记、贝锐蒲公英、AnyDesk、RustDesk、TeamViewer、Zoom、喜马拉雅、QQ 影音、格式工厂、万兴、福昕、米哈游、京东、拼多多、Steam / Epic 等。
  - 新增 `Get-CnVendorRulesCheck` / `Show-CnVendorRulesCheck` / `Invoke-FlowVendorRules` 与 CLI `-Action rules`（只读）：列出全部厂商、在场判定、规则数与命中数，不写扫描历史与 HTML 报告。
- **M5 字体 / 文件关联只读审计（`src/70-extras/assoc.ps1`）**
  - 独立按需模块，不进 `$scanModules`；新增 `Get-AssocAuditEntries`（纯函数）、`Get-AssocAudit`、`Show-AssocReport`、`Invoke-FlowAssoc` 与 CLI `-Action assoc`。
  - 检查 4 类残留：缺失字体文件的登记、用户字体目录孤儿字体、`.ext` 默认 ProgID / 打开命令指向丢失程序、`HKCR\Applications` 与 `OpenWithProgids` 失效登记；5 秒预算 + 200 条上限。
  - **全程只读**：不改写 `UserChoice`（带 Hash 校验）、不删除任何登记；GUI「一键体检」页新增「字体与文件关联」按钮与只读结果面板（按类别均衡展示）。

### 变更

- 版本号升至 1.9.3（`VERSION`、`src/00-header.ps1`）；`ValidateSet` 增 `assoc` / `rules` / `diagnose`，`main.ps1` 分发与控制台菜单同步；`build/manifest.json` 新增 `src/70-extras/diagnose.ps1` 与 `src/70-extras/assoc.ps1`。
- 7 语言文案同步：i18n +3 键（菜单）、GuiText +10 键（诊断包卡片 + 字体与文件关联面板），7 语言键集一致（GuiText 315、i18n 290）。
- 测试新增 15 条 v1.9.3 回归；放宽 v1.9.2 空间分析本地化测试中过紧的 `0.01s` 预算至 `0.5s`，避免负载波动导致偶发失败。

### 验证

- 单测：minipester `total=250 passed=250 failed=0`（原有 235 + v1.9.3 新增 15）。
- 合并产物 `WinTrash.ps1` AST 0 错误；XAML XML 合法；197 个引用控件齐全；7 语言键集一致。
- CLI 冒烟：`-Action diagnose`（生成脱敏 zip）、`-Action assoc`（本机 816 字体登记 / 859 扩展名 / 1.12 s）、`-Action rules`（87 家自检）与 `-DataDir` 均正常。
- 未验证：真实桌面 GUI 逐项点击与 UAC 提权后的后台任务、exe 重新打包；git 提交 / 打 tag / 上传由用户手动完成。

## [1.9.2] - 2026-12-25

战略投入三项：**M1 C 盘空间分析**、**M3 UWP / Appx 孤儿目录审计**、**M9 体检评分与趋势**。三项均按需触发，默认全量扫描仍只跑原有 22 个模块，耗时与 v1.9.1 持平；新模块只读统计或必须走既有人工确认 / 备份 / 回收站流程，不联网、不一键全清、不自动删除启动项或 Appx 包。M11 扫描并行化顺延。

### 新增

- **M1 空间分析（`src/70-extras/space.ps1`）**
  - CLI 新增 `-Action space`（只读报告），GUI 侧栏新增第 11 个视图「空间分析」。
  - 按需后台统计 9 类缓存占用：用户 Temp、Windows Temp、CrashDumps / WER、Windows Update 缓存、传递优化、缩略图 / 图标缓存、CBS 日志、Prefetch、休眠文件 / Windows.old / WER（仅提示）；并列出最大文件 Top 20。
  - 10 秒共享时间预算 + 每类文件数上限，超预算即停止并标注「部分统计结果」；实测本机约 4.94 s。
  - 仅用户 Temp / Windows Temp / CrashDumps 中超过 24 小时的文件可勾选，且必须走既有确认面板、备份与回收站流程（`Remove-SelectedFindings`），无「一键全清」。
- **M3 UWP / Appx 孤儿目录审计（`src/40-scan/Appx.ps1`）**
  - 按需模块，不进入 `$scanModules`；CLI 新增 `-Action appx`，GUI「一键体检」页新增「Appx 孤儿目录审计」按钮与结果面板。
  - 管理员自动 `Get-AppxPackage -AllUsers`；非管理员降级为当前用户并明确标注；枚举失败逐项跳过并降级，不中断。
  - `Microsoft.*` / `Windows.*` / `MicrosoftWindows.*` 系统包白名单；对账 `%LOCALAPPDATA%\Packages\<PackageFamilyName>` 列出孤儿目录；发现 `.vhdx` 仅提示（可能是 WSL 数据）。
  - 全程只读，GUI 仅提供「打开目录」以便自行核对，不提供删除 Appx 包或目录的操作。
- **M9 体检评分、趋势与战报（`src/70-extras/health.ps1`、`src/30-core/findings.ps1`）**
  - 0–100 清洁度评分 + 等级（A/B/C/D）+ 扣分明细，权重公开可解释：安全审计类 -3/项（上限 25）、其他高危 -2/项（上限 30）、其他中危 -1/项（上限 15）、残留 >500 MB 每 500 MB -2（上限 10）、可清理项 >20 每 5 条 -1（上限 10）。
  - `ScanHistory\scan_*.json` 扩展 `Count` / `SizeMB` / `High` / `Score` 字段并兼容旧文件（旧文件标「旧格式」）；GUI 扫描也写历史；体检页与 `-Action health` 末尾展示最近 12 次趋势。
  - 清理战报按 `cleanup.log` 汇总累计批次数、成功与失败项数，**不估算释放体积**（回收站与重复清理会让体积相加失真）。
- **7 种语言文案**：i18n 追加 55 键（M1 / M3 / M9，含 9 类占空间位置的用户可读名称与条目格式），GuiText 追加 32 键（空间分析视图 / Appx 面板，含勾选框下方白话说明与「开始分析 / 重新分析」动态按钮），7 语言键集一致（最终 GuiText 305、i18n 287）。

### 变更

- 版本号升至 1.9.2（`VERSION`、`src/00-header.ps1`）；`build/manifest.json` 新增 `src/40-scan/Appx.ps1` 与 `src/70-extras/space.ps1`。
- `Save-ScanHistoryAndDiff` 增 `-Silent` / `-Root` 参数（GUI 后台静默写历史、便于隔离测试），清理历史时先收集再逐项删除，避免空管道删除报错。
- `Show-GuiConfirm` 支持 `-Items` 注入，`Confirm-GuiClean` 支持空间分析定向清理队列，复用既有确认、备份与回收站管线；`Update-GuiQueue` 处理 `space-done` / `space-error` / `appx-done` / `appx-error`。
- 文档：`docs/发布说明-v1.9.2.md` 新增；`docs/设计文档.md` 升 v1.3；README 同步新动作与视图。

### 修复（验收反馈）

- 空间分析全部文案改为面向普通用户的白话，7 语言同步：三个勾选框由「用户 Temp / Windows Temp / CrashDumps」改为「我的软件临时文件 / Windows 系统临时文件 / 程序崩溃记录」，并在勾选框下方新增一句说明（只处理 24 小时前旧文件、跳过正在使用的文件、清理前再次确认）。
- 视图标题、介绍、按钮、空态、摘要、分区标题、免责声明与确认弹窗去掉「只读统计 / 10 秒预算 / Top 20 / 一键全清」等术语；首次进入按钮显示「开始分析」，分析后才显示「重新分析」。
- 9 类占空间位置名称、类别卡片里的文件数/可清理数、最大文件列表里的类别标签全部本地化（新增 `Get-SpaceCategoryLabel` 与 `i18n.SpaceCat*`，CLI 与 GUI 同步）；`Get-SpaceAnalysis` / `Get-SpaceCleanableFindings` 支持 `-L` 语言表，清理确认面板中的文件来源名称跟随界面语言。
- 空间分析去掉三个独立勾选框，改为**直接点类别卡片选中 / 取消**（顶部提供「全选 / 全不选」）；没有可清理旧文件的类别置灰并显示「没有可清理的旧文件」。影响面面板按视图分派：只在「扫描结果」和「空间分析」显示（其余 9 个视图隐藏并释放列宽）；空间分析页右栏只对已选卡片做聚合摘要（新增纯函数 `Get-SpaceSelectionSummary`，不重新扫盘，点清理才生成清单）；影响面的清理 / 清空按钮按当前视图分派。
- 统一待清理确认队列 `$script:GuiConfirmItems` 取代 `GuiSpacePending`：有参设置、无参清空，确认与取消都会清空，避免取消后残留上次空间分析清单串台。一键体检「清理本步」直接传 `-Items` 弹确认，不再改写扫描勾选、不再跳转到扫描结果。
- GUI 布局去掉外层横向 `ScrollViewer` 与 `MinWidth="1160"`；类别路径与最大 20 个文件路径改用省略号截断 + 悬停显示完整路径，解决长文件名把右栏撑出横向滚动条的问题。新增 7 语言文案键 `SpaceSelectAllBtn / SpaceSelectNoneBtn / SpaceNoOldFiles / SpaceImpactEmpty / SpaceImpactNone / SpaceImpactRecycle / SpaceImpactHint`，删除 `SpaceChkUserTemp / SpaceChkWinTemp / SpaceChkCrash`。
- 清理按钮文案收敛：7 语言去掉「（24 小时前）」等后缀改为「清理选中的旧文件」，规则说明移入悬停提示（复用 `SpaceImpactHint`）；切回扫描视图时重置该提示，避免串台。
- GUI 内 4 处 `Remove-Item Env:WINTRASH_GUI_CACHE / WINTRASH_GUI` 改为 `[Environment]::SetEnvironmentVariable(..., $null)`，不依赖 `Env:` 驱动器，在受限 / 沙箱环境下不再被删除策略拦下。

### 文档与素材

- README 面向大规模用户重排：保留原有章节框架与开头两行介绍，新增「30 秒上手」、6 张 v1.9.2 真实界面演示图（扫描结果 + 影响面 / 一键体检 / 空间分析 / 清理确认 / 规则编辑器 / 报告导出）、「适合谁用 / 不适合谁」「隐私与安全承诺」「参与与反馈」「11 个视图一句话说明表」与 3 条新 FAQ（Q6 误删 / Q7 管理员 / Q8 扫描耗时）。
- 新增素材 `assets/demo-*.png` 共 6 张（1600 px 宽、256 色量化，合计约 705 KB），均由本机实际运行 v1.9.2 界面截图。

### 验证

- 单测：minipester `total=235 passed=235 failed=0`（原有 189 条 + v1.9.2 新增 46 条：9 类缓存 / 24h 过滤 / TopN / 预算截断 / RecycleFile 生成 / 白话文案与分类本地化、Appx 白名单 / vhdx / 孤儿对账 / 只读、评分权重与上限 / 旧格式历史兼容 / 12 次上限 / 战报不估算体积 / GUI 与 CLI 接线 / 7 语言键 / 卡片选择与聚合影响面 / 右栏按视图显隐 / 统一确认队列 / 体检清理不跳转）。
- 合并产物 `WinTrash.ps1` AST 解析 0 错误；XAML XML 合法且 189 个引用控件全部存在；7 语言键集一致（GuiText 305、i18n 287）。
- CLI 冒烟：`-Action space`（9 类缓存、Top 20、本机 4.94 s）与 `-Action appx`（171 包 / 第三方 32 / 白名单 139 / 孤儿 15、非管理员降级提示、1.27 s）均正常。
- 未验证：真实桌面 GUI 逐项点击与 UAC 提权后后台任务、exe 重新打包、大批量空间清理（>3000 文件）实测；git 提交 / 打 tag / 上传与 exe 打包由用户手动完成。
- CI 修复：GitHub Actions 升级到 Pester 6 后 6 条测试失败——`i18n` 翻译表在 `WinTrash.ps1` 中是裸变量，dot-source 在 Pester 6 的 BeforeAll 子作用域执行时不会进入脚本作用域，测试读 `$script:i18n` 为 null；已在测试 `BeforeAll` 中显式 `$script:i18n = $i18n` 提升。另 `@(Get-Content -Raw | ConvertFrom-Json)` 反序列化数组未展平导致 `Should -Contain` 失败，改为经 `ForEach-Object { $_ }` 展平并断言数量。Pester 6.3 与 minipester 双框架 `235/235` 通过。

## [1.9.1] - 2026-12-24

阶段 v1.9.1 拓展包：规则编辑器 + schema v2（S5）、启动项安全审计（M2）、备份治理（M8）、定向厂商清理（M10）。四项均按「只读报告 / 用户确认 / 不自动删除」原则落地；默认全量扫描仍只跑原有 22 个模块，耗时与 v1.9.0 持平。

### 新增

- **S5 规则编辑器 + `wintrash.cn-rules.json` schema v2**
  - GUI 新增第 10 个视图「规则」（位于「忽略」与「导出」之间）：左列厂商列表（内置只读 + 自定义 / 覆盖 / 禁用项；禁用项标注「已禁用」），右列厂商 ID / 显示名 / 在场判定（`namePatterns`、`folders`、`registryKeys` 分号分隔，支持 `；` 与换行）+ 规则表（类型 / Hive / 路径 / 名称 / 严重度 / 备注）；按钮：保存 / 试跑 / 转为 v2 / 重新载入 / 新建厂商 / 复制为自定义 / 删除 / 启用·禁用 / 增删规则行。
  - **schema v2 = 与内置合并**：同名厂商覆盖内置、新厂商追加、`disabled` 数组（或厂商对象 `disabled: true`）禁用内置；编辑器保存只写「自定义 / 覆盖 / 禁用」部分（未编辑的内置项不写盘，按内容指纹判断是否被编辑过）。`"replace": true` 仍保留整体替换语义。
  - **schema 1 只读兼容**：旧「整体替换」文件仍按旧语义加载，编辑器只读展示并提供「转为 v2」，转换后按内置重建并补回未出现在文件中的内置厂商。
  - **11 种规则类型**：`folder` / `file` / `registryKey` / `service` / `protocol` / `shortcut` / `envVar` / `firewallRule` / `task` / `fileAssoc` / `shellExt`（均映射到现有 `RemoveKind` 与备份管线）；`presence` 新增 `registryKeys`（任一键存在即视为仍安装、跳过清理）。
  - **保存前校验 + 原子写入**：校验厂商 ID（非空 / 不重复 / 自定义可改 ID）、`namePatterns` 正则合法性、`registryKeys` 必须以 `HKCU\` / `HKLM\` / `HKCR\` 开头、规则类型 / 必填字段（按类型区分为 name 或 path / path）/ 严重度 `High|Medium|Info` / Hive 取值；先写 `wintrash.cn-rules.<guid>.tmp` 再原子替换，失败清理临时文件。
  - **规则试跑**：只读对当前编辑器内容执行在场判定与命中项展示，不写 findings、不落盘、不改系统。
- **M2 启动项安全审计（只读，独立按需模块）**
  - 新增 `src/70-extras/audit.ps1`；不在默认扫描与一键体检里遍历自启项。
  - 审计对象：`Run` / `RunOnce`（HKLM / HKCU，含 WOW6432Node）、当前用户 + 公共启动文件夹 `.lnk`、`Win32_Service`、计划任务全部 Action；不读其他用户 hive。
  - 8 个风险标签：`UserWritable`（可执行文件位于 TEMP / APPDATA / LOCALAPPDATA / 下载 / 回收站）、`SuspiciousCommand`（`-EncodedCommand` / `-WindowStyle Hidden` / `-ExecutionPolicy Bypass` / `FromBase64String`）、`SystemServiceUserDir`（SYSTEM / LocalSystem 服务指向用户可写目录）、`DoubleExtension`、`Hidden`、`RandomName`、`BadSignature`、`SignatureUnchecked`。
  - 签名校验只查不在 `SystemRoot` / `Program Files` / `Program Files (x86)` 且实际存在的 exe，按 exe 去重，总预算 4 秒；超预算标「未校验」，不联网做吊销检查。
  - GUI「一键体检」视图新增「运行安全审计」按钮（后台 runspace）+ 结果面板（标签 / 来源 / 命令行 / 每标签明细）+ 免责说明；CLI 新增 `-Action audit`，`-Action health` 末尾追加同一段审计输出。**不提供任何一键删除**。
- **M8 备份治理**
  - 落在现有「备份与恢复」视图：顶部治理摘要（批次数、归档数、总占用、归档占用、保留策略）；每批卡片标注「建议清理 / 保留」；按钮「压缩旧备份 / 删除旧备份 / 导出迁移包」+ 勾选「同时包含备份」；每卡片「还原 / 打开目录 / 归档为 zip / 删除」。
  - 保留策略默认保留**最近 5 份且 30 天**（任一满足即保留），可在 `wintrash.gui.json` 手改 `BackupKeep` / `BackupDays`（`Save-GuiPrefs` 保留这两个字段）；只标记「建议清理」，**绝不自动删除**。
  - 归档：`ZipFile::CreateFromDirectory` 后台 runspace，zip 放 `WinTrashBackups\<批次名>.zip`；校验 zip 条目数等于原文件数后才删除原目录，失败删半成品 zip 保留原目录；>2GB 或 >5000 文件先确认；卡片显示归档。
  - 删除：单批二次确认后走回收站（失败回退删除）。迁移包：`WinTrashBackups\WinTrashMigrate_<yyyyMMdd_HHmmss>.zip` 收 `WinTrashSnapshots\` + `wintrash.ignore.json` / `wintrash.cn-rules.json` / `wintrash.schedule.json` / `wintrash.gui.json`（默认不含 `WinTrashBackups`，勾选「同时包含备份」才含）；只导出不导入。M8 不加 CLI 动作。
- **M10 定向厂商清理**
  - CLI 新增 `-Action vendor -Name <关键字>`（新增 `[string]$Name` 参数）：匹配不区分大小写，支持厂商 ID、显示名、`presence.namePatterns` 字面片段与正则、规则 path / name 关键字；只读报告匹配厂商、在场判定（在场提示仍安装不扫）、命中项数、逐条类型 / 名称 / 目标 / 严重度 / 体积；不清理、不写 HTML、不写扫描历史。缺 `-Name` 或缺匹配时提示并列出全部可选厂商。`-Quiet` 仍只允许 `scan`。
  - `Add-Finding` 新增 `-Vendor` 参数（默认 `''`，finding 属性 `Vendor`），`CnVendor` 扫描写入厂商显示名。
  - GUI 扫描结果工具栏严重度下拉旁新增厂商下拉 `CmbVendor`（「全部厂商」+ 当前结果中出现的厂商）；`GuiFilterVendor` 在 `Update-GuiTable` 中叠加筛选，搜索也包含厂商名；每次新扫描/缓存载入重置为「全部厂商」，不写偏好记忆。
- **7 种语言文案**：i18n 追加 24 个键（`VendorCli*` / `AuditCli*` / `AuditTag*`），GuiText 追加 81 个键（规则编辑器 / 审计 / 备份治理 / 厂商下拉，含验收修复新增 8 键），7 语言键集一致（GuiText 266、i18n 232）。

### 变更

- 版本号升至 1.9.1（`VERSION`、`src/00-header.ps1`）；`build/manifest.json` 新增 `src/70-extras/rules-editor.ps1`、`src/70-extras/audit.ps1`、`src/70-extras/backupgov.ps1`（仍在 `health.ps1` 与 `flows.ps1` 之间）。
- `CnVendor.ps1` 规则引擎升级为 schema v2（`Get-CnVendorRulesConfig` / `Get-CnVendorRuleHit` / `Invoke-CnVendorRuleTest` / `Invoke-ScanCnVendor`），`Test-CnVendorPresent` 支持 `registryKeys`。
- GUI 新增 `WinTrash.RuleRow` 行模型、`GuiRow.Vendor` 属性、`Start-GuiAuditJob` / `Update-GuiAuditPanel`、`Start-GuiBackupJob` / `Update-GuiBackupList` 及后台 runspace 脚本（审计 / 归档 / 删除 / 迁移包）；`Update-GuiQueue` 处理 `audit-done` / `audit-error` / `backup-op-progress` / `backup-op-done`。
- 文档：`docs/发布说明-v1.9.1.md` 新增；`docs/设计文档.md` 升 v1.2；README 补 schema v2、两个新 `-Action`、备份治理与 GUI 新视图说明。

### 修复（验收反馈）

- 规则编辑器：内置 / 旧版只读厂商选中时，「新增一条规则」「删除选中的规则」按钮置灰不可点（原先可点但无反应），提示条改为直白的只读说明；仅「复制为自定义」后可自由编辑。
- 规则表选中行增加高亮（`RuleGridRowStyle`：选中行浅青底 + 左侧青色竖条），悬停也有反馈。
- 新增「恢复此厂商」按钮：只把当前选中的厂商恢复为原有规则（未保存过的覆盖项恢复为内置默认；已保存项回到上次保存内容；新建未保存的自定义厂商经确认后移除），不影响其他厂商；「重新载入」在存在未保存修改时先二次确认，并按厂商 ID 保留当前选中项。
- 规则编辑器提示文字改写为面向首次使用者的白话（顶部说明、提示条、字段标签、按钮文案），7 语言同步；保留 schema / namePatterns 等术语仅作为技术细节不再出现在主提示中。
- 修复左下角页脚把反引号 n（换行转义）原样显示的问题（7 语言 `SideFoot2` 改为真实换行）。
- 规则表选中行改为只改背景色 / 前景色，不再改 `BorderThickness`（避免在横向滚动容器里选中行反复撑宽布局、出现“边距越点越大”）；规则表列宽收窄、按钮行改为 `WrapPanel` 可换行、表单标签列加宽到 220。
- 「试跑（只看不删）」结果面板移到按钮行下方（始终可见），空态显示提示文案（`RuleTestHint`，7 语言 +1 键，GuiText 266），试跑同时弹一条摘要 toast。
- 补齐「恢复此厂商」按钮文案（此前漏赋 `Content` 显示为空白按钮）。
- 修复试跑结果第一行与底部 toast 显示空白：`Invoke-GuiRuleTest` 中局部变量 `$t` 与文案表 `$T` 大小写不敏感冲突，调用后 `$T` 被结果对象覆盖，取到的文案全为空；改用 `$res`（`flows.ps1` 同步），toast 增加换行与 `MaxWidth`。
- 修复 GUI 扫描结果丢失厂商字段：后台扫描 runspace 序列化 finding 时漏了 `Vendor`，导致结果工具栏厂商下拉只有「全部厂商」、选厂商也筛不出东西；补上 `Vendor` 透传后下拉会列出本次结果里出现的厂商（如微信 / 钉钉 / QQ）。同时在忽略状态刷新时同步刷新厂商下拉（忽略某厂商全部残留后不再残留空选项）。
- 试跑改为逐条反馈：`Invoke-CnVendorRuleTest` 返回 `RuleResults`（每条规则的命中 / 未命中、目标描述、严重度、体积）与 `RuleCount`，即使厂商在场也逐条预览；GUI 输出「命中 X / Y 条规则」+ 每条 `[命中]` / `[未命中]` 行（新增 `RuleTestHitMark` / `RuleTestMissMark` / `RuleTestNoRules`，7 语言 +3 键，GuiText 269），无规则时提示先加规则。

### 验证

- 单测：minipester `total=189 passed=189 failed=0`（原有 141 条 + v1.9.1 新增 39 条 + 验收修复 9 条：schema v2 合并 / 覆盖 / 追加 / 禁用 / replace / legacy、记录转换与指纹、编辑器状态与校验各类非法输入、payload 只写差异、原子保存与失败清理、legacy 转换补回内置、规则试跑只读、`presence.registryKeys`；M2 可执行文件解析 / 可疑参数 / 双扩展名 / 随机名 / 隐藏属性 / 签名预算与缓存 / 8 类标签 / `Invoke-StartupAudit` 只读；M8 保留策略 / 治理标记 / 归档校验与失败保留 / 删除 / 迁移包包含与不包含备份；M10 `Add-Finding -Vendor` / CLI 接线 / 7 语言键；GuiText 7 语言 269 键一致、i18n 7 语言 232 键一致；验收修复新增 9 条，含试跑逐条命中/未命中与 toast 非空回归、扫描结果 Vendor 透传回归）。
- 合并产物 `WinTrash.ps1` AST 解析 0 错误；冒烟脚本（规则编辑器状态 / 覆盖保存 / 禁用 / legacy 转换 / 审计标签与预算 / 备份治理 / 归档 / 迁移包 / 删除）全部通过。
- 未验证：真实桌面 GUI 交互与 UAC 提权后审计/备份后台任务、exe 重新打包、>2GB 或 >5000 文件归档实测、真实启动项采集全量结果（仅用注入条目验证判定链）；git 提交 / 打 tag / 上传与 exe 打包由用户手动完成。

## [1.9.0] - 2026-12-23

拓展版本：新增两个扫描模块（右键菜单残留 `ShellExt`、网络代理残留 `NetConfig`），浏览器扩展扫描扩到国产浏览器，清理前可选创建系统还原点，GUI 增加右键菜单 / 列头排序 / 偏好记忆 / 带耗时的扫描进度。设计目标是**不拖慢原有扫描**：新模块默认进全量扫描，但都是快速退出、只读、不联网、不并行。

### 新增

- **`ShellExt` 扫描模块**（`src/40-scan/ShellExt.ps1`，Medium）
  - 扫描 6 类 `ContextMenuHandlers` 位置（`*` / `Directory` / `Directory\Background` / `AllFilesystemObjects` / `Drive` / `Folder`）与 `ShellIconOverlayIdentifiers`（覆盖图标）。
  - 判定链：handler 默认值（CLSID 格式）→ `CLSID\{guid}\InprocServer32` 默认值 → 解析 DLL 路径（支持引号 + 参数、未加引号带参数、`%SystemRoot%` 环境变量、`\\?\` 前缀）→ `Test-Path` 确认缺失才报；DLL 存在、InprocServer32 为空、非 CLSID 一律跳过。
  - 覆盖 HKLM 64 位 Classes、HKLM `WOW6432Node\Classes`、HKCU Classes 三个视图（不碰 HKCR 合并视图）；同名同 DLL 合并为 `RegKeyMulti` 一条，单路径为 `RegKey`，覆盖图标为 `RegValue`；**只删 handler 子键或覆盖图标值，不删 CLSID**。
  - 实现全部改用 `.NET RegistryKey` 直接读写：本机实测 PowerShell 注册表 provider 的 `Test-Path` 查询一个不存在的长路径要 2–5 秒/次，同查询 .NET API 仅 1–3ms，否则单模块耗时 53 秒。
- **`NetConfig` 扫描模块**（`src/40-scan/NetConfig.ps1`）
  - 失效本地代理：`ProxyEnable=1` 且 `ProxyServer` 全部为回环地址（`127.0.0.1` / `localhost` / `::1`），200ms TCP 探测全部连不上 → **Info**（默认不勾选，文案提示仍在使用代理请保留）。混有外网地址或任一端口存活则不报。
  - 失效 PAC：`AutoConfigURL` 为 `file:///` 本地文件或盘符路径且文件不存在，或指向回环 http 端口且探测不通 → **Medium**。
  - 不探测任何外网地址；不做 Winsock LSP / `HKCU\Network` 映射 / WinHTTP。
  - 清理引擎新增 `RegValues` 删除类型（同一键下多值：整键 `.reg` 导出备份后逐个删除），代理删除带 `ProxyEnable` + `ProxyServer`，PAC 删除 `AutoConfigURL`。
- **`BrowserExt` 扩到国产浏览器**：`360安全浏览器`、`360极速浏览器`、`QQ浏览器`、`2345浏览器`（`Cn = $true`）。三条防误报规则：`Preferences` 解析不出任何登记（`extensions.settings` 为空）时跳过孤儿目录判定；找不到主程序 exe 不报「浏览器已卸载」（卸载残留由 `CnVendor` 覆盖）；旧版本堆积判定独立于登记表照常运行。
- **清理前系统还原点（S4，opt-in）**：`Invoke-PreCleanRestorePoint`（`src/30-core/shared.ps1`）+ `Remove-SelectedFindings -RestorePoint`。默认关闭；CLI 用 `-RestorePoint` 开关，GUI 在确认面板勾选「清理前创建系统还原点（需管理员，约 10–30 秒）」。失败（系统保护关闭 / 24 小时内已创建过 / 非管理员 / 组件异常）只黄色警告 + 提示「清理继续（备份与快照仍可恢复）」，不阻断；pwsh 7 无 `Checkpoint-Computer` 时借 Windows PowerShell 子进程执行（仅勾选时才走）。扫描阶段零开销。
- **GUI 体验包（S6）**
  - 结果行右键菜单：忽略此项（写入忽略列表并刷新）、打开所在目录（文件/目录/注册表分别定位）、复制溯源（复制名称/类别/目标/详情/来源/处理方式）。
  - 列头排序：点列头按严重度 / 名称 / 类别 / 目标 / 溯源 / 体积 / 处理方式排序，同列再点切换升序 → 降序 → 取消恢复扫描顺序；新一次扫描自动取消排序。
  - 「全选」只选中当前筛选后可见的行（清空仍清全部）。
  - 扫描进度条显示当前模块名与已用秒数（`模块 i/n：Name · Ns`），耗时按 120ms 定时器实时刷新。
  - 记住窗口尺寸/最大化、上次搜索词、严重度、类别筛选与还原点勾选（`wintrash.gui.json`，只存 UI 偏好）。
- **7 种语言文案**：`ShellExt` / `NetConfig` 类别名，以及右键菜单、还原点勾选与提示、进度耗时等新文案均补齐 7 种语言。

### 修复

- **提权重启不再全量重扫**：已完成的扫描结果在点击「以管理员身份重启」或「清理需要管理员权限的项」时写入临时缓存，通过命令行参数 `-GuiCachePath` 传给提权后的新实例（`Start-Process -Verb RunAs` 经 UAC 提权不会继承自定义环境变量，环境变量 `WINTRASH_GUI_CACHE` 仅作同进程兜底；缓存读取后即删），提权后的窗口直接载入上次结果、筛选与勾选，只补扫 `AdminExtra` 模块（`Defender` / `IFEO`，其余模块在普通权限下结果一致），合并去重后即可操作；扫描尚未完成或没有结果时仍正常全量扫描。
- **扫描耗时实时刷新**：新增 `Update-GuiScanProgressLive`，由 120ms 定时器按「模块起始耗时 + 已过时间」刷新 `[i/n] 模块 · 已用 Ns`，不再只在模块切换时跳一次；同时修正 `init` 进度事件被显示成 `[0/0]` 的问题。
- `_registry.ps1` 为 `Defender` / `IFEO` 增加 `AdminExtra = $true` 标记；`gui.ps1` 的扫描 runspace 支持第三个参数 `$AdminSupplement` 只跑这些模块；入口参数新增内部用的 `-GuiCachePath`（提权续扫缓存路径）。

### 变更

- `$scanModules` 20 → 22；`build/manifest.json` 增加两个新文件；版本号升至 1.9.0。
- `removal.ps1` 新增 `RegValues` 分支；`flows.ps1` 的 `clean` / `health` / `clean-resume` 传递 `-RestorePoint:$script:RestorePoint`。
- `Get-GuiOpenLocation` 等新助手位于 `gui.ps1`；`Show-GuiConfirm` 新增 `ChkRestorePoint`。
- README 模块表、浏览器章节、命令行示例同步更新。

### 验证

- 单测：minipester `PASS=141 FAIL=0`（原有 112 条 + v1.9.0 新增 23 条 + 本次修复新增 6 条：`AdminExtra` 标记、runspace 过滤、定时器与 7 语言文案、缓存写入、未完成/进行中不写缓存、`-GuiCachePath` 命令行传参；模块接线、ShellExt 路径解析/缺失判定、NetConfig 代理端点解析/PAC 目标/回环探测/端口存活与关闭、还原点返回值、7 语言文案计数与 GUI 接线）。旧用例「20 个模块」更新为 22。
- 性能：与提交版 v1.8.7 交替跑 3 轮完整只读扫描（`-Action scan -Quiet`）：旧/新 = 50.35/50.52s（+0.17s）、52.00/47.46s（-4.54s）、46.66/46.66s（0.00s），差值在噪声范围内，无实质增长。单模块：`ShellExt` 冷 0.186s / 热 0.067s，`NetConfig` 0.029s。
- 真机实扫（本机普通用户）：JSON 输出 930 条，`ShellExt` 命中 2 条（豆包扩展 DLL 已删、WPS `qkdesktopshellext` DLL 缺失），`NetConfig` 0 条（当前无失效代理），`-QuietPath` 落盘正常。
- 合并产物 `WinTrash.ps1` 682112 字节，AST 解析 0 错误；管理员补充扫描实测 1.36s（`Defender` 0.04s + `IFEO` 1.26s），实时耗时经 1.3s 间隔验证由 2s 刷新为 3s。
- 未做：注册表注入式实时验收（未获确认，未改注册表）；GUI 交互点击为静态/解析检查，未在桌面会话逐项点击；还原点创建成功路径需管理员 + 系统保护开启，仅单测了返回结构与非管理员分支。

## [1.8.7] - 2026-12-21

修复图形界面（GUI）扫描结果表格的勾选失效：v1.8.6 及之前版本中，用鼠标逐行点击复选框没有任何反应（勾选框不翻转、已选条目数不变、清理按钮不启用），只有「全选」「清空」两个按钮能正确显示勾选状态。v1.8.7 起可逐条勾选单个或多个条目。

### 修复

- **根因 1（主因）——`Click` 是冒泡事件，`sender` 是 DataGrid 本身**：处理器挂在 `ResultsGrid` 上，事件冒泡到 DataGrid 时 `$s`（`sender`）就是 DataGrid，而不是被点中的 CheckBox；原判定 `if ($s -is [System.Windows.Controls.CheckBox])` 恒为假，点勾选时一行代码都没有被执行。现改取 `$e.OriginalSource`（真正的 CheckBox），非 CheckBox 直接 `return`。
- **根因 2（次因）——行模型的 `Mode=TwoWay` 绑定不回写源属性**：绑定到 `[pscustomobject]` 行模型时，`IsSelected` 没有 setter、也没有 `INotifyPropertyChanged`，绑定能读、也能把勾选框的 UI 改掉，但回写永远不生效；同时模板列的单元格提交被 `IsReadOnly=True` 挡住，结果是「界面变了、数据没变」。

### 变更

- **行模型改为 C# 类 `WinTrash.GuiRow`**（`src/70-extras/gui.ps1`）：实现 `INotifyPropertyChanged`，`IsSelected` / `IsRemovable` / `Ignored` / `RowTip` 可由绑定回写并触发界面刷新，其余列在扫描收尾时一次性写入；类型不可用时退回 `[pscustomobject]`，保证扫描流程不中断。
- **勾选框绑定加 `UpdateSourceTrigger=PropertyChanged`**：`IsChecked="{Binding IsSelected, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}"`，勾选框一翻转就回写行模型，不等 DataGrid 的单元格提交。
- **`ResultsGrid` 改为 `IsReadOnly="False"`**，并显式 `AutoGenerateColumns="False"` + `CanUserAddRows="False"`，模板列的单元格提交不再被只读属性挡住。
- **Click handler 显式兜底回写**：除绑定外再执行 `$it.IsSelected = [bool]$src.IsChecked`，并同步行底色与「已选条目数 / 占用」面板。
- **新增 `Refresh-GuiRowTint`**：按行模型的 `IsSelected` 重刷行底色。「全选」「清空」不经鼠标、看不到勾选框翻转，只靠 `PropertyChanged` 刷不到已实体化行的底色，由该函数在「全选 / 清空」与 `CurrentCellChanged` 时统一重刷（滚动时由 `LoadingRow` 补上）。
- 版本号升至 1.8.7。

### 验证

- 真机端到端 UI 检查 7 项全通过（真实代码 + 真实 XAML）：初始已选 0 项、清理按钮 disabled；点第 2 行勾选后已选 1 项、约 3.5 MB、清理按钮 enabled、行模型 `IsSelected=True`；再点一次取消后已选 0 项、清理按钮 disabled；点第 3 行已选 1 项；「全选」已选 8 项、约 28 MB、勾选框状态 True；「清空」已选 0 项、勾选框状态 False、清理按钮 disabled；不可清理（`RemoveKind=None`）行的勾选框 `IsEnabled=False`。
- 重建产物 `WinTrash.ps1` 631144 字节、AST 解析零错误；minipester 112 条用例全通过（新增 6 条 GUI 勾选回归用例）。

## [1.8.6] - 2026-12-16

实施打包分发（exe 版）：功能面此前已全部完成（20 类扫描 / B 档 B1-B6 / C1 GUI / C2 一键体检 / C4 快照回滚），本版把交付形态从「单个 .ps1」扩展到「免安装 exe」。

### 新增

- **图形界面 exe**（`dist/WinTrash.exe`，约 15 KB）：双击直接弹出 WPF 图形界面。
- **命令行 exe**（`dist/WinTrash.Cli.exe`，约 15 KB）：用法与脚本一致，`WinTrash.Cli.exe -Language zh -Action scan -Quiet` 直接输出 JSON。
- **干净启动器**（`build/packaging/Launcher.cs`）：在 exe **自身进程内**加载系统自带 PowerShell 5.1 运行时（System.Management.Automation）执行同目录的 `WinTrash.ps1`，runspace 设为 STA 以承载 WPF 图形界面。
- **构建脚本**（`build/packaging/build-exe.ps1`）：用 .NET Framework 自带 `csc.exe` 编译 winexe / exe 两份，并把根目录 `WinTrash.ps1` 复制到 `dist\` 同目录。

### 变更

- **启动器重写以规避杀软静态查杀**：早期版本把脚本作为嵌入资源打包、运行时解包落盘再派生 `powershell.exe -ExecutionPolicy Bypass`，被本机安全软件判定为 `Trojan.Win32.Save.a` 并自动删除。逐样本二分定位表明触发点是「隐藏窗口（`ShowWindow/SW_HIDE`）」与「资源解包落盘（`GetManifestResourceStream`）」两个经典启发式特征，与是否引用 PowerShell 运行时、是否 GUI 程序、是否 AttachConsole 均无关。现版启动器**不隐藏窗口、不解包资源、不 spawn powershell、不带 Bypass**。
- 版本号升至 1.8.6。

### 验证

- 两个 exe 均编译成功（14848 字节）且实测未被安全软件隔离；GUI 版双击弹出窗口（标题「WinTrash-CN — Windows 残留清理工具箱」），命令行模式经 `AttachConsole` 接管父控制台输出 602445 字节 JSON（`version=1.8.6`，`total=922`），退出码 0。
- 重建产物 625630 字节、AST 解析零错误；minipester 106 条用例全通过（新增 3 条打包回归用例，断言启动器中不得再出现 `ShowWindow` / `GetManifestResourceStream` / `powershell.exe` / `PSExecutionPolicyPreference`）。

## [1.8.5] - 2026-12-16

实施 C4「快照对比与回滚中心」：清理前后自动落系统状态快照，可对比差异并整批回滚，图形界面优先落地，命令行补上等价入口 `-Action snapshot`。

### 新增

- **快照模块**（`src/70-extras/snapshot.ps1`，新增）：采集发现项摘要与系统状态（PATH / 服务 / 计划任务 / 防火墙计数），落盘 `WinTrashSnapshots\snap_<时间>.json`，并提供快照列表、详情、删除、差异对比与整批回滚（注册表 `.reg` 导入 + 计划任务 XML 回建 + PATH 还原）。
- **GUI「快照与回滚」视图**（`src/70-extras/gui.ps1`）：新增侧栏入口与视图，视图总数由八个增至九个；列出快照卡片、显示最近两份快照的新增 / 消失 / 保留与系统状态变化，并给出每个备份批次的「整批回滚」按钮。
- **命令行等价入口**：`-Action snapshot` 与控制台菜单「快照对比与回滚」，输出同样的快照清单、差异摘要与可回滚批次列表。
- **清理流程自动留痕**（`src/50-remove/removal.ps1`）：清理前写 `pre-clean` 快照、清理后写 `post-clean` 快照，写快照失败不影响清理主流程。

### 变更

- 控制台与图形界面新增 7 语言文案（快照相关 17 个键），七种语言键集一致。
- 版本号升至 1.8.5。

### 验证

- 重建产物 625630 字节、AST 解析零错误；minipester 103 条用例全通过（新增 8 条 C4 用例）。
- 真机无头 WPF 验证：XAML 解析通过、快照视图控件齐全、快照卡片与批次卡片正确渲染、差异摘要正确、七语言键集一致。
- 真机命令行 `-Action snapshot` 正常输出快照清单与批次清单。

## [1.8.4] - 2026-12-16

实施 C2「一键体检」向导：把一次扫描的结果按风险分成三步给出，图形界面优先落地，命令行补上等价入口 `-Action health`。

### 新增

- **一键体检模块**（`src/70-extras/health.ps1`，新增）：纯逻辑分组与风险评级，GUI 与命令行共用同一套实现。
  - `Get-HealthSteps` 定义三步：基础清理（低风险，可清理）、深度清理（中风险，可清理）、安全审计（高风险，仅提示不建议自动改动）。
  - `Get-HealthStepItems` / `Get-HealthStepSummary` / `Get-HealthReport` 负责按类别归类并统计项数、占用 MB、可清理数量与风险分布。
  - `Get-HealthRiskLabel` / `Get-HealthStepTitle` / `Get-HealthStepDesc` 负责按语言表取文案，缺键自动回退。
- **GUI「一键体检」视图**（`src/70-extras/gui.ps1`）：新增侧栏入口与视图，视图总数由七个增至八个。
  - 三张卡片分别展示每步标题、风险标签、说明、项数 / 占用 / 可清理数量与前 6 条明细。
  - 基础清理与深度清理各带一个「清理本步」按钮，复用既有确认弹窗、备份与提权接续流程；安全审计步不提供清理按钮。
  - 「开始体检」在未扫描时先触发一次扫描，「重新扫描」始终重扫，扫描完成后视图自动刷新。
- **命令行等价入口**：`-Action health` 与控制台菜单「一键体检」，输出同样的三步分组报告；交互模式下逐步询问是否清理。

### 变更

- 控制台与图形界面新增 7 语言文案（一键体检相关 17 个键），七种语言键集一致。
- 版本号升至 1.8.4。

### 验证

- `build/merge.ps1` 重建产物，AST 解析零错误；`tests/WinTrash.Tests.ps1` 全部 95 项通过（新增 7 项 C2 用例）。
- 真机 `-Action health` 跑完 20 个扫描模块并输出三步分组报告。
- 无头 WPF 验证：XAML 解析正常、8 个新控件齐全、体检视图渲染 3 张卡片、仅前两步带清理按钮、七语言 GuiText 键集一致。
## [1.8.3] - 2026-12-16

把 WPF 图形界面提升为**默认入口**，并把 B3 计划任务配置能力同步进 GUI。CLI 与 GUI 能力从此必须同步维护：新增功能先落 GUI，再补等价的命令行入口。

### 新增

- **GUI 同步 B3 计划任务**（`src/70-extras/gui.ps1`）：
  - 新增侧栏入口「自动扫描」与「清理任务」两个视图，视图总数由五个增至七个（扫描结果 / 清理任务 / 备份与恢复 / 忽略列表 / 报告与导出 / 自动扫描 / 设置）。
  - 「自动扫描」视图可在图形界面里配置频率（每月 / 每周 / 每天）、日期、星期、时间、任务名与是否扫描其他用户，并显示当前任务是否已创建与摘要。
  - 配置读写与命令行 `-Action schedule` **共用同一份** `wintrash.schedule.json`，两个入口互不冲突。
  - 「设置」视图新增入口卡片，一键跳转到「自动扫描」。
  - 「清理任务」视图汇总当前任务类型与已有备份快照，可直接发起恢复。
- **GUI 静默计划任务助手**（`src/70-extras/schedule.ps1`）：新增 `Invoke-ScheduleTaskApply` / `Invoke-ScheduleTaskDelete`，返回结构化结果（`Ok` / `Code`）而不往 console 写任何东西，供 GUI 调用。
- **新增命令行参数**：`-NoGui`（开关）——不开图形界面，回到控制台菜单。

### 变更

- **默认入口改为图形界面**：不再指定 `-Action` 且未指定 `-Role` 时，直接打开 WPF GUI；`-NoGui` 或显式 `-Role` 时仍进控制台菜单（与 v1.8.2 行为完全一致）。
- 控制台主菜单把「打开图形界面」提到第 1 项。
- GUI 文案 7 种语言各新增 28 + 5 个键（导航项、计划任务配置、清理任务视图、设置入口等），键集在 7 种语言间保持一致。
- 修复 GUI XAML 中「自动扫描」视图的标签不匹配（`</Grid>` 误配为 `</StackPanel>`），该问题会导致 XAML 解析失败、窗口无法打开。
- `VERSION` 与脚本内版本号同步升至 `1.8.3`。
- README / 设计文档同步：GUI 视图数改为七个、补 `-NoGui` 参数说明、设计文档 §2.2 过时的「不做 GUI」条目改写、新增 M10 里程碑与第 9/10 条设计偏差说明。

### 验证

- 重新构建单文件产物 `WinTrash.ps1`（约 550 KB）：AST 解析 0 错误，9 个新函数（GUI 7 个 + 静默助手 2 个）全部存在。
- 离线最小 Pester 测试台（`build/_minipester.ps1`）：`total=88 passed=88 failed=0`（新增 4 条 GUI 同步与默认入口断言）。
- 无头 WPF 实例化验证：XAML 解析成功、全部新增控件可按名找到，频率下拉 3 项 / 日期下拉 31 项 / 星期下拉 7 项，时间 09:03、任务名、勾选项读回一致，改动后配置与读回一致。
- 真机计划任务全链路：`Invoke-ScheduleTaskApply` → 创建成功 → `Get-ScheduleTask` 确认存在 → `Invoke-ScheduleTaskDelete` → 确认任务消失；任务动作为只读 `-Action scan`。

## [1.8.2] - 2026-12-16

完成设计文档 §6.2 B 档中的 **B3：计划任务可配置** 与 **B6：静默模式**，并按评审结论从排期中删除 C3（应用级卸载助手）。

### 新增

- **B3 计划任务可配置**（`src/70-extras/schedule.ps1`）：
  - 计划任务改由脚本同目录 `wintrash.schedule.json` 描述（`enabled` / `frequency` / `day` / `weekday` / `time` / `taskName` / `scanOtherUsers`），可用文本编辑器手改，也可用界面改。
  - `-Action schedule` 从「启用 / 停用固定任务」改为交互配置菜单：显示当前生效配置与任务是否存在，可创建 / 更新 / 删除任务，可改频率（每月 / 每周 / 每天）、日期或星期、时间、任务名、是否连其他用户一起扫。
  - 配置文件缺失或字段非法时回落默认值（每月 1 号 09:03），与 v1.8.1 行为完全兼容。
  - **安全底线**：计划任务动作由脚本生成，**永远只跑只读 `-Action scan`**，绝不会接 `clean`；用户在界面上无法把它改成删除动作。
- **B6 静默模式**（`src/70-extras/quiet.ps1`）：
  - `-Action scan -Quiet` 屏蔽全部控制台输出，stdout 只给出一份 JSON，可直接 `| ConvertFrom-Json` 供 CI / 脚本消费。
  - JSON 与 `-Action export` 的 `Export-FindingsJson` 同一 schema（`tool` / `version` / `generatedAt` / `host` / `isAdmin` / `total` / `categories` / `findings`）。
  - **零副作用**：不写 HTML 报告、不写扫描历史、不改系统；可选 `-QuietPath <file>` 额外落盘一份 JSON。
  - `-Quiet` 只能与 `-Action scan` 一起使用，其余动作会给出明确提示。
- **新增命令行参数**：`-Quiet`（开关）、`-QuietPath`（文件路径）、`-ScanOtherUsers`（开关，连其他用户配置一起扫）。

### 变更

- i18n 表新增 20 个 B3/B6 键，7 种语言（中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文）同步补齐，键集与 `en` 完全一致。
- 「每月扫描计划」菜单项文案改为「配置自动扫描计划」，与新的交互语义一致。
- `.gitignore` 加入 `wintrash.schedule.json`（用户本机配置，不入库）。
- 设计文档同步更新：B3/B6 标记为已实施、C3 从排期删除、§2.2 非目标中的「静默」条目改写为「静默只读扫描，不含无人值守清理」。

### 验证

- 真机端到端：`-Action scan -Quiet` 跑完 20 个模块，输出 922 项发现（Firewall 852 / VendorReg 26 / Certs 18 / CnVendor 13 / Folders 8 / Tasks 3 / AppPaths 1 / IFEO 1），stdout 为**纯 JSON**（可被 `ConvertFrom-Json` 直接解析），stderr 为空。
- 真机端到端：计划任务实际创建 → 读回任务确认动作参数为 `-Action scan`、触发器为 `MSFT_TaskWeeklyTrigger` → 删除后确认任务不存在；周 / 月 / 日三档 `schtasks` 参数生成正确。
- 本机仅有 Pester 3.4.0 且 PowerShell Gallery 不可达，用 `build/_minipester.ps1`（最小 Pester 5 兼容测试台）离线跑通仓库测试：`total=84 passed=84 failed=0`（新增 5 条 B3/B6 断言）。
- 重新构建单文件产物 `WinTrash.ps1`：AST 解析 0 错误。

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
