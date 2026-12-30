# ════════════════════════ WPF GUI (C1) ════════════════════════
# [WinTrash-CN] C1 - 图形界面（WPF，零依赖，复用扫描/清理/导出/忽略/备份引擎）
# 入口：WinTrash.ps1 -Action gui  |  主菜单「打开图形界面」
# 设计稿：docs/gui-preview.html

$script:GuiSelfPath = $PSCommandPath
$script:GuiRoot = Get-WtDataDir
# [fix] 提权续扫缓存路径：UAC 提权（Start-Process -Verb RunAs）不会继承自定义环境变量，
# 因此优先用命令行参数 -GuiCachePath 传入；环境变量 WINTRASH_GUI_CACHE 仅作兜底。
$script:GuiCacheArg = ''
try {
    $gcv = Get-Variable -Name 'GuiCachePath' -ErrorAction Stop
    if ($gcv -and $gcv.Value) { $script:GuiCacheArg = [string]$gcv.Value }
} catch { }

# [S6] GUI 偏好持久化（窗口尺寸 / 上次筛选 / 还原点勾选）—— 仅 UI 偏好，不存扫描结果
$script:GuiPrefsFile = Join-Path $script:GuiRoot 'wintrash.gui.json'
function Get-GuiPrefs {
    $def = @{ Width = 0; Height = 0; Maximized = $false; Search = ''; Severity = 0; Category = ''; RestorePoint = $false }
    if (-not (Test-Path -LiteralPath $script:GuiPrefsFile)) { return $def }
    try {
        $raw = Get-Content -LiteralPath $script:GuiPrefsFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $raw) { return $def }
        if ($null -ne $raw.Width) { $def.Width = [double]$raw.Width }
        if ($null -ne $raw.Height) { $def.Height = [double]$raw.Height }
        if ($null -ne $raw.Maximized) { $def.Maximized = [bool]$raw.Maximized }
        if ($null -ne $raw.Search) { $def.Search = [string]$raw.Search }
        if ($null -ne $raw.Severity) { $def.Severity = [int]$raw.Severity }
        if ($null -ne $raw.Category) { $def.Category = [string]$raw.Category }
        if ($null -ne $raw.RestorePoint) { $def.RestorePoint = [bool]$raw.RestorePoint }
    } catch { }
    return $def
}
function Save-GuiPrefs {
    param([hashtable]$Prefs)
    try {
        $keep = @{}
        if (Test-Path -LiteralPath $script:GuiPrefsFile) {
            try {
                $old = Get-Content -LiteralPath $script:GuiPrefsFile -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($null -ne $old) {
                    # 保留手工写入的治理参数（BackupKeep / BackupDays 等）
                    if ($null -ne $old.BackupKeep) { $keep['BackupKeep'] = $old.BackupKeep }
                    if ($null -ne $old.BackupDays) { $keep['BackupDays'] = $old.BackupDays }
                }
            } catch { }
        }
        $obj = [ordered]@{
            Width        = [int]$Prefs.Width
            Height       = [int]$Prefs.Height
            Maximized    = [bool]$Prefs.Maximized
            Search       = [string]$Prefs.Search
            Severity     = [int]$Prefs.Severity
            Category     = [string]$Prefs.Category
            RestorePoint = [bool]$Prefs.RestorePoint
        }
        foreach ($k in $keep.Keys) { $obj[$k] = $keep[$k] }
        ($obj | ConvertTo-Json) | Set-Content -LiteralPath $script:GuiPrefsFile -Encoding UTF8
    } catch { }
}

$script:GuiText = @{
    zh = @{
        Title = 'WinTrash-CN — Windows 残留清理工具箱'
        Subtitle = 'Windows 残留清理工具箱'
        NavScan = '扫描结果'
        NavBackup = '备份与恢复'
        NavIgnore = '忽略列表'
        NavExport = '报告与导出'
        NavSettings = '设置'
        SideFoot = "扫描阶段只读
删除前强制备份
单文件 · 无安装 · 默认不联网"
        ElevateBtn = '以管理员身份重启 →'
        ScanTitle = '扫描结果'
        ScanStats = '共 {0} 项 · 约 {1} MB · 扫描耗时 {2:N1} s'
        ScanStatsNone = '尚未扫描'
        Rescan = '↻ 重新扫描'
        ExportHtml = '导出 HTML 报告'
        SearchHint = '搜索名称、路径或溯源依据…'
        SevAll = '全部级别'
        SevHigh = '高危'
        SevMed = '中危'
        SevInfo = '提示'
        SelectAll = '全选'
        SelectNone = '清空'
        ColSev = '级别'
        ColName = '名称'
        ColCat = '类别'
        ColTarget = '目标'
        ColSource = '溯源'
        ColSize = '大小 MB'
        ColKind = '删除方式'
        SelStatus = '已选 {0} 项 · 约 {1} MB'
        ReadOnlyHint = '扫描阶段只读，不会修改任何内容'
        CleanBtn = '清理选中项…'
        ImpactTitle = '清理前影响面预览'
        ImpactEmpty = "还没有勾选任何条目。
在列表左侧勾选复选框，
这里会实时汇总将清理的影响面。"
        ImpactSummary = '将清理 {0} 项 | 约 {1} MB'
        ImpactCats = '涉及类别'
        ImpactKinds = '删除方式'
        ImpactAdminWarn = '⚠ {0} 项需要管理员权限（服务 / 计划任务 / 防火墙等）'
        ImpactNoAdmin = '无需管理员权限'
        ImpactBig = '大项警示'
        ImpactBigWarn = '⚠ 大项（>1 GB，清理耗时较长）：{0}'
        ImpactTrace = '溯源依据（帮助判断该不该删）'
        ImpactTraceMore = '… 还有 {0} 项，见列表「溯源」列'
        ImpactBackup = '删除前全部先备份：注册表导出 .reg，目录/文件进回收站或备份目录，计划任务导出 XML。'
        ClearSel = '清空选择'
        BackupClean = '备份并清理…'
        ConfirmTitle = '确认清理这 {0} 项？'
        ConfirmSummary = '将清理 {0} 项 | 约 {1} MB。请确认列表无误后再继续。'
        ConfirmMore = '… 还有 {0} 项'
        ConfirmBackup = '备份位置：'
        ConfirmNote = '文件与目录默认送入回收站，清空回收站后无法从快照或一键恢复取回；超过 4 GB 的目录及回收站不可用时的兜底副本保存在本次备份目录。注册表、计划任务、PATH、服务与防火墙规则另有导出备份，可整批回滚。'
        ScanBusyModuleElapsed = '[{0}/{1}] {2} · 已用 {3:N0}s'
        ScanAdminSupplement = '正在补充管理员权限扫描（Defender / IFEO）…'
        ConfirmRestorePoint = '清理前创建系统还原点（需管理员，约 10–30 秒）'
        RpFailToast = '还原点未创建：{0}（清理继续，备份仍可恢复）'
        RpCreatedToast = '已创建系统还原点'
        CtxIgnore = '忽略此项'
        CtxOpenFolder = '打开所在目录'
        CtxCopySource = '复制溯源'
        Cancel = '取消'
        ConfirmClean = '确认清理'
        BackupTitle = '备份与恢复'
        BackupSub = '每次清理都会生成备份目录，支持从备份恢复 .reg / 计划任务 / PATH'
        BackupEmpty = '还没有备份目录（WinTrashBackups 为空）。'
        Restore = '恢复'
        OpenDir = '打开目录'
        BackupSubRow = '{0} 个文件 · {1} MB'
        RestoreAsk = "确认从这个备份恢复（.reg / 计划任务 / PATH）？
{0}"
        RestoreTitle = '恢复备份'
        RestoreDoneMsg = '恢复完成：成功 {0} 项，失败 {1} 项。已进入回收站的目录/文件请从 Windows 回收站恢复。'
        IgnoreTitle = '忽略列表'
        IgnoreSub = '永久忽略的条目不会出现在扫描结果中'
        IgnoreEmpty = '忽略列表为空。'
        IgnoreClear = '清空忽略列表'
        IgnoreRemove = '移除'
        IgnoreCleared = '忽略列表已清空'
        IgnoreRemoved = '已移除该忽略项'
        ExportTitle = '报告与导出'
        ExportSub = '导出当前扫描结果，便于复核、归档与上报'
        ExportHtmlCard = 'HTML 扫描报告'
        ExportHtmlDesc = '分类统计 + 明细折叠 + 溯源列 [B2] + 深色模式，离线可用。'
        ExportCsvCard = 'CSV 表格'
        ExportCsvDesc = '9 列（含「溯源 Trace」列），Excel 可直接打开，UTF-8 BOM。'
        ExportJsonCard = 'JSON 数据'
        ExportJsonDesc = '含 tool / version / host / isAdmin / categories 汇总与 findings（含 source 字段）。'
        ExportHtmlBtn = '导出 HTML'
        ExportCsvBtn = '导出 CSV'
        ExportJsonBtn = '导出 JSON'
        ExportDiagCard = '诊断包（反馈问题用）'
        ExportDiagDesc = '打包版本、系统信息与最近日志，用户名已自动隐藏；不联网上传，附在 Issue 里方便排查。'
        ExportDiagBtn = '生成诊断包'
        ExportDone = '已导出：{0}'
        ExportNoData = '还没有扫描结果，请先扫描。'
        NavSchedule = '自动扫描'
        NavTasks = '清理任务'
        SideFoot2 = "自动扫描只跑只读扫描
删除前强制备份"
        G_Schedule = '[B3]'
        SchedTitle = '自动扫描计划'
        SchedIntro = '定时执行「只读扫描」并在脚本目录生成 HTML 报告。任务动作固定为 -Action scan，绝不会自动删除任何东西。'
        TaskState = '任务状态'
        TaskKind = '任务类型'
        TaskReadOnly = '仅扫描'
        SchedFreq = '频率'
        SchedDay = '每月第几日'
        SchedWeek = '星期几'
        SchedTime = '时间（HH:MM）'
        SchedTaskName = '任务名称'
        SchedOtherUsers = '同时扫描其他用户'
        SaveCfg = '保存配置'
        ApplyTask = '创建 / 更新任务'
        DeleteTask = '删除任务'
        SchedSaved = '配置已保存：{0}'
        SchedDeleted = '计划任务已删除'
        SchedFail = '操作失败：{0}'
        SchedFolder = '打开配置目录'
        G_Tasks = '[C4]'
        TaskSub = '清理与恢复会在后台执行，完成后自动回到扫描结果'
        TaskEmpty = '当前没有正在执行的任务。'
        Snapshots = '备份快照'
        TaskDoneToast = '任务完成：{0}'
        QuietOnlyScan = '静默输出（-Quiet）只支持扫描，界面里的扫描同样是只读的'
        TasksTitle = '清理任务'
        SchedCfgTitle = '计划配置'
        SettingsSchedLabel = '自动扫描计划'
        SettingsSchedDesc = '设置每月 / 每周 / 每天自动只读扫描，报告生成在脚本目录；任务动作固定为 -Action scan。'
        SettingsSchedBtn = '打开计划设置'
        NavHealth = '一键体检'
        HealthIntro = '分三步体检：基础清理 → 深度清理 → 安全审计。先扫描，再按步处理。'
        HealthEmpty = '尚未扫描，先点「开始体检」。'
        HealthRunBtn = '开始体检'
        HealthRescanBtn = '重新扫描并体检'
        HealthCleanBtn = '清理本步'
        HealthStepSummary = '{0} 项 · 约 {1} MB · {2}'
        HealthRiskLow = '低风险'
        HealthRiskMedium = '中风险'
        HealthRiskHigh = '高风险'
        HealthCleanable = '可清理 {0} 项'
        HealthAuditOnly = '仅审计，不自动清理'
        HealthTitle = '一键体检报告'
        HealthBasic = '第 1 步 · 基础清理'
        HealthDeep = '第 2 步 · 深度清理'
        HealthAudit = '第 3 步 · 安全审计'
        HealthBasicDesc = '低风险：空目录、失效的防火墙规则 / 启动项 / 快捷方式、App Paths 残留。'
        HealthDeepDesc = '中风险：卸载残留、厂商注册表、浏览器扩展残留、无效 PATH / 环境变量、Docker / WSL 残留。'
        HealthAuditDesc = '高风险：映像劫持、Defender 排除项、原生消息、URL 协议、计划任务、服务、根证书。只审计，不自动清理。'
        HealthCleanSelected = '已为你勾选本步 {0} 项并跳转到扫描结果，请复查筛选后再点击「清理选中项…」'
        HealthNothing = '这一步没有可清理的项目。'
        NavSnapshots = '快照回滚'
        G_Snapshots = '[C4]'
        SnapTitle = '快照对比与回滚'
        SnapIntro = '对比清理前后的系统状态快照，或把一次清理整批回滚。'
        SnapEmpty = '还没有快照。清理一次后会自动生成。'
        SnapDiffTitle = '最近两次快照对比'
        SnapAdded = '新增 {0} 项'
        SnapRemoved = '消失 {0} 项'
        SnapKept = '保留 {0} 项'
        SnapSysChanged = '系统状态变化 {0} 处'
        SnapListTitle = '全部快照'
        SnapBatchTitle = '可回滚的清理批次'
        SnapBatchEmpty = '没有可回滚的批次。'
        SnapRollback = '整批回滚'
        SnapDelete = '删除'
        SnapRollbackAsk = '确定整批回滚 {0}？注册表 / 计划任务 / PATH 会被还原。'
        SnapRollbackDone = '回滚完成：成功 {0} 项，失败 {1} 项。'
        SettingsTitle = '设置'
        SettingsSub = 'WinTrash-CN v{0} · 上游 hasoftware/WinTrash（MIT）'
        LangLabel = '界面语言'
        LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（应用后重新打开界面）'
        ApplyLang = '应用并重新打开'
        AboutLabel = '版本与更新'
        AboutDesc = '当前版本 v{0} · 默认不联网，仅在你确认后临时查询一次，用完立即断开连接'
        Disabled = '已禁用'
        NavStar = '⭐ 给作者点 Star'
        BtnCheckUpdate = '检查更新'
        UpdateChecking = '当前版本 v{0} · 正在联网查询新版本（仅本次查询，完成立即断开连接）…'
        UpdateDownloading = '当前版本 v{0} · 正在下载更新包并校验 SHA256（完成立即断开连接）…'
        UpdateCheckingToast = '正在联网查询最新版本，查询结束立即断开网络…'
        UpdateDownloadingToast = '正在下载更新包到暂存目录，完成后立即断开网络…'
        UpdCheckTitle = '检查更新'
        UpdCheckBody = '本次查询仅在您同意后联网一次：向 api.github.com 发送 1 次只读请求获取最新版本（不携带任何个人信息），查询结束立即断开连接并恢复离线。您也可以选择不联网查询，点击「手动跳转更新」用浏览器打开 Releases 页面自行下载。'
        UpdBtnConsent = '同意联网检查'
        UpdBtnOpenRel = '手动跳转更新'
        UpdBtnCancel = '取消'
        UpdUpToDateTitle = '已是最新版本'
        UpdUpToDateBody = '当前版本 v{0}，GitHub 最新正式版为 v{1}，无需更新。本次查询的连接已经关闭。'
        UpdNoRelTitle = '暂未查到可比较的正式版'
        UpdNoRelBody = '仓库返回的版本信息无法识别。本次查询的连接已经关闭，可点击「手动跳转更新」到 Releases 页面查看。'
        UpdBtnOk = '知道了'
        UpdFoundTitle = '发现新版本 v{0}'
        UpdFoundBody = '您当前的版本是 v{1}。下面是更新说明。下载只会把整包解压到独立暂存文件夹并校验 SHA256，绝不覆盖正在运行的文件；下载结束后立即断开网络。'
        UpdNoPkgHint = '提示：该 Release 中未找到匹配的整包 WinTrash-CN-<版本>.zip（可能是早期散装 Release），可点击下方「手动跳转更新」到 Releases 页面下载。'
        UpdBtnDownload = '联网下载更新包'
        UpdBtnLater = '暂不更新'
        UpdFailTitle = '未能完成更新检查'
        UpdFailBody = '本次网络请求已结束，连接已关闭。可能是当前网络无法访问 GitHub、GitHub 接口限流或尚未发布正式版。错误详情：{0}'
        UpdDlFailTitle = '更新包未能就绪'
        UpdDlFailBody = '未改动任何本地程序文件，网络连接已经关闭。原因：{0}'
        UpdDlDoneTitle = '更新包已就绪（SHA256 校验通过）'
        UpdDlDoneBody = 'SHA256 校验通过，已解压到暂存目录。软件未覆盖任何现有文件。请关闭本软件后，把暂存目录里解压出的 3 个文件（WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1）复制到「当前程序目录」替换，再重新打开即可。暂存位置：'
        UpdBtnOpenStage = '打开暂存文件夹'
        UpdBtnOpenCurDir = '打开当前程序目录'
        UpdBtnClose = '关闭'
        StarTitle = '去 GitHub 给作者点 Star'
        StarBody = '下一步将用默认浏览器打开 https://github.com/YukoZ1227/WinTrash-CN 。这一步 PowerShell 自身不发送任何网络请求，联网由你的浏览器完成。登录 GitHub 后，在页面右上角点击 Star 即可支持作者。'
        StarBtnOpen = '打开浏览器'
        RepoOpenedToast = '已交给默认浏览器打开 GitHub 页面'
        UpdErrNoZip = '该 Release 没有匹配的整包 zip'
        UpdErrNoSha = '缺少可用的 SHA256 校验值（API digest 与 SHA256SUMS.txt 均无）'
        UpdErrHash = 'SHA256 校验不一致，已丢弃下载文件'
        AboutStatusFound = '当前版本 v{0} · 发现新版本 v{1}（可再次点击检查更新查看）'
        UpdCurDirMissing = '找不到当前程序所在目录'
        ScanBusyTitle = '正在扫描…'
        ScanBusyPrep = '准备扫描模块…'
        ScanBusyModule = '[{0}/{1}] {2} …'
        CleanBusyTitle = '正在清理…'
        CleanBusyPrep = '准备清理…'
        CleanBusyItem = '[{0}/{1}] {2}: {3}'
        CleanDoneToast = '清理完成：成功 {0} 项，失败 {1} 项 · 备份：{2}'
        CleanDoneMsg = '清理完成：成功 {0} 项，失败 {1} 项。备份目录：{2}（详见 cleanup.log）'
        CleanStopBtn = '停止清理'
        CleanStopping = '正在安全停止…'
        CleanStoppingTitle = '正在安全停止…'
        CleanStoppingLog = '等待当前项完成，随后落盘并收尾…'
        CleanStopTitle = '清理已停止'
        CleanStopToast = '清理已停止：成功 {0} 项，未完成 {1} 项 · 备份：{2}'
        CleanStopMsg = '清理已停止：成功 {0} 项，未完成 {1} 项。备份目录：{2}（详见 cleanup.log）；未完成项未自动续跑，下次重新扫描复查即可。'
        ErrorToast = '操作出错：{0}'
        ElevateNoticeTitle = '即将进入管理员模式'
        ElevateAsk = '部分清理需要管理员权限（{0} 项），即将进入管理员模式，会弹出 Windows 权限确认'
        ElevateFail = '无法以管理员身份启动：{0}'
        ScanDoneToast = '扫描完成：{0} 项 · {1:N1} s'
        NotRemovableTip = '仅报告，不可清理'
        IgnoredHiddenTip = '已按忽略列表隐藏 {0} 项'
        AllCats = '全部'
        RestoreProgress = '正在从备份恢复…'
        NavRules = '规则编辑器'
        VendorAll = '全部厂商'
        RulesTitle = '规则编辑器'
        RulesSub = '在这里修改「国产软件残留」的清理规则：左边选软件，右边改判定条件和清理路径，改完点「保存规则」。'
        RuleNotice = '改完记得点「保存规则」才会生效。保存只写规则文件，不会删除任何文件；「试跑当前厂商」只看不删。'
        RuleSave = '保存规则'
        RuleTest = '试跑（只看不删）'
        RuleConvert = '转为 v2（合并）'
        RuleReload = '重新载入'
        RuleFieldId = '厂商 ID（英文/数字，唯一）'
        RuleFieldDisplay = '显示名称'
        RuleFieldPatterns = '如何判断软件还装着（关键词，分号分隔）'
        RuleFieldFolders = '已安装的文件夹（分号分隔）'
        RuleFieldRegKeys = '注册表位置（分号分隔）'
        RuleColType = '类型'
        RuleColHive = '注册表根'
        RuleColPath = '路径 / 任务路径'
        RuleColName = '名称'
        RuleColSeverity = '严重度'
        RuleColNote = '备注'
        RuleNewVendor = '新建厂商'
        RuleCloneVendor = '复制为自定义'
        RuleDeleteVendor = '删除厂商'
        RuleToggleVendor = '启用 / 禁用'
        RuleAddRow = '新增一条规则'
        RuleDelRow = '删除选中的规则'
        RuleOriginBuiltin = '内置'
        RuleOriginOverride = '覆盖内置'
        RuleOriginCustom = '自定义'
        RuleOriginLegacy = '旧版只读'
        RuleStateDisabled = '已禁用'
        RuleSaved = '规则已保存：{0}（{1} 字节）'
        RuleSaveFail = '保存失败：{0}'
        RuleConverted = '已转为 v2 合并模式（尚未保存，请点击保存）'
        RuleLegacyReadonly = '当前是旧版规则文件（只读），请先点「转为 v2（合并）」，之后就能正常编辑了。'
        RuleVendorNeedId = '请先填写厂商 ID'
        RuleDeleteAsk = '确定删除厂商「{0}」？仅在保存后生效。'
        RuleDeleteBuiltinAsk = '「{0}」是内置厂商，不能删除，只能禁用：确定把它标记为禁用并保存吗？'
        RuleCopySuffix = '副本'
        RuleTestPresent = '试跑：{0} 在场判定命中（视为仍安装，正常扫描会跳过；下面是各条规则当前的命中情况）'
        RuleTestAbsent = '试跑：{0} 不在场，命中 {1} / {2} 条规则（只读，不会删除任何文件）：'
        RuleTestNoHit = '试跑：{0} 不在场，无命中项'
        RuleTestNoVendor = '请先在左侧选择一个厂商'
        RuleTestHint = '点「试跑（只看不删）」可以预览这个厂商会命中哪些残留（不会删除任何东西）。'
        RuleTestHitMark = '命中'
        RuleTestMissMark = '未命中'
        RuleTestNoRules = '这个厂商还没有配置任何规则，点「新增一条规则」加一条再试跑。'
        RuleRestoreVendor = '恢复此厂商'
        RuleRestored = '已把「{0}」恢复为原有规则（还没保存，记得点「保存规则」）'
        RuleRestoreRemoveAsk = '「{0}」是新建的厂商，没有可恢复的原有规则。要直接删除这个厂商吗？'
        RuleRestoreRemoved = '已删除新建厂商「{0}」'
        RuleReloadAsk = '还有未保存的修改，重新载入会全部丢弃（包括新建的厂商）。确定重新载入吗？'
        RuleRowNeedSelect = '请先在下面的表格里点选一条规则，再点删除'
        RuleCloned = '已复制为可编辑的自定义规则（还没保存，改完请点「保存规则」）'
        RuleBuiltinLocked = '这是内置规则，只能看不能改。想改请点「复制为自定义」；改乱了可以点「恢复此厂商」。'
        HealthAuditBtn = '运行安全审计'
        AuditIdle = '点击「运行安全审计」检查自启项（Run/RunOnce、启动文件夹、服务、计划任务）；只读、不联网，不写入扫描结果。'
        AuditRunning = '正在执行安全审计（只读，最长约 4 秒签名预算）…'
        BackupGovSummary = '共 {0} 批备份 + {1} 个归档包 · 合计 {2} MB（其中归档 {3} MB）'
        BackupPolicy = '保留策略：最近 {0} 份且 {1} 天内（任一满足即保留；可在 wintrash.gui.json 用 BackupKeep / BackupDays 调整）'
        BackupSuggested = '建议清理'
        BackupRetained = '保留'
        BackupBtnArchiveOld = '压缩旧备份'
        BackupBtnDeleteOld = '删除旧备份'
        BackupBtnMigrate = '导出迁移包'
        BackupBtnArchiveOne = '归档为 zip'
        BackupBtnDeleteOne = '删除'
        BackupIncludeBackups = '同时包含备份'
        BackupNoSuggested = '没有建议清理的备份批次'
        BackupArchiveOldAsk = '将把 {0} 个建议清理的批次压缩为 zip：{1}。校验条目数一致后删除原目录，继续？'
        BackupDeleteOldAsk = '将删除 {0} 个建议清理的批次（{1} MB），移入回收站。继续？'
        BackupArchiveAsk = '将批次 {0} 压缩为 {1}？校验 zip 条目数一致后会删除原目录。'
        BackupArchiveBigAsk = '该批次有 {0} 个文件 / {1} MB（超过 2GB 或 5000 文件），压缩可能耗时较久，继续？'
        BackupArchiveDone = '归档完成：{0}（{1} 个文件，{2} 条 zip 条目）'
        BackupArchiveFail = '归档失败（原批次已保留）：{0}'
        BackupDeleteAsk = '删除备份批次 {0}（{1} MB）？将移入回收站。'
        BackupDeleteZipAsk = '删除归档包 {0}（{1} MB）？将移入回收站。'
        BackupDeleteDone = '已删除：{0}'
        BackupDeleteFail = '删除失败：{0}'
        BackupMigrateAsk = '导出迁移包到 {0}？（只导出，不导入）'
        BackupMigrateDone = '迁移包已导出：{0}（{1} 个文件）'
        BackupMigrateFail = '导出迁移包失败：{0}'
        BackupBusyTitle = '正在处理备份…'
        BackupCleanTitle = '备份治理'
        BackupZipSection = '归档包（zip）：回滚前请先手动解压'
        NavSpace = '空间分析'
        SpaceTitle = 'C 盘空间分析'
        SpaceIntro = '看看 C 盘哪些地方占空间最大。点「开始分析」才会统计，不会自动删除任何文件。'
        SpaceRunBtn = '↻ 开始分析'
        SpaceRunBtnAgain = '↻ 重新分析'
        SpaceCleanBtn = '清理选中的旧文件'
        SpaceChkHint = '点上面的卡片就能选择要清理的位置；只清理超过 24 小时没动过的旧文件。'
        SpaceIdle = '还没有统计。点「开始分析」看看哪些文件占空间；这一步不会删除任何文件。'
        SpaceBusy = '正在查看 C 盘里占空间的地方，请稍等…'
        SpaceSummary = '共查看 {0} 处常见位置，约 {1:N1} MB；其中 {2:N1} MB（{3} 个超过 {4} 小时没动过的文件）可以勾选清理。用时 {5:N1} 秒。'
        SpaceCatTitle = '哪些地方占空间'
        SpaceTopTitle = '最大的 20 个文件'
        SpaceTopEmpty = '没有找到比较大的文件。'
        SpaceTruncated = '为了不让你等太久，统计提前结束，下面是已找到的部分结果。'
        SpaceCleanableTag = '可以勾选清理'
        SpaceReadOnlyTag = '只看大小'
        SpaceHintTag = '只提醒'
        SpaceCleanAsk = '确定要清理这些 24 小时前留下的旧文件吗？清理前会再让你确认一次，文件先进回收站，可以找回。'
        SpaceCleanSelectOne = '请先点选至少一个要清理的位置。'
        SpaceSelectAllBtn = '全选可清理'
        SpaceSelectNoneBtn = '清空选择'
        SpaceNoOldFiles = '没有可清理的旧文件'
        SpaceImpactEmpty = '先点「开始分析」，再点上面的卡片选择要清理的位置；这里会显示清理前的影响面。'
        SpaceImpactNone = '还没有选中任何位置。点上面的卡片选择要清理的地方，这里会实时显示将清理多少旧文件。'
        SpaceImpactRecycle = '移到回收站'
        SpaceImpactHint = '只清理超过 24 小时没动过的旧文件；正在使用的文件会跳过，清理前还会再确认一次。'
        SpaceCleanNothing = '勾选的地方没有超过 24 小时的旧文件可以清理。'
        SpaceCleanToast = '已找到 {0} 个文件（约 {1:N1} MB），请在下一步确认。'
        SpaceDisclaimer = '这里只统计「我的软件临时文件」「Windows 系统临时文件」「程序崩溃记录」中超过 24 小时的旧文件；清理前会再次确认，文件进回收站，不会自动删除全部文件。'
        AppxBtn = 'Appx 孤儿目录审计'
        AppxTitle = 'UWP / Appx 孤儿目录（只读）'
        AppxRunning = '正在枚举 Appx 包与孤儿目录…'
        AppxOpenDir = '打开目录'
        AppxNone = '未发现第三方包或孤儿目录。'
        AppxOrphanTitle = '孤儿包目录（仅核对，不删除）'
        AppxDisclaimer = '全程只读：不删除任何包或目录；.vhdx 仅提示（可能是 WSL 数据）。'
        HealthAssocBtn = '字体与文件关联'
        AssocTitle = '字体与文件关联（只读）'
        AssocSummary = '发现 {0} 条提示，检查 {1:N1} 秒；仅供人工判断。'
        AssocDisclaimer = '全程只读：不改写 UserChoice、不删除任何登记；找不到程序的关联仅作提醒。'
        AssocRunning = '正在检查字体与文件关联…'
        AssocNone = '没有发现失效的字体登记或文件关联。'
        AssocTruncated = '下面是已找到的部分结果（达到上限或超时）。'
    }
    en = @{
        Title = 'WinTrash-CN — Windows leftover cleaner'
        Subtitle = 'Windows leftover cleaner'
        NavScan = 'Scan results'
        NavBackup = 'Backup & restore'
        NavIgnore = 'Ignore list'
        NavExport = 'Reports & export'
        NavSettings = 'Settings'
        SideFoot = "Read-only scanning
Forced backup before deletion
Single file · no install · offline by default"
        ElevateBtn = 'Restart as administrator →'
        ScanTitle = 'Scan results'
        ScanStats = '{0} items · ~{1} MB · scan took {2:N1} s'
        ScanStatsNone = 'Not scanned yet'
        Rescan = '↻ Rescan'
        ExportHtml = 'Export HTML report'
        SearchHint = 'Search name, path or trace source…'
        SevAll = 'All levels'
        SevHigh = 'High'
        SevMed = 'Medium'
        SevInfo = 'Info'
        SelectAll = 'Select all'
        SelectNone = 'Clear'
        ColSev = 'Severity'
        ColName = 'Name'
        ColCat = 'Category'
        ColTarget = 'Target'
        ColSource = 'Source'
        ColSize = 'Size MB'
        ColKind = 'Remove as'
        SelStatus = '{0} selected · ~{1} MB'
        ReadOnlyHint = 'Scanning is read-only; nothing is changed'
        CleanBtn = 'Clean selected…'
        ImpactTitle = 'Impact preview before cleaning'
        ImpactEmpty = "Nothing is selected yet.
Tick checkboxes in the list;
the impact will be summarized here."
        ImpactSummary = 'Will clean {0} items | ~{1} MB'
        ImpactCats = 'Categories'
        ImpactKinds = 'Removal kinds'
        ImpactAdminWarn = '⚠ {0} items need administrator rights (services / tasks / firewall etc.)'
        ImpactNoAdmin = 'No administrator rights needed'
        ImpactBig = 'Large items'
        ImpactBigWarn = '⚠ Large items (>1 GB, cleaning may take a while): {0}'
        ImpactTrace = 'Trace source (helps decide what to keep)'
        ImpactTraceMore = '… {0} more, see the Source column'
        ImpactBackup = 'Everything is backed up first: registry exported to .reg, folders/files go to the Recycle Bin or backup dir, tasks exported to XML.'
        ClearSel = 'Clear selection'
        BackupClean = 'Backup & clean…'
        ConfirmTitle = 'Clean these {0} items?'
        ConfirmSummary = 'Will clean {0} items | ~{1} MB. Review the list before continuing.'
        ConfirmMore = '… {0} more'
        ConfirmBackup = 'Backup location:'
        ConfirmNote = 'Files and folders go to the Recycle Bin by default; emptying the Recycle Bin makes them unrecoverable from snapshots or one-click rollback. Folders over 4 GB and fallback copies (when the Recycle Bin is unavailable) are saved in this backup folder. Registry, scheduled tasks, PATH, services and firewall rules have separate exported backups and can be rolled back as a batch.'
        ScanBusyModuleElapsed = '[{0}/{1}] {2} · {3:N0}s elapsed'
        ScanAdminSupplement = 'Supplementing admin-only scan (Defender / IFEO)…'
        ConfirmRestorePoint = 'Create a System Restore point before cleaning (admin, ~10–30 s)'
        RpFailToast = 'Restore point not created: {0} (cleaning continues, backup still available)'
        RpCreatedToast = 'System Restore point created'
        CtxIgnore = 'Ignore this item'
        CtxOpenFolder = 'Open containing folder'
        CtxCopySource = 'Copy trace'
        Cancel = 'Cancel'
        ConfirmClean = 'Confirm clean'
        BackupTitle = 'Backup & restore'
        BackupSub = 'Every clean creates a backup folder; restore .reg / scheduled tasks / PATH from it'
        BackupEmpty = 'No backup folders yet (WinTrashBackups is empty).'
        Restore = 'Restore'
        OpenDir = 'Open folder'
        BackupSubRow = '{0} files · {1} MB'
        RestoreAsk = "Restore from this backup (.reg / scheduled tasks / PATH)?
{0}"
        RestoreTitle = 'Restore backup'
        RestoreDoneMsg = 'Restore finished: {0} ok, {1} failed. Items sent to the Recycle Bin must be restored from the Windows Recycle Bin.'
        IgnoreTitle = 'Ignore list'
        IgnoreSub = 'Ignored items never appear in scan results'
        IgnoreEmpty = 'The ignore list is empty.'
        IgnoreClear = 'Clear ignore list'
        IgnoreRemove = 'Remove'
        IgnoreCleared = 'Ignore list cleared'
        IgnoreRemoved = 'Ignored item removed'
        ExportTitle = 'Reports & export'
        ExportSub = 'Export the current scan results for review, archiving and reporting'
        ExportHtmlCard = 'HTML scan report'
        ExportHtmlDesc = 'Category summary + collapsible details + trace column [B2] + dark mode, works offline.'
        ExportCsvCard = 'CSV table'
        ExportCsvDesc = '9 columns (with Trace), opens directly in Excel, UTF-8 BOM.'
        ExportJsonCard = 'JSON data'
        ExportJsonDesc = 'tool / version / host / isAdmin / categories summary and findings (with source field).'
        ExportHtmlBtn = 'Export HTML'
        ExportCsvBtn = 'Export CSV'
        ExportJsonBtn = 'Export JSON'
        ExportDiagCard = 'Diagnostics bundle (for bug reports)'
        ExportDiagDesc = 'Packs version, system info and recent logs with usernames redacted. Never uploaded; attach it to an issue.'
        ExportDiagBtn = 'Create bundle'
        ExportDone = 'Exported: {0}'
        ExportNoData = 'No scan results yet. Scan first.'
        NavSchedule = 'Schedule'
        NavTasks = 'Tasks'
        SideFoot2 = "Scheduled = read-only scan only
Forced backup before deletion"
        G_Schedule = '[B3]'
        SchedTitle = 'Scheduled scan'
        SchedIntro = 'Runs a read-only scan on a timer and writes an HTML report next to the script. The task action is always -Action scan; it never removes anything.'
        TaskState = 'Task state'
        TaskKind = 'Action'
        TaskReadOnly = 'scan only'
        SchedFreq = 'Frequency'
        SchedDay = 'Day of month'
        SchedWeek = 'Day of week'
        SchedTime = 'Time (HH:MM)'
        SchedTaskName = 'Task name'
        SchedOtherUsers = 'Also scan other users'
        SaveCfg = 'Save settings'
        ApplyTask = 'Create / update task'
        DeleteTask = 'Delete task'
        SchedSaved = 'Settings saved: {0}'
        SchedDeleted = 'Scheduled task deleted'
        SchedFail = 'Operation failed: {0}'
        SchedFolder = 'Open settings folder'
        G_Tasks = '[C4]'
        TaskSub = 'Cleaning and restoring run in the background; the view returns when they finish'
        TaskEmpty = 'Nothing is running right now.'
        Snapshots = 'Backup snapshots'
        TaskDoneToast = 'Task finished: {0}'
        QuietOnlyScan = '-Quiet output only applies to scans; scanning in this window is read-only too'
        TasksTitle = 'Tasks'
        SchedCfgTitle = 'Schedule settings'
        SettingsSchedLabel = 'Automatic scan schedule'
        SettingsSchedDesc = 'Run a read-only scan monthly / weekly / daily; the report is written next to the script. The task action is always -Action scan.'
        SettingsSchedBtn = 'Open schedule settings'
        NavHealth = 'Health check'
        HealthIntro = 'Three steps: basic cleanup → deep cleanup → security audit. Scan first, then handle step by step.'
        HealthEmpty = 'Not scanned yet — click “Start health check”.'
        HealthRunBtn = 'Start health check'
        HealthRescanBtn = 'Re-scan and check'
        HealthCleanBtn = 'Clean this step'
        HealthStepSummary = '{0} items · about {1} MB · {2}'
        HealthRiskLow = 'Low risk'
        HealthRiskMedium = 'Medium risk'
        HealthRiskHigh = 'High risk'
        HealthCleanable = '{0} cleanable'
        HealthAuditOnly = 'Audit only — never auto-cleaned'
        HealthTitle = 'One-click health check'
        HealthBasic = 'Step 1 · Basic cleanup'
        HealthDeep = 'Step 2 · Deep cleanup'
        HealthAudit = 'Step 3 · Security audit'
        HealthBasicDesc = 'Low risk: empty folders, broken firewall rules / startup items / shortcuts, App Paths leftovers.'
        HealthDeepDesc = 'Medium risk: uninstall leftovers, vendor registry, browser extension leftovers, invalid PATH / env vars, Docker / WSL leftovers.'
        HealthAuditDesc = 'High risk: IFEO, Defender exclusions, native messages, URL protocols, scheduled tasks, services, root certificates. Audit only — never auto-cleaned.'
        HealthCleanSelected = '{0} items from this step are checked in scan results — review them, then click "Clean selected…"'
        HealthNothing = 'Nothing to clean in this step.'
        NavSnapshots = 'Snapshots'
        G_Snapshots = '[C4]'
        SnapTitle = 'Snapshot compare & rollback'
        SnapIntro = 'Compare system state snapshots before and after a clean, or roll back an entire clean batch.'
        SnapEmpty = 'No snapshot yet. A clean writes one automatically.'
        SnapDiffTitle = 'Compare the two latest snapshots'
        SnapAdded = '{0} items added'
        SnapRemoved = '{0} items gone'
        SnapKept = '{0} items kept'
        SnapSysChanged = '{0} system state changes'
        SnapListTitle = 'All snapshots'
        SnapBatchTitle = 'Clean batches that can be rolled back'
        SnapBatchEmpty = 'No batch to roll back.'
        SnapRollback = 'Roll back'
        SnapDelete = 'Delete'
        SnapRollbackAsk = 'Roll back the whole batch {0}? Registry / scheduled tasks / PATH will be restored.'
        SnapRollbackDone = 'Rollback done: {0} OK, {1} failed.'
        SettingsTitle = 'Settings'
        SettingsSub = 'WinTrash-CN v{0} · upstream hasoftware/WinTrash (MIT)'
        LangLabel = 'Interface language'
        LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (the window reopens after applying)'
        ApplyLang = 'Apply & reopen'
        AboutLabel = 'Version & updates'
        AboutDesc = 'Current version v{0} · Offline by default; checks once only when you confirm, then disconnects immediately'
        Disabled = 'Disabled'
        NavStar = '⭐ Star us on GitHub'
        BtnCheckUpdate = 'Check for updates'
        UpdateChecking = 'Current v{0} · Checking GitHub Releases once (disconnects immediately after)…'
        UpdateDownloading = 'Current v{0} · Downloading package and verifying SHA256 (disconnects when done)…'
        UpdateCheckingToast = 'Checking latest release once; network closes right after…'
        UpdateDownloadingToast = 'Downloading to staging folder; network closes right after…'
        UpdCheckTitle = 'Check for updates'
        UpdCheckBody = 'Only with your consent, WinTrash sends exactly 1 read-only HTTPS request to api.github.com to look up the latest version (no personal data is sent). The connection closes immediately afterwards and the app returns to being offline. You can also skip querying and use "Manual update page" to open Releases in your browser and download by yourself.'
        UpdBtnConsent = 'Allow online check'
        UpdBtnOpenRel = 'Manual update page'
        UpdBtnCancel = 'Cancel'
        UpdUpToDateTitle = 'You are up to date'
        UpdUpToDateBody = 'Current version v{0}; latest GitHub release is v{1}. No update needed. The connection has been closed.'
        UpdNoRelTitle = 'No comparable release found'
        UpdNoRelBody = 'The repository returned an unrecognized version tag. The connection is closed; use "Manual update page" to view Releases in your browser.'
        UpdBtnOk = 'Got it'
        UpdFoundTitle = 'New version v{0} available'
        UpdFoundBody = 'Your current version is v{1}. Notes are below. Downloading only unpacks to a separate staging folder after SHA256 verification and never overwrites running files; the connection closes as soon as downloading finishes.'
        UpdNoPkgHint = 'Note: no matching full package WinTrash-CN-<version>.zip was found on this Release (older releases shipped loose files). Use "Manual update page" to download manually.'
        UpdBtnDownload = 'Download package'
        UpdBtnLater = 'Not now'
        UpdFailTitle = 'Update check did not finish'
        UpdFailBody = 'The request ended and the connection is closed. GitHub may be unreachable from your network, rate-limited, or no formal release exists yet. Details: {0}'
        UpdDlFailTitle = 'Update package not ready'
        UpdDlFailBody = 'No local program files were changed and the connection is closed. Reason: {0}'
        UpdDlDoneTitle = 'Update package ready (SHA256 verified)'
        UpdDlDoneBody = 'SHA256 verified and unpacked into a staging folder. No existing files were overwritten. Close this app, copy the 3 unpacked files (WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1) into the current program folder, then reopen. Staging folder:'
        UpdBtnOpenStage = 'Open staging folder'
        UpdBtnOpenCurDir = 'Open current program folder'
        UpdBtnClose = 'Close'
        StarTitle = 'Star WinTrash-CN on GitHub'
        StarBody = 'This opens https://github.com/YukoZ1227/WinTrash-CN in your default browser. PowerShell itself sends no network traffic; only your browser connects. After signing in to GitHub, click Star at the top right of the page to support the author.'
        StarBtnOpen = 'Open in browser'
        RepoOpenedToast = 'Opened GitHub page in your default browser'
        UpdErrNoZip = 'This Release has no matching full zip package'
        UpdErrNoSha = 'No SHA256 value available (neither API digest nor SHA256SUMS.txt)'
        UpdErrHash = 'SHA256 mismatch; downloaded file was discarded'
        AboutStatusFound = 'Current v{0} · New version v{1} found (click Check to view again)'
        UpdCurDirMissing = 'Cannot find the current program folder'
        ScanBusyTitle = 'Scanning…'
        ScanBusyPrep = 'Preparing scan modules…'
        ScanBusyModule = '[{0}/{1}] {2} …'
        CleanBusyTitle = 'Cleaning…'
        CleanBusyPrep = 'Preparing clean…'
        CleanBusyItem = '[{0}/{1}] {2}: {3}'
        CleanDoneToast = 'Clean finished: {0} ok, {1} failed · backup: {2}'
        CleanDoneMsg = 'Clean finished: {0} ok, {1} failed. Backup folder: {2} (see cleanup.log)'
        CleanStopBtn = 'Stop cleaning'
        CleanStopping = 'Stopping safely…'
        CleanStoppingTitle = 'Stopping safely…'
        CleanStoppingLog = 'Finishing the current item, then saving progress…'
        CleanStopTitle = 'Cleaning stopped'
        CleanStopToast = 'Cleaning stopped: {0} done, {1} not done · backup: {2}'
        CleanStopMsg = 'Cleaning stopped: {0} done, {1} not done. Backup folder: {2} (see cleanup.log). Unfinished items are not resumed automatically; rescan and review them next time.'
        ErrorToast = 'Operation failed: {0}'
        ElevateNoticeTitle = 'Switching to Administrator mode'
        ElevateAsk = 'Some items ({0}) require administrator rights. Switching to Administrator mode now; Windows will ask for permission.'
        ElevateFail = 'Cannot start as administrator: {0}'
        ScanDoneToast = 'Scan finished: {0} items · {1:N1} s'
        NotRemovableTip = 'Report only, cannot be cleaned'
        IgnoredHiddenTip = '{0} items hidden by the ignore list'
        AllCats = 'All'
        RestoreProgress = 'Restoring from backup…'
        NavRules = 'Rule editor'
        VendorAll = 'All vendors'
        RulesTitle = 'Rule editor'
        RulesSub = 'Edit the "Chinese software leftovers" cleaning rules here: pick a vendor on the left, change its detection and cleanup paths on the right, then click "Save rules".'
        RuleNotice = 'Click "Save rules" to apply your changes. Saving only writes the rules file and never deletes any files; "Test current vendor" only checks, never deletes.'
        RuleSave = 'Save rules'
        RuleTest = 'Test (check only, no delete)'
        RuleConvert = 'Convert to v2 (merge)'
        RuleReload = 'Reload'
        RuleFieldId = 'Vendor ID (letters/digits, unique)'
        RuleFieldDisplay = 'Display name'
        RuleFieldPatterns = 'How to tell the app is still installed (keywords, ; separated)'
        RuleFieldFolders = 'Installed folders (; separated)'
        RuleFieldRegKeys = 'Registry locations (; separated)'
        RuleColType = 'Type'
        RuleColHive = 'Registry root'
        RuleColPath = 'Path / task path'
        RuleColName = 'Name'
        RuleColSeverity = 'Severity'
        RuleColNote = 'Note'
        RuleNewVendor = 'New vendor'
        RuleCloneVendor = 'Copy as custom'
        RuleDeleteVendor = 'Delete vendor'
        RuleToggleVendor = 'Enable / disable'
        RuleAddRow = 'Add a rule'
        RuleDelRow = 'Delete selected rule'
        RuleOriginBuiltin = 'Built-in'
        RuleOriginOverride = 'Override'
        RuleOriginCustom = 'Custom'
        RuleOriginLegacy = 'Legacy read-only'
        RuleStateDisabled = 'Disabled'
        RuleSaved = 'Rules saved: {0} ({1} bytes)'
        RuleSaveFail = 'Save failed: {0}'
        RuleConverted = 'Converted to v2 merge mode (not saved yet; click Save)'
        RuleLegacyReadonly = 'This is an old-format rules file (read-only). Click "Convert to v2 (merge)" first, then you can edit normally.'
        RuleVendorNeedId = 'Enter a vendor ID first'
        RuleDeleteAsk = 'Delete vendor "{0}"? Takes effect after saving.'
        RuleDeleteBuiltinAsk = '"{0}" is a built-in vendor. It cannot be deleted, only disabled. Mark it disabled and save?'
        RuleCopySuffix = 'copy'
        RuleTestPresent = 'Test: {0} presence hit (treated as installed; a normal scan would skip it; below is the current result of each rule)'
        RuleTestAbsent = 'Test: {0} absent, {1} / {2} rules hit (read-only, nothing is deleted):'
        RuleTestNoHit = 'Test: {0} absent, no hits'
        RuleTestNoVendor = 'Select a vendor on the left first'
        RuleTestHint = 'Click "Test (check only, no delete)" to preview which leftovers this vendor would hit (nothing is deleted).'
        RuleTestHitMark = 'HIT'
        RuleTestMissMark = 'MISS'
        RuleTestNoRules = 'This vendor has no rules yet. Click "Add a rule" to add one, then test again.'
        RuleRestoreVendor = 'Restore vendor'
        RuleRestored = 'Restored "{0}" to its original rules (not saved yet; click Save rules)'
        RuleRestoreRemoveAsk = '"{0}" is a newly created vendor with no original rules to restore. Delete this vendor?'
        RuleRestoreRemoved = 'Removed new vendor "{0}"'
        RuleReloadAsk = 'There are unsaved changes. Reloading will discard all of them (including new vendors). Reload anyway?'
        RuleRowNeedSelect = 'Click a rule row in the table below first, then delete'
        RuleCloned = 'Copied as an editable custom rule (not saved yet; click Save rules when done)'
        RuleBuiltinLocked = 'This is a built-in rule: view only. Click "Copy as custom" to edit it; if you mess it up, click "Restore vendor".'
        HealthAuditBtn = 'Run security audit'
        AuditIdle = 'Click "Run security audit" to inspect startup items (Run/RunOnce, startup folders, services, scheduled tasks). Read-only, offline, not written to scan results.'
        AuditRunning = 'Running security audit (read-only, signature budget up to 4 s)...'
        BackupGovSummary = '{0} backup batch(es) + {1} archive zip(s) · {2} MB total ({3} MB archived)'
        BackupPolicy = 'Keep policy: latest {0} batches and within {1} days (either keeps a batch; edit BackupKeep / BackupDays in wintrash.gui.json)'
        BackupSuggested = 'Cleanup suggested'
        BackupRetained = 'Kept'
        BackupBtnArchiveOld = 'Archive old backups'
        BackupBtnDeleteOld = 'Delete old backups'
        BackupBtnMigrate = 'Export migration package'
        BackupBtnArchiveOne = 'Archive to zip'
        BackupBtnDeleteOne = 'Delete'
        BackupIncludeBackups = 'Include backups'
        BackupNoSuggested = 'No backup batch is suggested for cleanup'
        BackupArchiveOldAsk = 'Archive {0} suggested batch(es) to zip: {1}. Original folders are deleted only after entry counts match. Continue?'
        BackupDeleteOldAsk = 'Delete {0} suggested batch(es) ({1} MB) to the recycle bin. Continue?'
        BackupArchiveAsk = 'Archive batch {0} to {1}? The original folder is deleted after the zip entry count matches.'
        BackupArchiveBigAsk = 'This batch has {0} files / {1} MB (over 2 GB or 5000 files); archiving may take a while. Continue?'
        BackupArchiveDone = 'Archived: {0} ({1} files, {2} zip entries)'
        BackupArchiveFail = 'Archive failed (original kept): {0}'
        BackupDeleteAsk = 'Delete backup batch {0} ({1} MB)? It will be moved to the recycle bin.'
        BackupDeleteZipAsk = 'Delete archive zip {0} ({1} MB)? It will be moved to the recycle bin.'
        BackupDeleteDone = 'Deleted: {0}'
        BackupDeleteFail = 'Delete failed: {0}'
        BackupMigrateAsk = 'Export migration package to {0}? (export only, no import)'
        BackupMigrateDone = 'Migration package exported: {0} ({1} files)'
        BackupMigrateFail = 'Export failed: {0}'
        BackupBusyTitle = 'Working on backups...'
        BackupCleanTitle = 'Backup governance'
        BackupZipSection = 'Archive zips (extract manually before rollback)'
        NavSpace = 'Space analysis'
        SpaceTitle = 'C: Drive Space Analysis'
        SpaceIntro = 'See what is taking up space on drive C:. Analysis only runs when you click Start; nothing is deleted automatically.'
        SpaceRunBtn = '↻ Start analysis'
        SpaceRunBtnAgain = '↻ Analyze again'
        SpaceCleanBtn = 'Clean selected old files'
        SpaceChkHint = 'Click a card above to choose what to clean; only files untouched for over 24 hours are cleaned.'
        SpaceIdle = 'Not analyzed yet. Click Start analysis to see what takes up space; this step deletes nothing.'
        SpaceBusy = 'Checking what takes up space on drive C:...'
        SpaceSummary = 'Checked {0} common locations, about {1:N1} MB in total; {2:N1} MB ({3} files untouched for over {4} hours) can be selected for cleanup. Took {5:N1} s.'
        SpaceCatTitle = 'Where the space is used'
        SpaceTopTitle = 'The 20 largest files'
        SpaceTopEmpty = 'No large files found.'
        SpaceTruncated = 'Stopped early so you do not have to wait; below are the results found so far.'
        SpaceCleanableTag = 'Can be cleaned'
        SpaceReadOnlyTag = 'Size only'
        SpaceHintTag = 'Note only'
        SpaceCleanAsk = 'Clean these old files left over for more than 24 hours? You will confirm once more, and files go to the Recycle Bin so they can be restored.'
        SpaceCleanSelectOne = 'Click at least one location to clean.'
        SpaceSelectAllBtn = 'Select cleanable'
        SpaceSelectNoneBtn = 'Clear selection'
        SpaceNoOldFiles = 'No old files to clean'
        SpaceImpactEmpty = 'Click "Start analysis" above, then click a card to choose what to clean; the impact preview will show here.'
        SpaceImpactNone = 'Nothing selected yet. Click a card above to choose what to clean; this panel shows how many old files will be cleaned.'
        SpaceImpactRecycle = 'Move to Recycle Bin'
        SpaceImpactHint = 'Only files untouched for over 24 hours are cleaned; files in use are skipped, and you confirm once more before cleaning.'
        SpaceCleanNothing = 'No files older than 24 hours found in the selected items.'
        SpaceCleanToast = 'Found {0} files (about {1:N1} MB); please review in the next step.'
        SpaceDisclaimer = 'Only old files (over 24 hours) in Temporary files from my apps / Windows system temporary files / App crash reports can be selected. No one-click wipe; you always confirm first and files go to the Recycle Bin.'
        AppxBtn = 'Appx orphan audit'
        AppxTitle = 'UWP / Appx Orphan Directories (read-only)'
        AppxRunning = 'Enumerating Appx packages and orphan directories...'
        AppxOpenDir = 'Open folder'
        AppxNone = 'No third-party packages or orphan directories found.'
        AppxOrphanTitle = 'Orphan package directories (inspect only, never deleted)'
        AppxDisclaimer = 'Strictly read-only: no packages or directories are deleted; .vhdx is hint only (may be WSL data).'
        HealthAssocBtn = 'Fonts & File Associations'
        AssocTitle = 'Fonts & File Associations (read-only)'
        AssocSummary = '{0} hints found in {1:N1}s; for manual review only.'
        AssocDisclaimer = 'Strictly read-only: UserChoice is never modified and nothing is deleted; broken associations are hints only.'
        AssocRunning = 'Checking fonts and file associations...'
        AssocNone = 'No broken font registrations or file associations found.'
        AssocTruncated = 'Partial results shown (limit or time budget reached).'
    }
}

# [WinTrash-CN][B5] 日本語 / 한국어 / 繁體中文 的界面文案
$script:GuiText['ja'] = @{
    Title = 'WinTrash-CN — Windows 残存物クリーンアップツール箱'
    Subtitle = 'Windows 残存物クリーンアップツール箱'
    NavScan = 'スキャン結果'
    NavBackup = 'バックアップと復元'
    NavIgnore = '無視リスト'
    NavExport = 'レポートとエクスポート'
    NavSettings = '設定'
    SideFoot = "読み取り専用スキャン
削除前に必ずバックアップ
単一ファイル · インストール不要 · 既定オフライン"
    ElevateBtn = '管理者として再起動 →'
    ScanTitle = 'スキャン結果'
    ScanStats = '項目 {0} 件 · 約 {1} MB · スキャンに {2:N1} 秒'
    ScanStatsNone = '未スキャン'
    Rescan = '↻ 再スキャン'
    ExportHtml = 'HTML レポートをエクスポート'
    SearchHint = '名前・パス・追跡根拠を検索…'
    SevAll = 'すべてのレベル'
    SevHigh = '高'
    SevMed = '中'
    SevInfo = '情報'
    SelectAll = 'すべて選択'
    SelectNone = '選択解除'
    ColSev = '重要度'
    ColName = '名前'
    ColCat = 'カテゴリ'
    ColTarget = '対象'
    ColSource = '追跡元'
    ColSize = 'サイズ MB'
    ColKind = '削除方法'
    SelStatus = '{0} 件を選択 · 約 {1} MB'
    ReadOnlyHint = 'スキャンは読み取り専用です。変更は行いません'
    CleanBtn = '選択項目をクリーン…'
    ImpactTitle = 'クリーン前の影響プレビュー'
    ImpactEmpty = "まだ何も選択されていません。
リストでチェックボックスをオンにすると、
ここにクリーン影響の要約が表示されます。"
    ImpactSummary = '{0} 件をクリーン | 約 {1} MB'
    ImpactCats = 'カテゴリ'
    ImpactKinds = '削除方法'
    ImpactAdminWarn = '⚠ {0} 件は管理者権限が必要です（サービス / タスク スケジューラ / ファイアウォールなど）'
    ImpactNoAdmin = '管理者権限は不要です'
    ImpactBig = '大きな項目'
    ImpactBigWarn = '⚠ 大きな項目（>1 GB、クリーンに時間がかかる場合があります）: {0}'
    ImpactTrace = '追跡根拠（残すかどうかの判断に役立ちます）'
    ImpactTraceMore = '… 他 {0} 件は「追跡元」列を参照'
    ImpactBackup = '削除前にすべてバックアップします: レジストリは .reg に書き出し、フォルダ/ファイルはゴミ箱かバックアップ先へ、タスクは XML に書き出し。'
    ClearSel = '選択を解除'
    BackupClean = 'バックアップしてクリーン…'
    ConfirmTitle = 'この {0} 件をクリーンしますか？'
    ConfirmSummary = '{0} 件をクリーン | 約 {1} MB。続行前にリストをご確認ください。'
    ConfirmMore = '… 他 {0} 件'
    ConfirmBackup = 'バックアップ先:'
    ConfirmNote = 'ファイルとフォルダーは既定でゴミ箱へ送られ、ゴミ箱を空にするとスナップショットやワンクリック復元では取り戻せません。4 GB 超のフォルダーおよびゴミ箱が使えない場合の退避コピーは今回のバックアップ先に保存されます。レジストリ、タスク、PATH、サービス、ファイアウォール規則は別途エクスポートされ、一括ロールバックできます。'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · 経過 {3:N0}s'
    ScanAdminSupplement = '管理者権限が必要な項目を追加スキャン中 (Defender / IFEO)…'
    ConfirmRestorePoint = 'クリーン前にシステムの復元ポイントを作成（管理者権限、約 10〜30 秒）'
    RpFailToast = '復元ポイントを作成できませんでした：{0}（クリーンは続行、バックアップは利用可能）'
    RpCreatedToast = 'システムの復元ポイントを作成しました'
    CtxIgnore = 'この項目を無視'
    CtxOpenFolder = 'フォルダーを開く'
    CtxCopySource = 'トレースをコピー'
    Cancel = 'キャンセル'
    ConfirmClean = 'クリーンを実行'
    BackupTitle = 'バックアップと復元'
    BackupSub = 'クリーンごとにバックアップフォルダーが作られます。.reg / スケジュールタスク / PATH をここから復元できます'
    BackupEmpty = 'バックアップフォルダーがまだありません（WinTrashBackups が空です）。'
    Restore = '復元'
    OpenDir = 'フォルダーを開く'
    BackupSubRow = '{0} ファイル · {1} MB'
    RestoreAsk = "このバックアップから復元しますか（.reg / スケジュールタスク / PATH）？
{0}"
    RestoreTitle = 'バックアップの復元'
    RestoreDoneMsg = '復元完了: 成功 {0} 件、失敗 {1} 件。ゴミ箱に移した項目は Windows のゴミ箱から復元してください。'
    IgnoreTitle = '無視リスト'
    IgnoreSub = '無視した項目はスキャン結果に一切表示されません'
    IgnoreEmpty = '無視リストは空です。'
    IgnoreClear = '無視リストを空にする'
    IgnoreRemove = '削除'
    IgnoreCleared = '無視リストを空にしました'
    IgnoreRemoved = '無視項目を削除しました'
    ExportTitle = 'レポートとエクスポート'
    ExportSub = '現在のスキャン結果をエクスポートして、確認・保存・報告に使えます'
    ExportHtmlCard = 'HTML スキャンレポート'
    ExportHtmlDesc = 'カテゴリ集計 + 折りたた可能な明細 + 追跡列 [B2] + ダークモード、オフラインで動作します。'
    ExportCsvCard = 'CSV テーブル'
    ExportCsvDesc = '9 列（追跡列を含む）、Excel で直接開けます、UTF-8 BOM。'
    ExportJsonCard = 'JSON データ'
    ExportJsonDesc = 'tool / version / host / isAdmin / カテゴリ集計と検出結果（source フィールド付き）。'
    ExportHtmlBtn = 'HTML をエクスポート'
    ExportCsvBtn = 'CSV をエクスポート'
    ExportJsonBtn = 'JSON をエクスポート'
    ExportDiagCard = '診断パック（不具合報告用）'
    ExportDiagDesc = 'バージョン・システム情報・直近のログをユーザー名を伏せてまとめます。送信はされません。'
    ExportDiagBtn = '診断パック作成'
    ExportDone = 'エクスポートしました: {0}'
    ExportNoData = 'スキャン結果がありません。先にスキャンしてください。'
        NavSchedule = '自動スキャン'
        NavTasks = 'タスク'
        SideFoot2 = "自動スキャンは読み取り専用のみ
削除前に必ずバックアップ"
        G_Schedule = '[B3]'
        SchedTitle = '自動スキャンのスケジュール'
        SchedIntro = '読み取り専用スキャンを定期的に実行し、スクリプトと同じフォルダーに HTML レポートを書き出します。タスクの動作は常に -Action scan で、何も削除しません。'
        TaskState = 'タスクの状態'
        TaskKind = '動作'
        TaskReadOnly = 'スキャンのみ'
        SchedFreq = '頻度'
        SchedDay = '毎月の日'
        SchedWeek = '曜日'
        SchedTime = '時刻（HH:MM）'
        SchedTaskName = 'タスク名'
        SchedOtherUsers = '他のユーザーもスキャン'
        SaveCfg = '設定を保存'
        ApplyTask = 'タスクを作成 / 更新'
        DeleteTask = 'タスクを削除'
        SchedSaved = '設定を保存しました：{0}'
        SchedDeleted = 'タスクを削除しました'
        SchedFail = '操作に失敗しました：{0}'
        SchedFolder = '設定フォルダーを開く'
        G_Tasks = '[C4]'
        TaskSub = 'クリーニングと復元はバックグラウンドで実行され、完了するとスキャン結果に戻ります'
        TaskEmpty = '実行中のタスクはありません。'
        Snapshots = 'バックアップのスナップショット'
        TaskDoneToast = 'タスク完了：{0}'
        QuietOnlyScan = '-Quiet はスキャンのみです。この画面のスキャンも読み取り専用です'
        TasksTitle = 'タスク'
        SchedCfgTitle = 'スケジュール設定'
        SettingsSchedLabel = '自動スキャンスケジュール'
        SettingsSchedDesc = '月 / 週 / 日の読み取り専用スキャンを設定します。レポートはスクリプトの隣に生成されます。タスクの動作は常に -Action scan です。'
        SettingsSchedBtn = 'スケジュール設定を開く'
        NavHealth = '健全性チェック'
        HealthIntro = '3 ステップ: 基本クリーン → 詳細クリーン → セキュリティ監査。まずスキャンし、段階ごとに対応します。'
        HealthEmpty = '未スキャンです。「健全性チェックを開始」を押してください。'
        HealthRunBtn = '健全性チェックを開始'
        HealthRescanBtn = '再スキャンしてチェック'
        HealthCleanBtn = 'このステップを削除'
        HealthStepSummary = '{0} 件 · 約 {1} MB · {2}'
        HealthRiskLow = '低リスク'
        HealthRiskMedium = '中リスク'
        HealthRiskHigh = '高リスク'
        HealthCleanable = '削除可能 {0} 件'
        HealthAuditOnly = '監査のみ（自動削除なし）'
        HealthTitle = 'ワンクリック健全性チェック'
        HealthBasic = 'ステップ 1 · 基本クリーン'
        HealthDeep = 'ステップ 2 · 詳細クリーン'
        HealthAudit = 'ステップ 3 · セキュリティ監査'
        HealthBasicDesc = '低リスク: 空のフォルダ、無効なファイアウォール規則 / スタートアップ / ショートカット、App Paths の残留。'
        HealthDeepDesc = '中リスク: アンインストール残留、ベンダーのレジストリ、ブラウザ拡張の残留、不正な PATH / 環境変数、Docker / WSL の残留。'
        HealthAuditDesc = '高リスク: IFEO、Defender の除外項目、ネイティブメッセージ、URL プロトコル、タスクスケジューラ、サービス、ルート証明書。監査のみ（自動削除なし）。'
        HealthCleanSelected = 'このステップの {0} 件をチェックしてスキャン結果へ移動しました。内容を確認してから「選択項目をクリーン…」を押してください'
        HealthNothing = 'このステップに削除できる項目はありません。'
        NavSnapshots = 'スナップショット'
        G_Snapshots = '[C4]'
        SnapTitle = 'スナップショット比較とロールバック'
        SnapIntro = 'クリーン前後のシステム状態を比較、またはクリーン全体をロールバックします。'
        SnapEmpty = 'スナップショットはまだありません。クリーン時に自動生成されます。'
        SnapDiffTitle = '直近 2 件のスナップショット比較'
        SnapAdded = '{0} 件追加'
        SnapRemoved = '{0} 件消失'
        SnapKept = '{0} 件保持'
        SnapSysChanged = 'システム状態の変化 {0} 件'
        SnapListTitle = 'すべてのスナップショット'
        SnapBatchTitle = 'ロールバックできるクリーン履歴'
        SnapBatchEmpty = 'ロールバックできる履歴はありません。'
        SnapRollback = 'まとめてロールバック'
        SnapDelete = '削除'
        SnapRollbackAsk = '{0} をまとめてロールバックしますか？レジストリ / タスク / PATH を復元します。'
        SnapRollbackDone = 'ロールバック完了: 成功 {0}、失敗 {1}。'
    SettingsTitle = '設定'
    SettingsSub = 'WinTrash-CN v{0} · 上流 hasoftware/WinTrash (MIT)'
    LangLabel = '表示言語'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（適用後にウィンドウが再起動します）'
    ApplyLang = '適用して開き直す'
    AboutLabel = 'バージョンと更新'
    AboutDesc = '現在のバージョン v{0} · 既定はオフライン。確認時のみ 1 回照会し即切断'
    Disabled = '無効'
    NavStar = '⭐ GitHub でスターを付ける'
    BtnCheckUpdate = '更新を確認'
    UpdateChecking = '現在 v{0} · GitHub Releases を 1 回照会中（完了後すぐ切断）…'
    UpdateDownloading = '現在 v{0} · 更新パッケージをダウンロードして SHA256 を検証中…'
    UpdateCheckingToast = '最新版を 1 回照会中。完了後すぐネットワークを切断します…'
    UpdateDownloadingToast = 'ステージング先へダウンロード中。完了後すぐ切断します…'
    UpdCheckTitle = '更新を確認'
    UpdCheckBody = '同意いただいた場合のみ、api.github.com へ読み取り専用の HTTPS リクエストを 1 回だけ送信し最新バージョンを調べます（個人情報は送信しません）。完了後すぐ接続を切断してオフラインに戻ります。ネット照会せず「手動アップデートページ」からブラウザで Releases ページを開き、手動で入手することもできます。'
    UpdBtnConsent = 'オンライン確認を許可'
    UpdBtnOpenRel = '手動アップデートページ'
    UpdBtnCancel = 'キャンセル'
    UpdUpToDateTitle = '最新バージョンです'
    UpdUpToDateBody = '現在のバージョン v{0}、GitHub の最新正式版 v{1}。更新は不要です。接続はすでに切断されています。'
    UpdNoRelTitle = '比較可能な正式版が見つかりません'
    UpdNoRelBody = 'リポジトリのバージョン情報を認識できませんでした。接続は切断済みです。「手動アップデートページ」からブラウザで Releases をご確認ください。'
    UpdBtnOk = 'OK'
    UpdFoundTitle = '新しいバージョン v{0} があります'
    UpdFoundBody = '現在のバージョンは v{1} です。更新内容は以下の通りです。ダウンロードは SHA256 検証後に独立した一時フォルダへ展開するだけで、実行中のファイルを上書きしません。完了後すぐ接続を切断します。'
    UpdNoPkgHint = '注意：この Release に一致する整包 WinTrash-CN-<バージョン>.zip が見つかりません（旧形式の可能性）。「手動アップデートページ」から入手してください。'
    UpdBtnDownload = '更新パッケージをダウンロード'
    UpdBtnLater = '後で'
    UpdFailTitle = '更新確認を完了できませんでした'
    UpdFailBody = 'リクエストは終了し接続は切断されました。GitHub への接続不可、API 制限、正式版未公開などの可能性があります。詳細：{0}'
    UpdDlFailTitle = '更新パッケージを用意できませんでした'
    UpdDlFailBody = 'ローカルのプログラムファイルは変更されておらず、接続も切断されています。理由：{0}'
    UpdDlDoneTitle = '更新パッケージの準備完了（SHA256 検証済み）'
    UpdDlDoneBody = 'SHA256 検証に合格し、一時フォルダへ展開しました。既存ファイルは一切上書きしていません。本ソフトを閉じ、展開された 3 つのファイル（WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1）を現在のプログラムフォルダへコピーしてから再起動してください。展開先：'
    UpdBtnOpenStage = '展開フォルダを開く'
    UpdBtnOpenCurDir = '現在のプログラムフォルダを開く'
    UpdBtnClose = '閉じる'
    StarTitle = 'GitHub でスターを付けて応援'
    StarBody = '既定のブラウザで https://github.com/YukoZ1227/WinTrash-CN を開きます。この操作では PowerShell 自身はネット通信を行わず、通信はブラウザだけが行います。GitHub にログインし、ページ右上の Star をクリックすると作者を応援できます。'
    StarBtnOpen = 'ブラウザで開く'
    RepoOpenedToast = 'ブラウザで GitHub ページを開きました'
    UpdErrNoZip = '一致する整包 zip がありません'
    UpdErrNoSha = '利用可能な SHA256 値がありません'
    UpdErrHash = 'SHA256 が一致しないためダウンロードを破棄しました'
    AboutStatusFound = '現在 v{0} · 新バージョン v{1} を検出（「更新を確認」で再表示）'
    UpdCurDirMissing = '現在のプログラムフォルダが見つかりません'
    ScanBusyTitle = 'スキャン中…'
    ScanBusyPrep = 'スキャンモジュールを準備中…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'クリーン中…'
    CleanBusyPrep = 'クリーンを準備中…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'クリーン完了: 成功 {0} 件、失敗 {1} 件 · バックアップ: {2}'
    CleanDoneMsg = 'クリーン完了: 成功 {0} 件、失敗 {1} 件。バックアップフォルダー: {2}（cleanup.log 参照）'
    CleanStopBtn = 'クリーンを停止'
    CleanStopping = '安全に停止中…'
    CleanStoppingTitle = '安全に停止中…'
    CleanStoppingLog = '現在の項目を完了してから進捗を保存します…'
    CleanStopTitle = 'クリーンを停止しました'
    CleanStopToast = 'クリーン停止: 成功 {0} 件、未処理 {1} 件 · バックアップ: {2}'
    CleanStopMsg = 'クリーンを停止しました: 成功 {0} 件、未処理 {1} 件。バックアップフォルダー: {2}（cleanup.log 参照）。未処理項目は自動再開されません。次回スキャンで再確認してください。'
    ErrorToast = '操作に失敗しました: {0}'
    ElevateNoticeTitle = '管理者モードに切り替えます'
    ElevateAsk = '一部の項目（{0} 件）に管理者権限が必要です。これから管理者モードに切り替わります（Windows の権限確認が表示されます）。'
    ElevateFail = '管理者として起動できません: {0}'
    ScanDoneToast = 'スキャン完了: {0} 件 · {1:N1} 秒'
    NotRemovableTip = '報告のみ（クリーンできません）'
    IgnoredHiddenTip = '無視リストにより {0} 件を非表示'
    AllCats = 'すべて'
    RestoreProgress = 'バックアップから復元中…'
    NavRules = 'ルール エディター'
    VendorAll = 'すべてのベンダー'
    RulesTitle = 'ルール エディター'
    RulesSub = 'ここで「中国系ソフトの残留」クリーンアップ ルールを編集します：左でソフトを選び、右で判定条件とクリーンアップ パスを変更し、「ルールを保存」をクリックしてください。'
    RuleNotice = '変更後は「ルールを保存」をクリックすると反映されます。保存はルール ファイルのみに書き込み、ファイルは削除しません。「現在のベンダーをテスト」は確認のみで削除しません。'
    RuleSave = 'ルールを保存'
    RuleTest = 'テスト（確認のみ・削除なし）'
    RuleConvert = 'v2（統合）に変換'
    RuleReload = '再読み込み'
    RuleFieldId = 'ベンダー ID（英数字・一意）'
    RuleFieldDisplay = '表示名'
    RuleFieldPatterns = 'インストール済みかの判定（キーワード、セミコロン区切り）'
    RuleFieldFolders = 'インストール先フォルダー（セミコロン区切り）'
    RuleFieldRegKeys = 'レジストリの場所（セミコロン区切り）'
    RuleColType = '種類'
    RuleColHive = 'レジストリ ルート'
    RuleColPath = 'パス / タスク パス'
    RuleColName = '名前'
    RuleColSeverity = '重大度'
    RuleColNote = 'メモ'
    RuleNewVendor = 'ベンダーを新規作成'
    RuleCloneVendor = 'カスタムとしてコピー'
    RuleDeleteVendor = 'ベンダーを削除'
    RuleToggleVendor = '有効 / 無効'
    RuleAddRow = 'ルールを 1 件追加'
    RuleDelRow = '選択したルールを削除'
    RuleOriginBuiltin = '組み込み'
    RuleOriginOverride = '組み込みを上書き'
    RuleOriginCustom = 'カスタム'
    RuleOriginLegacy = '旧版読み取り専用'
    RuleStateDisabled = '無効'
    RuleSaved = 'ルールを保存しました：{0}（{1} バイト）'
    RuleSaveFail = '保存に失敗しました：{0}'
    RuleConverted = 'v2 統合モードに変換しました（未保存。保存をクリックしてください）'
    RuleLegacyReadonly = '旧形式のルール ファイル（読み取り専用）です。先に「v2（統合）に変換」をクリックすると編集できます。'
    RuleVendorNeedId = '先にベンダー ID を入力してください'
    RuleDeleteAsk = 'ベンダー「{0}」を削除しますか？保存後に反映されます。'
    RuleDeleteBuiltinAsk = '「{0}」は組み込みベンダーのため削除できず、無効化のみ可能です。無効として保存しますか？'
    RuleCopySuffix = 'コピー'
    RuleTestPresent = 'テスト：{0} は存在判定に一致（インストール済み扱い。通常スキャンではスキップされます。以下は各ルールの現在の結果）'
    RuleTestAbsent = 'テスト：{0} は不在、{1} / {2} 件のルールがヒット（読み取り専用、何も削除しません）：'
    RuleTestNoHit = 'テスト：{0} は不在、ヒットなし'
    RuleTestNoVendor = '先に左側でベンダーを選択してください'
    RuleTestHint = '「テスト（確認のみ・削除なし）」をクリックすると、このベンダーでヒットする残留項目を確認できます（何も削除しません）。'
    RuleTestHitMark = 'ヒット'
    RuleTestMissMark = '未ヒット'
    RuleTestNoRules = 'このベンダーにはまだルールがありません。「ルールを 1 件追加」で追加してからテストしてください。'
    RuleRestoreVendor = 'このベンダーを元に戻す'
    RuleRestored = '「{0}」を元のルールに戻しました（未保存。「ルールを保存」をクリックしてください）'
    RuleRestoreRemoveAsk = '「{0}」は新規作成したベンダーで、戻せる元のルールがありません。このベンダーを削除しますか？'
    RuleRestoreRemoved = '新規ベンダー「{0}」を削除しました'
    RuleReloadAsk = '未保存の変更があります。再読み込みするとすべて破棄されます（新規ベンダーも含む）。再読み込みしますか？'
    RuleRowNeedSelect = '先に下の表でルール行をクリックして選択してから削除してください'
    RuleCloned = '編集可能なカスタム ルールとしてコピーしました（未保存。編集後に「ルールを保存」をクリック）'
    RuleBuiltinLocked = 'これは組み込みルールで閲覧のみです。編集するには「カスタムとしてコピー」をクリック。崩れたら「このベンダーを元に戻す」で戻せます。'
    HealthAuditBtn = 'セキュリティ監査を実行'
    AuditIdle = '「セキュリティ監査を実行」をクリックすると自起動項目（Run/RunOnce、スタートアップ フォルダー、サービス、タスク）を検査します。読み取り専用・オフラインで、スキャン結果には書き込みません。'
    AuditRunning = 'セキュリティ監査を実行中（読み取り専用、署名予算は最大約 4 秒）...'
    BackupGovSummary = 'バックアップ {0} 件 + アーカイブ {1} 件 · 合計 {2} MB（うちアーカイブ {3} MB）'
    BackupPolicy = '保持ポリシー：最新 {0} 件かつ {1} 日以内（いずれかを満たせば保持。wintrash.gui.json の BackupKeep / BackupDays で調整）'
    BackupSuggested = '削除を推奨'
    BackupRetained = '保持'
    BackupBtnArchiveOld = '古いバックアップを圧縮'
    BackupBtnDeleteOld = '古いバックアップを削除'
    BackupBtnMigrate = '移行パッケージを書き出す'
    BackupBtnArchiveOne = 'zip にアーカイブ'
    BackupBtnDeleteOne = '削除'
    BackupIncludeBackups = 'バックアップも含める'
    BackupNoSuggested = '削除を推奨するバックアップはありません'
    BackupArchiveOldAsk = '推奨 {0} 件を zip にアーカイブします：{1}。エントリー数一致後に元フォルダーを削除します。続行しますか？'
    BackupDeleteOldAsk = '推奨 {0} 件（{1} MB）をごみ箱へ削除します。続行しますか？'
    BackupArchiveAsk = 'バッチ {0} を {1} にアーカイブしますか？エントリー数一致後に元フォルダーを削除します。'
    BackupArchiveBigAsk = 'このバッチは {0} ファイル / {1} MB（2GB または 5000 ファイル超）です。アーカイブに時間がかかる場合があります。続行しますか？'
    BackupArchiveDone = 'アーカイブ完了：{0}（{1} ファイル、zip エントリー {2}）'
    BackupArchiveFail = 'アーカイブ失敗（元バッチは保持）：{0}'
    BackupDeleteAsk = 'バックアップ バッチ {0}（{1} MB）を削除しますか？ごみ箱へ移動します。'
    BackupDeleteZipAsk = 'アーカイブ zip {0}（{1} MB）を削除しますか？ごみ箱へ移動します。'
    BackupDeleteDone = '削除しました：{0}'
    BackupDeleteFail = '削除失敗：{0}'
    BackupMigrateAsk = '移行パッケージを {0} に書き出しますか？（書き出しのみ、インポートなし）'
    BackupMigrateDone = '移行パッケージを書き出しました：{0}（{1} ファイル）'
    BackupMigrateFail = '書き出し失敗：{0}'
    BackupBusyTitle = 'バックアップを処理中...'
    BackupCleanTitle = 'バックアップ管理'
    BackupZipSection = 'アーカイブ zip（ロールバック前に手動で展開してください）'
    NavSpace = '領域分析'
    SpaceTitle = 'C ドライブの領域分析'
    SpaceIntro = 'C ドライブでどこが容量を使っているかを確認します。「分析を開始」を押した時だけ調べ、自動では削除しません。'
    SpaceRunBtn = '↻ 分析を開始'
    SpaceRunBtnAgain = '↻ 再分析'
    SpaceCleanBtn = '選んだ古いファイルを削除'
    SpaceChkHint = '上のカードをクリックして削除する場所を選べます。24 時間以上触られていない古いファイルだけが対象です。'
    SpaceIdle = 'まだ調べていません。「分析を開始」を押すと容量の内訳を表示します。この操作中に削除はしません。'
    SpaceBusy = 'C ドライブの容量を使用している場所を確認中…'
    SpaceSummary = '{0} か所を確認しました（合計約 {1:N1} MB）。このうち {2:N1} MB（{4} 時間以上触られていない {3} 個のファイル）を選んで削除できます。所要 {5:N1} 秒。'
    SpaceCatTitle = '容量を使っている場所'
    SpaceTopTitle = 'いちばん大きい 20 個のファイル'
    SpaceTopEmpty = '大きなファイルは見つかりませんでした。'
    SpaceTruncated = '待たせないよう途中で終了したため、ここまでの結果を表示しています。'
    SpaceCleanableTag = '選んで削除可'
    SpaceReadOnlyTag = 'サイズのみ'
    SpaceHintTag = 'お知らせのみ'
    SpaceCleanAsk = '24 時間以上前の古いファイルを削除しますか？削除前に再度確認し、ファイルはごみ箱へ入るので復元できます。'
    SpaceCleanSelectOne = '削除する場所を 1 つ以上クリックしてください。'
    SpaceSelectAllBtn = '削除可能をすべて選択'
    SpaceSelectNoneBtn = '選択をクリア'
    SpaceNoOldFiles = '削除できる古いファイルはありません'
    SpaceImpactEmpty = '上の「分析を開始」を押し、カードをクリックして削除する場所を選んでください。ここに削除前の影響が表示されます。'
    SpaceImpactNone = 'まだ何も選ばれていません。上のカードをクリックして削除する場所を選ぶと、削除する古いファイルの数がここに表示されます。'
    SpaceImpactRecycle = 'ごみ箱へ移動'
    SpaceImpactHint = '24 時間を超えた古いファイルだけを削除します。使用中のファイルはスキップし、削除前にもう一度確認します。'
    SpaceCleanNothing = '選んだ項目に 24 時間超の古いファイルはありません。'
    SpaceCleanToast = '{0} 個のファイル（約 {1:N1} MB）を見つけました。次の画面で確認してください。'
    SpaceDisclaimer = '「自分のアプリの一時ファイル」「Windows の一時ファイル」「アプリのクラッシュ記録」の 24 時間超ファイルだけを選べます。一括全削除はなく、削除前に確認し、ごみ箱へ入ります。'
    AppxBtn = 'Appx 孤児監査'
    AppxTitle = 'UWP / Appx 孤児ディレクトリ（読み取り専用）'
    AppxRunning = 'Appx パッケージと孤児ディレクトリを列挙中…'
    AppxOpenDir = 'フォルダーを開く'
    AppxNone = 'サードパーティや孤児ディレクトリはありません。'
    AppxOrphanTitle = '孤児パッケージ ディレクトリ（確認のみ・削除なし）'
    AppxDisclaimer = '完全読み取り専用：削除しません。.vhdx は案内のみ（WSL データの可能性）。'
    HealthAssocBtn = 'フォントとファイル関連付け'
    AssocTitle = 'フォントとファイル関連付け（読み取り専用）'
    AssocSummary = '{0} 件のヒント、所要 {1:N1} 秒。手動確認用です。'
    AssocDisclaimer = '完全読み取り専用：UserChoice は書き換えず、削除もしません。'
    AssocRunning = 'フォントと関連付けを確認中…'
    AssocNone = '失効したフォント登録や関連付けは見つかりませんでした。'
    AssocTruncated = '上限または時間制限に達したため、一部の結果のみ表示しています。'
}

$script:GuiText['ko'] = @{
    Title = 'WinTrash-CN — Windows 잔여물 정리 도구 상자'
    Subtitle = 'Windows 잔여물 정리 도구 상자'
    NavScan = '검사 결과'
    NavBackup = '백업 및 복원'
    NavIgnore = '무시 목록'
    NavExport = '보고서 및 내보내기'
    NavSettings = '설정'
    SideFoot = "검사 단계는 읽기 전용
삭제 전에 강제 백업
단일 파일 · 설치 불필요 · 기본 오프라인"
    ElevateBtn = '관리자로 다시 시작 →'
    ScanTitle = '검사 결과'
    ScanStats = '{0} 개 항목 · 약 {1} MB · 검사 {2:N1} 초'
    ScanStatsNone = '아직 검사하지 않음'
    Rescan = '↻ 다시 검사'
    ExportHtml = 'HTML 보고서 내보내기'
    SearchHint = '이름, 경로 또는 추적 근거 검색…'
    SevAll = '모든 수준'
    SevHigh = '심각'
    SevMed = '보통'
    SevInfo = '정보'
    SelectAll = '모두 선택'
    SelectNone = '선택 해제'
    ColSev = '심각도'
    ColName = '이름'
    ColCat = '분류'
    ColTarget = '대상'
    ColSource = '출처'
    ColSize = '크기 MB'
    ColKind = '삭제 방식'
    SelStatus = '{0} 개 선택 · 약 {1} MB'
    ReadOnlyHint = '검사는 읽기 전용이며 아무것도 변경되지 않습니다'
    CleanBtn = '선택 항목 정리…'
    ImpactTitle = '정리 전 영향 미리보기'
    ImpactEmpty = "아직 아무 항목도 선택하지 않았습니다.
목록에서 체크박스를 켜면
여기에 정리 영향이 요약되어 표시됩니다."
    ImpactSummary = '{0} 개 항목 정리 | 약 {1} MB'
    ImpactCats = '분류'
    ImpactKinds = '삭제 방식'
    ImpactAdminWarn = '⚠ {0} 개 항목에 관리자 권한이 필요합니다 (서비스 / 작업 스케줄러 / 방화벽 등)'
    ImpactNoAdmin = '관리자 권한이 필요하지 않음'
    ImpactBig = '큰 항목'
    ImpactBigWarn = '⚠ 큰 항목 (1 GB 초과, 정리에 시간이 걸림): {0}'
    ImpactTrace = '추적 근거 (삭제 여부를 판단하는 데 도움이 됩니다)'
    ImpactTraceMore = '… 나머지 {0} 개는 "출처" 열 참조'
    ImpactBackup = '삭제 전 모두 백업합니다: 레지스트리는 .reg 로 내보내고, 폴더/파일은 휴지통 또는 백업 폴더로, 예약 작업은 XML 로 내보냅니다.'
    ClearSel = '선택 해제'
    BackupClean = '백업 후 정리…'
    ConfirmTitle = '이 {0} 개 항목을 정리할까요?'
    ConfirmSummary = '{0} 개 항목 정리 | 약 {1} MB. 계속하기 전에 목록을 확인하세요.'
    ConfirmMore = '… 나머지 {0} 개'
    ConfirmBackup = '백업 위치:'
    ConfirmNote = '파일과 폴더는 기본으로 휴지통으로 이동하며, 휴지통을 비우면 스냅샷이나 원클릭 복원으로 되찾을 수 없습니다. 4 GB 초과 폴더와 휴지통을 사용할 수 없을 때의 대체 사본은 이번 백업 폴더에 저장됩니다. 레지스트리, 작업 스케줄러, PATH, 서비스, 방화벽 규칙은 별도로 내보내어 일괄 복원할 수 있습니다.'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · 경과 {3:N0}초'
    ScanAdminSupplement = '관리자 권한 항목 추가 스캔 중 (Defender / IFEO)…'
    ConfirmRestorePoint = '정리 전에 시스템 복원 지점 만들기 (관리자 권한, 약 10–30초)'
    RpFailToast = '복원 지점을 만들지 못했습니다: {0} (정리는 계속되며 백업으로 복구할 수 있습니다)'
    RpCreatedToast = '시스템 복원 지점을 만들었습니다'
    CtxIgnore = '이 항목 무시'
    CtxOpenFolder = '포함된 폴더 열기'
    CtxCopySource = '추적 정보 복사'
    Cancel = '취소'
    ConfirmClean = '정리 실행'
    BackupTitle = '백업 및 복원'
    BackupSub = '정리할 때마다 백업 폴더가 만들어집니다. 여기서 .reg / 예약 작업 / PATH 를 복원할 수 있습니다'
    BackupEmpty = '아직 백업 폴더가 없습니다 (WinTrashBackups 가 비어 있습니다).'
    Restore = '복원'
    OpenDir = '폴더 열기'
    BackupSubRow = '{0} 개 파일 · {1} MB'
    RestoreAsk = "이 백업에서 복원할까요? (.reg / 예약 작업 / PATH)?
{0}"
    RestoreTitle = '백업 복원'
    RestoreDoneMsg = '복원 완료: 성공 {0} 개, 실패 {1} 개. 휴지통으로 옮긴 항목은 Windows 휴지통에서 복원해야 합니다.'
    IgnoreTitle = '무시 목록'
    IgnoreSub = '무시한 항목은 검사 결과에 표시되지 않습니다'
    IgnoreEmpty = '무시 목록이 비어 있습니다.'
    IgnoreClear = '무시 목록 지우기'
    IgnoreRemove = '제거'
    IgnoreCleared = '무시 목록을 지웠습니다'
    IgnoreRemoved = '무시 항목을 제거했습니다'
    ExportTitle = '보고서 및 내보내기'
    ExportSub = '현재 검사 결과를 내보내어 검토, 보관, 보고에 사용합니다'
    ExportHtmlCard = 'HTML 검사 보고서'
    ExportHtmlDesc = '분류 통계 + 접이식 상세 + 추적 열 [B2] + 다크 모드, 오프라인에서 동작합니다.'
    ExportCsvCard = 'CSV 표'
    ExportCsvDesc = '9 개 열 (추적 열 포함), Excel 로 바로 열 수 있음, UTF-8 BOM.'
    ExportJsonCard = 'JSON 데이터'
    ExportJsonDesc = 'tool / version / host / isAdmin / 분류 요약과 발견 항목 (source 필드 포함).'
    ExportHtmlBtn = 'HTML 내보내기'
    ExportCsvBtn = 'CSV 내보내기'
    ExportJsonBtn = 'JSON 내보내기'
    ExportDiagCard = '진단 패키지(문제 신고용)'
    ExportDiagDesc = '버전, 시스템 정보, 최근 로그를 사용자 이름을 숨겨 묶습니다. 업로드되지 않습니다.'
    ExportDiagBtn = '진단 패키지 생성'
    ExportDone = '내보냈습니다: {0}'
    ExportNoData = '아직 검사 결과가 없습니다. 먼저 검사하세요.'
        NavSchedule = '자동 검사'
        NavTasks = '작업'
        SideFoot2 = "자동 검사는 읽기 전용만
삭제 전 강제 백업"
        G_Schedule = '[B3]'
        SchedTitle = '자동 검사 일정'
        SchedIntro = '읽기 전용 검사를 정기적으로 실행하고 스크립트 폴더에 HTML 보고서를 만듭니다. 작업 동작은 항상 -Action scan 이며 아무것도 삭제하지 않습니다.'
        TaskState = '작업 상태'
        TaskKind = '동작'
        TaskReadOnly = '검사만'
        SchedFreq = '주기'
        SchedDay = '매월 일자'
        SchedWeek = '요일'
        SchedTime = '시간 (HH:MM)'
        SchedTaskName = '작업 이름'
        SchedOtherUsers = '다른 사용자도 검사'
        SaveCfg = '설정 저장'
        ApplyTask = '작업 만들기 / 갱신'
        DeleteTask = '작업 삭제'
        SchedSaved = '설정을 저장했습니다: {0}'
        SchedDeleted = '작업을 삭제했습니다'
        SchedFail = '작업 실패: {0}'
        SchedFolder = '설정 폴더 열기'
        G_Tasks = '[C4]'
        TaskSub = '정리와 복원은 백그라운드에서 실행되며 완료되면 검사 결과로 돌아옵니다'
        TaskEmpty = '실행 중인 작업이 없습니다.'
        Snapshots = '백업 스냅샷'
        TaskDoneToast = '작업 완료: {0}'
        QuietOnlyScan = '-Quiet 출력은 검사에만 적용됩니다. 이 창의 검사도 읽기 전용입니다'
        TasksTitle = '작업'
        SchedCfgTitle = '예약 설정'
        SettingsSchedLabel = '자동 검사 일정'
        SettingsSchedDesc = '월 / 주 / 일 단위로 읽기 전용 검사를 예약합니다. 보고서는 스크립트 옆에 생성됩니다. 작업 동작은 항상 -Action scan 입니다.'
        SettingsSchedBtn = '일정 설정 열기'
        NavHealth = '상태 점검'
        HealthIntro = '3단계: 기본 정리 → 심화 정리 → 보안 감사. 먼저 스캔한 뒤 단계별로 처리합니다.'
        HealthEmpty = '아직 스캔하지 않았습니다 — “상태 점검 시작”을 누르세요.'
        HealthRunBtn = '상태 점검 시작'
        HealthRescanBtn = '다시 스캔하고 점검'
        HealthCleanBtn = '이 단계 정리'
        HealthStepSummary = '{0}개 · 약 {1} MB · {2}'
        HealthRiskLow = '낮은 위험'
        HealthRiskMedium = '중간 위험'
        HealthRiskHigh = '높은 위험'
        HealthCleanable = '정리 가능 {0}개'
        HealthAuditOnly = '감사만 수행(자동 정리 안 함)'
        HealthTitle = '원클릭 상태 점검'
        HealthBasic = '1단계 · 기본 정리'
        HealthDeep = '2단계 · 심화 정리'
        HealthAudit = '3단계 · 보안 감사'
        HealthBasicDesc = '낮은 위험: 빈 폴더, 끊어진 방화벽 규칙 / 시작 항목 / 바로 가기, App Paths 잔여물.'
        HealthDeepDesc = '중간 위험: 삭제 후 잔여물, 벤더 레지스트리, 브라우저 확장 잔여물, 잘못된 PATH / 환경 변수, Docker / WSL 잔여물.'
        HealthAuditDesc = '높은 위험: IFEO, Defender 제외 항목, 네이티브 메시지, URL 프로토콜, 예약 작업, 서비스, 루트 인증서. 감사만 수행(자동 정리 안 함).'
        HealthCleanSelected = '이 단계의 {0}개를 선택하고 스캔 결과로 이동했습니다. 목록을 다시 확인한 뒤 «선택 항목 정리…»를 누르세요'
        HealthNothing = '이 단계에 정리할 항목이 없습니다.'
        NavSnapshots = '스냅샷'
        G_Snapshots = '[C4]'
        SnapTitle = '스냅샷 비교 및 롤백'
        SnapIntro = '정리 전후의 시스템 상태를 비교하거나 정리 전체를 롤백합니다.'
        SnapEmpty = '아직 스냅샷이 없습니다. 정리를 하면 자동 생성됩니다.'
        SnapDiffTitle = '최근 스냅샷 2개 비교'
        SnapAdded = '{0}개 추가'
        SnapRemoved = '{0}개 사라짐'
        SnapKept = '{0}개 유지'
        SnapSysChanged = '시스템 상태 변경 {0}건'
        SnapListTitle = '전체 스냅샷'
        SnapBatchTitle = '롤백 가능한 정리 기록'
        SnapBatchEmpty = '롤백할 정리 기록이 없습니다.'
        SnapRollback = '전체 롤백'
        SnapDelete = '삭제'
        SnapRollbackAsk = '{0} 기록을 전체 롤백할까요? 레지스트리 / 작업 / PATH가 복원됩니다.'
        SnapRollbackDone = '롤백 완료: 성공 {0}, 실패 {1}.'
    SettingsTitle = '설정'
    SettingsSub = 'WinTrash-CN v{0} · 상류 hasoftware/WinTrash (MIT)'
    LangLabel = '인터페이스 언어'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (적용 후 창이 다시 열립니다)'
    ApplyLang = '적용 후 다시 열기'
    AboutLabel = '버전 및 업데이트'
    AboutDesc = '현재 버전 v{0} · 기본 오프라인, 확인 시에만 1회 조회 후 즉시 연결 해제'
    Disabled = '비활성화'
    NavStar = '⭐ GitHub에 스타 남기기'
    BtnCheckUpdate = '업데이트 확인'
    UpdateChecking = '현재 v{0} · GitHub Releases 1회 조회 중(완료 즉시 연결 해제)…'
    UpdateDownloading = '현재 v{0} · 업데이트 패키지 다운로드 및 SHA256 검증 중…'
    UpdateCheckingToast = '최신 버전을 1회 조회 중입니다. 끝나면 즉시 연결을 끊습니다…'
    UpdateDownloadingToast = '임시 폴더로 다운로드 중입니다. 끝나면 즉시 연결을 끊습니다…'
    UpdCheckTitle = '업데이트 확인'
    UpdCheckBody = '동의하신 경우에만 api.github.com으로 읽기 전용 HTTPS 요청을 정확히 1회 HTTPS 요청으로 최신 버전을 조회합니다(개인정보 전송 없음). 조회가 끝나면 즉시 연결을 끊고 오프라인 상태로 돌아갑니다. 네트워크 조회 없이 “수동 업데이트 페이지”로 브라우저에서 Releases 페이지를 열어 직접 받을 수도 있습니다.'
    UpdBtnConsent = '온라인 확인 허용'
    UpdBtnOpenRel = “수동 업데이트 페이지”
    UpdBtnCancel = '취소'
    UpdUpToDateTitle = '최신 버전입니다'
    UpdUpToDateBody = '현재 버전 v{0}, GitHub 최신 정식 버전 v{1}. 업데이트가 필요하지 않습니다. 연결은 이미 해제되었습니다.'
    UpdNoRelTitle = '비교할 정식 버전을 찾지 못했습니다'
    UpdNoRelBody = '저장소의 버전 정보를 인식할 수 없습니다. 연결은 해제되었으며 “수동 업데이트 페이지”로 브라우저에서 Releases를 확인할 수 있습니다.'
    UpdBtnOk = '확인'
    UpdFoundTitle = '새 버전 v{0} 사용 가능'
    UpdFoundBody = '현재 버전은 v{1}입니다. 업데이트 내용은 아래와 같습니다. 다운로드는 SHA256 검증 후 별도 임시 폴더에만 풀리며 실행 중인 파일을 덮어쓰지 않습니다. 완료 즉시 연결을 끊습니다.'
    UpdNoPkgHint = '참고: 이 Release에서 일치하는 통합 패키지 WinTrash-CN-<버전>.zip을 찾지 못했습니다(이전 개별 파일 형식일 수 있음). 아래 “수동 업데이트 페이지”를 이용하세요.'
    UpdBtnDownload = '업데이트 패키지 다운로드'
    UpdBtnLater = '나중에'
    UpdFailTitle = '업데이트 확인을 완료하지 못했습니다'
    UpdFailBody = '요청이 종료되고 연결이 해제되었습니다. 네트워크에서 GitHub 접속 불가, API 제한 또는 정식 릴리스 미존재일 수 있습니다. 상세: {0}'
    UpdDlFailTitle = '업데이트 패키지를 준비하지 못했습니다'
    UpdDlFailBody = '로컬 프로그램 파일은 변경되지 않았고 연결도 해제되었습니다. 원인: {0}'
    UpdDlDoneTitle = '업데이트 패키지 준비 완료(SHA256 통과)'
    UpdDlDoneBody = 'SHA256 검증을 통과해 임시 폴더에 풀었습니다. 기존 파일을 덮어쓰지 않았습니다. 프로그램을 종료한 후 압축 해제된 3개 파일(WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1)을 현재 프로그램 폴더에 복사해 바꾼 뒤 다시 실행하세요. 위치:'
    UpdBtnOpenStage = '임시 폴더 열기'
    UpdBtnOpenCurDir = '현재 프로그램 폴더 열기'
    UpdBtnClose = '닫기'
    StarTitle = 'GitHub에 스타 남기기'
    StarBody = '기본 브라우저에서 https://github.com/YukoZ1227/WinTrash-CN 을 엽니다. 이 단계에서 PowerShell은 네트워크 요청을 보내지 않으며 브라우저만 연결합니다. GitHub에 로그인한 후 페이지 오른쪽 위의 Star를 눌러 주시면 큰 힘이 됩니다.'
    StarBtnOpen = '브라우저로 열기'
    RepoOpenedToast = '기본 브라우저에서 GitHub 페이지를 열었습니다'
    UpdErrNoZip = '일치하는 통합 zip 패키지가 없습니다'
    UpdErrNoSha = '사용 가능한 SHA256 값이 없습니다'
    UpdErrHash = 'SHA256 불일치로 다운로드한 파일을 삭제했습니다'
    AboutStatusFound = '현재 v{0} · 새 버전 v{1} 발견(업데이트 확인 클릭 시 다시 표시)'
    UpdCurDirMissing = '현재 프로그램 폴더를 찾을 수 없습니다'
    ScanBusyTitle = '검사 중…'
    ScanBusyPrep = '검사 모듈 준비 중…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = '정리 중…'
    CleanBusyPrep = '정리 준비 중…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = '정리 완료: 성공 {0} 개, 실패 {1} 개 · 백업: {2}'
    CleanDoneMsg = '정리 완료: 성공 {0} 개, 실패 {1} 개. 백업 폴더: {2} (cleanup.log 참고)'
    CleanStopBtn = '정리 중지'
    CleanStopping = '안전하게 중지 중…'
    CleanStoppingTitle = '안전하게 중지 중…'
    CleanStoppingLog = '현재 항목을 마친 뒤 진행 상황을 저장합니다…'
    CleanStopTitle = '정리가 중지되었습니다'
    CleanStopToast = '정리 중지: 완료 {0}개, 미처리 {1}개 · 백업: {2}'
    CleanStopMsg = '정리가 중지되었습니다: 완료 {0}개, 미처리 {1}개. 백업 폴더: {2}(cleanup.log 참고). 미처리 항목은 자동으로 재개되지 않으며 다음 검사에서 다시 확인하세요.'
    ErrorToast = '작업 실패: {0}'
    ElevateNoticeTitle = '관리자 모드로 전환합니다'
    ElevateAsk = '일부 항목({0}개)에 관리자 권한이 필요합니다. 곧 관리자 모드로 전환됩니다(Windows 권한 확인 창이 표시됩니다).'
    ElevateFail = '관리자로 시작할 수 없습니다: {0}'
    ScanDoneToast = '검사 완료: {0} 개 항목 · {1:N1} 초'
    NotRemovableTip = '보고만 가능 (정리할 수 없음)'
    IgnoredHiddenTip = '무시 목록으로 {0} 개 항목 숨김'
    AllCats = '전체'
    RestoreProgress = '백업에서 복원 중…'
    NavRules = '규칙 편집기'
    VendorAll = '모든 공급업체'
    RulesTitle = '규칙 편집기'
    RulesSub = '여기서 "중국 소프트웨어 잔재" 정리 규칙을 편집합니다: 왼쪽에서 소프트웨어를 고르고, 오른쪽에서 판정 조건과 정리 경로를 고친 뒤 "규칙 저장"을 클릭하세요.'
    RuleNotice = '수정 후 "규칙 저장"을 눌러야 적용됩니다. 저장은 규칙 파일만 기록하며 파일을 삭제하지 않습니다. "현재 공급업체 테스트"는 확인만 하고 삭제하지 않습니다.'
    RuleSave = '규칙 저장'
    RuleTest = '테스트(확인만, 삭제 없음)'
    RuleConvert = 'v2(병합)로 변환'
    RuleReload = '다시 불러오기'
    RuleFieldId = '공급업체 ID(영문/숫자, 고유)'
    RuleFieldDisplay = '표시 이름'
    RuleFieldPatterns = '설치 여부 판정(키워드, 세미콜론 구분)'
    RuleFieldFolders = '설치된 폴더(세미콜론 구분)'
    RuleFieldRegKeys = '레지스트리 위치(세미콜론 구분)'
    RuleColType = '유형'
    RuleColHive = '레지스트리 루트'
    RuleColPath = '경로 / 작업 경로'
    RuleColName = '이름'
    RuleColSeverity = '심각도'
    RuleColNote = '메모'
    RuleNewVendor = '공급업체 새로 만들기'
    RuleCloneVendor = '사용자 지정으로 복사'
    RuleDeleteVendor = '공급업체 삭제'
    RuleToggleVendor = '사용 / 사용 안 함'
    RuleAddRow = '규칙 한 줄 추가'
    RuleDelRow = '선택한 규칙 삭제'
    RuleOriginBuiltin = '내장'
    RuleOriginOverride = '내장 덮어쓰기'
    RuleOriginCustom = '사용자 지정'
    RuleOriginLegacy = '구버전 읽기 전용'
    RuleStateDisabled = '사용 안 함'
    RuleSaved = '규칙을 저장했습니다: {0} ({1} 바이트)'
    RuleSaveFail = '저장 실패: {0}'
    RuleConverted = 'v2 병합 모드로 변환했습니다(아직 저장 안 됨, 저장을 클릭하세요)'
    RuleLegacyReadonly = '구버전 규칙 파일(읽기 전용)입니다. 먼저 "v2(병합)로 변환"을 클릭하면 정상적으로 편집할 수 있습니다.'
    RuleVendorNeedId = '먼저 공급업체 ID 를 입력하세요'
    RuleDeleteAsk = '공급업체 "{0}" 을(를) 삭제할까요? 저장 후 적용됩니다.'
    RuleDeleteBuiltinAsk = '"{0}"은(는) 내장 공급업체라 삭제할 수 없고 비활성화만 가능합니다. 비활성으로 저장할까요?'
    RuleCopySuffix = '복사본'
    RuleTestPresent = '테스트: {0} 존재 판정 적중(설치된 것으로 간주, 일반 검사에서는 건너뜀. 아래는 각 규칙의 현재 결과)'
    RuleTestAbsent = '테스트: {0} 부재, 규칙 {2}개 중 {1}개 적중(읽기 전용, 아무것도 삭제하지 않음):'
    RuleTestNoHit = '테스트: {0} 부재, 적중 없음'
    RuleTestNoVendor = '먼저 왼쪽에서 공급업체를 선택하세요'
    RuleTestHint = '"테스트(확인만, 삭제 없음)"를 클릭하면 이 공급업체에서 걸리는 잔재 항목을 미리 볼 수 있습니다(아무것도 삭제하지 않음).'
    RuleTestHitMark = '적중'
    RuleTestMissMark = '미적중'
    RuleTestNoRules = '이 공급업체에는 아직 규칙이 없습니다. "규칙 한 줄 추가"로 추가한 뒤 테스트하세요.'
    RuleRestoreVendor = '이 공급업체 복원'
    RuleRestored = '"{0}"을(를) 원래 규칙으로 되돌렸습니다(아직 저장 안 됨, "규칙 저장"을 클릭하세요)'
    RuleRestoreRemoveAsk = '"{0}"은(는) 새로 만든 공급업체라 되돌릴 원래 규칙이 없습니다. 이 공급업체를 삭제할까요?'
    RuleRestoreRemoved = '새 공급업체 "{0}"을(를) 삭제했습니다'
    RuleReloadAsk = '저장하지 않은 변경 사항이 있습니다. 다시 불러오면 모두 사라집니다(새 공급업체 포함). 다시 불러올까요?'
    RuleRowNeedSelect = '먼저 아래 표에서 규칙 행을 클릭해 선택한 뒤 삭제하세요'
    RuleCloned = '편집 가능한 사용자 지정 규칙으로 복사했습니다(아직 저장 안 됨, 편집 후 "규칙 저장"을 클릭)'
    RuleBuiltinLocked = '내장 규칙이라 보기만 가능합니다. 수정하려면 "사용자 지정으로 복사"를 클릭하세요. 잘못 고쳤다면 "이 공급업체 복원"을 누르세요.'
    HealthAuditBtn = '보안 감사 실행'
    AuditIdle = '"보안 감사 실행"을 클릭하면 시작 항목(Run/RunOnce, 시작 폴더, 서비스, 예약 작업)을 검사합니다. 읽기 전용·오프라인이며 스캔 결과에 쓰지 않습니다.'
    AuditRunning = '보안 감사 실행 중(읽기 전용, 서명 예산 최대 약 4초)...'
    BackupGovSummary = '백업 {0} 건 + 보관 zip {1} 개 · 합계 {2} MB(보관 {3} MB)'
    BackupPolicy = '보존 정책: 최근 {0} 건 및 {1} 일 이내(하나라도 충족하면 보존; wintrash.gui.json 의 BackupKeep / BackupDays 로 조정)'
    BackupSuggested = '정리 권장'
    BackupRetained = '보존'
    BackupBtnArchiveOld = '오래된 백업 압축'
    BackupBtnDeleteOld = '오래된 백업 삭제'
    BackupBtnMigrate = '마이그레이션 패키지 내보내기'
    BackupBtnArchiveOne = 'zip 으로 보관'
    BackupBtnDeleteOne = '삭제'
    BackupIncludeBackups = '백업도 포함'
    BackupNoSuggested = '정리 권장 백업이 없습니다'
    BackupArchiveOldAsk = '권장 {0} 건을 zip 으로 보관합니다: {1}. 항목 수 일치 후 원본 폴더를 삭제합니다. 계속할까요?'
    BackupDeleteOldAsk = '권장 {0} 건({1} MB)을 휴지통으로 삭제합니다. 계속할까요?'
    BackupArchiveAsk = '배치 {0} 을(를) {1} 로 보관할까요? 항목 수 일치 후 원본 폴더를 삭제합니다.'
    BackupArchiveBigAsk = '이 배치는 {0} 파일 / {1} MB(2GB 또는 5000 파일 초과)입니다. 보관에 시간이 걸릴 수 있습니다. 계속할까요?'
    BackupArchiveDone = '보관 완료: {0} ({1} 파일, zip 항목 {2})'
    BackupArchiveFail = '보관 실패(원본 배치 보존): {0}'
    BackupDeleteAsk = '백업 배치 {0}({1} MB)을(를) 삭제할까요? 휴지통으로 이동합니다.'
    BackupDeleteZipAsk = '보관 zip {0}({1} MB)을(를) 삭제할까요? 휴지통으로 이동합니다.'
    BackupDeleteDone = '삭제됨: {0}'
    BackupDeleteFail = '삭제 실패: {0}'
    BackupMigrateAsk = '마이그레이션 패키지를 {0} 에 내보낼까요?(내보내기만, 가져오기 없음)'
    BackupMigrateDone = '마이그레이션 패키지 내보냄: {0} ({1} 파일)'
    BackupMigrateFail = '내보내기 실패: {0}'
    BackupBusyTitle = '백업 처리 중...'
    BackupCleanTitle = '백업 관리'
    BackupZipSection = '보관 zip(롤백 전에 수동으로 압축을 풀어야 합니다)'
    NavSpace = '공간 분석'
    SpaceTitle = 'C 드라이브 공간 분석'
    SpaceIntro = 'C 드라이브에서 공간을 많이 차지하는 곳을 확인합니다. 「분석 시작」을 누를 때만 확인하며 자동으로 삭제하지 않습니다.'
    SpaceRunBtn = '↻ 분석 시작'
    SpaceRunBtnAgain = '↻ 다시 분석'
    SpaceCleanBtn = '선택한 오래된 파일 정리'
    SpaceChkHint = '위의 카드를 클릭해 정리할 위치를 고르세요. 24시간 이상 건드리지 않은 오래된 파일만 정리합니다.'
    SpaceIdle = '아직 분석하지 않았습니다. 「분석 시작」을 누르면 공간을 차지하는 항목을 보여줍니다. 이 단계에서는 아무것도 삭제하지 않습니다.'
    SpaceBusy = 'C 드라이브에서 공간을 차지하는 곳을 확인 중…'
    SpaceSummary = '{0}곳을 확인했습니다(합계 약 {1:N1} MB). 그중 {2:N1} MB({4}시간 이상 변경되지 않은 {3}개 파일)를 선택해 정리할 수 있습니다. {5:N1}초 소요.'
    SpaceCatTitle = '공간을 차지하는 곳'
    SpaceTopTitle = '가장 큰 파일 20개'
    SpaceTopEmpty = '큰 파일을 찾지 못했습니다.'
    SpaceTruncated = '오래 기다리지 않도록 중간에 멈췄습니다. 지금까지 찾은 결과입니다.'
    SpaceCleanableTag = '선택해 정리 가능'
    SpaceReadOnlyTag = '크기만 확인'
    SpaceHintTag = '안내만'
    SpaceCleanAsk = '24시간 이상 지난 오래된 파일을 정리할까요? 삭제 전에 한 번 더 확인하며, 파일은 휴지통으로 들어가 되돌릴 수 있습니다.'
    SpaceCleanSelectOne = '정리할 위치를 하나 이상 클릭하세요.'
    SpaceSelectAllBtn = '정리 가능 항목 모두 선택'
    SpaceSelectNoneBtn = '선택 해제'
    SpaceNoOldFiles = '정리할 오래된 파일 없음'
    SpaceImpactEmpty = '위의 "분석 시작"을 누른 뒤 카드를 클릭해 정리할 위치를 선택하세요. 정리 전 영향이 여기에 표시됩니다.'
    SpaceImpactNone = '아직 선택한 위치가 없습니다. 위 카드를 클릭해 정리할 곳을 선택하면 정리할 오래된 파일 수가 여기에 표시됩니다.'
    SpaceImpactRecycle = '휴지통으로 이동'
    SpaceImpactHint = '24시간이 지난 오래된 파일만 정리합니다. 사용 중인 파일은 건너뛰며 정리 전에 한 번 더 확인합니다.'
    SpaceCleanNothing = '선택한 항목에 24시간 초과 파일이 없습니다.'
    SpaceCleanToast = '{0}개 파일(약 {1:N1} MB)을 찾았습니다. 다음 화면에서 확인해 주세요.'
    SpaceDisclaimer = '「내 앱의 임시 파일」「Windows 시스템 임시 파일」「앱 충돌 기록」의 24시간 초과 파일만 선택할 수 있습니다. 한 번에 전부 삭제하지 않으며, 삭제 전 확인하고 휴지통으로 보냅니다.'
    AppxBtn = 'Appx 고아 감사'
    AppxTitle = 'UWP / Appx 고아 디렉터리(읽기 전용)'
    AppxRunning = 'Appx 패키지와 고아 디렉터리를 열거하는 중…'
    AppxOpenDir = '폴더 열기'
    AppxNone = '서드파티 패키지나 고아 디렉터리가 없습니다.'
    AppxOrphanTitle = '고아 패키지 디렉터리(확인만, 삭제 안 함)'
    AppxDisclaimer = '완전 읽기 전용: 삭제하지 않으며 .vhdx 는 안내만 합니다(WSL 데이터일 수 있음).'
    HealthAssocBtn = '글꼴 및 파일 연결'
    AssocTitle = '글꼴 및 파일 연결(읽기 전용)'
    AssocSummary = '{0}건의 힌트, {1:N1}초 소요. 수동 확인용입니다.'
    AssocDisclaimer = '완전 읽기 전용: UserChoice 를 수정하지 않으며 아무것도 삭제하지 않습니다.'
    AssocRunning = '글꼴 및 파일 연결 확인 중…'
    AssocNone = '깨진 글꼴 등록이나 파일 연결을 찾지 못했습니다.'
    AssocTruncated = '상한 또는 시간 제한에 도달해 일부 결과만 표시합니다.'
}

$script:GuiText['zh-TW'] = @{
    Title = 'WinTrash-CN — Windows 殘留物清理工具箱'
    Subtitle = 'Windows 殘留物清理工具箱'
    NavScan = '掃描結果'
    NavBackup = '備份與還原'
    NavIgnore = '忽略清單'
    NavExport = '報告與匯出'
    NavSettings = '設定'
    SideFoot = "掃描階段唯讀
刪除前強制備份
單一檔案 · 免安裝 · 預設不連網"
    ElevateBtn = '以系統管理員身分重新啟動 →'
    ScanTitle = '掃描結果'
    ScanStats = '共 {0} 項 · 約 {1} MB · 掃描耗時 {2:N1} 秒'
    ScanStatsNone = '尚未掃描'
    Rescan = '↻ 重新掃描'
    ExportHtml = '匯出 HTML 報告'
    SearchHint = '搜尋名稱、路徑或溯源依據…'
    SevAll = '所有等級'
    SevHigh = '高等'
    SevMed = '中等'
    SevInfo = '資訊'
    SelectAll = '全選'
    SelectNone = '清除選取'
    ColSev = '等級'
    ColName = '名稱'
    ColCat = '類別'
    ColTarget = '目標'
    ColSource = '溯源'
    ColSize = '大小 MB'
    ColKind = '刪除方式'
    SelStatus = '已選 {0} 項 · 約 {1} MB'
    ReadOnlyHint = '掃描為唯讀，不會修改任何內容'
    CleanBtn = '清理所選項目…'
    ImpactTitle = '清理前影響面預覽'
    ImpactEmpty = "尚未勾選任何項目。
在清單左側勾選核取方塊，
這裡會即時彙總將清理的影響面。"
    ImpactSummary = '將清理 {0} 項 | 約 {1} MB'
    ImpactCats = '類別'
    ImpactKinds = '刪除方式'
    ImpactAdminWarn = '⚠ 有 {0} 項需要系統管理員權限（服務 / 排程工作 / 防火牆等）'
    ImpactNoAdmin = '不需要系統管理員權限'
    ImpactBig = '大型項目警示'
    ImpactBigWarn = '⚠ 大型項目（>1 GB，清理耗時較長）: {0}'
    ImpactTrace = '溯源依據（協助判斷是否該刪）'
    ImpactTraceMore = '… 還有 {0} 項，見清單「溯源」欄'
    ImpactBackup = '刪除前全部先備份：登錄匯出 .reg，目錄/檔案進資源回收筒或備份目錄，排程工作匯出 XML。'
    ClearSel = '清除選取'
    BackupClean = '備份並清理…'
    ConfirmTitle = '確認清理這 {0} 項？'
    ConfirmSummary = '將清理 {0} 項 | 約 {1} MB。請確認清單無誤後再繼續。'
    ConfirmMore = '… 還有 {0} 項'
    ConfirmBackup = '備份位置：'
    ConfirmNote = '檔案與目錄預設送入資源回收筒，清空回收筒後無法從快照或一鍵還原取回；超過 4 GB 的目錄及回收筒不可用時的兜底副本保存在本次備份目錄。登錄檔、排程工作、PATH、服務與防火牆規則另有匯出備份，可整批復原。'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · 已用 {3:N0}s'
    ScanAdminSupplement = '正在補充系統管理員權限掃描（Defender / IFEO）…'
    ConfirmRestorePoint = '清理前建立系統還原點（需管理員，約 10–30 秒）'
    RpFailToast = '還原點未建立：{0}（清理繼續，備份仍可復原）'
    RpCreatedToast = '已建立系統還原點'
    CtxIgnore = '忽略此項'
    CtxOpenFolder = '開啟所在資料夾'
    CtxCopySource = '複製溯源'
    Cancel = '取消'
    ConfirmClean = '確認清理'
    BackupTitle = '備份與還原'
    BackupSub = '每次清理都會產生備份目錄，可從中還原 .reg / 排程工作 / PATH'
    BackupEmpty = '還沒有備份目錄（WinTrashBackups 為空）。'
    Restore = '還原'
    OpenDir = '開啟目錄'
    BackupSubRow = '{0} 個檔案 · {1} MB'
    RestoreAsk = "要從這個備份還原嗎（.reg / 排程工作 / PATH）？
{0}"
    RestoreTitle = '還原備份'
    RestoreDoneMsg = '還原完成：成功 {0} 項，失敗 {1} 項。已進入資源回收筒的目錄/檔案請從 Windows 資源回收筒還原。'
    IgnoreTitle = '忽略清單'
    IgnoreSub = '永久忽略的項目不會出現在掃描結果中'
    IgnoreEmpty = '忽略清單為空。'
    IgnoreClear = '清空忽略清單'
    IgnoreRemove = '移除'
    IgnoreCleared = '已清空忽略清單'
    IgnoreRemoved = '已移除該忽略項目'
    ExportTitle = '報告與匯出'
    ExportSub = '匯出目前的掃描結果，便於複核、存檔與回報'
    ExportHtmlCard = 'HTML 掃描報告'
    ExportHtmlDesc = '分類統計 + 明細摺疊 + 溯源欄 [B2] + 深色模式，可離線使用。'
    ExportCsvCard = 'CSV 表格'
    ExportCsvDesc = '9 欄（含「溯源 Trace」欄），Excel 可直接開啟，UTF-8 BOM。'
    ExportJsonCard = 'JSON 資料'
    ExportJsonDesc = '含 tool / version / host / isAdmin / 分類彙總與 findings（含 source 欄位）。'
    ExportHtmlBtn = '匯出 HTML'
    ExportCsvBtn = '匯出 CSV'
    ExportJsonBtn = '匯出 JSON'
    ExportDiagCard = '診斷包（回報問題用）'
    ExportDiagDesc = '打包版本、系統資訊與最近日誌，使用者名稱已自動隱藏；不會上傳，附在 Issue 裡方便排查。'
    ExportDiagBtn = '產生診斷包'
    ExportDone = '已匯出：{0}'
    ExportNoData = '還沒有掃描結果，請先掃描。'
        NavSchedule = '自動掃描'
        NavTasks = '清理任務'
        SideFoot2 = "自動掃描只跑唯讀掃描
刪除前強制備份"
        G_Schedule = '[B3]'
        SchedTitle = '自動掃描排程'
        SchedIntro = '定時執行「唯讀掃描」並在腳本目錄產生 HTML 報告。任務動作固定為 -Action scan，絕不會自動刪除任何東西。'
        TaskState = '任務狀態'
        TaskKind = '任務類型'
        TaskReadOnly = '僅掃描'
        SchedFreq = '頻率'
        SchedDay = '每月第幾日'
        SchedWeek = '星期幾'
        SchedTime = '時間（HH:MM）'
        SchedTaskName = '任務名稱'
        SchedOtherUsers = '同時掃描其他使用者'
        SaveCfg = '儲存設定'
        ApplyTask = '建立 / 更新任務'
        DeleteTask = '刪除任務'
        SchedSaved = '設定已儲存：{0}'
        SchedDeleted = '排程任務已刪除'
        SchedFail = '操作失敗：{0}'
        SchedFolder = '開啟設定目錄'
        G_Tasks = '[C4]'
        TaskSub = '清理與還原會在背景執行，完成後自動回到掃描結果'
        TaskEmpty = '目前沒有正在執行的任務。'
        Snapshots = '備份快照'
        TaskDoneToast = '任務完成：{0}'
        QuietOnlyScan = '靜默輸出（-Quiet）只支援掃描，介面裡的掃描同樣是唯讀的'
        TasksTitle = '清理任務'
        SchedCfgTitle = '排程設定'
        SettingsSchedLabel = '自動掃描排程'
        SettingsSchedDesc = '設定每月 / 每週 / 每天自動唯讀掃描，報告產生在腳本目錄；任務動作固定為 -Action scan。'
        SettingsSchedBtn = '開啟排程設定'
        NavHealth = '一鍵體檢'
        HealthIntro = '分三步：基礎清理 → 深度清理 → 安全稽核。先掃描，再逐步處理。'
        HealthEmpty = '尚未掃描，請先按「開始體檢」。'
        HealthRunBtn = '開始體檢'
        HealthRescanBtn = '重新掃描並體檢'
        HealthCleanBtn = '清理本步'
        HealthStepSummary = '{0} 項 · 約 {1} MB · {2}'
        HealthRiskLow = '低風險'
        HealthRiskMedium = '中風險'
        HealthRiskHigh = '高風險'
        HealthCleanable = '可清理 {0} 項'
        HealthAuditOnly = '僅稽核，不自動清理'
        HealthTitle = '一鍵體檢報告'
        HealthBasic = '步驟 1 · 基礎清理'
        HealthDeep = '步驟 2 · 深度清理'
        HealthAudit = '步驟 3 · 安全稽核'
        HealthBasicDesc = '低風險：空目錄、無效的防火牆規則 / 開機啟動項 / 捷徑、App Paths 殘留。'
        HealthDeepDesc = '中風險：解除安裝殘留、廠商登錄、瀏覽器擴充功能殘留、無效 PATH / 環境變數、Docker / WSL 殘留。'
        HealthAuditDesc = '高風險：映像劫持、Defender 排除項、原生訊息、URL 通訊協定、排程工作、服務、根憑證。僅稽核，不自動清理。'
        HealthCleanSelected = '已為你勾選本步 {0} 項並跳轉至掃描結果，請複查篩選後再點擊「清理所選項目…」'
        HealthNothing = '這一步沒有可清理的項目。'
        NavSnapshots = '快照回滾'
        G_Snapshots = '[C4]'
        SnapTitle = '快照對比與回滾'
        SnapIntro = '對比清理前後的系統狀態快照，或把一次清理整批回滾。'
        SnapEmpty = '還沒有快照。清理一次後會自動生成。'
        SnapDiffTitle = '最近兩次快照對比'
        SnapAdded = '新增 {0} 項'
        SnapRemoved = '消失 {0} 項'
        SnapKept = '保留 {0} 項'
        SnapSysChanged = '系統狀態變化 {0} 處'
        SnapListTitle = '全部快照'
        SnapBatchTitle = '可回滾的清理批次'
        SnapBatchEmpty = '沒有可回滾的批次。'
        SnapRollback = '整批回滾'
        SnapDelete = '刪除'
        SnapRollbackAsk = '確定整批回滾 {0}？註冊表 / 工作排程 / PATH 會被還原。'
        SnapRollbackDone = '回滾完成：成功 {0} 項，失敗 {1} 項。'
    SettingsTitle = '設定'
    SettingsSub = 'WinTrash-CN v{0} · 上游 hasoftware/WinTrash（MIT）'
    LangLabel = '介面語言'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（套用後會重新開啟視窗）'
    ApplyLang = '套用並重新開啟'
    AboutLabel = '版本與更新'
    AboutDesc = '目前版本 v{0} · 預設不連網，僅在您確認後查詢一次，用完立即中斷連線'
    Disabled = '已停用'
    NavStar = '⭐ 到 GitHub 點 Star'
    BtnCheckUpdate = '檢查更新'
    UpdateChecking = '目前版本 v{0} · 正在連網查詢新版本（僅本次查詢，完成立即中斷連線）…'
    UpdateDownloading = '目前版本 v{0} · 正在下載更新包並校驗 SHA256（完成立即中斷連線）…'
    UpdateCheckingToast = '正在連網查詢最新版本，查詢結束立即中斷網路…'
    UpdateDownloadingToast = '正在下載更新包到暫存目錄，完成後立即中斷網路…'
    UpdCheckTitle = '檢查更新'
    UpdCheckBody = '本次查詢僅在您同意後連網一次：向 api.github.com 發送 1 次唯讀請求取得最新版本（不攜帶任何個人資訊），查詢結束立即中斷連線並恢復離線。您也可以選擇不連網查詢，點擊「手動跳轉更新」用瀏覽器開啟 Releases 頁面自行下載。'
    UpdBtnConsent = '同意連網檢查'
    UpdBtnOpenRel = '手動跳轉更新'
    UpdBtnCancel = '取消'
    UpdUpToDateTitle = '已是最新版本'
    UpdUpToDateBody = '目前版本 v{0}，GitHub 最新正式版為 v{1}，無需更新。本次查詢的連線已經關閉。'
    UpdNoRelTitle = '暫未查到可比較的正式版'
    UpdNoRelBody = '倉庫回傳的版本資訊無法辨識。本次查詢的連線已經關閉，可點擊「手動跳轉更新」到 Releases 頁面查看。'
    UpdBtnOk = '知道了'
    UpdFoundTitle = '發現新版本 v{0}'
    UpdFoundBody = '您目前的版本是 v{1}。下面是更新說明。下載只會把整包解壓到獨立暫存資料夾並校驗 SHA256，絕不覆寫正在執行的檔案；下載結束後立即中斷網路。'
    UpdNoPkgHint = '提示：該 Release 中未找到符合的整包 WinTrash-CN-<版本>.zip（可能是早期散裝 Release），可點下方「手動跳轉更新」到 Releases 頁面下載。'
    UpdBtnDownload = '連網下載更新包'
    UpdBtnLater = '暫不更新'
    UpdFailTitle = '未能完成更新檢查'
    UpdFailBody = '本次網路請求已結束，連線已關閉。可能是目前網路無法存取 GitHub、GitHub 介面限流或尚未發布正式版。錯誤詳情：{0}'
    UpdDlFailTitle = '更新包未能就緒'
    UpdDlFailBody = '未改動任何本機程式檔案，網路連線已經關閉。原因：{0}'
    UpdDlDoneTitle = '更新包已就緒（SHA256 校驗通過）'
    UpdDlDoneBody = 'SHA256 校驗通過，已解壓到暫存目錄。軟體未覆寫任何現有檔案。請關閉本軟體後，把暫存目錄裡解壓出的 3 個檔案（WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1）複製到「目前程式目錄」取代，再重新開啟即可。暫存位置：'
    UpdBtnOpenStage = '開啟暫存資料夾'
    UpdBtnOpenCurDir = '開啟目前程式目錄'
    UpdBtnClose = '關閉'
    StarTitle = '到 GitHub 給作者點 Star'
    StarBody = '下一步將用預設瀏覽器開啟 https://github.com/YukoZ1227/WinTrash-CN 。這一步 PowerShell 自身不傳送任何網路請求，連網由您的瀏覽器完成。登入 GitHub 後，在頁面右上角點擊 Star 即可支持作者。'
    StarBtnOpen = '開啟瀏覽器'
    RepoOpenedToast = '已交給預設瀏覽器開啟 GitHub 頁面'
    UpdErrNoZip = '該 Release 沒有符合的整包 zip'
    UpdErrNoSha = '缺少可用的 SHA256 校驗值（API digest 與 SHA256SUMS.txt 均無）'
    UpdErrHash = 'SHA256 校驗不一致，已捨棄下載檔案'
    AboutStatusFound = '目前版本 v{0} · 發現新版本 v{1}（可再次點擊檢查更新檢視）'
    UpdCurDirMissing = '找不到目前程式所在目錄'
    ScanBusyTitle = '正在掃描…'
    ScanBusyPrep = '準備掃描模組…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = '正在清理…'
    CleanBusyPrep = '準備清理…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = '清理完成：成功 {0} 項，失敗 {1} 項 · 備份：{2}'
    CleanDoneMsg = '清理完成：成功 {0} 項，失敗 {1} 項。備份目錄：{2}（詳見 cleanup.log）'
    CleanStopBtn = '停止清理'
    CleanStopping = '正在安全停止…'
    CleanStoppingTitle = '正在安全停止…'
    CleanStoppingLog = '等待目前項目完成，隨後落盤並收尾…'
    CleanStopTitle = '清理已停止'
    CleanStopToast = '清理已停止：成功 {0} 項，未完成 {1} 項 · 備份：{2}'
    CleanStopMsg = '清理已停止：成功 {0} 項，未完成 {1} 項。備份目錄：{2}（詳見 cleanup.log）；未完成項不會自動續跑，下次重新掃描複查即可。'
    ErrorToast = '操作失敗：{0}'
    ElevateNoticeTitle = '即將進入系統管理員模式'
    ElevateAsk = '部分清理需要系統管理員權限（{0} 項），即將進入系統管理員模式，會彈出 Windows 權限確認'
    ElevateFail = '無法以系統管理員身分啟動：{0}'
    ScanDoneToast = '掃描完成：{0} 項 · {1:N1} 秒'
    NotRemovableTip = '僅報告，不可清理'
    IgnoredHiddenTip = '已依忽略清單隱藏 {0} 項'
    AllCats = '全部'
    RestoreProgress = '正在從備份還原…'
    NavRules = '規則編輯器'
    VendorAll = '全部廠商'
    RulesTitle = '規則編輯器'
    RulesSub = '在這裡修改「中國軟體殘留」的清理規則：左邊選軟體，右邊改判定條件和清理路徑，改完按「儲存規則」。'
    RuleNotice = '改完記得按「儲存規則」才會生效。儲存只寫規則檔案，不會刪除任何檔案；「試跑目前廠商」只看不刪。'
    RuleSave = '儲存規則'
    RuleTest = '試跑（只看不刪）'
    RuleConvert = '轉為 v2（合併）'
    RuleReload = '重新載入'
    RuleFieldId = '廠商 ID（英文/數字，唯一）'
    RuleFieldDisplay = '顯示名稱'
    RuleFieldPatterns = '如何判斷軟體還裝著（關鍵字，分號分隔）'
    RuleFieldFolders = '已安裝的資料夾（分號分隔）'
    RuleFieldRegKeys = '登錄檔位置（分號分隔）'
    RuleColType = '類型'
    RuleColHive = '登錄檔根'
    RuleColPath = '路徑 / 工作路徑'
    RuleColName = '名稱'
    RuleColSeverity = '嚴重度'
    RuleColNote = '備註'
    RuleNewVendor = '新增廠商'
    RuleCloneVendor = '複製為自訂'
    RuleDeleteVendor = '刪除廠商'
    RuleToggleVendor = '啟用 / 停用'
    RuleAddRow = '新增一條規則'
    RuleDelRow = '刪除選取的規則'
    RuleOriginBuiltin = '內建'
    RuleOriginOverride = '覆蓋內建'
    RuleOriginCustom = '自訂'
    RuleOriginLegacy = '舊版唯讀'
    RuleStateDisabled = '已停用'
    RuleSaved = '規則已儲存：{0}（{1} 位元組）'
    RuleSaveFail = '儲存失敗：{0}'
    RuleConverted = '已轉為 v2 合併模式（尚未儲存，請按儲存）'
    RuleLegacyReadonly = '目前是舊版規則檔案（唯讀），請先按「轉為 v2（合併）」，之後就能正常編輯了。'
    RuleVendorNeedId = '請先填寫廠商 ID'
    RuleDeleteAsk = '確定刪除廠商「{0}」？僅在儲存後生效。'
    RuleDeleteBuiltinAsk = '「{0}」是內建廠商，不能刪除，只能停用：確定把它標記為停用並儲存嗎？'
    RuleCopySuffix = '副本'
    RuleTestPresent = '試跑：{0} 在場判定命中（視為仍安裝，正常掃描會略過；以下是各條規則目前的命中情況）'
    RuleTestAbsent = '試跑：{0} 不在場，命中 {1} / {2} 條規則（唯讀，不會刪除任何檔案）：'
    RuleTestNoHit = '試跑：{0} 不在場，無命中項'
    RuleTestNoVendor = '請先在左側選擇一個廠商'
    RuleTestHint = '按「試跑（只看不刪）」可以預覽這個廠商會命中哪些殘留（不會刪除任何東西）。'
    RuleTestHitMark = '命中'
    RuleTestMissMark = '未命中'
    RuleTestNoRules = '這個廠商還沒有設定任何規則，按「新增一條規則」加一條再試跑。'
    RuleRestoreVendor = '還原此廠商'
    RuleRestored = '已將「{0}」還原為原有規則（尚未儲存，請記得按「儲存規則」）'
    RuleRestoreRemoveAsk = '「{0}」是新建的廠商，沒有可還原的原有規則。要直接刪除這個廠商嗎？'
    RuleRestoreRemoved = '已刪除新建廠商「{0}」'
    RuleReloadAsk = '還有未儲存的修改，重新載入會全部捨棄（包含新建的廠商）。確定要重新載入嗎？'
    RuleRowNeedSelect = '請先在下方表格點選一條規則，再按刪除'
    RuleCloned = '已複製為可編輯的自訂規則（尚未儲存，改完請按「儲存規則」）'
    RuleBuiltinLocked = '這是內建規則，只能看不能改。想改請按「複製為自訂」；改亂了可以按「還原此廠商」。'
    HealthAuditBtn = '執行安全稽核'
    AuditIdle = '點擊「執行安全稽核」檢查自啟項（Run/RunOnce、啟動資料夾、服務、排程工作）；唯讀、不連網，不寫入掃描結果。'
    AuditRunning = '正在執行安全稽核（唯讀，簽章預算最長約 4 秒）…'
    BackupGovSummary = '共 {0} 批備份 + {1} 個封存包 · 合計 {2} MB（其中封存 {3} MB）'
    BackupPolicy = '保留原則：最近 {0} 份且 {1} 天內（任一滿足即保留；可在 wintrash.gui.json 以 BackupKeep / BackupDays 調整）'
    BackupSuggested = '建議清理'
    BackupRetained = '保留'
    BackupBtnArchiveOld = '壓縮舊備份'
    BackupBtnDeleteOld = '刪除舊備份'
    BackupBtnMigrate = '匯出移轉包'
    BackupBtnArchiveOne = '封存為 zip'
    BackupBtnDeleteOne = '刪除'
    BackupIncludeBackups = '同時包含備份'
    BackupNoSuggested = '沒有建議清理的備份批次'
    BackupArchiveOldAsk = '將把 {0} 個建議清理的批次壓縮為 zip：{1}。核對項目數一致後刪除原目錄，繼續？'
    BackupDeleteOldAsk = '將刪除 {0} 個建議清理的批次（{1} MB），移入資源回收筒。繼續？'
    BackupArchiveAsk = '將批次 {0} 壓縮為 {1}？核對 zip 項目數一致後會刪除原目錄。'
    BackupArchiveBigAsk = '該批次有 {0} 個檔案 / {1} MB（超過 2GB 或 5000 檔案），壓縮可能較久，繼續？'
    BackupArchiveDone = '封存完成：{0}（{1} 個檔案，{2} 條 zip 項目）'
    BackupArchiveFail = '封存失敗（原批次已保留）：{0}'
    BackupDeleteAsk = '刪除備份批次 {0}（{1} MB）？將移入資源回收筒。'
    BackupDeleteZipAsk = '刪除封存包 {0}（{1} MB）？將移入資源回收筒。'
    BackupDeleteDone = '已刪除：{0}'
    BackupDeleteFail = '刪除失敗：{0}'
    BackupMigrateAsk = '匯出移轉包到 {0}？（只匯出，不匯入）'
    BackupMigrateDone = '移轉包已匯出：{0}（{1} 個檔案）'
    BackupMigrateFail = '匯出移轉包失敗：{0}'
    BackupBusyTitle = '正在處理備份…'
    BackupCleanTitle = '備份治理'
    BackupZipSection = '封存包（zip）：回滾前請先手動解壓縮'
    NavSpace = '空間分析'
    SpaceTitle = 'C 碟空間分析'
    SpaceIntro = '看看 C 碟哪些地方最占空間。點「開始分析」才會統計，不會自動刪除任何檔案。'
    SpaceRunBtn = '↻ 開始分析'
    SpaceRunBtnAgain = '↻ 重新分析'
    SpaceCleanBtn = '清理選中的舊檔案'
    SpaceChkHint = '點上面的卡片就能選擇要清理的位置；只清理超過 24 小時沒動過的舊檔案。'
    SpaceIdle = '還沒統計。點「開始分析」看看哪些檔案占空間；這一步不會刪除任何檔案。'
    SpaceBusy = '正在查看 C 碟裡占空間的地方，請稍等…'
    SpaceSummary = '共查看 {0} 處常見位置，約 {1:N1} MB；其中 {2:N1} MB（{3} 個超過 {4} 小時沒動過的檔案）可以勾選清理。耗時 {5:N1} 秒。'
    SpaceCatTitle = '哪些地方占空間'
    SpaceTopTitle = '最大的 20 個檔案'
    SpaceTopEmpty = '沒有找到比較大的檔案。'
    SpaceTruncated = '為了不讓你等太久，統計提前結束，下面是已找到的部分結果。'
    SpaceCleanableTag = '可以勾選清理'
    SpaceReadOnlyTag = '只看大小'
    SpaceHintTag = '只提醒'
    SpaceCleanAsk = '確定要清理這些 24 小時前留下的舊檔嗎？清理前會再讓你確認一次，檔案先進回收桶，可以救回。'
    SpaceCleanSelectOne = '請先點選至少一個要清理的位置。'
    SpaceSelectAllBtn = '全選可清理'
    SpaceSelectNoneBtn = '清空選擇'
    SpaceNoOldFiles = '沒有可清理的舊檔案'
    SpaceImpactEmpty = '先點「開始分析」，再點上面的卡片選擇要清理的位置；這裡會顯示清理前的影響面。'
    SpaceImpactNone = '還沒有選中任何位置。點上面的卡片選擇要清理的地方，這裡會即時顯示將清理多少舊檔案。'
    SpaceImpactRecycle = '移到資源回收桶'
    SpaceImpactHint = '只清理超過 24 小時沒動過的舊檔案；正在使用的檔案會跳過，清理前還會再確認一次。'
    SpaceCleanNothing = '勾選的地方沒有超過 24 小時的舊檔可以清理。'
    SpaceCleanToast = '已找到 {0} 個檔案（約 {1:N1} MB），請在下一步確認。'
    SpaceDisclaimer = '這裡只統計「我的軟體暫存檔」「Windows 系統暫存檔」「程式當機紀錄」中超過 24 小時的舊檔；不會一鍵全清，清理前會再次確認，檔案進回收桶。'
    AppxBtn = 'Appx 孤兒目錄稽核'
    AppxTitle = 'UWP / Appx 孤兒目錄（唯讀）'
    AppxRunning = '正在列舉 Appx 套件與孤兒目錄…'
    AppxOpenDir = '開啟目錄'
    AppxNone = '未發現第三方套件或孤兒目錄。'
    AppxOrphanTitle = '孤兒套件目錄（僅核對，不刪除）'
    AppxDisclaimer = '全程唯讀：不刪除任何套件或目錄；.vhdx 僅提示（可能是 WSL 資料）。'
    HealthAssocBtn = '字型與檔案關聯'
    AssocTitle = '字型與檔案關聯（唯讀）'
    AssocSummary = '發現 {0} 條提示，檢查 {1:N1} 秒；僅供人工判斷。'
    AssocDisclaimer = '全程唯讀：不改寫 UserChoice、不刪除任何登錄；找不到程式的關聯僅作提醒。'
    AssocRunning = '正在檢查字型與檔案關聯…'
    AssocNone = '沒有發現失效的字型登錄或檔案關聯。'
    AssocTruncated = '以下為已找到的部分結果（達到上限或逾時）。'
}

# [WinTrash-CN][B5] Tên danh mục quét hiển thị cho từng chuyên mục (mỗi ngôn ngữ một bảng)
$script:GuiCats = @{
    zh = @{
    'Path' = 'PATH 条目'
    'EnvVars' = '环境变量'
    'Folders' = '残留目录'
    'Services' = '系统服务'
    'Startup' = '开机启动项'
    'Tasks' = '计划任务'
    'Uninstall' = '卸载残留'
    'AppPaths' = 'App Paths'
    'Shortcuts' = '快捷方式'
    'Firewall' = '防火墙规则'
    'Defender' = 'Defender 排除项'
    'Certs' = '证书'
    'IFEO' = '映像劫持'
    'NativeMsg' = '原生消息'
    'Protocols' = 'URL 协议'
    'VendorReg' = '厂商注册表'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = '浏览器扩展'
    'ShellExt' = '右键菜单残留'
    'NetConfig' = '网络代理残留'
    'CnVendor' = '国产软件'
    'DevTrash' = '开发工具缓存'
    }
    en = @{
        'Path' = 'PATH entries'
        'EnvVars' = 'Environment variables'
        'Folders' = 'Leftover folders'
        'Services' = 'System services'
        'Startup' = 'Startup entries'
        'Tasks' = 'Scheduled tasks'
        'Uninstall' = 'Uninstall leftovers'
        'AppPaths' = 'App Paths'
        'Shortcuts' = 'Shortcuts'
        'Firewall' = 'Firewall rules'
        'Defender' = 'Defender exclusions'
        'Certs' = 'Certificates'
        'IFEO' = 'Image File Execution Options'
        'NativeMsg' = 'Native messages'
        'Protocols' = 'URL protocols'
        'VendorReg' = 'Vendor registry'
        'Docker' = 'Docker'
        'WSL' = 'WSL'
        'BrowserExt' = 'Browser extensions'
        'ShellExt' = 'Shell extensions'
        'NetConfig' = 'Proxy leftovers'
        'CnVendor' = 'Chinese vendor apps'
        'DevTrash' = 'Dev tool caches'
    }
}

$script:GuiCats['ja'] = @{
    'Path' = 'PATH の項目'
    'EnvVars' = '環境変数'
    'Folders' = '残存ディレクトリ'
    'Services' = 'システムサービス'
    'Startup' = 'スタートアップ項目'
    'Tasks' = 'タスク スケジューラ'
    'Uninstall' = 'アンインストール残留物'
    'AppPaths' = 'App Paths'
    'Shortcuts' = 'ショートカット'
    'Firewall' = 'ファイアウォール規則'
    'Defender' = 'Defender 除外項目'
    'Certs' = '証明書'
    'IFEO' = 'イメージハイジャック'
    'NativeMsg' = 'ネイティブメッセージ'
    'Protocols' = 'URL プロトコル'
    'VendorReg' = 'ベンダーレジストリ'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = 'ブラウザ拡張機能'
    'ShellExt' = 'シェル拡張'
    'NetConfig' = 'プロキシ残留'
    'CnVendor' = '中国系ソフトウェア'
    'DevTrash' = '開発ツールのキャッシュ'
}

$script:GuiCats['ko'] = @{
    'Path' = 'PATH 항목'
    'EnvVars' = '환경 변수'
    'Folders' = '잔여 디렉터리'
    'Services' = '시스템 서비스'
    'Startup' = '시작 프로그램 항목'
    'Tasks' = '작업 스케줄러'
    'Uninstall' = '제거 잔재'
    'AppPaths' = 'App Paths'
    'Shortcuts' = '바로 가기'
    'Firewall' = '방화벽 규칙'
    'Defender' = 'Defender 제외 항목'
    'Certs' = '인증서'
    'IFEO' = '이미지 하이재킹'
    'NativeMsg' = '네이티브 메시지'
    'Protocols' = 'URL 프로토콜'
    'VendorReg' = '벤더 레지스트리'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = '브라우저 확장 프로그램'
    'ShellExt' = '셸 확장'
    'NetConfig' = '프록시 잔재'
    'CnVendor' = '중국어 소프트웨어'
    'DevTrash' = '개발 도구 캐시'
}

$script:GuiCats['zh-TW'] = @{
    'Path' = 'PATH 項目'
    'EnvVars' = '環境變數'
    'Folders' = '殘留目錄'
    'Services' = '系統服務'
    'Startup' = '開機啟動項'
    'Tasks' = '排程工作'
    'Uninstall' = '卸載殘留'
    'AppPaths' = 'App Paths'
    'Shortcuts' = '捷徑'
    'Firewall' = '防火牆規則'
    'Defender' = 'Defender 排除項'
    'Certs' = '憑證'
    'IFEO' = '映像劫持'
    'NativeMsg' = '原生訊息'
    'Protocols' = 'URL 通訊協定'
    'VendorReg' = '廠商登錄'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = '瀏覽器擴充功能'
    'ShellExt' = '右鍵選單殘留'
    'NetConfig' = '網路代理殘留'
    'CnVendor' = '中國軟體'
    'DevTrash' = '開發工具快取'
}

$script:GuiText['vi'] = @{
    Title = 'WinTrash-CN — Bộ công cụ dọn tàn dư Windows'
    Subtitle = 'Bộ công cụ dọn tàn dư Windows'
    NavScan = 'Kết quả quét'
    NavBackup = 'Backup và khôi phục'
    NavIgnore = 'Danh sách bỏ qua'
    NavExport = 'Báo cáo và xuất'
    NavSettings = 'Cài đặt'
    SideFoot = "Quét chỉ đọc
        Sao lưu bắt buộc trước khi xóa
        Tệp đơn · không cài đặt · mặc định không mạng"
    ElevateBtn = 'Khởi động lại với quyền Administrator →'
    ScanTitle = 'Kết quả quét'
    ScanStats = '{0} mục · khoảng {1} MB · quét mất {2:N1} giây'
    ScanStatsNone = 'Chưa quét'
    Rescan = '↻ Quét lại'
    ExportHtml = 'Xuất báo cáo HTML'
    SearchHint = 'Tìm theo tên, đường dẫn hoặc căn cứ xác định…'
    SevAll = 'Tất cả mức độ'
    SevHigh = 'Cao'
    SevMed = 'Trung bình'
    SevInfo = 'Thông tin'
    SelectAll = 'Chọn tất cả'
    SelectNone = 'Bỏ chọn'
    ColSev = 'Mức độ'
    ColName = 'Tên'
    ColCat = 'Nhóm'
    ColTarget = 'Đối tượng'
    ColSource = 'Nguồn'
    ColSize = 'Kích thước MB'
    ColKind = 'Cách xóa'
    SelStatus = 'Đã chọn {0} mục · khoảng {1} MB'
    ReadOnlyHint = 'Quét ở chế độ chỉ đọc; không có gì bị thay đổi'
    CleanBtn = 'Dọn các mục đã chọn…'
    ImpactTitle = 'Xem trước tác động trước khi dọn'
    ImpactEmpty = "Chưa chọn mục nào.
        Tích các ô trong danh sách;
        tác động sẽ được tóm tắt tại đây."
    ImpactSummary = 'Sẽ dọn {0} mục | khoảng {1} MB'
    ImpactCats = 'Nhóm'
    ImpactKinds = 'Cách xóa'
    ImpactAdminWarn = '⚠ {0} mục cần quyền Administrator (dịch vụ / tác vụ / firewall v.v.)'
    ImpactNoAdmin = 'Không cần quyền Administrator'
    ImpactBig = 'Mục lớn'
    ImpactBigWarn = '⚠ Mục lớn (>1 GB, dọn có thể mất thời gian): {0}'
    ImpactTrace = 'Căn cứ xác định (giúp bạn quyết định có xóa hay không)'
    ImpactTraceMore = '… còn {0} mục nữa, xem cột Nguồn'
    ImpactBackup = 'Mọi thứ được backup trước khi xóa: registry xuất .reg, thư mục/tệp vào Recycle Bin hoặc thư mục backup, tác vụ xuất XML.'
    ClearSel = 'Bỏ chọn'
    BackupClean = 'Backup và dọn…'
    ConfirmTitle = 'Dọn {0} mục này?'
    ConfirmSummary = 'Sẽ dọn {0} mục | khoảng {1} MB. Hãy xem lại danh sách trước khi tiếp tục.'
    ConfirmMore = '… còn {0} mục nữa'
    ConfirmBackup = 'Vị trí backup:'
    ConfirmNote = 'Tệp và thư mục mặc định vào Recycle Bin; khi xóa Recycle Bin sẽ không thể khôi phục từ snapshot hoặc rollback một chạm. Thư mục trên 4 GB và bản sao dự phòng (khi Recycle Bin không khả dụng) được lưu trong thư mục backup này. Registry, tác vụ đã lên lịch, PATH, dịch vụ và luật tường lửa có bản xuất riêng và có thể rollback theo lô.'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · đã chạy {3:N0}s'
    ScanAdminSupplement = 'Đang quét bổ sung các mục cần quyền Administrator (Defender / IFEO)…'
    ConfirmRestorePoint = 'Tạo điểm khôi phục hệ thống trước khi dọn (cần quyền admin, ~10–30 giây)'
    RpFailToast = 'Không tạo được điểm khôi phục: {0} (vẫn tiếp tục dọn, backup vẫn khôi phục được)'
    RpCreatedToast = 'Đã tạo điểm khôi phục hệ thống'
    CtxIgnore = 'Bỏ qua mục này'
    CtxOpenFolder = 'Mở thư mục chứa'
    CtxCopySource = 'Sao chép nguồn'
    Cancel = 'Hủy'
    ConfirmClean = 'Xác nhận dọn'
    BackupTitle = 'Backup và khôi phục'
    BackupSub = 'Mỗi lần dọn đều tạo thư mục backup; khôi phục .reg / tác vụ / PATH từ đó'
    BackupEmpty = 'Chưa có thư mục backup nào (WinTrashBackups trống).'
    Restore = 'Khôi phục'
    OpenDir = 'Mở thư mục'
    BackupSubRow = '{0} tệp · {1} MB'
    RestoreAsk = "Khôi phục từ bản backup này (.reg / tác vụ / PATH)?
        {0}"
    RestoreTitle = 'Khôi phục bản backup'
    RestoreDoneMsg = 'Khôi phục xong: {0} thành công, {1} lỗi. Các mục đã vào Recycle Bin phải khôi phục từ Recycle Bin của Windows.'
    IgnoreTitle = 'Danh sách bỏ qua'
    IgnoreSub = 'Các mục bị bỏ qua không bao giờ xuất hiện trong kết quả quét'
    IgnoreEmpty = 'Danh sách bỏ qua trống.'
    IgnoreClear = 'Xóa danh sách bỏ qua'
    IgnoreRemove = 'Xóa'
    IgnoreCleared = 'Đã xóa danh sách bỏ qua'
    IgnoreRemoved = 'Đã bỏ mục khỏi danh sách bỏ qua'
    ExportTitle = 'Báo cáo và xuất'
    ExportSub = 'Xuất kết quả quét hiện tại để xem lại, lưu trữ và báo cáo'
    ExportHtmlCard = 'Báo cáo quét HTML'
    ExportHtmlDesc = 'Tóm tắt theo nhóm + chi tiết có thể thu gọn + cột căn cứ xác định [B2] + chế độ tối, chạy offline.'
    ExportCsvCard = 'Bảng CSV'
    ExportCsvDesc = '9 cột (có cột Căn cứ), mở trực tiếp bằng Excel, UTF-8 BOM.'
    ExportJsonCard = 'Dữ liệu JSON'
    ExportJsonDesc = 'tool / version / host / isAdmin / tóm tắt nhóm và các phát hiện (có trường source).'
    ExportHtmlBtn = 'Xuất HTML'
    ExportCsvBtn = 'Xuất CSV'
    ExportJsonBtn = 'Xuất JSON'
    ExportDiagCard = 'Gói chẩn đoán (để báo lỗi)'
    ExportDiagDesc = 'Gom phiên bản, thông tin hệ thống và nhật ký gần đây, đã ẩn tên người dùng. Không tải lên mạng.'
    ExportDiagBtn = 'Tạo gói chẩn đoán'
    ExportDone = 'Đã xuất: {0}'
    ExportNoData = 'Chưa có kết quả quét. Hãy quét trước.'
        NavSchedule = 'Quét tự động'
        NavTasks = 'Tác vụ'
        SideFoot2 = "Quét tự động chỉ đọc
Sao lưu trước khi xóa"
        G_Schedule = '[B3]'
        SchedTitle = 'Lịch quét tự động'
        SchedIntro = 'Chạy quét chỉ-đọc theo lịch và ghi báo cáo HTML cạnh script. Thao tác của tác vụ luôn là -Action scan, không bao giờ tự xóa gì.'
        TaskState = 'Trạng thái tác vụ'
        TaskKind = 'Thao tác'
        TaskReadOnly = 'chỉ quét'
        SchedFreq = 'Tần suất'
        SchedDay = 'Ngày trong tháng'
        SchedWeek = 'Thứ trong tuần'
        SchedTime = 'Giờ (HH:MM)'
        SchedTaskName = 'Tên tác vụ'
        SchedOtherUsers = 'Quét cả người dùng khác'
        SaveCfg = 'Lưu cấu hình'
        ApplyTask = 'Tạo / cập nhật tác vụ'
        DeleteTask = 'Xóa tác vụ'
        SchedSaved = 'Đã lưu cấu hình: {0}'
        SchedDeleted = 'Đã xóa tác vụ'
        SchedFail = 'Thao tác thất bại: {0}'
        SchedFolder = 'Mở thư mục cấu hình'
        G_Tasks = '[C4]'
        TaskSub = 'Dọn và khôi phục chạy nền; xong sẽ tự quay lại kết quả quét'
        TaskEmpty = 'Hiện không có tác vụ nào đang chạy.'
        Snapshots = 'Bản sao lưu'
        TaskDoneToast = 'Tác vụ xong: {0}'
        QuietOnlyScan = 'Đầu ra -Quiet chỉ dành cho quét; quét trong cửa sổ này cũng chỉ đọc'
        TasksTitle = 'Tác vụ'
        SchedCfgTitle = 'Cấu hình lịch quét'
        SettingsSchedLabel = 'Lịch quét tự động'
        SettingsSchedDesc = 'Đặt quét chỉ đọc theo tháng / tuần / ngày; báo cáo nằm cạnh script. Hành động tác vụ luôn là -Action scan.'
        SettingsSchedBtn = 'Mở cấu hình lịch'
        NavHealth = 'Kiểm tra sức khoẻ'
        HealthIntro = 'Ba bước: dọn cơ bản → dọn sâu → kiểm tra bảo mật. Quét trước, rồi xử lý từng bước.'
        HealthEmpty = 'Chưa quét — bấm “Bắt đầu kiểm tra”.'
        HealthRunBtn = 'Bắt đầu kiểm tra'
        HealthRescanBtn = 'Quét lại và kiểm tra'
        HealthCleanBtn = 'Dọn bước này'
        HealthStepSummary = '{0} mục · khoảng {1} MB · {2}'
        HealthRiskLow = 'Rủi ro thấp'
        HealthRiskMedium = 'Rủi ro trung bình'
        HealthRiskHigh = 'Rủi ro cao'
        HealthCleanable = 'dọn được {0} mục'
        HealthAuditOnly = 'chỉ kiểm tra, không tự dọn'
        HealthTitle = 'Báo cáo kiểm tra sức khoẻ'
        HealthBasic = 'Bước 1 · Dọn cơ bản'
        HealthDeep = 'Bước 2 · Dọn sâu'
        HealthAudit = 'Bước 3 · Kiểm tra bảo mật'
        HealthBasicDesc = 'Rủi ro thấp: thư mục rỗng, quy tắc tường lửa / mục tự khởi động / lối tắt hỏng, App Paths còn sót.'
        HealthDeepDesc = 'Rủi ro trung bình: sót lại sau gỡ cài đặt, registry của hãng, tiện ích trình duyệt, PATH / biến môi trường hỏng, sót lại Docker / WSL.'
        HealthAuditDesc = 'Rủi ro cao: IFEO, ngoại lệ Defender, native message, giao thức URL, scheduled task, dịch vụ, chứng thư root. Chỉ kiểm tra, không tự dọn.'
        HealthCleanSelected = 'Đã chọn {0} mục của bước này trong kết quả quét — hãy kiểm tra lại rồi bấm "Dọn các mục đã chọn…"'
        HealthNothing = 'Không có mục nào để dọn ở bước này.'
        NavSnapshots = 'Ảnh chụp'
        G_Snapshots = '[C4]'
        SnapTitle = 'So sánh ảnh chụp & hoàn tác'
        SnapIntro = 'So sánh trạng thái hệ thống trước/sau khi dọn, hoặc hoàn tác toàn bộ một lần dọn.'
        SnapEmpty = 'Chưa có ảnh chụp. Mỗi lần dọn sẽ tự tạo.'
        SnapDiffTitle = 'So sánh hai ảnh chụp gần nhất'
        SnapAdded = 'thêm {0} mục'
        SnapRemoved = 'mất {0} mục'
        SnapKept = 'giữ {0} mục'
        SnapSysChanged = 'trạng thái hệ thống đổi {0} mục'
        SnapListTitle = 'Tất cả ảnh chụp'
        SnapBatchTitle = 'Các lần dọn có thể hoàn tác'
        SnapBatchEmpty = 'Không có lần dọn nào để hoàn tác.'
        SnapRollback = 'Hoàn tác toàn bộ'
        SnapDelete = 'Xóa'
        SnapRollbackAsk = 'Hoàn tác toàn bộ {0}? Registry / scheduled task / PATH sẽ được khôi phục.'
        SnapRollbackDone = 'Hoàn tác xong: {0} thành công, {1} thất bại.'
    SettingsTitle = 'Cài đặt'
    SettingsSub = 'WinTrash-CN v{0} · nguồn gốc hasoftware/WinTrash (MIT)'
    LangLabel = 'Ngôn ngữ giao diện'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (cửa sổ sẽ mở lại sau khi áp dụng)'
    ApplyLang = 'Áp dụng và mở lại'
    AboutLabel = 'Phiên bản & cập nhật'
    AboutDesc = 'Bản hiện tại v{0} · Mặc định không mạng; chỉ truy vấn 1 lần khi bạn đồng ý rồi ngắt ngay'
    Disabled = 'Đã tắt'
    NavStar = '⭐ Tặng sao trên GitHub'
    BtnCheckUpdate = 'Kiểm tra cập nhật'
    UpdateChecking = 'Bản v{0} · Đang truy vấn GitHub Releases 1 lần (ngắt ngay sau khi xong)…'
    UpdateDownloading = 'Bản v{0} · Đang tải gói và kiểm tra SHA256 (ngắt mạng khi xong)…'
    UpdateCheckingToast = 'Đang truy vấn bản mới nhất một lần; sẽ ngắt mạng ngay khi xong…'
    UpdateDownloadingToast = 'Đang tải vào thư mục tạm; sẽ ngắt mạng ngay sau khi hoàn tất…'
    UpdCheckTitle = 'Kiểm tra cập nhật'
    UpdCheckBody = 'Chỉ khi bạn đồng ý, WinTrash mới gửi đúng 1 yêu cầu HTTPS chỉ-đọc tới api.github.com để tra phiên bản mới nhất (không gửi thông tin cá nhân). Kết nối được ngắt ngay sau khi tra và ứng dụng trở lại trạng thái ngoại tuyến. Bạn cũng có thể không truy vấn mà dùng "Trang cập nhật thủ công" để mở trang Releases bằng trình duyệt và tự tải.'
    UpdBtnConsent = 'Cho phép kiểm tra online'
    UpdBtnOpenRel = 'Trang cập nhật thủ công'
    UpdBtnCancel = 'Hủy'
    UpdUpToDateTitle = 'Bạn đang dùng bản mới nhất'
    UpdUpToDateBody = 'Bản hiện tại v{0}; bản chính thức mới nhất trên GitHub là v{1}. Không cần cập nhật. Kết nối đã được ngắt.'
    UpdNoRelTitle = 'Không tìm thấy bản chính thức để so sánh'
    UpdNoRelBody = 'Thẻ phiên bản trả về không nhận dạng được. Kết nối đã đóng; dùng "Trang cập nhật thủ công" để xem trang Releases qua trình duyệt.'
    UpdBtnOk = 'Đã hiểu'
    UpdFoundTitle = 'Có phiên bản mới v{0}'
    UpdFoundBody = 'Bản bạn đang dùng là v{1}. Nội dung cập nhật bên dưới. Tải xuống chỉ giải nén vào thư mục tạm riêng sau khi kiểm tra SHA256, tuyệt đối không ghi đè tệp đang chạy; mạng được ngắt ngay khi tải xong.'
    UpdNoPkgHint = 'Lưu ý: Không tìm thấy gói zip đầy đủ WinTrash-CN-<phiên bản>.zip trong Release này (có thể là bản cũ tải lẻ). Hãy dùng nút Trang cập nhật thủ công.'
    UpdBtnDownload = 'Tải gói cập nhật'
    UpdBtnLater = 'Để sau'
    UpdFailTitle = 'Không thể hoàn tất kiểm tra cập nhật'
    UpdFailBody = 'Yêu cầu đã kết thúc và kết nối đã đóng. Có thể mạng không truy cập được GitHub, bị giới hạn API hoặc chưa có bản chính thức. Chi tiết: {0}'
    UpdDlFailTitle = 'Gói cập nhật chưa sẵn sàng'
    UpdDlFailBody = 'Không tệp chương trình nào bị thay đổi và kết nối đã đóng. Nguyên nhân: {0}'
    UpdDlDoneTitle = 'Gói cập nhật đã sẵn sàng (đạt SHA256)'
    UpdDlDoneBody = 'Đã qua kiểm tra SHA256 và giải nén vào thư mục tạm. Không tệp hiện có nào bị ghi đè. Hãy đóng phần mềm, chép 3 tệp giải nén (WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1) vào thư mục chương trình hiện tại để thay thế rồi mở lại. Vị trí:'
    UpdBtnOpenStage = 'Mở thư mục tạm'
    UpdBtnOpenCurDir = 'Mở thư mục chương trình hiện tại'
    UpdBtnClose = 'Đóng'
    StarTitle = 'Tặng sao cho WinTrash-CN trên GitHub'
    StarBody = 'Bước tiếp theo sẽ mở https://github.com/YukoZ1227/WinTrash-CN bằng trình duyệt mặc định. PowerShell không tự gửi yêu cầu mạng nào; chỉ có trình duyệt kết nối. Sau khi đăng nhập GitHub, nhấn Star ở góc trên bên phải trang để ủng hộ tác giả.'
    StarBtnOpen = 'Mở bằng trình duyệt'
    RepoOpenedToast = 'Đã mở trang GitHub bằng trình duyệt mặc định'
    UpdErrNoZip = 'Release này không có gói zip đầy đủ tương ứng'
    UpdErrNoSha = 'Thiếu giá trị SHA256 hợp lệ'
    UpdErrHash = 'SHA256 không khớp; tệp tải về đã bị hủy'
    AboutStatusFound = 'Bản v{0} · Có bản mới v{1} (nhấn Kiểm tra để xem lại)'
    UpdCurDirMissing = 'Không tìm thấy thư mục chương trình hiện tại'
    ScanBusyTitle = 'Đang quét…'
    ScanBusyPrep = 'Đang chuẩn bị các mô-đun quét…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'Đang dọn…'
    CleanBusyPrep = 'Đang chuẩn bị dọn…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'Dọn xong: {0} thành công, {1} lỗi · backup: {2}'
    CleanDoneMsg = 'Dọn xong: {0} thành công, {1} lỗi. Thư mục backup: {2} (xem cleanup.log)'
    CleanStopBtn = 'Dừng dọn'
    CleanStopping = 'Đang dừng an toàn…'
    CleanStoppingTitle = 'Đang dừng an toàn…'
    CleanStoppingLog = 'Chờ mục hiện tại xong rồi lưu tiến độ…'
    CleanStopTitle = 'Đã dừng dọn'
    CleanStopToast = 'Đã dừng dọn: {0} xong, {1} chưa xử lý · backup: {2}'
    CleanStopMsg = 'Đã dừng dọn: {0} xong, {1} chưa xử lý. Thư mục backup: {2} (xem cleanup.log). Các mục chưa xử lý không tự chạy tiếp; hãy quét lại và kiểm tra ở lần sau.'
    ErrorToast = 'Thao tác thất bại: {0}'
    ElevateNoticeTitle = 'Đang chuyển sang chế độ Administrator'
    ElevateAsk = 'Một số mục ({0}) cần quyền Administrator. Đang chuyển sang chế độ Administrator; Windows sẽ hỏi xác nhận quyền.'
    ElevateFail = 'Không thể khởi động với quyền Administrator: {0}'
    ScanDoneToast = 'Quét xong: {0} mục · {1:N1} giây'
    NotRemovableTip = 'Chỉ báo cáo, không thể dọn'
    IgnoredHiddenTip = '{0} mục bị ẩn theo danh sách bỏ qua'
    AllCats = 'Tất cả'
    RestoreProgress = 'Đang khôi phục từ backup…'
    NavRules = 'Trình sửa quy tắc'
    VendorAll = 'Tất cả nhà cung cấp'
    RulesTitle = 'Trình sửa quy tắc'
    RulesSub = 'Tại đây bạn sửa quy tắc dọn "phần mềm Trung Quốc còn sót": chọn phần mềm bên trái, sửa điều kiện nhận biết và đường dẫn dọn bên phải, xong bấm "Lưu quy tắc".'
    RuleNotice = 'Sửa xong nhớ bấm "Lưu quy tắc" để có hiệu lực. Lưu chỉ ghi tệp quy tắc, không xóa tệp nào; "Chạy thử nhà cung cấp hiện tại" chỉ xem, không xóa.'
    RuleSave = 'Lưu quy tắc'
    RuleTest = 'Chạy thử (chỉ xem, không xóa)'
    RuleConvert = 'Chuyển sang v2 (hợp nhất)'
    RuleReload = 'Tải lại'
    RuleFieldId = 'ID nhà cung cấp (chữ/số, duy nhất)'
    RuleFieldDisplay = 'Tên hiển thị'
    RuleFieldPatterns = 'Cách nhận biết phần mềm còn cài (từ khóa, cách nhau bằng ;)'
    RuleFieldFolders = 'Thư mục đã cài (cách nhau bằng ;)'
    RuleFieldRegKeys = 'Vị trí registry (cách nhau bằng ;)'
    RuleColType = 'Loại'
    RuleColHive = 'Gốc registry'
    RuleColPath = 'Đường dẫn / đường dẫn tác vụ'
    RuleColName = 'Tên'
    RuleColSeverity = 'Mức độ'
    RuleColNote = 'Ghi chú'
    RuleNewVendor = 'Nhà cung cấp mới'
    RuleCloneVendor = 'Sao chép thành tùy chỉnh'
    RuleDeleteVendor = 'Xóa nhà cung cấp'
    RuleToggleVendor = 'Bật / tắt'
    RuleAddRow = 'Thêm một quy tắc'
    RuleDelRow = 'Xóa quy tắc đã chọn'
    RuleOriginBuiltin = 'Có sẵn'
    RuleOriginOverride = 'Ghi đè có sẵn'
    RuleOriginCustom = 'Tùy chỉnh'
    RuleOriginLegacy = 'Bản cũ chỉ đọc'
    RuleStateDisabled = 'Đã tắt'
    RuleSaved = 'Đã lưu quy tắc: {0} ({1} byte)'
    RuleSaveFail = 'Lưu thất bại: {0}'
    RuleConverted = 'Đã chuyển sang chế độ hợp nhất v2 (chưa lưu, hãy bấm Lưu)'
    RuleLegacyReadonly = 'Đây là tệp quy tắc phiên bản cũ (chỉ đọc). Hãy bấm "Chuyển sang v2 (hợp nhất)" trước, sau đó có thể sửa bình thường.'
    RuleVendorNeedId = 'Hãy nhập ID nhà cung cấp trước'
    RuleDeleteAsk = 'Xóa nhà cung cấp "{0}"? Chỉ có hiệu lực sau khi lưu.'
    RuleDeleteBuiltinAsk = '"{0}" là nhà cung cấp có sẵn, không thể xóa mà chỉ có thể tắt. Đánh dấu tắt và lưu?'
    RuleCopySuffix = 'bản sao'
    RuleTestPresent = 'Chạy thử: {0} khớp kiểm tra hiện diện (coi như đã cài, quét thường sẽ bỏ qua; dưới đây là kết quả hiện tại của từng quy tắc)'
    RuleTestAbsent = 'Chạy thử: {0} vắng mặt, khớp {1} / {2} quy tắc (chỉ đọc, không xóa gì):'
    RuleTestNoHit = 'Chạy thử: {0} vắng mặt, không có mục khớp'
    RuleTestNoVendor = 'Hãy chọn một nhà cung cấp ở bên trái trước'
    RuleTestHint = 'Bấm "Chạy thử (chỉ xem, không xóa)" để xem trước nhà cung cấp này sẽ trúng những mục nào (không xóa gì cả).'
    RuleTestHitMark = 'Khớp'
    RuleTestMissMark = 'Không khớp'
    RuleTestNoRules = 'Nhà cung cấp này chưa có quy tắc nào. Bấm "Thêm một quy tắc" rồi chạy thử lại.'
    RuleRestoreVendor = 'Khôi phục nhà cung cấp này'
    RuleRestored = 'Đã khôi phục "{0}" về quy tắc gốc (chưa lưu, hãy bấm "Lưu quy tắc")'
    RuleRestoreRemoveAsk = '"{0}" là nhà cung cấp mới tạo, không có quy tắc gốc để khôi phục. Xóa nhà cung cấp này?'
    RuleRestoreRemoved = 'Đã xóa nhà cung cấp mới "{0}"'
    RuleReloadAsk = 'Có thay đổi chưa lưu. Tải lại sẽ bỏ toàn bộ (kể cả nhà cung cấp mới). Vẫn tải lại?'
    RuleRowNeedSelect = 'Hãy bấm chọn một dòng quy tắc trong bảng bên dưới rồi mới xóa'
    RuleCloned = 'Đã sao chép thành quy tắc tùy chỉnh có thể sửa (chưa lưu, sửa xong bấm "Lưu quy tắc")'
    RuleBuiltinLocked = 'Đây là quy tắc có sẵn, chỉ xem không sửa được. Muốn sửa hãy bấm "Sao chép thành tùy chỉnh"; lỡ sửa sai thì bấm "Khôi phục nhà cung cấp này".'
    HealthAuditBtn = 'Chạy kiểm tra bảo mật'
    AuditIdle = 'Bấm "Chạy kiểm tra bảo mật" để xem mục tự khởi động (Run/RunOnce, thư mục khởi động, dịch vụ, tác vụ lên lịch); chỉ đọc, không mạng, không ghi vào kết quả quét.'
    AuditRunning = 'Đang kiểm tra bảo mật (chỉ đọc, ngân sách chữ ký tối đa 4 giây)...'
    BackupGovSummary = '{0} đợt sao lưu + {1} gói lưu trữ · tổng {2} MB (lưu trữ {3} MB)'
    BackupPolicy = 'Chính sách giữ: {0} đợt mới nhất và trong {1} ngày (thỏa một điều kiện là giữ; sửa BackupKeep / BackupDays trong wintrash.gui.json)'
    BackupSuggested = 'Đề nghị dọn'
    BackupRetained = 'Giữ lại'
    BackupBtnArchiveOld = 'Nén sao lưu cũ'
    BackupBtnDeleteOld = 'Xóa sao lưu cũ'
    BackupBtnMigrate = 'Xuất gói chuyển máy'
    BackupBtnArchiveOne = 'Lưu trữ thành zip'
    BackupBtnDeleteOne = 'Xóa'
    BackupIncludeBackups = 'Kèm cả sao lưu'
    BackupNoSuggested = 'Không có đợt sao lưu nào được đề nghị dọn'
    BackupArchiveOldAsk = 'Sẽ nén {0} đợt được đề nghị thành zip: {1}. Chỉ xóa thư mục gốc sau khi số mục khớp. Tiếp tục?'
    BackupDeleteOldAsk = 'Sẽ xóa {0} đợt được đề nghị ({1} MB) vào thùng rác. Tiếp tục?'
    BackupArchiveAsk = 'Nén đợt {0} thành {1}? Thư mục gốc sẽ bị xóa sau khi số mục zip khớp.'
    BackupArchiveBigAsk = 'Đợt này có {0} tệp / {1} MB (vượt 2GB hoặc 5000 tệp), nén có thể mất lâu. Tiếp tục?'
    BackupArchiveDone = 'Lưu trữ xong: {0} ({1} tệp, {2} mục zip)'
    BackupArchiveFail = 'Lưu trữ thất bại (giữ nguyên đợt gốc): {0}'
    BackupDeleteAsk = 'Xóa đợt sao lưu {0} ({1} MB)? Sẽ chuyển vào thùng rác.'
    BackupDeleteZipAsk = 'Xóa gói lưu trữ {0} ({1} MB)? Sẽ chuyển vào thùng rác.'
    BackupDeleteDone = 'Đã xóa: {0}'
    BackupDeleteFail = 'Xóa thất bại: {0}'
    BackupMigrateAsk = 'Xuất gói chuyển máy tới {0}? (chỉ xuất, không nhập)'
    BackupMigrateDone = 'Đã xuất gói chuyển máy: {0} ({1} tệp)'
    BackupMigrateFail = 'Xuất thất bại: {0}'
    BackupBusyTitle = 'Đang xử lý sao lưu...'
    BackupCleanTitle = 'Quản lý sao lưu'
    BackupZipSection = 'Gói lưu trữ (zip): hãy giải nén thủ công trước khi khôi phục'
    NavSpace = 'Phân tích dung lượng'
    SpaceTitle = 'Phân tích dung lượng ổ C:'
    SpaceIntro = 'Xem chỗ nào đang chiếm nhiều dung lượng trên ổ C:. Chỉ kiểm tra khi bạn bấm Bắt đầu phân tích, không tự xóa gì.'
    SpaceRunBtn = '↻ Bắt đầu phân tích'
    SpaceRunBtnAgain = '↻ Phân tích lại'
    SpaceCleanBtn = 'Dọn tệp cũ đã chọn'
    SpaceChkHint = 'Bấm vào thẻ ở trên để chọn nơi cần dọn; chỉ dọn tệp cũ trên 24 giờ không đụng đến.'
    SpaceIdle = 'Chưa kiểm tra. Bấm Bắt đầu phân tích để xem tệp nào chiếm dung lượng; bước này không xóa gì.'
    SpaceBusy = 'Đang kiểm tra các vị trí chiếm dung lượng trên ổ C:...'
    SpaceSummary = 'Đã kiểm tra {0} vị trí, tổng khoảng {1:N1} MB; trong đó {2:N1} MB ({3} tệp không đụng đến quá {4} giờ) có thể chọn dọn. Mất {5:N1} giây.'
    SpaceCatTitle = 'Những nơi đang chiếm dung lượng'
    SpaceTopTitle = '20 tệp lớn nhất'
    SpaceTopEmpty = 'Không tìm thấy tệp lớn.'
    SpaceTruncated = 'Đã dừng sớm để bạn không phải chờ lâu; dưới đây là kết quả tìm được.'
    SpaceCleanableTag = 'Có thể chọn dọn'
    SpaceReadOnlyTag = 'Chỉ xem dung lượng'
    SpaceHintTag = 'Chỉ nhắc nhở'
    SpaceCleanAsk = 'Dọn các tệp cũ trên 24 giờ này không? Bạn sẽ xác nhận thêm một lần, tệp đi vào Thùng rác nên vẫn có thể khôi phục.'
    SpaceCleanSelectOne = 'Hãy bấm chọn ít nhất một vị trí để dọn.'
    SpaceSelectAllBtn = 'Chọn tất cả có thể dọn'
    SpaceSelectNoneBtn = 'Bỏ chọn'
    SpaceNoOldFiles = 'Không có tệp cũ để dọn'
    SpaceImpactEmpty = 'Bấm "Bắt đầu phân tích" ở trên, rồi bấm vào thẻ để chọn nơi cần dọn; tác động trước khi dọn sẽ hiện ở đây.'
    SpaceImpactNone = 'Chưa chọn vị trí nào. Bấm vào thẻ ở trên để chọn nơi cần dọn; khung này sẽ hiện số tệp cũ sẽ dọn.'
    SpaceImpactRecycle = 'Chuyển vào Thùng rác'
    SpaceImpactHint = 'Chỉ dọn tệp cũ trên 24 giờ không đụng đến; tệp đang dùng sẽ bỏ qua và bạn sẽ xác nhận thêm một lần trước khi dọn.'
    SpaceCleanNothing = 'Không có tệp cũ trên 24 giờ trong mục đã chọn.'
    SpaceCleanToast = 'Đã tìm thấy {0} tệp (khoảng {1:N1} MB); hãy kiểm tra ở bước tiếp theo.'
    SpaceDisclaimer = 'Chỉ được chọn tệp cũ trên 24 giờ trong Tệp tạm của ứng dụng của tôi / Tệp tạm của Windows / Bản ghi ứng dụng bị lỗi. Không có nút xóa tất cả; luôn xác nhận trước và tệp đi vào Thùng rác.'
    AppxBtn = 'Kiểm tra Appx mồ côi'
    AppxTitle = 'Thư mục mồ côi UWP / Appx (chỉ đọc)'
    AppxRunning = 'Đang liệt kê gói Appx và thư mục mồ côi...'
    AppxOpenDir = 'Mở thư mục'
    AppxNone = 'Không có gói bên thứ ba hay thư mục mồ côi.'
    AppxOrphanTitle = 'Thư mục gói mồ côi (chỉ kiểm tra, không xóa)'
    AppxDisclaimer = 'Chỉ đọc tuyệt đối: không xóa gói hay thư mục; .vhdx chỉ gợi ý (có thể là dữ liệu WSL).'
    HealthAssocBtn = 'Phông chữ & Liên kết tệp'
    AssocTitle = 'Phông chữ & Liên kết tệp (chỉ đọc)'
    AssocSummary = 'Tìm thấy {0} gợi ý trong {1:N1}s; chỉ để tham khảo.'
    AssocDisclaimer = 'Chỉ đọc tuyệt đối: không sửa UserChoice, không xóa gì; liên kết hỏng chỉ là gợi ý.'
    AssocRunning = 'Đang kiểm tra phông chữ và liên kết tệp...'
    AssocNone = 'Không thấy đăng ký phông chữ hay liên kết tệp bị hỏng.'
    AssocTruncated = 'Chỉ hiển thị một phần kết quả (đạt giới hạn hoặc hết thời gian).'
}
$script:GuiCats['vi'] = @{
    'Path' = 'Mục PATH'
    'EnvVars' = 'Biến môi trường'
    'Folders' = 'Thư mục tàn dư'
    'Services' = 'Dịch vụ hệ thống'
    'Startup' = 'Mục khởi động'
    'Tasks' = 'Tác vụ lên lịch'
    'Uninstall' = 'Dư lượng gỡ cài đặt'
    'AppPaths' = 'App Paths'
    'Shortcuts' = 'Lối tắt'
    'Firewall' = 'Quy tắc firewall'
    'Defender' = 'Loại trừ Defender'
    'Certs' = 'Chứng thư'
    'IFEO' = 'Chiếm đoạt hình ảnh'
    'NativeMsg' = 'Thông báo native'
    'Protocols' = 'Giao thức URL'
    'VendorReg' = 'Registry nhà sản xuất'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = 'Tiện ích trình duyệt'
    'ShellExt' = 'Tiện ích Shell'
    'NetConfig' = 'Proxy mạng'
    'CnVendor' = 'Phần mềm Trung Quốc'
    'DevTrash' = 'Bộ nhớ đệm công cụ phát triển'
}
$script:GuiText['ru'] = @{
    Title = 'WinTrash-CN — набор инструментов очистки остатков Windows'
    Subtitle = 'Набор инструментов очистки остатков Windows'
    NavScan = 'Результаты сканирования'
    NavBackup = 'Бэкап и восстановление'
    NavIgnore = 'Список игнорирования'
    NavExport = 'Отчёты и экспорт'
    NavSettings = 'Настройки'
    SideFoot = "Сканирование только для чтения
        Обязательный бэкап перед удалением
        Один файл · без установки · офлайн по умолчанию"
    ElevateBtn = 'Перезапустить от имени администратора →'
    ScanTitle = 'Результаты сканирования'
    ScanStats = 'пунктов: {0} · ~{1} MB · сканирование заняло {2:N1} с'
    ScanStatsNone = 'Ещё не сканировалось'
    Rescan = '↻ Сканировать снова'
    ExportHtml = 'Экспорт HTML-отчёта'
    SearchHint = 'Поиск по имени, пути или основанию вывода…'
    SevAll = 'Все уровни'
    SevHigh = 'Высокий'
    SevMed = 'Средний'
    SevInfo = 'Инфо'
    SelectAll = 'Выбрать всё'
    SelectNone = 'Снять выделение'
    ColSev = 'Уровень'
    ColName = 'Имя'
    ColCat = 'Категория'
    ColTarget = 'Цель'
    ColSource = 'Источник'
    ColSize = 'Размер MB'
    ColKind = 'Способ удаления'
    SelStatus = 'выбрано {0} · ~{1} MB'
    ReadOnlyHint = 'Сканирование только для чтения; ничего не изменяется'
    CleanBtn = 'Очистить выбранное…'
    ImpactTitle = 'Предпросмотр воздействия перед очисткой'
    ImpactEmpty = "Пока ничего не выбрано.
        Отметьте пункты в списке;
        здесь будет сводка воздействия."
    ImpactSummary = 'Будет очищено {0} пунктов | ~{1} MB'
    ImpactCats = 'Категории'
    ImpactKinds = 'Способы удаления'
    ImpactAdminWarn = '⚠ {0} пунктов требуют прав администратора (службы / задачи / брандмауэр и т. д.)'
    ImpactNoAdmin = 'Права администратора не нужны'
    ImpactBig = 'Крупные пункты'
    ImpactBigWarn = '⚠ Крупные пункты (>1 ГБ, очистка может занять время): {0}'
    ImpactTrace = 'Основание для вывода (помогает решить, удалять ли)'
    ImpactTraceMore = '… ещё {0}, смотрите столбец «Источник»'
    ImpactBackup = 'Всё резервируется перед удалением: реестр экспортируется в .reg, папки/файлы — в корзину или каталог бэкапа, задачи — в XML.'
    ClearSel = 'Снять выделение'
    BackupClean = 'Бэкап и очистка…'
    ConfirmTitle = 'Очистить эти {0} пунктов?'
    ConfirmSummary = 'Будет очищено {0} пунктов | ~{1} MB. Проверьте список перед продолжением.'
    ConfirmMore = '… ещё {0}'
    ConfirmBackup = 'Расположение бэкапа:'
    ConfirmNote = 'Файлы и папки по умолчанию отправляются в корзину; после её очистки снимки и откат в один клик не помогут. Папки больше 4 ГБ и резервные копии (если корзина недоступна) сохраняются в этом каталоге бэкапа. Реестр, планировщик, PATH, службы и правила брандмауэра экспортируются отдельно и могут быть откачены целиком.'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · прошло {3:N0}с'
    ScanAdminSupplement = 'Дополнительное сканирование с правами администратора (Defender / IFEO)…'
    ConfirmRestorePoint = 'Создать точку восстановления системы перед очисткой (нужны права администратора, ~10–30 с)'
    RpFailToast = 'Точка восстановления не создана: {0} (очистка продолжается, резервная копия доступна)'
    RpCreatedToast = 'Точка восстановления системы создана'
    CtxIgnore = 'Игнорировать этот элемент'
    CtxOpenFolder = 'Открыть папку'
    CtxCopySource = 'Копировать источник'
    Cancel = 'Отмена'
    ConfirmClean = 'Подтвердить очистку'
    BackupTitle = 'Бэкап и восстановление'
    BackupSub = 'Каждая очистка создаёт каталог бэкапа; из него можно восстановить .reg / задачи / PATH'
    BackupEmpty = 'Каталогов бэкапа пока нет (WinTrashBackups пуст).'
    Restore = 'Восстановить'
    OpenDir = 'Открыть папку'
    BackupSubRow = '{0} файлов · {1} MB'
    RestoreAsk = "Восстановить из этого бэкапа (.reg / задачи / PATH)?
        {0}"
    RestoreTitle = 'Восстановление из бэкапа'
    RestoreDoneMsg = 'Восстановление завершено: успешно {0}, ошибок {1}. Пункты, отправленные в корзину, нужно восстановить из корзины Windows.'
    IgnoreTitle = 'Список игнорирования'
    IgnoreSub = 'Игнорируемые пункты никогда не появляются в результатах сканирования'
    IgnoreEmpty = 'Список игнорирования пуст.'
    IgnoreClear = 'Очистить список игнорирования'
    IgnoreRemove = 'Удалить'
    IgnoreCleared = 'Список игнорирования очищен'
    IgnoreRemoved = 'Пункт удалён из списка игнорирования'
    ExportTitle = 'Отчёты и экспорт'
    ExportSub = 'Экспорт текущих результатов сканирования для проверки, архива и отчётности'
    ExportHtmlCard = 'HTML-отчёт о сканировании'
    ExportHtmlDesc = 'Сводка по категориям + сворачиваемые подробности + столбец основания [B2] + тёмная тема, работает офлайн.'
    ExportCsvCard = 'Таблица CSV'
    ExportCsvDesc = '9 столбцов (с «Основанием»), открывается прямо в Excel, UTF-8 BOM.'
    ExportJsonCard = 'Данные JSON'
    ExportJsonDesc = 'tool / version / host / isAdmin / сводка по категориям и находки (с полем source).'
    ExportHtmlBtn = 'Экспорт HTML'
    ExportCsvBtn = 'Экспорт CSV'
    ExportJsonBtn = 'Экспорт JSON'
    ExportDiagCard = 'Диагностический пакет (для отчёта об ошибке)'
    ExportDiagDesc = 'Версия, сведения о системе и последние журналы со скрытыми именами пользователей. Ничего не отправляется.'
    ExportDiagBtn = 'Создать пакет'
    ExportDone = 'Экспортировано: {0}'
    ExportNoData = 'Результатов сканирования пока нет. Сначала выполните сканирование.'
        NavSchedule = 'Расписание'
        NavTasks = 'Задачи'
        SideFoot2 = "Планировщик — только чтение
Бэкап перед удалением"
        G_Schedule = '[B3]'
        SchedTitle = 'Расписание сканирования'
        SchedIntro = 'Запускает сканирование только-для-чтения по расписанию и пишет HTML-отчёт рядом со скриптом. Действие задачи всегда -Action scan, ничего не удаляется.'
        TaskState = 'Состояние задачи'
        TaskKind = 'Действие'
        TaskReadOnly = 'только сканирование'
        SchedFreq = 'Частота'
        SchedDay = 'День месяца'
        SchedWeek = 'День недели'
        SchedTime = 'Время (HH:MM)'
        SchedTaskName = 'Имя задачи'
        SchedOtherUsers = 'Сканировать других пользователей'
        SaveCfg = 'Сохранить настройки'
        ApplyTask = 'Создать / обновить задачу'
        DeleteTask = 'Удалить задачу'
        SchedSaved = 'Настройки сохранены: {0}'
        SchedDeleted = 'Задача удалена'
        SchedFail = 'Ошибка: {0}'
        SchedFolder = 'Открыть папку настроек'
        G_Tasks = '[C4]'
        TaskSub = 'Очистка и восстановление идут в фоне; по завершении окно вернётся к результатам'
        TaskEmpty = 'Сейчас ничего не выполняется.'
        Snapshots = 'Снимки бэкапа'
        TaskDoneToast = 'Задача завершена: {0}'
        QuietOnlyScan = 'Вывод -Quiet относится только к сканированию; сканирование здесь тоже только чтение'
        TasksTitle = 'Задачи'
        SchedCfgTitle = 'Настройки расписания'
        SettingsSchedLabel = 'Расписание автосканирования'
        SettingsSchedDesc = 'Сканирование только для чтения: ежемесячно / еженедельно / ежедневно; отчёт создаётся рядом со скриптом. Действие задачи всегда -Action scan.'
        SettingsSchedBtn = 'Открыть настройки расписания'
        NavHealth = 'Проверка состояния'
        HealthIntro = 'Три шага: базовая очистка → глубокая очистка → аудит безопасности. Сначала сканирование, затем шаг за шагом.'
        HealthEmpty = 'Ещё не сканировано — нажмите «Начать проверку».'
        HealthRunBtn = 'Начать проверку'
        HealthRescanBtn = 'Сканировать и проверить'
        HealthCleanBtn = 'Очистить этот шаг'
        HealthStepSummary = '{0} элементов · около {1} MB · {2}'
        HealthRiskLow = 'Низкий риск'
        HealthRiskMedium = 'Средний риск'
        HealthRiskHigh = 'Высокий риск'
        HealthCleanable = 'очищается {0}'
        HealthAuditOnly = 'только аудит, автоматически не удаляется'
        HealthTitle = 'Отчёт проверки состояния'
        HealthBasic = 'Шаг 1 · Базовая очистка'
        HealthDeep = 'Шаг 2 · Глубокая очистка'
        HealthAudit = 'Шаг 3 · Аудит безопасности'
        HealthBasicDesc = 'Низкий риск: пустые папки, битые правила брандмауэра / автозагрузки / ярлыки, остатки App Paths.'
        HealthDeepDesc = 'Средний риск: остатки после удаления программ, реестр вендоров, расширения браузеров, неверные PATH / переменные среды, остатки Docker / WSL.'
        HealthAuditDesc = 'Высокий риск: IFEO, исключения Defender, native-сообщения, URL-протоколы, задачи планировщика, службы, корневые сертификаты. Только аудит, автоматически не удаляется.'
        HealthCleanSelected = 'Выбрано {0} элементов этого шага — проверьте список в результатах сканирования и нажмите «Очистить выбранное…»'
        HealthNothing = 'В этом шаге нечего очищать.'
        NavSnapshots = 'Снимки'
        G_Snapshots = '[C4]'
        SnapTitle = 'Сравнение снимков и откат'
        SnapIntro = 'Сравните состояние системы до и после очистки или откатите очистку целиком.'
        SnapEmpty = 'Снимков пока нет. Они создаются при очистке.'
        SnapDiffTitle = 'Сравнение двух последних снимков'
        SnapAdded = 'добавлено {0}'
        SnapRemoved = 'пропало {0}'
        SnapKept = 'сохранено {0}'
        SnapSysChanged = 'изменений состояния системы {0}'
        SnapListTitle = 'Все снимки'
        SnapBatchTitle = 'Очистки, которые можно откатить'
        SnapBatchEmpty = 'Нет очисток для отката.'
        SnapRollback = 'Откатить всё'
        SnapDelete = 'Удалить'
        SnapRollbackAsk = 'Откатить очистку {0} целиком? Реестр / задачи / PATH будут восстановлены.'
        SnapRollbackDone = 'Откат завершён: {0} успешно, {1} с ошибкой.'
    SettingsTitle = 'Настройки'
    SettingsSub = 'WinTrash-CN v{0} · исходный проект hasoftware/WinTrash (MIT)'
    LangLabel = 'Язык интерфейса'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (окно переоткроется после применения)'
    ApplyLang = 'Применить и переоткрыть'
    AboutLabel = 'Версия и обновления'
    AboutDesc = 'Текущая версия v{0} · По умолчанию без сети; 1 запрос только с согласия, затем отключение'
    Disabled = 'Отключено'
    NavStar = '⭐ Поставить Star на GitHub'
    BtnCheckUpdate = 'Проверить обновления'
    UpdateChecking = 'Текущая v{0} · Запрос GitHub Releases (1 раз, затем сразу отключение)…'
    UpdateDownloading = 'Текущая v{0} · Загрузка пакета и проверка SHA256 (сеть отключится после)…'
    UpdateCheckingToast = 'Одноразовый запрос последней версии; сеть закроется сразу после…'
    UpdateDownloadingToast = 'Загрузка во временную папку; сеть закроется сразу после…'
    UpdCheckTitle = 'Проверка обновлений'
    UpdCheckBody = 'Только с вашего согласия WinTrash отправит ровно 1 запрос HTTPS только для чтения на api.github.com для проверки последней версии (без личных данных). Соединение закрывается сразу после запроса, программа снова полностью офлайн. Можно также не запрашивать сеть, а через «Перейти к обновлению (вручную)» открыть страницу Releases в браузере и скачать самостоятельно.'
    UpdBtnConsent = 'Разрешить проверку'
    UpdBtnOpenRel = 'Перейти к обновлению (вручную)'
    UpdBtnCancel = 'Отмена'
    UpdUpToDateTitle = 'Установлена последняя версия'
    UpdUpToDateBody = 'Текущая версия v{0}; последняя стабильная версия на GitHub — v{1}. Обновление не требуется. Соединение закрыто.'
    UpdNoRelTitle = 'Стабильный релиз не найден'
    UpdNoRelBody = 'Тег версии репозитория не распознан. Соединение закрыто; через «Перейти к обновлению (вручную)» можно открыть страницу Releases в браузере.'
    UpdBtnOk = 'Понятно'
    UpdFoundTitle = 'Доступна новая версия v{0}'
    UpdFoundBody = 'Ваша текущая версия — v{1}. Описание ниже. Загрузка лишь проверяет SHA256 и распаковывает пакет в отдельную временную папку и не перезаписывает запущенные файлы; сразу после загрузки сеть отключается.'
    UpdNoPkgHint = 'Примечание: в этом Release не найден архив WinTrash-CN-<версия>.zip (возможно, старый релиз с отдельными файлами). Скачайте вручную через «Перейти к обновлению (вручную)» (страница Releases).'
    UpdBtnDownload = 'Скачать пакет обновления'
    UpdBtnLater = 'Позже'
    UpdFailTitle = 'Не удалось проверить обновления'
    UpdFailBody = 'Запрос завершён, соединение закрыто. Возможно, GitHub недоступен в вашей сети, превышен лимит API или ещё нет стабильного релиза. Подробности: {0}'
    UpdDlFailTitle = 'Пакет обновления не готов'
    UpdDlFailBody = 'Никакие локальные файлы программы не изменены, сетевое соединение закрыто. Причина: {0}'
    UpdDlDoneTitle = 'Пакет обновления готов (SHA256 совпал)'
    UpdDlDoneBody = 'SHA256 проверен, архив распакован во временную папку. Существующие файлы не перезаписаны. Закройте программу, скопируйте 3 файла (WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1) в текущую папку программы с заменой и снова откройте её. Папка:'
    UpdBtnOpenStage = 'Открыть временную папку'
    UpdBtnOpenCurDir = 'Открыть текущую папку программы'
    UpdBtnClose = 'Закрыть'
    StarTitle = 'Поставить Star проекту на GitHub'
    StarBody = 'В браузере по умолчанию откроется https://github.com/YukoZ1227/WinTrash-CN . PowerShell сам не отправляет сетевых запросов — соединение делает только браузер. Войдите в GitHub и нажмите Star в правом верхнем углу страницы, чтобы поддержать автора.'
    StarBtnOpen = 'Открыть в браузере'
    RepoOpenedToast = 'Страница GitHub открыта в браузере по умолчанию'
    UpdErrNoZip = 'В Release нет подходящего полного zip-архива'
    UpdErrNoSha = 'Нет доступного значения SHA256'
    UpdErrHash = 'SHA256 не совпал; скачанный файл удалён'
    AboutStatusFound = 'Текущая v{0} · Найдена v{1} (нажмите Проверить, чтобы открыть снова)'
    UpdCurDirMissing = 'Не удалось найти текущую папку программы'
    ScanBusyTitle = 'Сканирование…'
    ScanBusyPrep = 'Подготовка модулей сканирования…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'Очистка…'
    CleanBusyPrep = 'Подготовка очистки…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'Очистка завершена: успешно {0}, ошибок {1} · бэкап: {2}'
    CleanDoneMsg = 'Очистка завершена: успешно {0}, ошибок {1}. Каталог бэкапа: {2} (см. cleanup.log)'
    CleanStopBtn = 'Остановить очистку'
    CleanStopping = 'Безопасная остановка…'
    CleanStoppingTitle = 'Безопасная остановка…'
    CleanStoppingLog = 'Завершаем текущий пункт и сохраняем прогресс…'
    CleanStopTitle = 'Очистка остановлена'
    CleanStopToast = 'Очистка остановлена: выполнено {0}, не обработано {1} · бэкап: {2}'
    CleanStopMsg = 'Очистка остановлена: выполнено {0}, не обработано {1}. Каталог бэкапа: {2} (см. cleanup.log). Необработанные пункты не возобновляются автоматически — повторите сканирование и проверьте их.'
    ErrorToast = 'Операция не удалась: {0}'
    ElevateNoticeTitle = 'Переключение в режим администратора'
    ElevateAsk = 'Для некоторых пунктов ({0}) нужны права администратора. Сейчас окно переключится в режим администратора (Windows запросит подтверждение).'
    ElevateFail = 'Не удалось запустить от имени администратора: {0}'
    ScanDoneToast = 'Сканирование завершено: {0} пунктов · {1:N1} с'
    NotRemovableTip = 'Только отчёт, очистить нельзя'
    IgnoredHiddenTip = 'Скрыто пунктов по списку игнорирования: {0}'
    AllCats = 'Все'
    RestoreProgress = 'Восстановление из бэкапа…'
    NavRules = 'Редактор правил'
    VendorAll = 'Все поставщики'
    RulesTitle = 'Редактор правил'
    RulesSub = 'Здесь настраиваются правила очистки «остатков китайского ПО»: выберите поставщика слева, измените условия обнаружения и пути очистки справа, затем нажмите «Сохранить правила».'
    RuleNotice = 'После правок нажмите «Сохранить правила», чтобы они вступили в силу. Сохранение пишет только файл правил и не удаляет файлы; «Проверить текущего поставщика» только проверяет.'
    RuleSave = 'Сохранить правила'
    RuleTest = 'Проверить (только просмотр)'
    RuleConvert = 'Преобразовать в v2 (объединение)'
    RuleReload = 'Перезагрузить'
    RuleFieldId = 'ID поставщика (латиница/цифры, уникальный)'
    RuleFieldDisplay = 'Отображаемое имя'
    RuleFieldPatterns = 'Как понять, что программа ещё установлена (ключевые слова через ;)'
    RuleFieldFolders = 'Папки установки (через ;)'
    RuleFieldRegKeys = 'Разделы реестра (через ;)'
    RuleColType = 'Тип'
    RuleColHive = 'Корень реестра'
    RuleColPath = 'Путь / путь задачи'
    RuleColName = 'Имя'
    RuleColSeverity = 'Важность'
    RuleColNote = 'Заметка'
    RuleNewVendor = 'Новый поставщик'
    RuleCloneVendor = 'Копировать как пользовательский'
    RuleDeleteVendor = 'Удалить поставщика'
    RuleToggleVendor = 'Включить / отключить'
    RuleAddRow = 'Добавить правило'
    RuleDelRow = 'Удалить выбранное правило'
    RuleOriginBuiltin = 'Встроенный'
    RuleOriginOverride = 'Переопределение'
    RuleOriginCustom = 'Пользовательский'
    RuleOriginLegacy = 'Старый (только чтение)'
    RuleStateDisabled = 'Отключён'
    RuleSaved = 'Правила сохранены: {0} ({1} байт)'
    RuleSaveFail = 'Ошибка сохранения: {0}'
    RuleConverted = 'Преобразовано в режим объединения v2 (не сохранено, нажмите Сохранить)'
    RuleLegacyReadonly = 'Это файл правил старого формата (только чтение). Сначала нажмите «Преобразовать в v2 (объединение)», после этого можно редактировать.'
    RuleVendorNeedId = 'Сначала укажите ID поставщика'
    RuleDeleteAsk = 'Удалить поставщика «{0}»? Изменение вступит в силу после сохранения.'
    RuleDeleteBuiltinAsk = '«{0}» — встроенный поставщик: его нельзя удалить, можно только отключить. Отключить и сохранить?'
    RuleCopySuffix = 'копия'
    RuleTestPresent = 'Тест: {0} обнаружен (считается установленным, обычная проверка его пропустит; ниже текущий результат по каждому правилу)'
    RuleTestAbsent = 'Тест: {0} отсутствует, совпадений {1} / {2} правил (только чтение, ничего не удаляется):'
    RuleTestNoHit = 'Тест: {0} отсутствует, совпадений нет'
    RuleTestNoVendor = 'Сначала выберите поставщика слева'
    RuleTestHint = 'Нажмите «Проверить (только просмотр)», чтобы увидеть, какие остатки найдёт этот поставщик (ничего не удаляется).'
    RuleTestHitMark = 'Совпадение'
    RuleTestMissMark = 'Нет'
    RuleTestNoRules = 'У этого поставщика ещё нет правил. Нажмите «Добавить правило» и повторите проверку.'
    RuleRestoreVendor = 'Восстановить поставщика'
    RuleRestored = '«{0}» восстановлен к исходным правилам (не сохранено, нажмите «Сохранить правила»)'
    RuleRestoreRemoveAsk = '«{0}» — новый поставщик, исходных правил для восстановления нет. Удалить его?'
    RuleRestoreRemoved = 'Новый поставщик «{0}» удалён'
    RuleReloadAsk = 'Есть несохранённые изменения. Перезагрузка отбросит их все (включая новых поставщиков). Перезагрузить?'
    RuleRowNeedSelect = 'Сначала выберите строку правила в таблице ниже, затем удаляйте'
    RuleCloned = 'Скопировано в редактируемое пользовательское правило (не сохранено; после правок нажмите «Сохранить правила»)'
    RuleBuiltinLocked = 'Это встроенное правило — только просмотр. Чтобы изменить, нажмите «Копировать как пользовательское»; если испортили — «Восстановить поставщика».'
    HealthAuditBtn = 'Запустить проверку безопасности'
    AuditIdle = 'Нажмите «Запустить проверку безопасности», чтобы проверить автозапуск (Run/RunOnce, папки автозагрузки, службы, задачи планировщика). Только чтение, без сети, результаты не записываются в сканирование.'
    AuditRunning = 'Выполняется проверка безопасности (только чтение, бюджет подписи до 4 с)...'
    BackupGovSummary = 'Резервных копий: {0}, архивов: {1} · всего {2} MB (архивы {3} MB)'
    BackupPolicy = 'Политика хранения: последние {0} копий и не старше {1} дней (достаточно одного условия; правьте BackupKeep / BackupDays в wintrash.gui.json)'
    BackupSuggested = 'Рекомендуется очистить'
    BackupRetained = 'Хранить'
    BackupBtnArchiveOld = 'Сжать старые копии'
    BackupBtnDeleteOld = 'Удалить старые копии'
    BackupBtnMigrate = 'Экспортировать пакет переноса'
    BackupBtnArchiveOne = 'Архивировать в zip'
    BackupBtnDeleteOne = 'Удалить'
    BackupIncludeBackups = 'Включить резервные копии'
    BackupNoSuggested = 'Нет копий, рекомендованных к очистке'
    BackupArchiveOldAsk = 'Архивировать {0} рекомендованных копий в zip: {1}. Исходные папки удаляются только после совпадения числа записей. Продолжить?'
    BackupDeleteOldAsk = 'Удалить {0} рекомендованных копий ({1} MB) в корзину. Продолжить?'
    BackupArchiveAsk = 'Архивировать копию {0} в {1}? Исходная папка удаляется после совпадения числа записей zip.'
    BackupArchiveBigAsk = 'В этой копии {0} файлов / {1} MB (более 2 ГБ или 5000 файлов), архивация может занять время. Продолжить?'
    BackupArchiveDone = 'Архив создан: {0} ({1} файлов, записей zip: {2})'
    BackupArchiveFail = 'Ошибка архивации (исходная копия сохранена): {0}'
    BackupDeleteAsk = 'Удалить резервную копию {0} ({1} MB)? Она будет перемещена в корзину.'
    BackupDeleteZipAsk = 'Удалить архив {0} ({1} MB)? Он будет перемещён в корзину.'
    BackupDeleteDone = 'Удалено: {0}'
    BackupDeleteFail = 'Ошибка удаления: {0}'
    BackupMigrateAsk = 'Экспортировать пакет переноса в {0}? (только экспорт, без импорта)'
    BackupMigrateDone = 'Пакет переноса экспортирован: {0} ({1} файлов)'
    BackupMigrateFail = 'Ошибка экспорта: {0}'
    BackupBusyTitle = 'Обработка резервных копий...'
    BackupCleanTitle = 'Управление копиями'
    BackupZipSection = 'Архивы zip (перед откатом распакуйте вручную)'
    NavSpace = 'Анализ диска'
    SpaceTitle = 'Анализ диска C:'
    SpaceIntro = 'Посмотрите, что занимает место на диске C:. Проверка запускается только по кнопке «Начать анализ»; ничего не удаляется автоматически.'
    SpaceRunBtn = '↻ Начать анализ'
    SpaceRunBtnAgain = '↻ Пересчитать'
    SpaceCleanBtn = 'Убрать выбранные старые файлы'
    SpaceChkHint = 'Щёлкните карточку выше, чтобы выбрать место уборки; убираются только файлы, не менявшиеся более 24 часов.'
    SpaceIdle = 'Ещё не проверяли. Нажмите «Начать анализ», чтобы увидеть, что занимает место; на этом шаге ничего не удаляется.'
    SpaceBusy = 'Проверяем, что занимает место на диске C:...'
    SpaceSummary = 'Проверено {0} мест, всего около {1:N1} МБ; из них {2:N1} МБ ({3} файлов старше {4} ч) можно выбрать для уборки. Заняло {5:N1} с.'
    SpaceCatTitle = 'Где занято место'
    SpaceTopTitle = '20 самых крупных файлов'
    SpaceTopEmpty = 'Крупных файлов не найдено.'
    SpaceTruncated = 'Чтобы не заставлять вас ждать, подсчёт остановлен раньше; ниже найденная часть результатов.'
    SpaceCleanableTag = 'Можно убрать'
    SpaceReadOnlyTag = 'Только размер'
    SpaceHintTag = 'Только подсказка'
    SpaceCleanAsk = 'Убрать эти старые файлы (старше 24 часов)? Перед удалением будет ещё подтверждение, файлы попадут в корзину и их можно восстановить.'
    SpaceCleanSelectOne = 'Щёлкните хотя бы одно место для уборки.'
    SpaceSelectAllBtn = 'Выбрать всё для уборки'
    SpaceSelectNoneBtn = 'Снять выбор'
    SpaceNoOldFiles = 'Нет старых файлов для уборки'
    SpaceImpactEmpty = 'Нажмите «Начать анализ» выше, затем щёлкните карточку, чтобы выбрать место уборки; здесь появится предпросмотр.'
    SpaceImpactNone = 'Пока ничего не выбрано. Щёлкните карточку выше, чтобы выбрать место уборки; здесь появится число старых файлов к уборке.'
    SpaceImpactRecycle = 'В корзину'
    SpaceImpactHint = 'Убираются только файлы старше 24 часов; используемые файлы пропускаются, перед уборкой будет ещё одно подтверждение.'
    SpaceCleanNothing = 'В выбранных пунктах нет файлов старше 24 часов.'
    SpaceCleanToast = 'Найдено {0} файлов (около {1:N1} МБ); проверьте их на следующем шаге.'
    SpaceDisclaimer = 'Выбирать можно только старые файлы (старше 24 часов) в «Временные файлы моих программ» / «Временные файлы Windows» / «Записи о сбоях программ». Нет удаления всё сразу: сначала подтверждение, затем корзина.'
    AppxBtn = 'Аудит сирот Appx'
    AppxTitle = 'Осиротевшие каталоги UWP / Appx (только чтение)'
    AppxRunning = 'Перечисление пакетов Appx и сирот...'
    AppxOpenDir = 'Открыть папку'
    AppxNone = 'Сторонних пакетов и сирот не найдено.'
    AppxOrphanTitle = 'Осиротевшие каталоги пакетов (только просмотр)'
    AppxDisclaimer = 'Строго только чтение: ничего не удаляется; .vhdx — только подсказка (возможно, данные WSL).'
    HealthAssocBtn = 'Шрифты и ассоциации'
    AssocTitle = 'Шрифты и ассоциации файлов (только чтение)'
    AssocSummary = 'Найдено {0} подсказок за {1:N1} с; только для ручной проверки.'
    AssocDisclaimer = 'Строго только чтение: UserChoice не изменяется, ничего не удаляется.'
    AssocRunning = 'Проверка шрифтов и ассоциаций...'
    AssocNone = 'Не найдено битых регистраций шрифтов или ассоциаций.'
    AssocTruncated = 'Показаны неполные результаты (достигнут предел или время).'
}
$script:GuiCats['ru'] = @{
    'Path' = 'Записи PATH'
    'EnvVars' = 'Переменные среды'
    'Folders' = 'Остаточные папки'
    'Services' = 'Системные службы'
    'Startup' = 'Элементы автозагрузки'
    'Tasks' = 'Задачи планировщика'
    'Uninstall' = 'Остатки после удаления'
    'AppPaths' = 'App Paths'
    'Shortcuts' = 'Ярлыки'
    'Firewall' = 'Правила брандмауэра'
    'Defender' = 'Исключения Defender'
    'Certs' = 'Сертификаты'
    'IFEO' = 'Подмена образов (IFEO)'
    'NativeMsg' = 'Нативные сообщения'
    'Protocols' = 'URL-протоколы'
    'VendorReg' = 'Реестр вендоров'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = 'Расширения браузеров'
    'ShellExt' = 'Расширения оболочки'
    'NetConfig' = 'Прокси-остатки'
    'CnVendor' = 'Программы китайских поставщиков'
    'DevTrash' = 'Кэши инструментов разработки'
}

$script:GuiScanRunspaceScript = @'
param($ScriptPath, $Queue, $AdminSupplement)
try {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $Queue.Enqueue(@{ Type = 'progress'; Text = 'init' })
    . $ScriptPath
    $mods = @($scanModules)
    if ($AdminSupplement) { $mods = @($mods | Where-Object { $_.AdminExtra }) }
    $i = 0
    foreach ($m in $mods) {
        $i++
        $Queue.Enqueue(@{ Type = 'progress'; Index = $i; Total = $mods.Count; Name = [string]$m.Name; Elapsed = [double]$sw.Elapsed.TotalSeconds })
        try { & $m.Fn } catch { }
    }
    $sw.Stop()
    $list = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in @($script:findings)) {
        $list.Add(@{
            Category = [string]$f.Category
            Severity = [string]$f.Severity
            Name = [string]$f.Name
            Target = [string]$f.Target
            Detail = [string]$f.Detail
            SizeMB = [double]$f.SizeMB
            RemoveKind = [string]$f.RemoveKind
            RemoveData = $f.RemoveData
            Source = [string]$f.Source
            Vendor = [string]$f.Vendor
        })
    }
    if (-not $AdminSupplement) {
        try { Save-ScanHistoryAndDiff -Silent } catch { }
    }
    $Queue.Enqueue(@{ Type = 'scan-done'; Findings = @($list.ToArray()); Seconds = [double]$sw.Elapsed.TotalSeconds })
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiCleanRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $FindingsJson, $RestorePoint, $CancelToken)
try {
    . $ScriptPath
    $items = @()
    if ($FindingsJson) {
        # PS 5.1 的 ConvertFrom-Json 解析顶层 JSON 数组时会返回单个 Object[]，
        # 必须用 ForEach-Object 展开管道，否则整批项会被当成 1 个 finding 送进清理引擎
        try { $items = @(ConvertFrom-Json -InputObject $FindingsJson | ForEach-Object { $_ }) } catch { $items = @() }
    }
    $tbl = Get-LangTable -Code $Lang
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    Remove-SelectedFindings -Selected $items -L $tbl -Progress $Progress -RestorePoint:([bool]$RestorePoint) -CancelToken $CancelToken
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiRestoreRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $Dir)
try {
    . $ScriptPath
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    Invoke-GuiRestoreBackup -Dir $Dir -Progress $Progress
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiSnapshotRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $Dir)
try {
    . $ScriptPath
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    $r = Invoke-BatchRollback -Dir $Dir -Progress $Progress
    $Queue.Enqueue(@{ Type = 'rollback-done'; Ok = [int]$r.Ok; Fail = [int]$r.Fail })
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

# [M2] 启动项安全审计后台 runspace（只读，不联网）
$script:GuiAuditRunspaceScript = @'
param($ScriptPath, $Lang, $Queue)
try {
    . $ScriptPath
    $r = Invoke-StartupAudit -BudgetSeconds 4.0
    $list = New-Object 'System.Collections.Generic.List[object]'
    foreach ($e in @($r.Results)) {
        $tags = New-Object 'System.Collections.Generic.List[object]'
        foreach ($tg in @($e.Tags)) {
            [void]$tags.Add(@{ Id = [string]$tg.Id; Detail = [string]$tg.Detail })
        }
        [void]$list.Add(@{
            Source = [string]$e.Source; Name = [string]$e.Name; Command = [string]$e.Command
            Executable = [string]$e.Executable; Tags = @($tags.ToArray())
        })
    }
    $Queue.Enqueue(@{
        Type = 'audit-done'; Total = [int]$r.Total; Tagged = [int]$r.Tagged; Elapsed = [double]$r.Elapsed
        Checked = [int]$r.SignatureChecked; Unchecked = [int]$r.SignatureUnchecked
        Results = @($list.ToArray())
    })
} catch {
    $Queue.Enqueue(@{ Type = 'audit-error'; Message = [string]$_.Exception.Message })
}
'@

# [M8] 备份治理后台 runspace：归档（先校验 zip 条目再删原目录）/ 删除（回收站）/ 迁移包
$script:GuiBackupRunspaceScript = @'
param($ScriptPath, $Root, $Queue, $Action, $PayloadJson)
try {
    . $ScriptPath
    $Progress = { param($ev) $Queue.Enqueue($ev) }
    $payload = $null
    try { $payload = ConvertFrom-Json -InputObject $PayloadJson } catch { $payload = $null }
    if ($Action -eq 'archive') {
        $dirs = @()
        if ($null -ne $payload -and $null -ne $payload.Dirs) { $dirs = @($payload.Dirs) }
        $ok = 0; $fail = 0; $last = ''; $files = 0; $entries = 0; $err = ''
        $okNames = New-Object 'System.Collections.Generic.List[string]'
        $lastName = ''
        foreach ($d in $dirs) {
            $r = Invoke-BackupArchive -BatchDir ([string]$d) -Progress $Progress
            if ([bool]$r.Ok) {
                $ok++
                $last = [string]$r.ZipPath
                $lastName = [string]$r.Name
                $files = [int]$r.Files
                $entries = [int]$r.Entries
                [void]$okNames.Add($lastName)
            } else {
                $fail++
                $err = [string]$r.Error
                if (-not $lastName) { $lastName = [string]$r.Name }
            }
        }
        if ($okNames.Count -gt 0) { $lastName = ($okNames.ToArray() -join ', ') }
        $Queue.Enqueue(@{
            Type = 'backup-op-done'; Action = 'archive'; Ok = $ok; Fail = $fail; Path = $last
            Name = $lastName; Files = $files; Entries = $entries; Error = $err
        })
    } elseif ($Action -eq 'delete') {
        $kind = 'batch'; $paths = @()
        if ($null -ne $payload) {
            if ($null -ne $payload.Kind) { $kind = [string]$payload.Kind }
            if ($null -ne $payload.Paths) { $paths = @($payload.Paths) }
        }
        $ok = 0; $fail = 0; $bytes = 0.0; $err = ''
        $okNames = New-Object 'System.Collections.Generic.List[string]'
        $lastName = ''
        foreach ($p in $paths) {
            $r = $null
            if ($kind -eq 'zip') { $r = Remove-BackupZip -Path ([string]$p) } else { $r = Remove-BackupBatch -Dir ([string]$p) }
            if ([bool]$r.Ok) {
                $ok++; $bytes += [double]$r.Bytes; $lastName = [string]$r.Name
                [void]$okNames.Add($lastName)
            } else {
                $fail++; $err = [string]$r.Error
                if (-not $lastName) { $lastName = [string]$r.Name }
            }
        }
        if ($okNames.Count -gt 0) { $lastName = ($okNames.ToArray() -join ', ') }
        $Queue.Enqueue(@{
            Type = 'backup-op-done'; Action = 'delete'; Ok = $ok; Fail = $fail; Path = $kind
            Name = $lastName; Bytes = $bytes; Files = 0; Entries = 0; Error = $err
        })
    } elseif ($Action -eq 'migrate') {
        $dest = ''; $include = $false
        if ($null -ne $payload) {
            if ($null -ne $payload.Dest) { $dest = [string]$payload.Dest }
            if ($null -ne $payload.IncludeBackups) { $include = [bool]$payload.IncludeBackups }
        }
        $r = $null
        if ($include) { $r = New-MigrationPackage -Root $Root -Dest $dest -IncludeBackups -Progress $Progress }
        else { $r = New-MigrationPackage -Root $Root -Dest $dest -Progress $Progress }
        $code = 0
        if ([bool]$r.Ok) { $code = 1 }
        $Queue.Enqueue(@{
            Type = 'backup-op-done'; Action = 'migrate'; Ok = $code; Fail = (1 - $code); Path = [string]$r.Path
            Name = (Split-Path -Leaf ([string]$r.Path)); Files = [int]$r.Files; Entries = 0; Error = [string]$r.Error
        })
    }
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

# [M1] 空间分析后台 runspace（只读统计，10 秒预算，独立于默认扫描）
$script:GuiSpaceRunspaceScript = @'
param($ScriptPath, $Lang, $Queue)
try {
    . $ScriptPath
    $L = Get-LangTable -Code $Lang
    $a = Get-SpaceAnalysis -BudgetSeconds 10.0 -TopN 20 -L $L
    $cats = New-Object 'System.Collections.Generic.List[object]'
    foreach ($c in @($a.Categories)) {
        [void]$cats.Add(@{
            Id = [string]$c.Id; Label = [string]$c.Label; Path = [string]$c.Path
            Cleanable = [bool]$c.Cleanable; HintOnly = [bool]$c.HintOnly
            Files = [int]$c.Files; SizeMB = [double]$c.SizeMB
            OldFiles = [int]$c.OldFiles; OldSizeMB = [double]$c.OldSizeMB
            Truncated = [bool]$c.Truncated
        })
    }
    $top = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in @($a.TopFiles)) {
        [void]$top.Add(@{
            Path = [string]$f.Path; SizeMB = [double]$f.SizeMB
            Category = [string]$f.Category; Cleanable = [bool]$f.Cleanable
        })
    }
    $Queue.Enqueue(@{
        Type = 'space-done'; Categories = @($cats.ToArray()); TopFiles = @($top.ToArray())
        TotalSizeMB = [double]$a.TotalSizeMB; CleanableSizeMB = [double]$a.CleanableSizeMB
        CleanableFiles = [int]$a.CleanableFiles; CleanHours = [int]$a.CleanHours
        Elapsed = [double]$a.Elapsed; Truncated = [bool]$a.Truncated
    })
} catch {
    $Queue.Enqueue(@{ Type = 'space-error'; Message = [string]$_.Exception.Message })
}
'@

# [M3] Appx 孤儿目录审计后台 runspace（只读，不删除）
$script:GuiAppxRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    . $ScriptPath
    $r = Get-AppxPackages -AllUsers
    $pkgs = New-Object 'System.Collections.Generic.List[object]'
    foreach ($p in @($r.Packages)) {
        [void]$pkgs.Add(@{
            Name = [string]$p.Name; PackageFullName = [string]$p.PackageFullName
            PackageFamilyName = [string]$p.PackageFamilyName; Publisher = [string]$p.Publisher
            InstallLocation = [string]$p.InstallLocation; Installed = [bool]$p.Installed
            HasVhdx = [bool]$p.HasVhdx; VhdxPaths = @($p.VhdxPaths)
        })
    }
    $orph = New-Object 'System.Collections.Generic.List[object]'
    foreach ($o in @($r.OrphanDirs)) {
        [void]$orph.Add(@{ Name = [string]$o.Name; Path = [string]$o.Path; HasVhdx = [bool]$o.HasVhdx })
    }
    $Queue.Enqueue(@{
        Type = 'appx-done'; Admin = [bool]$r.Admin; Scope = [string]$r.Scope
        Degraded = [bool]$r.Degraded; DegradeReason = [string]$r.DegradeReason
        Total = [int]$r.Total; ThirdParty = [int]$r.ThirdParty; Whitelisted = [int]$r.Whitelisted
        Orphans = [int]$r.Orphans; Packages = @($pkgs.ToArray()); OrphanDirs = @($orph.ToArray())
        Errors = @($r.Errors); Elapsed = [double]$r.Elapsed
    })
} catch {
    $Queue.Enqueue(@{ Type = 'appx-error'; Message = [string]$_.Exception.Message })
}
'@

# [M5] 字体 / 文件关联只读审计后台 runspace（只读，不改写 UserChoice）
$script:GuiAssocRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    . $ScriptPath
    $r = Get-AssocAudit
    $items = New-Object 'System.Collections.Generic.List[object]'
    $perKind = @{}
    foreach ($e in @($r.Entries)) {
        $k = [string]$e.Kind
        if (-not $perKind.ContainsKey($k)) { $perKind[$k] = 0 }
        if ([int]$perKind[$k] -ge 12) { continue }
        $perKind[$k] = [int]$perKind[$k] + 1
        [void]$items.Add(@{ Kind = [string]$e.Kind; Title = [string]$e.Title; Target = [string]$e.Target; Detail = [string]$e.Detail })
    }
    $Queue.Enqueue(@{
        Type = 'assoc-done'; Count = [int]$r.Count; Truncated = [bool]$r.Truncated
        Elapsed = [double]$r.Elapsed; Entries = @($items.ToArray())
        Scanned = $r.Scanned
    })
} catch {
    $Queue.Enqueue(@{ Type = 'assoc-error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiUpdateCheckRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    . $ScriptPath
    $r = Get-WtLatestReleaseInfo -TimeoutSec 8
    $Queue.Enqueue(@{ Type = 'update-check-done'; Ok = [bool]$r.Ok; Release = $r.Release; Error = [string]$r.Error })
} catch {
    $Queue.Enqueue(@{ Type = 'update-check-done'; Ok = $false; Release = $null; Error = [string]$_.Exception.Message })
}
'@

$script:GuiUpdateDownloadRunspaceScript = @'
param($ScriptPath, $Queue, $ReleaseInfo, $DestBase)
try {
    . $ScriptPath
    $r = Save-WtReleaseZipUpdate -Release $ReleaseInfo -DestBase $DestBase -TimeoutSec 90
    $Queue.Enqueue(@{ Type = 'update-dl-done'; Ok = [bool]$r.Ok; Code = [string]$r.Code; Dir = [string]$r.Dir; ZipName = [string]$r.ZipName; Error = [string]$r.Error })
} catch {
    $Queue.Enqueue(@{ Type = 'update-dl-done'; Ok = $false; Code = 'Error'; Dir = ''; ZipName = ''; Error = [string]$_.Exception.Message })
}
'@

$script:GuiXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinTrash-CN" Width="1340" Height="820" MinWidth="1140" MinHeight="680"
        Background="#F3F5F7" WindowStartupLocation="CenterScreen"
        FontFamily="Segoe UI, Microsoft YaHei UI" FontSize="13"
        UseLayoutRounding="True" SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Background" Value="#F8FAFB"/>
      <Setter Property="Foreground" Value="#69727D"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="8,0,8,0"/>
      <Setter Property="BorderBrush" Value="#E3E7EC"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridColumnHeader">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="DataGridCell">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#2A3138"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridCell">
            <Border Background="{TemplateBinding Background}" Padding="0">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="DataGridRow">
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="#F0F3F5"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#F6F9FA"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="RuleGridRowStyle" TargetType="DataGridRow">
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="#F0F3F5"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#EEF7F8"/>
        </Trigger>
        <Trigger Property="IsSelected" Value="True">
          <Setter Property="Background" Value="#BFE6E9"/>
          <Setter Property="Foreground" Value="#08464C"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="BtnStyle" TargetType="Button">
      <Setter Property="Height" Value="30"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="Foreground" Value="#2A3138"/>
      <Setter Property="BorderBrush" Value="#D6DDE5"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="BorderBrush" Value="#9CCDD0"/>
        </Trigger>
        <Trigger Property="IsEnabled" Value="False">
          <Setter Property="Opacity" Value="0.45"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="BtnSmallStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Height" Value="28"/>
      <Setter Property="Padding" Value="10,0"/>
      <Setter Property="FontSize" Value="12"/>
    </Style>
    <Style x:Key="BtnPrimaryStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Background" Value="#0D7A82"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="#0D7A82"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="NavBtnStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Height" Value="38"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Foreground" Value="#4B5763"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Left" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="InputBoxStyle" TargetType="TextBox">
      <Setter Property="Height" Value="30"/>
      <Setter Property="Padding" Value="10,0"/>
      <Setter Property="BorderBrush" Value="#D6DDE5"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="Foreground" Value="#2A3138"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PillBtnStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Height" Value="26"/>
      <Setter Property="Padding" Value="10,0"/>
      <Setter Property="FontSize" Value="11.5"/>
    </Style>
    <Style x:Key="GridStyle" TargetType="DataGrid">
      <Setter Property="AutoGenerateColumns" Value="False"/>
      <Setter Property="IsReadOnly" Value="False"/>
      <Setter Property="HeadersVisibility" Value="Column"/>
      <Setter Property="GridLinesVisibility" Value="Horizontal"/>
      <Setter Property="HorizontalGridLinesBrush" Value="#EEF1F4"/>
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="RowBackground" Value="#FFFFFF"/>
      <Setter Property="AlternatingRowBackground" Value="#FFFFFF"/>
      <Setter Property="SelectionUnit" Value="FullRow"/>
      <Setter Property="SelectionMode" Value="Extended"/>
      <Setter Property="CanUserAddRows" Value="False"/>
      <Setter Property="CanUserDeleteRows" Value="False"/>
      <Setter Property="CanUserReorderColumns" Value="False"/>
      <Setter Property="CanUserResizeRows" Value="False"/>
      <Setter Property="CanUserResizeColumns" Value="False"/>
      <Setter Property="CanUserSortColumns" Value="False"/>
      <Setter Property="RowHeaderWidth" Value="0"/>
      <Setter Property="ColumnHeaderHeight" Value="34"/>
      <Setter Property="RowHeight" Value="38"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="EnableRowVirtualization" Value="True"/>
      <Setter Property="VirtualizingPanel.IsVirtualizing" Value="True"/>
      <Setter Property="ScrollViewer.HorizontalScrollBarVisibility" Value="Auto"/>
      <Setter Property="ScrollViewer.CanContentScroll" Value="True"/>
      <Setter Property="Padding" Value="0"/>
    </Style>
    <Style x:Key="BarStyle" TargetType="ProgressBar">
      <Setter Property="Height" Value="7"/>
      <Setter Property="Background" Value="#E8EDF1"/>
      <Setter Property="Foreground" Value="#0D7A82"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Grid>
              <Border x:Name="PART_Track" Background="{TemplateBinding Background}" CornerRadius="4"/>
              <Border x:Name="PART_Indicator" Background="{TemplateBinding Foreground}" CornerRadius="4" HorizontalAlignment="Left"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid x:Name="Root">
    <Grid.RowDefinitions>
      <RowDefinition Height="42"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
    </Grid.RowDefinitions>
    <Border Grid.Row="0" Background="#FBFCFD" BorderBrush="#E3E7EC" BorderThickness="0,0,0,1">
      <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="14,0,0,0">
        <Border Width="22" Height="22" CornerRadius="6" Background="#0D7A82">
          <TextBlock Text="W" Foreground="White" FontWeight="Bold" FontSize="12" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <TextBlock Text="WinTrash-CN" FontWeight="SemiBold" FontSize="13" Margin="8,0,0,0" VerticalAlignment="Center"/>
        <Border Background="#E9EDF1" CornerRadius="9" Padding="7,2" Margin="8,0,0,0" VerticalAlignment="Center">
          <TextBlock x:Name="TxtVersion" Text="v1.7.0" FontSize="11" Foreground="#69727D"/>
        </Border>
        <TextBlock x:Name="TxtSubtitle" Text="" Foreground="#69727D" FontSize="12" Margin="8,0,0,0" VerticalAlignment="Center"/>
      </StackPanel>
    </Border>
    <Border x:Name="AdminBanner" Grid.Row="1" Background="#FDF1DF" BorderBrush="#F1DFC0" BorderThickness="0,0,0,1" Padding="16,7">
      <DockPanel LastChildFill="True">
        <Button x:Name="BtnElevate" DockPanel.Dock="Right" Style="{StaticResource BtnSmallStyle}" BorderBrush="#E2C28C" Foreground="#7A4A08" Background="#FFFFFF" Padding="10,4"/>
        <TextBlock x:Name="TxtAdminBanner" VerticalAlignment="Center" Foreground="#7A4A08" FontSize="12.5" TextTrimming="CharacterEllipsis"/>
      </DockPanel>
    </Border>
    <Grid Grid.Row="2">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="196"/>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition x:Name="ImpactCol" Width="318"/>
      </Grid.ColumnDefinitions>
      <Border Grid.Column="0" Background="#EEF1F4" BorderBrush="#E3E7EC" BorderThickness="0,0,1,0">
        <DockPanel LastChildFill="True">
          <StackPanel DockPanel.Dock="Bottom" Margin="8,4,8,10">
            <Button x:Name="BtnStarRepo" Style="{StaticResource BtnStyle}" Padding="8,6" Margin="0,0,0,8" Cursor="Hand"/>
            <TextBlock x:Name="TxtSideFoot" Foreground="#69727D" FontSize="11" Margin="4,0,2,0" TextWrapping="Wrap"/>
          </StackPanel>
          <StackPanel Margin="8,12,8,8">
            <Button x:Name="NavScan" Tag="scan" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavTasks" Tag="tasks" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavHealth" Tag="health" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavBackup" Tag="backup" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavIgnore" Tag="ignore" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavRules" Tag="rules" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSpace" Tag="space" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavExport" Tag="export" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSchedule" Tag="schedule" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSnapshots" Tag="snapshots" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSettings" Tag="settings" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
          </StackPanel>
        </DockPanel>
      </Border>
      <Grid Grid.Column="1">
        <Grid x:Name="ViewScan">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Grid Grid.Row="0" Margin="18,16,18,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel>
              <TextBlock x:Name="TxtScanTitle" FontSize="19" FontWeight="SemiBold"/>
              <TextBlock x:Name="TxtScanStats" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            </StackPanel>
            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Top">
              <Button x:Name="BtnRescan" Style="{StaticResource BtnStyle}" Margin="0,0,8,0"/>
              <Button x:Name="BtnQuickHtml" Style="{StaticResource BtnStyle}"/>
            </StackPanel>
          </Grid>
          <WrapPanel x:Name="CatChips" Grid.Row="1" Margin="18,0,18,4"/>
          <Grid Grid.Row="2" Margin="18,0,18,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Grid Grid.Column="0">
              <TextBox x:Name="TxtSearch" Style="{StaticResource InputBoxStyle}"/>
              <TextBlock x:Name="SearchHint" Foreground="#9AA4AE" Margin="11,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False" FontSize="12.5"/>
            </Grid>
            <ComboBox x:Name="CmbVendor" Grid.Column="1" Width="132" Height="30" Margin="8,0,0,0" FontSize="12.5" VerticalContentAlignment="Center"/>
            <ComboBox x:Name="CmbSev" Grid.Column="2" Width="112" Height="30" Margin="8,0,0,0" FontSize="12.5" VerticalContentAlignment="Center"/>
            <Button x:Name="BtnSelectAll" Grid.Column="3" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnSelectNone" Grid.Column="4" Style="{StaticResource BtnSmallStyle}" Margin="6,0,0,0"/>
          </Grid>
          <Border Grid.Row="3" Margin="18,0,18,0" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9">
            <DataGrid x:Name="ResultsGrid" Style="{StaticResource GridStyle}" AutoGenerateColumns="False" CanUserAddRows="False" IsReadOnly="False"/>
          </Border>
          <Grid Grid.Row="4" Margin="18,10,18,12">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <TextBlock x:Name="TxtSelStatus" FontWeight="SemiBold" FontSize="13" VerticalAlignment="Center"/>
              <TextBlock x:Name="TxtReadOnlyHint" Foreground="#69727D" FontSize="12" Margin="12,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <Button x:Name="BtnClean" Grid.Column="1" Style="{StaticResource BtnPrimaryStyle}"/>
          </Grid>
        </Grid>
        <Grid x:Name="ViewBackup" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtBackupTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtBackupSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
          </StackPanel>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="BackupList"/>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewIgnore" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Grid Margin="18,16,18,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel>
              <TextBlock x:Name="TxtIgnoreTitle" FontSize="19" FontWeight="SemiBold"/>
              <TextBlock x:Name="TxtIgnoreSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            </StackPanel>
            <Button x:Name="BtnIgnoreClear" Grid.Column="1" Style="{StaticResource BtnSmallStyle}" VerticalAlignment="Center"/>
          </Grid>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="IgnoreList"/>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewRules" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtRulesTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtRulesSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="820" HorizontalAlignment="Left"/>
            <TextBlock x:Name="TxtRuleNotice" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="820" HorizontalAlignment="Left"/>
            <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
              <Button x:Name="BtnRuleSave" Style="{StaticResource BtnPrimaryStyle}"/>
              <Button x:Name="BtnRuleTest" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
              <Button x:Name="BtnRuleConvert" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
              <Button x:Name="BtnRuleReload" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
            </StackPanel>
          </StackPanel>
          <Grid Grid.Row="1" Margin="18,0,18,14">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="212"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="6" Margin="0,0,12,0">
              <ListBox x:Name="RuleVendorList" BorderThickness="0" Background="Transparent" FontSize="12.5"/>
            </Border>
            <Grid Grid.Column="1">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
              </Grid.RowDefinitions>
              <Border Grid.Row="0" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="14,12">
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="220"/>
                    <ColumnDefinition Width="*"/>
                  </Grid.ColumnDefinitions>
                  <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                  </Grid.RowDefinitions>
                  <TextBlock x:Name="TxtRuleFieldId" Grid.Row="0" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleVendorId" Grid.Row="0" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldDisplay" Grid.Row="1" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleDisplay" Grid.Row="1" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldPatterns" Grid.Row="2" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRulePatterns" Grid.Row="2" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldFolders" Grid.Row="3" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleFolders" Grid.Row="3" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldRegKeys" Grid.Row="4" Margin="0,0,10,0" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleRegKeys" Grid.Row="4" Grid.Column="1" Style="{StaticResource InputBoxStyle}"/>
                </Grid>
              </Border>
              <WrapPanel Grid.Row="1" Orientation="Horizontal" Margin="0,10,0,0">
                <Button x:Name="BtnRuleNewVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleCloneVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleDeleteVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleToggleVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleRestore" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleAddRow" Style="{StaticResource BtnSmallStyle}" Margin="12,0,6,6"/>
                <Button x:Name="BtnRuleDelRow" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
              </WrapPanel>
              <Border Grid.Row="2" Background="#F5F9FA" BorderBrush="#DCEEEE" BorderThickness="1" CornerRadius="8" Padding="12,9" Margin="0,0,0,8" MinHeight="36">
                <TextBlock x:Name="TxtRuleTestOut" FontSize="12" Foreground="#3F4A55" TextWrapping="Wrap" FontFamily="Consolas, Microsoft YaHei UI"/>
              </Border>
              <Border Grid.Row="3" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9">
                <DataGrid x:Name="RuleGrid" Style="{StaticResource GridStyle}" RowStyle="{StaticResource RuleGridRowStyle}" AutoGenerateColumns="False" CanUserAddRows="False" IsReadOnly="False"/>
              </Border>
            </Grid>
          </Grid>
        </Grid>
        <Grid x:Name="ViewSpace" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtSpaceTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtSpaceIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
            <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
              <Button x:Name="BtnSpaceRun" Style="{StaticResource BtnPrimaryStyle}"/>
              <Button x:Name="BtnSpaceClean" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
              <Button x:Name="BtnSpaceSelectAll" Style="{StaticResource BtnSmallStyle}" Margin="16,0,0,0" VerticalAlignment="Center"/>
              <Button x:Name="BtnSpaceSelectNone" Style="{StaticResource BtnSmallStyle}" Margin="6,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <TextBlock x:Name="TxtSpaceChkHint" Foreground="#69727D" FontSize="12" Margin="0,8,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
          </StackPanel>
          <TextBlock x:Name="TxtSpaceSummary" Grid.Row="1" Foreground="#0A5D63" FontSize="12.5" Margin="18,0,18,8" TextWrapping="Wrap"/>
          <ScrollViewer Grid.Row="2" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel>
              <TextBlock x:Name="TxtSpaceCatTitle" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,6"/>
              <StackPanel x:Name="SpaceCatList"/>
              <TextBlock x:Name="TxtSpaceTopTitle" FontSize="14" FontWeight="SemiBold" Margin="0,14,0,6"/>
              <StackPanel x:Name="SpaceTopList"/>
              <TextBlock x:Name="TxtSpaceDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,12,0,0" TextWrapping="Wrap"/>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewExport" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtExportTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtExportSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            <TextBlock x:Name="TxtExportInfo" Foreground="#0A5D63" FontSize="12" Margin="0,6,0,0"/>
          </StackPanel>
          <StackPanel Grid.Row="1" Margin="18,0,18,14">
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportHtmlCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportHtmlDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportHtml2" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportCsvCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportCsvDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportCsv" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportJsonCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportJsonDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportJson" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportDiagCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportDiagDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportDiag" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
          </StackPanel>
        </Grid>
        <Grid x:Name="ViewTasks" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtTasksTitle" FontSize="19" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="TxtTasksTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
            <TextBlock x:Name="TxtTasksSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
          </StackPanel>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="TaskList"/>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewSchedule" Visibility="Collapsed">
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="18,16,18,16">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="TxtSchedTitle" FontSize="19" FontWeight="SemiBold"/>
                <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                  <TextBlock x:Name="TxtSchedTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
                </Border>
              </StackPanel>
              <TextBlock x:Name="TxtSchedIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>

              <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,14,0,0">
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <StackPanel>
                    <TextBlock x:Name="TxtSchedStateLabel" FontSize="14" FontWeight="SemiBold"/>
                    <TextBlock x:Name="TxtSchedState" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                  </StackPanel>
                  <Border Grid.Column="1" Background="#EEF1F4" CornerRadius="6" Padding="9,3" VerticalAlignment="Center">
                    <TextBlock x:Name="TxtSchedKind" FontSize="12" Foreground="#69727D"/>
                  </Border>
                </Grid>
              </Border>

              <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,10,0,0">
                <StackPanel>
                  <TextBlock x:Name="TxtSchedCfgTitle" FontSize="14" FontWeight="SemiBold"/>
                  <Grid Margin="0,10,0,0">
                    <Grid.ColumnDefinitions>
                      <ColumnDefinition Width="150"/>
                      <ColumnDefinition Width="*"/>
                    </Grid.ColumnDefinitions>
                    <Grid.RowDefinitions>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <TextBlock x:Name="TxtFreqLabel" Grid.Row="0" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <ComboBox x:Name="CmbFreq" Grid.Row="0" Grid.Column="1" Width="200" Height="30" FontSize="12.5" HorizontalAlignment="Left" VerticalContentAlignment="Center"/>
                    <TextBlock x:Name="TxtDayLabel" Grid.Row="1" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <ComboBox x:Name="CmbDay" Grid.Row="1" Grid.Column="1" Width="200" Height="30" FontSize="12.5" HorizontalAlignment="Left" VerticalContentAlignment="Center"/>
                    <TextBlock x:Name="TxtWeekLabel" Grid.Row="2" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <ComboBox x:Name="CmbWeekday" Grid.Row="2" Grid.Column="1" Width="200" Height="30" FontSize="12.5" HorizontalAlignment="Left" VerticalContentAlignment="Center"/>
                    <TextBlock x:Name="TxtTimeLabel" Grid.Row="3" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <StackPanel Grid.Row="3" Grid.Column="1" Orientation="Horizontal">
                      <TextBox x:Name="TxtSchedTime" Width="90" Height="30" FontSize="12.5" VerticalContentAlignment="Center"/>
                      <TextBlock x:Name="TxtTaskNameLabel" Margin="18,0,12,0" VerticalAlignment="Center" FontSize="12.5"/>
                      <TextBox x:Name="TxtSchedName" Width="220" Height="30" FontSize="12.5" VerticalContentAlignment="Center"/>
                    </StackPanel>
                    <TextBlock x:Name="TxtOtherLabel" Grid.Row="4" Margin="0,0,12,0" VerticalAlignment="Center" FontSize="12.5"/>
                    <CheckBox x:Name="ChkOtherUsers" Grid.Row="4" Grid.Column="1" VerticalAlignment="Center"/>
                  </Grid>
                  <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                    <Button x:Name="BtnSchedSave" Style="{StaticResource BtnPrimaryStyle}"/>
                    <Button x:Name="BtnSchedApply" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
                    <Button x:Name="BtnSchedDelete" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
                    <Button x:Name="BtnSchedFolder" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
                  </StackPanel>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewHealth" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtHealthTitle" FontSize="19" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="TxtHealthTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
            <TextBlock x:Name="TxtHealthIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
          </StackPanel>
          <StackPanel Grid.Row="1" Orientation="Horizontal" Margin="18,0,18,8">
            <Button x:Name="BtnHealthRun" Style="{StaticResource BtnPrimaryStyle}"/>
            <Button x:Name="BtnHealthRescan" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnHealthAudit" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnHealthAppx" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnHealthAssoc" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
          </StackPanel>
          <ScrollViewer Grid.Row="2" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel>
              <StackPanel x:Name="HealthScoreCard" Margin="0,0,0,10"/>
              <StackPanel x:Name="HealthList"/>
              <StackPanel Margin="0,14,0,0">
                <TextBlock x:Name="TxtAuditTitle" FontSize="14.5" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtAuditSummary" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <TextBlock x:Name="TxtAuditDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <StackPanel x:Name="AuditList" Margin="0,8,0,0"/>
              </StackPanel>
              <StackPanel Margin="0,14,0,0">
                <TextBlock x:Name="TxtAppxTitle" FontSize="14.5" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtAppxSummary" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <TextBlock x:Name="TxtAppxDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <StackPanel x:Name="AppxList" Margin="0,8,0,0"/>
              </StackPanel>
              <StackPanel Margin="0,14,0,0">
                <TextBlock x:Name="TxtAssocTitle" FontSize="14.5" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtAssocSummary" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <TextBlock x:Name="TxtAssocDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <StackPanel x:Name="AssocList" Margin="0,8,0,0"/>
              </StackPanel>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewSnapshot" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtSnapTitle" FontSize="19" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="TxtSnapTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
            <TextBlock x:Name="TxtSnapIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
          </StackPanel>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel>
              <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
                <StackPanel>
                  <TextBlock x:Name="TxtSnapDiffTitle" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtSnapDiff" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
              </Border>
              <TextBlock x:Name="TxtSnapListTitle" FontSize="13.5" FontWeight="SemiBold" Margin="0,2,0,6"/>
              <StackPanel x:Name="SnapList"/>
              <TextBlock x:Name="TxtSnapBatchTitle" FontSize="13.5" FontWeight="SemiBold" Margin="0,14,0,6"/>
              <StackPanel x:Name="SnapBatchList"/>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewSettings" Visibility="Collapsed">
          <StackPanel Margin="18,16,18,14">
            <TextBlock x:Name="TxtSettingsTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtSettingsSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,14,0,0">
              <StackPanel>
                <TextBlock x:Name="TxtLangLabel" FontSize="14" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtLangDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                  <ComboBox x:Name="CmbLang" Width="170" Height="30" FontSize="12.5" VerticalContentAlignment="Center"/>
                  <Button x:Name="BtnApplyLang" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
                </StackPanel>
              </StackPanel>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,10,0,0">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtSettingsSchedLabel" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtSettingsSchedDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnSettingsSched" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,10,0,0">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtAboutLabel" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtAboutDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
                  <Button x:Name="BtnCheckUpdate" Style="{StaticResource BtnPrimaryStyle}" Padding="12,5" Cursor="Hand"/>
                </StackPanel>
              </Grid>
            </Border>
          </StackPanel>
        </Grid>
      </Grid>
      <Border x:Name="ImpactPanel" Grid.Column="2" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1,0,0,0">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Border Grid.Row="0" BorderBrush="#EEF1F4" BorderThickness="0,0,0,1" Padding="16,14,16,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtImpactTitle" FontSize="14.5" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="B4" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="ImpactBody" Margin="16,12"/>
          </ScrollViewer>
          <Border Grid.Row="2" BorderBrush="#EEF1F4" BorderThickness="0,1,0,0" Padding="16,12,16,14">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="8"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Button x:Name="BtnImpactClear" Grid.Column="0" Style="{StaticResource BtnStyle}"/>
              <Button x:Name="BtnImpactClean" Grid.Column="2" Style="{StaticResource BtnPrimaryStyle}"/>
            </Grid>
          </Border>
        </Grid>
      </Border>
    </Grid>
    <Grid x:Name="BusyOverlay" Grid.RowSpan="3" Background="#66161E26" Visibility="Collapsed">
      <Border Width="460" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtBusyTitle" FontSize="15" FontWeight="SemiBold"/>
          <ProgressBar x:Name="BusyProgress" Style="{StaticResource BarStyle}" Margin="0,12,0,8"/>
          <TextBlock x:Name="TxtBusyLog" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" Foreground="#69727D" TextTrimming="CharacterEllipsis"/>
          <Button x:Name="BtnBusyCancel" Style="{StaticResource BtnStyle}" HorizontalAlignment="Right" Padding="14,6" Margin="0,14,0,0" Visibility="Collapsed" Cursor="Hand"/>
        </StackPanel>
      </Border>
    </Grid>
    <Grid x:Name="ConfirmOverlay" Grid.RowSpan="3" Background="#6B161E26" Visibility="Collapsed">
      <Border Width="480" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtConfirmTitle" FontSize="16" FontWeight="SemiBold"/>
          <TextBlock x:Name="TxtConfirmSummary" Margin="0,8,0,0" Foreground="#4B5763" FontSize="12.5" TextWrapping="Wrap"/>
          <Border Background="#F5F9FA" BorderBrush="#DCEEEE" BorderThickness="1" CornerRadius="8" Padding="12,10" Margin="0,10,0,0">
            <StackPanel>
              <TextBlock x:Name="TxtConfirmList" TextWrapping="Wrap" FontSize="12.5"/>
              <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
                <TextBlock x:Name="TxtConfirmBackupLabel" Foreground="#69727D" FontSize="12"/>
                <TextBlock x:Name="TxtConfirmBackupPath" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" Foreground="#3F4A55" Margin="4,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>
          <TextBlock x:Name="TxtConfirmNote" Margin="0,8,0,0" Foreground="#4B5763" FontSize="12" TextWrapping="Wrap"/>
          <CheckBox x:Name="ChkRestorePoint" Margin="0,10,0,0" Foreground="#3F4A55" FontSize="12"/>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
            <Button x:Name="BtnCancelClean" Style="{StaticResource BtnStyle}" Margin="0,0,8,0"/>
            <Button x:Name="BtnConfirmClean" Style="{StaticResource BtnPrimaryStyle}"/>
          </StackPanel>
        </StackPanel>
      </Border>
    </Grid>
    <Grid x:Name="ElevateOverlay" Grid.RowSpan="3" Background="#6B161E26" Visibility="Collapsed">
      <Border Width="460" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtElevateTitle" FontSize="16" FontWeight="SemiBold"/>
          <TextBlock x:Name="TxtElevateBody" Margin="0,10,0,0" Foreground="#4B5763" FontSize="12.5" TextWrapping="Wrap"/>
        </StackPanel>
      </Border>
    </Grid>
    <Grid x:Name="UpdateOverlay" Grid.RowSpan="3" Background="#6B161E26" Visibility="Collapsed">
      <Border Width="560" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtUpdDlgTitle" FontSize="16" FontWeight="SemiBold"/>
          <TextBlock x:Name="TxtUpdDlgBody" Margin="0,8,0,0" Foreground="#4B5763" FontSize="12.5" TextWrapping="Wrap"/>
          <Border x:Name="UpdNotesBox" Background="#F5F9FA" BorderBrush="#DCEEEE" BorderThickness="1" CornerRadius="8" Padding="12,10" Margin="0,10,0,0">
            <ScrollViewer MaxHeight="240" VerticalScrollBarVisibility="Auto">
              <TextBlock x:Name="TxtUpdDlgNotes" TextWrapping="Wrap" FontSize="12.5" Foreground="#2E3A45"/>
            </ScrollViewer>
          </Border>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
            <Button x:Name="BtnUpdDlgCancel" Style="{StaticResource BtnStyle}" Padding="12,6" Margin="0,0,8,0"/>
            <Button x:Name="BtnUpdDlgAlt" Style="{StaticResource BtnStyle}" Padding="12,6" Margin="0,0,8,0"/>
            <Button x:Name="BtnUpdDlgMain" Style="{StaticResource BtnPrimaryStyle}" Padding="12,6"/>
          </StackPanel>
        </StackPanel>
      </Border>
    </Grid>
    <Border x:Name="Toast" Grid.RowSpan="3" Background="#1F2937" CornerRadius="8" Padding="16,9" HorizontalAlignment="Center" VerticalAlignment="Bottom" Margin="0,0,0,30" Visibility="Collapsed">
      <TextBlock x:Name="TxtToast" Foreground="#FFFFFF" FontSize="12.5" TextWrapping="Wrap" MaxWidth="560"/>
    </Border>
  </Grid>
</Window>
'@

function Get-GuiLangText {
    param([string]$Lang)
    # [WinTrash-CN][B5] chưa có bản dịch cho ngôn ngữ này -> 'zh' -> 'en'
    $c = Get-LangCode -Code $Lang
    if ($c -and $script:GuiText.ContainsKey($c)) { return $script:GuiText[$c] }
    foreach ($fb in $script:LangFallbackChain) {
        if ($script:GuiText.ContainsKey($fb)) { return $script:GuiText[$fb] }
    }
    return $script:GuiText['en']
}

function Get-GuiFontStack {
    # [WinTrash-CN][B5] chọn font theo ngôn ngữ: Nhật (Meiryo/MS Gothic), Hàn (Malgun Gothic), Trung (YaHei/JhengHei)
    param([string]$Kind = 'ui')
    $lang = [string]$script:GuiLang
    $ui = 'Segoe UI, Microsoft YaHei UI'
    $mono = 'Consolas, Microsoft YaHei UI'
    switch ($lang) {
        'ja'    { $ui = 'Segoe UI, Meiryo UI, Yu Gothic UI, MS Gothic, Microsoft YaHei UI'; $mono = 'Consolas, MS Gothic, Yu Gothic UI, Microsoft YaHei UI' }
        'ko'    { $ui = 'Segoe UI, Malgun Gothic, Gulim, Microsoft YaHei UI'; $mono = 'Consolas, Malgun Gothic, Gulim, Microsoft YaHei UI' }
        'zh-TW' { $ui = 'Segoe UI, Microsoft JhengHei UI, Microsoft YaHei UI'; $mono = 'Consolas, Microsoft JhengHei UI, Microsoft YaHei UI' }
        'zh'    { $ui = 'Segoe UI, Microsoft YaHei UI'; $mono = 'Consolas, Microsoft YaHei UI' }
    }
    if ($Kind -eq 'mono') { return $mono }
    return $ui
}

function New-GuiBrush {
    param([string]$Hex)
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
    return (New-Object System.Windows.Media.SolidColorBrush -ArgumentList $c)
}

function Set-GuiVisible {
    param($Element, [bool]$Visible)
    if ($null -eq $Element) { return }
    if ($Visible) { $Element.Visibility = [System.Windows.Visibility]::Visible } else { $Element.Visibility = [System.Windows.Visibility]::Collapsed }
}

function New-GuiText {
    param([string]$Text, [double]$Size = 12, [string]$Color = '#2A3138', [string]$Weight = 'Normal', [double]$Top = 0, [double]$Bottom = 0, [bool]$Wrap = $true, [string]$Font = '')
    if (-not $Font) { $Font = Get-GuiFontStack -Kind 'ui' }
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Text
    $tb.FontSize = $Size
    $tb.Foreground = New-GuiBrush $Color
    if ($Weight -eq 'SemiBold') { $tb.FontWeight = [System.Windows.FontWeights]::SemiBold }
    elseif ($Weight -eq 'Bold') { $tb.FontWeight = [System.Windows.FontWeights]::Bold }
    $tb.Margin = [System.Windows.Thickness]::new(0, $Top, 0, $Bottom)
    if ($Wrap) { $tb.TextWrapping = [System.Windows.TextWrapping]::Wrap } else { $tb.TextWrapping = [System.Windows.TextWrapping]::NoWrap }
    $tb.FontFamily = New-Object System.Windows.Media.FontFamily -ArgumentList $Font
    return $tb
}

function New-GuiPill {
    param([string]$Text, [string]$Bg = '#EEF2F6', [string]$Fg = '#3D4854')
    $b = New-Object System.Windows.Controls.Border
    $b.Background = New-GuiBrush $Bg
    $b.CornerRadius = [System.Windows.CornerRadius]::new(10)
    $b.Padding = [System.Windows.Thickness]::new(8, 3, 8, 3)
    $b.Margin = [System.Windows.Thickness]::new(0, 0, 6, 6)
    $t = New-GuiText -Text $Text -Size 11.5 -Color $Fg -Wrap $false
    $b.Child = $t
    return $b
}

function New-GuiInfoBar {
    param([string]$Text, [string]$Bg, [string]$Fg, [string]$Border)
    $b = New-Object System.Windows.Controls.Border
    $b.Background = New-GuiBrush $Bg
    $b.BorderBrush = New-GuiBrush $Border
    $b.BorderThickness = [System.Windows.Thickness]::new(1)
    $b.CornerRadius = [System.Windows.CornerRadius]::new(7)
    $b.Padding = [System.Windows.Thickness]::new(10, 7, 10, 7)
    $b.Margin = [System.Windows.Thickness]::new(0, 6, 0, 0)
    $b.Child = New-GuiText -Text $Text -Size 12 -Color $Fg
    return $b
}

function New-GuiChip {
    param([string]$Text, [bool]$Active, [string]$Tag)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $script:GuiWindow.FindResource('PillBtnStyle')
    $b.Content = $Text
    $b.Tag = $Tag
    $b.Margin = [System.Windows.Thickness]::new(0, 0, 6, 6)
    if ($Active) {
        $b.Background = New-GuiBrush '#E2F2F3'
        $b.Foreground = New-GuiBrush '#0A5D63'
        $b.BorderBrush = New-GuiBrush '#9CCDD0'
        $b.FontWeight = [System.Windows.FontWeights]::SemiBold
    } else {
        $b.Background = New-GuiBrush '#FFFFFF'
        $b.Foreground = New-GuiBrush '#3D4854'
        $b.BorderBrush = New-GuiBrush '#D6DDE5'
        $b.FontWeight = [System.Windows.FontWeights]::Normal
    }
    $b.Add_Click({
        param($s, $e)
        $tag = [string]$s.Tag
        if ($tag -eq '__all__') { $script:GuiFilterCat = '' } else { $script:GuiFilterCat = $tag }
        Update-GuiChips
        Update-GuiTable
    })
    return $b
}

function Start-GuiBackground {
    param([string]$ScriptText, [object[]]$Arguments)
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = [System.Threading.ApartmentState]::STA
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($ScriptText)
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    $async = $ps.BeginInvoke()
    return @{ PS = $ps; Async = $async; RS = $rs; Type = '' }
}

function Stop-GuiJob {
    param($Job)
    if ($null -eq $Job) { return }
    try { if ($Job.PS) { $Job.PS.Stop() } } catch { }
    try { if ($Job.PS) { $Job.PS.Dispose() } } catch { }
    try { if ($Job.RS) { $Job.RS.Close(); $Job.RS.Dispose() } } catch { }
}

function Get-GuiLangLabel {
    param([string]$Cat)
    # [WinTrash-CN][B5] tra danh mục theo ngôn ngữ đang dùng, thiếu thì lùi 'en' rồi lùi tên gốc
    $t = $null
    if ($null -ne $script:GuiCats -and $script:GuiCats.ContainsKey($script:GuiLang)) { $t = $script:GuiCats[$script:GuiLang] }
    if ($null -eq $t -and $null -ne $script:GuiCats -and $script:GuiCats.ContainsKey('en')) { $t = $script:GuiCats['en'] }
    if ($null -ne $t -and $t.ContainsKey($Cat)) { return [string]$t[$Cat] }
    return $Cat
}

function Get-GuiKindLabel {
    param([string]$Kind)
    $L = $script:GuiLangTable
    if ($null -ne $L -and $null -ne $L.RemoveKinds) {
        if ($L.RemoveKinds.ContainsKey($Kind)) { return [string]$L.RemoveKinds[$Kind] }
    }
    return $Kind
}

function Get-GuiSelectedItems {
    $list = New-Object System.Collections.ArrayList
    foreach ($it in $script:GuiItems) {
        if ($it.IsSelected -and -not $it.Ignored) { [void]$list.Add($it) }
    }
    return $list
}

# ── 行模型：可绑定属性（WPF 绑定到 [pscustomobject] 是单向的） ──
# 说明：PSCustomObject 的属性没有 setter 也没有 INotifyPropertyChanged，
# Binding 可以读、可以写目标（CheckBox.IsChecked 会变），但 TwoWay 的回写永远不生效；
# 并且模板列里 DataGrid 的自动提交被 IsReadOnly=True 挡住，所以点勾选只动 UI 不动数据。
# 这里用 C# 类承载行数据：IsSelected / IsRemovable / RowTip / Ignored 由绑定回写，
# 其余列在扫描收尾时一次性写入，避免逐行通知的开销。
function Initialize-GuiRowModel {
    if ('WinTrash.GuiRow' -as [type]) { return $true }
    $src = @'
using System.ComponentModel;

namespace WinTrash {
    public class GuiRow : INotifyPropertyChanged {
        public event PropertyChangedEventHandler PropertyChanged;

        private bool _isSelected;
        private bool _isRemovable;
        private bool _ignored;
        private string _rowTip = "";

        public bool IsSelected {
            get { return _isSelected; }
            set { if (_isSelected != value) { _isSelected = value; Notify("IsSelected"); } }
        }
        public bool IsRemovable {
            get { return _isRemovable; }
            set { if (_isRemovable != value) { _isRemovable = value; Notify("IsRemovable"); } }
        }
        public bool Ignored {
            get { return _ignored; }
            set { if (_ignored != value) { _ignored = value; Notify("Ignored"); } }
        }
        public string RowTip {
            get { return _rowTip; }
            set { if (_rowTip != value) { _rowTip = value ?? ""; Notify("RowTip"); } }
        }

        public string Category { get; set; }
        public string Severity { get; set; }
        public string Name { get; set; }
        public string Target { get; set; }
        public string Detail { get; set; }
        public double SizeMB { get; set; }
        public string RemoveKind { get; set; }
        public object RemoveData { get; set; }
        public string Source { get; set; }
        public string Vendor { get; set; }
        public string Id { get; set; }
        public string CatLabel { get; set; }
        public string KindLabel { get; set; }
        public bool NeedsAdmin { get; set; }
        public string SizeText { get; set; }
        public string SevLabel { get; set; }
        public string SevBg { get; set; }
        public string SevFg { get; set; }

        private void Notify(string name) {
            PropertyChangedEventHandler h = PropertyChanged;
            if (h != null) { h(this, new PropertyChangedEventArgs(name)); }
        }
    }

    public class RuleRow {
        public string Type { get; set; }
        public string Hive { get; set; }
        public string Path { get; set; }
        public string Name { get; set; }
        public string Severity { get; set; }
        public string Note { get; set; }
    }
}
'@
    try { Add-Type -TypeDefinition $src -ErrorAction Stop } catch { }
    return [bool]('WinTrash.GuiRow' -as [type])
}

# 新建一行（C# 模型不可用时退回 PSCustomObject，保证扫描流程不因绑定类编译失败而中断）
function New-GuiRow {
    $t = 'WinTrash.GuiRow' -as [type]
    if ($null -ne $t) { return (New-Object $t.FullName) }
    return [pscustomobject]@{}
}

function Sync-GuiFindings {
    $script:findings = [System.Collections.Generic.List[object]]::new()
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        $f = [pscustomobject]@{
            Category = [string]$it.Category
            Severity = [string]$it.Severity
            Name = [string]$it.Name
            Target = [string]$it.Target
            Detail = [string]$it.Detail
            SizeMB = [double]$it.SizeMB
            RemoveKind = [string]$it.RemoveKind
            RemoveData = $it.RemoveData
            Source = [string]$it.Source
            Vendor = [string]$it.Vendor
        }
        $script:findings.Add($f)
    }
}

# ── [v1.9.0-fix] 提权续扫：缓存上次扫描结果，新实例直接载入，只补扫管理员专属模块 ──
function New-GuiRowFromFinding {
    param($Finding, [hashtable]$IgnoreHash, [hashtable]$T)
    $item = New-GuiRow
    $item.Category = [string]$Finding.Category
    $item.Severity = [string]$Finding.Severity
    $item.Name = [string]$Finding.Name
    $item.Target = [string]$Finding.Target
    $item.Detail = [string]$Finding.Detail
    $item.SizeMB = [double]$Finding.SizeMB
    $item.RemoveKind = [string]$Finding.RemoveKind
    $item.RemoveData = $Finding.RemoveData
    $item.Source = [string]$Finding.Source
    $item.Vendor = [string]$Finding.Vendor
    $item.Id = ([string]$Finding.Category + '|' + [string]$Finding.Name + '|' + [string]$Finding.Target)
    $item.IsSelected = $false
    $item.IsRemovable = ([string]$Finding.RemoveKind -ne 'None')
    $item.CatLabel = (Get-GuiLangLabel ([string]$Finding.Category))
    $item.KindLabel = (Get-GuiKindLabel ([string]$Finding.RemoveKind))
    $item.NeedsAdmin = [bool](Test-FindingNeedsAdmin -Finding $Finding)
    $item.SizeText = ([math]::Round([double]$Finding.SizeMB, 1)).ToString('0.#')
    $item.SevLabel = ''
    $item.SevBg = '#EEF2F6'
    $item.SevFg = '#4A5560'
    $item.RowTip = ''
    $item.Ignored = $false
    $sev = [string]$Finding.Severity
    if ($sev -eq 'High') {
        $item.SevLabel = $T.SevHigh
        $item.SevBg = '#FDE8EC'
        $item.SevFg = '#A3243D'
    } elseif ($sev -eq 'Medium') {
        $item.SevLabel = $T.SevMed
        $item.SevBg = '#FDF1DF'
        $item.SevFg = '#8A5308'
    } else {
        $item.SevLabel = $T.SevInfo
        $item.SevBg = '#EEF2F6'
        $item.SevFg = '#4A5560'
    }
    if (-not $item.IsRemovable) { $item.RowTip = $T.NotRemovableTip }
    if ($IgnoreHash.ContainsKey([string]$item.Id)) { $item.Ignored = $true }
    return $item
}

function Set-GuiItemsFromFindings {
    param([object[]]$Findings)
    $ignoreHash = @{}
    foreach ($id in @(Get-IgnoreList)) { $ignoreHash[[string]$id] = $true }
    $list = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in @($Findings)) {
        if ($null -eq $f) { continue }
        [void]$list.Add((New-GuiRowFromFinding -Finding $f -IgnoreHash $ignoreHash -T $script:GuiTextCur))
    }
    $script:GuiItems = $list
}

function Merge-GuiFindings {
    param([object[]]$Findings)
    $have = @{}
    foreach ($it in $script:GuiItems) { $have[[string]$it.Id] = $true }
    $ignoreHash = @{}
    foreach ($id in @(Get-IgnoreList)) { $ignoreHash[[string]$id] = $true }
    $added = 0
    foreach ($f in @($Findings)) {
        if ($null -eq $f) { continue }
        $row = New-GuiRowFromFinding -Finding $f -IgnoreHash $ignoreHash -T $script:GuiTextCur
        if (-not $have.ContainsKey([string]$row.Id)) {
            [void]$script:GuiItems.Add($row)
            $have[[string]$row.Id] = $true
            $added++
        }
    }
    return $added
}

function Restore-GuiFilterPrefs {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $gp = Get-GuiPrefs
    $script:GuiFilterCat = ''
    $wantCat = [string]$gp.Category
    if ($wantCat) {
        foreach ($it in $script:GuiItems) { if ([string]$it.Category -eq $wantCat -and -not $it.Ignored) { $script:GuiFilterCat = $wantCat; break } }
    }
    $script:GuiFilterSev = ''
    $script:GuiFilterVendor = ''
    $sevIdx = [int]$gp.Severity
    if ($sevIdx -lt 0 -or $sevIdx -gt 3) { $sevIdx = 0 }
    $refs['CmbSev'].SelectedIndex = $sevIdx
    $refs['TxtSearch'].Text = [string]$gp.Search
    $script:GuiSearch = ([string]$gp.Search).Trim().ToLowerInvariant()
    $script:GuiSortKey = ''
    $script:GuiSortAsc = $true
    try { foreach ($c in $refs['ResultsGrid'].Columns) { $c.SortDirection = $null } } catch { }
}

function Save-GuiScanCacheForElevate {
    # 已完成的扫描结果写入临时缓存并通过环境变量传给提权后的新实例；未扫描完 / 无结果返回 ''
    param([bool]$IncludeSelection = $true)
    if (-not $script:GuiScanned -or $null -eq $script:GuiItems) { return '' }
    if ($null -ne $script:GuiJob) { return '' }
    try {
        $list = New-Object 'System.Collections.Generic.List[object]'
        foreach ($it in $script:GuiItems) {
            $list.Add([pscustomobject]@{
                Category = [string]$it.Category
                Severity = [string]$it.Severity
                Name = [string]$it.Name
                Target = [string]$it.Target
                Detail = [string]$it.Detail
                SizeMB = [double]$it.SizeMB
                RemoveKind = [string]$it.RemoveKind
                RemoveData = $it.RemoveData
                Source = [string]$it.Source
                Vendor = [string]$it.Vendor
            })
        }
        $selIds = @()
        if ($IncludeSelection) {
            foreach ($it in $script:GuiItems) { if ($it.IsSelected) { $selIds += [string]$it.Id } }
        }
        $obj = [pscustomobject]@{
            Version = 1
            SavedAt = (Get-Date).ToString('o')
            Elapsed = [double]$script:GuiScanElapsed
            SelectedIds = @($selIds)
            Findings = @($list.ToArray())
        }
        $file = Join-Path ([IO.Path]::GetTempPath()) ('wintrash-gui-cache-' + [guid]::NewGuid().ToString('N') + '.json')
        ($obj | ConvertTo-Json -Depth 8 -Compress) | Set-Content -LiteralPath $file -Encoding UTF8
        $env:WINTRASH_GUI_CACHE = $file
        return $file
    } catch {
        return ''
    }
}

function Import-GuiScanCache {
    param([string]$Path)
    $raw = $null
    try { $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $raw = $null }
    try { Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue } catch { }
    $script:GuiCacheFile = ''
    if ($null -eq $raw) { return $false }
    try {
        $arr = @($raw.Findings | Where-Object { $null -ne $_ })
        Set-GuiItemsFromFindings -Findings $arr
        $script:GuiScanElapsed = [double]$raw.Elapsed
        $script:GuiCacheSelectedIds = @($raw.SelectedIds | Where-Object { $_ })
        if (@($script:GuiCacheSelectedIds).Count -gt 0) {
            $selHash = @{}
            foreach ($id in $script:GuiCacheSelectedIds) { $selHash[[string]$id] = $true }
            foreach ($it in $script:GuiItems) {
                if ($it.IsRemovable -and $selHash.ContainsKey([string]$it.Id)) { $it.IsSelected = $true }
            }
        }
        $script:GuiScanned = $true
        Restore-GuiFilterPrefs
        Update-GuiVendorFilter
        Update-GuiChips
        Update-GuiTable
        Update-GuiSelection
        Update-GuiScanStats
        return $true
    } catch {
        return $false
    }
}

function Start-GuiAdminSupplementScan {
    # 提权后只补扫 AdminExtra 模块（Defender / IFEO），其余结果直接沿用缓存
    if (-not (Test-IsAdmin)) { Start-GuiScan; return }
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $script:GuiScanProg = $null
    Set-GuiBusy -Visible $true -Title $T.ScanBusyTitle -Log $T.ScanAdminSupplement
    $job = Start-GuiBackground -ScriptText $script:GuiScanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue, $true)
    $job.Type = 'scan-admin'
    $script:GuiJob = $job
}

function Update-GuiScanProgressLive {
    # 计时器每 120ms 调用一次：模块耗时按真实时间平滑刷新，而不是只在模块切换时跳一下
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    if ($null -eq $script:GuiScanProg) { return }
    if ($null -eq $script:GuiJob) { return }
    $jt = [string]$script:GuiJob.Type
    if ($jt -ne 'scan' -and $jt -ne 'scan-admin') { return }
    $T = $script:GuiTextCur
    $fmt = [string]$T.ScanBusyModuleElapsed
    if ([string]::IsNullOrEmpty($fmt)) { return }
    $p = $script:GuiScanProg
    $elapsed = [double]$p.Base + ([DateTime]::UtcNow - [DateTime]$p.At).TotalSeconds
    $refs['TxtBusyLog'].Text = ($fmt -f [int]$p.Index, [int]$p.Total, [string]$p.Name, $elapsed)
}

function Update-GuiChips {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['CatChips']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $counts = @{}
    $labels = @{}
    $total = 0
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        $c = [string]$it.Category
        if (-not $counts.ContainsKey($c)) { $counts[$c] = 0; $labels[$c] = [string]$it.CatLabel }
        $counts[$c] = $counts[$c] + 1
        $total++
    }
    [void]$panel.Children.Add((New-GuiChip -Text ($T.AllCats + ' ' + $total) -Active ($script:GuiFilterCat -eq '') -Tag '__all__'))
    foreach ($en in ($counts.GetEnumerator() | Sort-Object @{Expression = { $_.Value }; Descending = $true }, @{Expression = { $_.Key }; Descending = $false })) {
        $cat = [string]$en.Key
        $lbl = [string]$labels[$cat]
        [void]$panel.Children.Add((New-GuiChip -Text ($lbl + ' ' + [string]$en.Value) -Active ($script:GuiFilterCat -eq $cat) -Tag $cat))
    }
}

function Update-GuiVendorFilter {
    # [M10] 结果工具栏厂商下拉：全部厂商 + 当前结果中出现的厂商；每次新扫描重置为全部（不写偏好）
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $cmb = $refs['CmbVendor']
    if ($null -eq $cmb) { return }
    $T = $script:GuiTextCur
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        $v = [string]$it.Vendor
        if ($v -and -not $names.Contains($v)) { [void]$names.Add($v) }
    }
    $sug = @($names.ToArray() | Sort-Object)
    $want = [string]$script:GuiFilterVendor
    if ($want -and -not ($sug -contains $want)) { $want = ''; $script:GuiFilterVendor = '' }
    $script:GuiVendorLoading = $true
    try {
        $cmb.Items.Clear()
        $all = New-Object System.Windows.Controls.ComboBoxItem
        $all.Content = [string]$T.VendorAll
        $all.Tag = ''
        [void]$cmb.Items.Add($all)
        $sel = 0
        $i = 1
        foreach ($v in $sug) {
            $ci = New-Object System.Windows.Controls.ComboBoxItem
            $ci.Content = $v
            $ci.Tag = $v
            [void]$cmb.Items.Add($ci)
            if ($v -eq $want) { $sel = $i }
            $i++
        }
        $cmb.SelectedIndex = $sel
    } finally { $script:GuiVendorLoading = $false }
}

function Update-GuiTable {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['ResultsGrid']
    $filtered = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        if ($script:GuiFilterCat -and [string]$it.Category -ne $script:GuiFilterCat) { continue }
        if ($script:GuiFilterSev -and [string]$it.Severity -ne $script:GuiFilterSev) { continue }
        if ($script:GuiFilterVendor -and [string]$it.Vendor -ne $script:GuiFilterVendor) { continue }
        if ($script:GuiSearch) {
            $hay = ([string]$it.Name + ' ' + [string]$it.Target + ' ' + [string]$it.Source + ' ' + [string]$it.Category + ' ' + [string]$it.CatLabel + ' ' + [string]$it.Vendor).ToLowerInvariant()
            if ($hay.IndexOf([string]$script:GuiSearch) -lt 0) { continue }
        }
        [void]$filtered.Add($it)
    }
    # [S6] 列头排序：点击列头按 严重度 / 名称 / 类别 / 目标 / 溯源 / 体积 / 处理方式 排序
    $sortKey = [string]$script:GuiSortKey
    if ($sortKey) {
        $desc = -not [bool]$script:GuiSortAsc
        $expr = switch ($sortKey) {
            'Severity'   { { switch ([string]$_.Severity) { 'High' { 0 } 'Medium' { 1 } default { 2 } } } }
            'Name'       { { ([string]$_.Name).ToLowerInvariant() } }
            'Category'   { { ([string]$_.CatLabel).ToLowerInvariant() } }
            'Target'     { { ([string]$_.Target).ToLowerInvariant() } }
            'Source'     { { ([string]$_.Source).ToLowerInvariant() } }
            'SizeMB'     { { [double]$_.SizeMB } }
            'RemoveKind' { { ([string]$_.KindLabel).ToLowerInvariant() } }
            default      { $null }
        }
        if ($null -ne $expr) {
            $list = @($filtered.ToArray() | Sort-Object -Property @{ Expression = $expr; Descending = $desc })
            $filtered = New-Object 'System.Collections.Generic.List[object]'
            foreach ($x in $list) { [void]$filtered.Add($x) }
        }
    }
    $script:GuiVisible = $filtered
    $grid.ItemsSource = $filtered
}

function Update-GuiSelection {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $sel = Get-GuiSelectedItems
    $sum = 0.0
    foreach ($it in $sel) { $sum += [double]$it.SizeMB }
    $mb = [math]::Round($sum, 1)
    $refs['TxtSelStatus'].Text = ($T.SelStatus -f $sel.Count, $mb)
    $refs['BtnClean'].IsEnabled = ($sel.Count -gt 0) -and ($null -eq $script:GuiJob)
    Update-GuiImpactBody
}

function Update-GuiScanStats {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if (-not $script:GuiScanned) {
        $refs['TxtScanStats'].Text = $T.ScanStatsNone
        return
    }
    $sum = 0.0
    $ignored = 0
    foreach ($it in $script:GuiItems) {
        $sum += [double]$it.SizeMB
        if ($it.Ignored) { $ignored++ }
    }
    $txt = $T.ScanStats -f $script:GuiItems.Count, [math]::Round($sum, 1), $script:GuiScanElapsed
    if ($ignored -gt 0) { $txt = $txt + ' · ' + ($T.IgnoredHiddenTip -f $ignored) }
    $refs['TxtScanStats'].Text = $txt
}

function Update-GuiImpactBody {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ([string]$script:GuiView -eq 'space') {
        Update-GuiSpaceImpactBody
        return
    }
    $body = $refs['ImpactBody']
    $body.Children.Clear()
    $sel = Get-GuiSelectedItems
    $busy = ($null -ne $script:GuiJob)
    $refs['TxtImpactTitle'].Text = [string]$T.ImpactTitle
    $refs['BtnImpactClear'].Content = [string]$T.ClearSel
    $refs['BtnImpactClean'].Content = [string]$T.BackupClean
    $refs['BtnImpactClean'].ToolTip = $null
    $refs['BtnImpactClear'].IsEnabled = ($sel.Count -gt 0)
    $refs['BtnImpactClean'].IsEnabled = ($sel.Count -gt 0) -and (-not $busy)
    if ($sel.Count -eq 0) {
        [void]$body.Children.Add((New-GuiText -Text $T.ImpactEmpty -Size 12.5 -Color '#69727D'))
        return
    }
    $sum = 0.0
    foreach ($it in $sel) { $sum += [double]$it.SizeMB }
    $mb = [math]::Round($sum, 1)
    [void]$body.Children.Add((New-GuiText -Text ($T.ImpactSummary -f $sel.Count, $mb) -Size 19 -Weight 'SemiBold' -Bottom 4))
    $catCounts = @{}
    $catLabels = @{}
    $kindCounts = @{}
    $adminCount = 0
    $big = New-Object 'System.Collections.Generic.List[object]'
    $traced = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $sel) {
        $c = [string]$it.Category
        if (-not $catCounts.ContainsKey($c)) { $catCounts[$c] = 0; $catLabels[$c] = [string]$it.CatLabel }
        $catCounts[$c] = $catCounts[$c] + 1
        $k = [string]$it.KindLabel
        if (-not $kindCounts.ContainsKey($k)) { $kindCounts[$k] = 0 }
        $kindCounts[$k] = $kindCounts[$k] + 1
        if ($it.NeedsAdmin) { $adminCount++ }
        if ([double]$it.SizeMB -ge 1024) { [void]$big.Add($it) }
        if (-not [string]::IsNullOrWhiteSpace([string]$it.Source)) { [void]$traced.Add($it) }
    }
    [void]$body.Children.Add((New-GuiText -Text $T.ImpactCats -Size 11.5 -Color '#69727D' -Top 10 -Bottom 2))
    $wrap = New-Object System.Windows.Controls.WrapPanel
    foreach ($en in ($catCounts.GetEnumerator() | Sort-Object @{Expression = { $_.Value }; Descending = $true }, @{Expression = { $_.Key }; Descending = $false })) {
        $lbl = [string]$catLabels[[string]$en.Key]
        [void]$wrap.Children.Add((New-GuiPill -Text ('{0}×{1}' -f $lbl, $en.Value) -Bg '#EEF2F6' -Fg '#3D4854'))
    }
    [void]$body.Children.Add($wrap)
    [void]$body.Children.Add((New-GuiText -Text $T.ImpactKinds -Size 11.5 -Color '#69727D' -Top 8 -Bottom 2))
    $wrap2 = New-Object System.Windows.Controls.WrapPanel
    foreach ($en in ($kindCounts.GetEnumerator() | Sort-Object @{Expression = { $_.Value }; Descending = $true }, @{Expression = { $_.Key }; Descending = $false })) {
        [void]$wrap2.Children.Add((New-GuiPill -Text ('{0}×{1}' -f [string]$en.Key, $en.Value) -Bg '#E7F3F4' -Fg '#0A5D63'))
    }
    [void]$body.Children.Add($wrap2)
    if ($adminCount -gt 0) {
        [void]$body.Children.Add((New-GuiInfoBar -Text ($T.ImpactAdminWarn -f $adminCount) -Bg '#FDF1DF' -Fg '#8A5308' -Border '#F1DFC0'))
    } else {
        [void]$body.Children.Add((New-GuiInfoBar -Text $T.ImpactNoAdmin -Bg '#E7F5EC' -Fg '#12683F' -Border '#CDE8D8'))
    }
    if ($big.Count -gt 0) {
        $names = @()
        $n = 0
        foreach ($it in $big) {
            if ($n -ge 3) { break }
            $names += [string]$it.Name
            $n++
        }
        $nameText = $names -join ', '
        if ($big.Count -gt 3) { $nameText = $nameText + '…' }
        [void]$body.Children.Add((New-GuiText -Text $T.ImpactBig -Size 11.5 -Color '#69727D' -Top 12 -Bottom 2))
        [void]$body.Children.Add((New-GuiInfoBar -Text ($T.ImpactBigWarn -f $nameText) -Bg '#FDE8EC' -Fg '#A3243D' -Border '#F5C7CF'))
    }
    if ($traced.Count -gt 0) {
        [void]$body.Children.Add((New-GuiText -Text $T.ImpactTrace -Size 11.5 -Color '#69727D' -Top 12 -Bottom 2))
        $shown = 0
        foreach ($it in $traced) {
            if ($shown -ge 5) { break }
            $line = '• ' + [string]$it.Name + ' ← ' + [string]$it.Source
            [void]$body.Children.Add((New-GuiText -Text $line -Size 11.5 -Color '#46525E' -Top 2))
            $shown++
        }
        if ($traced.Count -gt $shown) {
            [void]$body.Children.Add((New-GuiText -Text ($T.ImpactTraceMore -f ($traced.Count - $shown)) -Size 11 -Color '#69727D' -Top 2))
        }
    }
    [void]$body.Children.Add((New-GuiText -Text $T.ImpactBackup -Size 11.5 -Color '#69727D' -Top 14))
}

function Set-GuiSelectionAll {
    param([bool]$Select)
    # [S6] 全选只作用于「当前筛选后可见的行」；清空作用于全部（含被筛掉的）
    if ($Select) {
        $vis = $script:GuiVisible
        if ($null -eq $vis) { $vis = $script:GuiItems }
        foreach ($it in $script:GuiItems) {
            if ($it.Ignored -or -not $it.IsRemovable) { $it.IsSelected = $false; continue }
            $it.IsSelected = ($vis -contains $it)
        }
    } else {
        foreach ($it in $script:GuiItems) {
            if ($it.Ignored -or -not $it.IsRemovable) { $it.IsSelected = $false; continue }
            $it.IsSelected = $false
        }
    }
    # 差异3：C# 行模型靠 PropertyChanged 自动刷新勾选框；PSCustomObject 退路没有通知机制，
    # 必须让 DataGrid 重建单元格才能把新的 IsSelected 显示出来。
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['ResultsGrid']) {
        if ($null -eq ('WinTrash.GuiRow' -as [type])) {
            try { $refs['ResultsGrid'].Items.Refresh() } catch { }
        }
    }
    Refresh-GuiRowTint
    Update-GuiSelection
}

function Update-GuiBackupList {
    # [M8] 备份治理视图：顶部治理摘要 + 批次卡片（建议清理 / 保留标记、归档 / 删除）+ 归档包（zip）
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['BackupList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $root = Join-Path $script:GuiRoot 'WinTrashBackups'
    $gov = $null
    try { $gov = Get-BackupGovernance -Root $root -PrefsFile $script:GuiPrefsFile } catch { $gov = $null }
    if ($null -eq $gov) { return }
    $busy = ($null -ne $script:GuiJob)

    # —— 顶部治理摘要 ——
    $sum = New-Object System.Windows.Controls.Border
    $sum.Background = New-GuiBrush '#FFFFFF'
    $sum.BorderBrush = New-GuiBrush '#E3E7EC'
    $sum.BorderThickness = [System.Windows.Thickness]::new(1)
    $sum.CornerRadius = [System.Windows.CornerRadius]::new(9)
    $sum.Padding = [System.Windows.Thickness]::new(16, 13, 16, 13)
    $sum.Margin = [System.Windows.Thickness]::new(0, 0, 0, 10)
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GuiText -Text ([string]$T.BackupCleanTitle) -Size 14.5 -Weight 'SemiBold'))
    [void]$sp.Children.Add((New-GuiText -Text (($T.BackupGovSummary) -f [int]$gov.BatchCount, [int]$gov.ZipCount, [double]$gov.TotalMB, [double]$gov.ZipMB) -Size 12.5 -Color '#4B5763' -Top 5))
    [void]$sp.Children.Add((New-GuiText -Text (($T.BackupPolicy) -f [int]$gov.Policy.Keep, [int]$gov.Policy.Days) -Size 11.5 -Color '#69727D' -Top 3))
    $ops = New-Object System.Windows.Controls.StackPanel
    $ops.Orientation = [System.Windows.Controls.Orientation]::Horizontal
    $ops.Margin = [System.Windows.Thickness]::new(0, 10, 0, 0)

    $bArchOld = New-GuiButton -Text ([string]$T.BackupBtnArchiveOld) -StyleKey 'BtnStyle'
    $bArchOld.IsEnabled = (-not $busy) -and ([int]$gov.BatchCount -gt 0)
    $bArchOld.Add_Click({
        param($s, $e)
        if ($null -ne $script:GuiJob) { return }
        $T2 = $script:GuiTextCur
        $g2 = $null
        try { $g2 = Get-BackupGovernance -Root (Join-Path $script:GuiRoot 'WinTrashBackups') -PrefsFile $script:GuiPrefsFile } catch { $g2 = $null }
        if ($null -eq $g2) { return }
        $dirs = @(); $names = @()
        foreach ($b in @($g2.Batches)) { if ([bool]$b.Suggested) { $dirs += [string]$b.Dir; $names += [string]$b.Name } }
        if ($dirs.Count -eq 0) { Show-GuiToast ([string]$T2.BackupNoSuggested) 3; return }
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupArchiveOldAsk) -f $dirs.Count, ($names -join ', ')), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        Start-GuiBackupJob -Action 'archive' -Payload @{ Dirs = @($dirs) }
    })
    [void]$ops.Children.Add($bArchOld)

    $bDelOld = New-GuiButton -Text ([string]$T.BackupBtnDeleteOld) -StyleKey 'BtnStyle'
    $bDelOld.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
    $bDelOld.IsEnabled = (-not $busy) -and ([int]$gov.BatchCount -gt 0)
    $bDelOld.Add_Click({
        param($s, $e)
        if ($null -ne $script:GuiJob) { return }
        $T2 = $script:GuiTextCur
        $g2 = $null
        try { $g2 = Get-BackupGovernance -Root (Join-Path $script:GuiRoot 'WinTrashBackups') -PrefsFile $script:GuiPrefsFile } catch { $g2 = $null }
        if ($null -eq $g2) { return }
        $dirs = @(); $mb = 0.0
        foreach ($b in @($g2.Batches)) { if ([bool]$b.Suggested) { $dirs += [string]$b.Dir; $mb += [double]$b.MB } }
        if ($dirs.Count -eq 0) { Show-GuiToast ([string]$T2.BackupNoSuggested) 3; return }
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupDeleteOldAsk) -f $dirs.Count, [math]::Round($mb, 1)), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        Start-GuiBackupJob -Action 'delete' -Payload @{ Kind = 'batch'; Paths = @($dirs) }
    })
    [void]$ops.Children.Add($bDelOld)

    $bMig = New-GuiButton -Text ([string]$T.BackupBtnMigrate) -StyleKey 'BtnStyle'
    $bMig.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
    $bMig.IsEnabled = (-not $busy)
    $bMig.Add_Click({
        param($s, $e)
        if ($null -ne $script:GuiJob) { return }
        $T2 = $script:GuiTextCur
        $inc = $false
        $ck = $null
        if ($null -ne $script:GuiRefs) { $ck = $script:GuiRefs['ChkMigrateBackups'] }
        if ($null -ne $ck -and $ck.IsChecked -eq $true) { $inc = $true }
        $root2 = Join-Path $script:GuiRoot 'WinTrashBackups'
        if (-not (Test-Path -LiteralPath $root2)) {
            try { New-Item -ItemType Directory -Path $root2 -Force | Out-Null } catch { }
        }
        $dest = Join-Path $root2 ('WinTrashMigrate_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.zip')
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupMigrateAsk) -f $dest), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        Start-GuiBackupJob -Action 'migrate' -Payload @{ Dest = $dest; IncludeBackups = $inc }
    })
    [void]$ops.Children.Add($bMig)

    $chk = New-Object System.Windows.Controls.CheckBox
    $chk.Content = [string]$T.BackupIncludeBackups
    $chk.FontSize = 12
    $chk.Margin = [System.Windows.Thickness]::new(12, 0, 0, 0)
    $chk.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    $chk.IsEnabled = (-not $busy)
    [void]$ops.Children.Add($chk)
    $script:GuiRefs['ChkMigrateBackups'] = $chk
    [void]$sp.Children.Add($ops)
    $sum.Child = $sp
    [void]$panel.Children.Add($sum)

    $batches = @($gov.Batches)
    $zips = @($gov.Zips)
    if ($batches.Count -eq 0 -and $zips.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.BackupEmpty) -Size 13 -Color '#69727D'))
        return
    }

    foreach ($b in $batches) {
        $row = New-Object System.Windows.Controls.Border
        $row.Background = New-GuiBrush '#FFFFFF'
        $row.BorderBrush = New-GuiBrush '#E3E7EC'
        $row.BorderThickness = [System.Windows.Thickness]::new(1)
        $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $spl = New-Object System.Windows.Controls.StackPanel
        $headRow = New-Object System.Windows.Controls.StackPanel
        $headRow.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        [void]$headRow.Children.Add((New-GuiText -Text ([string]$b.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false))
        if ([bool]$b.Suggested) { [void]$headRow.Children.Add((New-GuiPill -Text ([string]$T.BackupSuggested) -Bg '#FDF1DF' -Fg '#8A5308')) }
        elseif ([bool]$b.KeepFlag) { [void]$headRow.Children.Add((New-GuiPill -Text ([string]$T.BackupRetained) -Bg '#E7F5EC' -Fg '#12683F')) }
        [void]$spl.Children.Add($headRow)
        $sub = ([string]$b.DateText + ' · ' + [string]$b.AgeDays + 'd · ' + (($T.BackupSubRow) -f [int]$b.Files, [double]$b.MB))
        [void]$spl.Children.Add((New-GuiText -Text $sub -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($spl)

        $btns = New-Object System.Windows.Controls.StackPanel
        $btns.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $bRestore = New-GuiButton -Text ([string]$T.Restore) -StyleKey 'BtnPrimaryStyle'
        $bRestore.IsEnabled = (-not $busy)
        $bRestore.Tag = [string]$b.Dir
        $bRestore.Add_Click({
            param($s, $e)
            $dir = [string]$s.Tag
            $T2 = $script:GuiTextCur
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T2.RestoreAsk -f $dir), $T2.RestoreTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
            if ($ans -eq [System.Windows.MessageBoxResult]::OK) { Start-GuiRestoreJob -Dir $dir }
        })
        [void]$btns.Children.Add($bRestore)
        $bOpen = New-GuiButton -Text ([string]$T.OpenDir) -StyleKey 'BtnSmallStyle' -PadX 10
        $bOpen.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bOpen.Tag = [string]$b.Dir
        $bOpen.Add_Click({
            param($s, $e)
            try { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + [string]$s.Tag + '"') | Out-Null } catch { }
        })
        [void]$btns.Children.Add($bOpen)
        $bArch = New-GuiButton -Text ([string]$T.BackupBtnArchiveOne) -StyleKey 'BtnSmallStyle' -PadX 10
        $bArch.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bArch.IsEnabled = (-not $busy)
        $bArch.Tag = [string]$b.Dir
        $bArch.Add_Click({
            param($s, $e)
            if ($null -ne $script:GuiJob) { return }
            $T2 = $script:GuiTextCur
            $dir = [string]$s.Tag
            $name = Split-Path $dir -Leaf
            $files = 0; $mb = 0.0
            try {
                $st = Get-BackupDirStats -Dir $dir
                $files = [int]$st.Files
                $mb = [math]::Round([double]$st.Bytes / 1MB, 1)
            } catch { }
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupArchiveAsk) -f $name, ($name + '.zip')), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
            if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
            if ($files -gt 5000 -or $mb -ge 2048.0) {
                $ans2 = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupArchiveBigAsk) -f $files, $mb), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
                if ($ans2 -ne [System.Windows.MessageBoxResult]::OK) { return }
            }
            Start-GuiBackupJob -Action 'archive' -Payload @{ Dirs = @($dir) }
        })
        [void]$btns.Children.Add($bArch)
        $bDel = New-GuiButton -Text ([string]$T.BackupBtnDeleteOne) -StyleKey 'BtnSmallStyle' -PadX 10
        $bDel.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bDel.IsEnabled = (-not $busy)
        $bDel.Tag = [string]$b.Dir
        $bDel.Add_Click({
            param($s, $e)
            if ($null -ne $script:GuiJob) { return }
            $T2 = $script:GuiTextCur
            $dir = [string]$s.Tag
            $name = Split-Path $dir -Leaf
            $mb = 0.0
            try { $st = Get-BackupDirStats -Dir $dir; $mb = [math]::Round([double]$st.Bytes / 1MB, 1) } catch { }
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupDeleteAsk) -f $name, $mb), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
            if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
            Start-GuiBackupJob -Action 'delete' -Payload @{ Kind = 'batch'; Paths = @($dir) }
        })
        [void]$btns.Children.Add($bDel)
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        [void]$g.Children.Add($btns)
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }

    if ($zips.Count -gt 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.BackupZipSection) -Size 12 -Color '#69727D' -Top 6 -Bottom 6))
        foreach ($z in $zips) {
            $zr = New-Object System.Windows.Controls.Border
            $zr.Background = New-GuiBrush '#F7FAFA'
            $zr.BorderBrush = New-GuiBrush '#DCEEEE'
            $zr.BorderThickness = [System.Windows.Thickness]::new(1)
            $zr.CornerRadius = [System.Windows.CornerRadius]::new(9)
            $zr.Padding = [System.Windows.Thickness]::new(14, 9, 14, 9)
            $zr.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
            $zg = New-Object System.Windows.Controls.Grid
            $zc1 = New-Object System.Windows.Controls.ColumnDefinition
            $zc2 = New-Object System.Windows.Controls.ColumnDefinition
            $zc2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
            $zg.ColumnDefinitions.Add($zc1)
            $zg.ColumnDefinitions.Add($zc2)
            $zsp = New-Object System.Windows.Controls.StackPanel
            [void]$zsp.Children.Add((New-GuiText -Text ([string]$z.Name) -Size 12.5 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false))
            [void]$zsp.Children.Add((New-GuiText -Text (([string]$z.DateText + ' · ' + [string]$z.MB + ' MB')) -Size 11.5 -Color '#69727D' -Wrap $false))
            [void]$zg.Children.Add($zsp)
            $zDel = New-GuiButton -Text ([string]$T.BackupBtnDeleteOne) -StyleKey 'BtnSmallStyle' -PadX 10
            $zDel.IsEnabled = (-not $busy)
            $zDel.Tag = [string]$z.Path
            $zDel.Add_Click({
                param($s, $e)
                if ($null -ne $script:GuiJob) { return }
                $T2 = $script:GuiTextCur
                $pth = [string]$s.Tag
                $name = Split-Path $pth -Leaf
                $mb = 0.0
                try { $mb = [math]::Round([double](Get-Item -LiteralPath $pth).Length / 1MB, 1) } catch { $mb = 0.0 }
                $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupDeleteZipAsk) -f $name, $mb), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
                if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
                Start-GuiBackupJob -Action 'delete' -Payload @{ Kind = 'zip'; Paths = @($pth) }
            })
            [System.Windows.Controls.Grid]::SetColumn($zDel, 1)
            $zDel.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
            [void]$zg.Children.Add($zDel)
            $zr.Child = $zg
            [void]$panel.Children.Add($zr)
        }
    }
}

function Refresh-GuiIgnoreState {
    $hash = @{}
    foreach ($id in @(Get-IgnoreList)) { $hash[[string]$id] = $true }
    foreach ($it in $script:GuiItems) {
        $it.Ignored = $hash.ContainsKey([string]$it.Id)
        if ($it.Ignored) { $it.IsSelected = $false }
    }
    Update-GuiVendorFilter
    Update-GuiChips
    Update-GuiTable
    Update-GuiSelection
    Update-GuiScanStats
    if ($script:GuiView -eq 'export') { Update-GuiExportInfo }
}

function Update-GuiIgnoreList {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['IgnoreList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $ids = @(Get-IgnoreList)
    if ($ids.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text $T.IgnoreEmpty -Size 13 -Color '#69727D'))
        return
    }
    foreach ($id in $ids) {
        $sid = [string]$id
        $parts = @($sid -split '\|')
        $cat = ''
        $nm = ''
        $tgt = ''
        if ($parts.Count -ge 1) { $cat = [string]$parts[0] }
        if ($parts.Count -ge 2) { $nm = [string]$parts[1] }
        if ($parts.Count -ge 3) { $tgt = ($parts[2..($parts.Count - 1)] -join '|') }
        $cat = Get-GuiLangLabel -Cat $cat
        $row = New-Object System.Windows.Controls.Border
        $row.Background = New-GuiBrush '#FFFFFF'
        $row.BorderBrush = New-GuiBrush '#E3E7EC'
        $row.BorderThickness = [System.Windows.Thickness]::new(1)
        $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text $nm -Size 13 -Weight 'SemiBold' -Bottom 2))
        [void]$sp.Children.Add((New-GuiText -Text ($cat + ' · ' + $tgt) -Size 11.5 -Color '#69727D' -Font (Get-GuiFontStack -Kind 'mono')))
        [void]$g.Children.Add($sp)
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $script:GuiWindow.FindResource('BtnSmallStyle')
        $b.Content = $T.IgnoreRemove
        $b.Tag = $sid
        $b.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $b.Add_Click({
            param($s, $e)
            Remove-GuiIgnoreId -Id ([string]$s.Tag)
        })
        [System.Windows.Controls.Grid]::SetColumn($b, 1)
        [void]$g.Children.Add($b)
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}

function Remove-GuiIgnoreId {
    param([string]$Id)
    $ids = @(Get-IgnoreList)
    $new = @()
    foreach ($x in $ids) { if ([string]$x -ne $Id) { $new += [string]$x } }
    Save-IgnoreList -Ids $new
    Refresh-GuiIgnoreState
    Update-GuiIgnoreList
    Show-GuiToast $script:GuiTextCur.IgnoreRemoved
}

function Clear-GuiIgnore {
    Save-IgnoreList -Ids @()
    Refresh-GuiIgnoreState
    Update-GuiIgnoreList
    Show-GuiToast $script:GuiTextCur.IgnoreCleared
}

function Update-GuiExportInfo {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        $refs['TxtExportInfo'].Text = $T.ScanStatsNone
        return
    }
    $sum = 0.0
    foreach ($it in $script:GuiItems) { $sum += [double]$it.SizeMB }
    $refs['TxtExportInfo'].Text = ($T.ScanStats -f $script:GuiItems.Count, [math]::Round($sum, 1), $script:GuiScanElapsed)
}

# ── [S5] 规则编辑器视图 ──
function Get-GuiRuleState {
    if ($null -eq $script:GuiRuleState) {
        try { $script:GuiRuleState = New-CnRuleEditorState -File (Get-CnVendorRulesFile) } catch { $script:GuiRuleState = $null }
    }
    return $script:GuiRuleState
}

function Complete-GuiRuleGridEdit {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['RuleGrid']
    if ($null -eq $grid -or $grid.IsReadOnly) { return }
    try {
        [void]$grid.CommitEdit([System.Windows.Controls.DataGridEditingUnit]::Cell, $true)
        [void]$grid.CommitEdit([System.Windows.Controls.DataGridEditingUnit]::Row, $true)
    } catch { }
}

function New-GuiRuleRow {
    $t = 'WinTrash.RuleRow' -as [type]
    if ($null -ne $t) { return (New-Object $t.FullName) }
    return [pscustomobject]@{ Type = ''; Hive = ''; Path = ''; Name = ''; Severity = 'Medium'; Note = '' }
}

function Set-GuiRuleButtons {
    param($Item, [bool]$Locked, [bool]$LegacyFile)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $has = ($null -ne $Item)
    $canEdit = ($has -and -not $Locked -and -not $LegacyFile)
    $org = if ($has) { [string]$Item.Origin } else { '' }
    $grid = $refs['RuleGrid']
    if ($null -ne $refs['BtnRuleTest']) { $refs['BtnRuleTest'].IsEnabled = $has }
    if ($null -ne $refs['BtnRuleCloneVendor']) { $refs['BtnRuleCloneVendor'].IsEnabled = ($has -and -not $LegacyFile) }
    if ($null -ne $refs['BtnRuleDeleteVendor']) { $refs['BtnRuleDeleteVendor'].IsEnabled = ($has -and -not $LegacyFile) }
    if ($null -ne $refs['BtnRuleToggleVendor']) { $refs['BtnRuleToggleVendor'].IsEnabled = ($has -and -not $LegacyFile) }
    if ($null -ne $refs['BtnRuleAddRow']) { $refs['BtnRuleAddRow'].IsEnabled = $canEdit }
    if ($null -ne $refs['BtnRuleDelRow']) {
        $rowSel = ($null -ne $grid -and $null -ne $grid.SelectedItem)
        $refs['BtnRuleDelRow'].IsEnabled = ($canEdit -and $rowSel)
    }
    if ($null -ne $refs['BtnRuleRestore']) {
        $restorable = ($has -and -not $LegacyFile -and ($org -eq 'override' -or $org -eq 'custom' -or ($org -eq 'builtin' -and -not [bool]$Item.Enabled)))
        $refs['BtnRuleRestore'].IsEnabled = $restorable
    }
}

function Show-GuiRuleVendorDetail {
    param($Item)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $st = $script:GuiRuleState
    $legacyFile = ($null -ne $st -and [bool]$st.Legacy)
    $script:GuiRuleLoading = $true
    try {
        if ($null -eq $Item) {
            $refs['TxtRuleVendorId'].Text = ''
            $refs['TxtRuleDisplay'].Text = ''
            $refs['TxtRulePatterns'].Text = ''
            $refs['TxtRuleFolders'].Text = ''
            $refs['TxtRuleRegKeys'].Text = ''
            $refs['RuleGrid'].ItemsSource = $null
            $refs['RuleGrid'].IsReadOnly = $true
            foreach ($n in @('TxtRuleVendorId', 'TxtRuleDisplay', 'TxtRulePatterns', 'TxtRuleFolders', 'TxtRuleRegKeys')) { $refs[$n].IsEnabled = $false }
            if ($null -ne $refs['TxtRuleNotice']) { $refs['TxtRuleNotice'].Text = $(if ($legacyFile) { [string]$T.RuleLegacyReadonly } else { [string]$T.RuleNotice }) }
            if ($null -ne $refs['TxtRuleTestOut']) { $refs['TxtRuleTestOut'].Text = [string]$T.RuleTestHint }
            Set-GuiRuleButtons -Item $null -Locked $true -LegacyFile $legacyFile
            return
        }
        $origin = [string]$Item.Origin
        $locked = ($origin -eq 'builtin' -or $origin -eq 'legacy' -or $legacyFile)
        $refs['TxtRuleVendorId'].Text = [string]$Item.Vendor
        $refs['TxtRuleDisplay'].Text = [string]$Item.Display
        $refs['TxtRulePatterns'].Text = [string]$Item.NamePatterns
        $refs['TxtRuleFolders'].Text = [string]$Item.Folders
        $refs['TxtRuleRegKeys'].Text = [string]$Item.RegistryKeys
        $refs['TxtRuleVendorId'].IsEnabled = ($origin -eq 'custom' -and -not $legacyFile)
        foreach ($n in @('TxtRuleDisplay', 'TxtRulePatterns', 'TxtRuleFolders', 'TxtRuleRegKeys')) { $refs[$n].IsEnabled = (-not $locked) }
        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($r in $Item.Rules) {
            if ($null -eq $r) { continue }
            $o = New-GuiRuleRow
            $o.Type = [string]$r.Type
            $o.Hive = [string]$r.Hive
            $o.Path = [string]$r.Path
            $o.Name = [string]$r.Name
            $o.Severity = [string]$r.Severity
            $o.Note = [string]$r.Note
            [void]$rows.Add($o)
        }
        $Item.Rules = $rows
        $refs['RuleGrid'].ItemsSource = $rows
        $refs['RuleGrid'].IsReadOnly = $locked
        if ($null -ne $refs['TxtRuleTestOut']) { $refs['TxtRuleTestOut'].Text = [string]$T.RuleTestHint }
        if ($null -ne $refs['TxtRuleNotice']) {
            if ($legacyFile) { $refs['TxtRuleNotice'].Text = [string]$T.RuleLegacyReadonly }
            elseif ($origin -eq 'builtin' -or $origin -eq 'legacy') { $refs['TxtRuleNotice'].Text = [string]$T.RuleBuiltinLocked }
            else { $refs['TxtRuleNotice'].Text = [string]$T.RuleNotice }
        }
        Set-GuiRuleButtons -Item $Item -Locked $locked -LegacyFile $legacyFile
    } finally { $script:GuiRuleLoading = $false }
}

function Update-GuiRules {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st) {
        $refs['TxtRuleNotice'].Text = ($T.RuleSaveFail -f 'rules state')
        return
    }
    $legacy = [bool]$st.Legacy
    $refs['TxtRuleNotice'].Text = $(if ($legacy) { [string]$T.RuleLegacyReadonly } else { [string]$T.RuleNotice })
    $refs['BtnRuleConvert'].IsEnabled = $legacy
    $refs['BtnRuleSave'].IsEnabled = (-not $legacy)
    $list = $refs['RuleVendorList']
    $script:GuiRuleLoading = $true
    try {
        $list.Items.Clear()
        $selIdx = -1
        $i = 0
        foreach ($it in $st.Items) {
            if ($null -eq $it) { continue }
            $id = [string]$it.Vendor
            $disp = if ($it.Display) { [string]$it.Display } else { $id }
            $org = [string]$it.Origin
            if ($org -eq 'builtin') { $org = [string]$T.RuleOriginBuiltin }
            elseif ($org -eq 'override') { $org = [string]$T.RuleOriginOverride }
            elseif ($org -eq 'custom') { $org = [string]$T.RuleOriginCustom }
            elseif ($org -eq 'legacy') { $org = [string]$T.RuleOriginLegacy }
            $text = ($disp + ' · ' + $org)
            if (-not [bool]$it.Enabled) { $text = $text + ' (' + [string]$T.RuleStateDisabled + ')' }
            $li = New-Object System.Windows.Controls.ListBoxItem
            $li.Content = $text
            $li.Tag = $it
            [void]$list.Items.Add($li)
            if ($null -ne $script:GuiRuleSelItem -and [object]::ReferenceEquals($it, $script:GuiRuleSelItem)) { $selIdx = $i }
            $i++
        }
        if ($selIdx -lt 0) {
            $script:GuiRuleSelItem = $null
            if ($list.Items.Count -gt 0) {
                $selIdx = 0
                $first = $list.Items[0]
                if ($null -ne $first -and $null -ne $first.Tag) { $script:GuiRuleSelItem = $first.Tag }
            }
        }
        if ($selIdx -ge 0) { $list.SelectedIndex = $selIdx }
    } finally { $script:GuiRuleLoading = $false }
    Show-GuiRuleVendorDetail -Item $script:GuiRuleSelItem
}

function Invoke-GuiRuleSave {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    Complete-GuiRuleGridEdit
    $r = Save-CnRulesState -State $st
    if ([bool]$r.Ok) {
        Show-GuiToast ((($T.RuleSaved) -f [string]$r.Path, ([string]$r.Json).Length)) 4
        Update-GuiRules
    } else {
        [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleSaveFail) -f [string]$r.Error), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
    }
}

function Invoke-GuiRuleReload {
    $T = $script:GuiTextCur
    $st = $script:GuiRuleState
    if ($null -ne $st -and [bool]$st.Dirty) {
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, [string]$T.RuleReloadAsk, [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
    }
    $selId = ''
    if ($null -ne $script:GuiRuleSelItem) { $selId = [string]$script:GuiRuleSelItem.Vendor }
    $script:GuiRuleState = $null
    $script:GuiRuleSelItem = $null
    $newSt = Get-GuiRuleState
    if ($null -ne $newSt -and $selId) {
        foreach ($it in $newSt.Items) {
            if ($null -ne $it -and [string]$it.Vendor -eq $selId) { $script:GuiRuleSelItem = $it; break }
        }
    }
    Update-GuiRules
}

function Invoke-GuiRuleRestore {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    Complete-GuiRuleGridEdit
    $id = ([string]$it.Vendor).Trim().ToLowerInvariant()
    $fresh = $null
    try { $fresh = New-CnRuleEditorState -File (Get-CnVendorRulesFile) } catch { $fresh = $null }
    $freshItem = $null
    if ($null -ne $fresh) {
        foreach ($fi in $fresh.Items) {
            if ($null -ne $fi -and ([string]$fi.Vendor).Trim().ToLowerInvariant() -eq $id) { $freshItem = $fi; break }
        }
    }
    if ($null -ne $freshItem) {
        $idx = $st.Items.IndexOf($it)
        if ($idx -ge 0) { $st.Items[$idx] = $freshItem } else { [void]$st.Items.Add($freshItem) }
        $script:GuiRuleSelItem = $freshItem
        $st.Dirty = $true
        Show-GuiToast ((($T.RuleRestored) -f [string]$freshItem.Vendor)) 4
        Update-GuiRules
        return
    }
    $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleRestoreRemoveAsk) -f [string]$it.Vendor), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
    if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
    $removedId = [string]$it.Vendor
    [void]$st.Items.Remove($it)
    $script:GuiRuleSelItem = $null
    $st.Dirty = $true
    Show-GuiToast ((($T.RuleRestoreRemoved) -f $removedId)) 4
    Update-GuiRules
}

function Invoke-GuiRuleConvert {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or -not [bool]$st.Legacy) { return }
    Convert-CnLegacyStateToV2 -State $st
    Show-GuiToast ([string]$T.RuleConverted) 4
    Update-GuiRules
}

function Invoke-GuiRuleTest {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    Complete-GuiRuleGridEdit
    $vendor = $null
    try { $vendor = ConvertFrom-CnEditorVendor -Item $it } catch { Show-GuiToast (($T.ErrorToast) -f $_.Exception.Message) 5; return }
    $label = if ($it.Display) { [string]$it.Display } else { [string]$it.Vendor }
    $res = $null
    try { $res = Invoke-CnVendorRuleTest -Vendor $vendor -Label $label } catch { Show-GuiToast (($T.ErrorToast) -f $_.Exception.Message) 5; return }
    if ($null -eq $res) { return }
    $ruleRes = @($res.RuleResults)
    $total = $ruleRes.Count
    $hitCount = 0
    foreach ($rr in $ruleRes) { if ([bool]$rr.Hit) { $hitCount++ } }
    $lines = [System.Collections.Generic.List[string]]::new()
    if ([bool]$res.Present) {
        [void]$lines.Add((($T.RuleTestPresent) -f $label))
    } else {
        [void]$lines.Add((($T.RuleTestAbsent) -f $label, $hitCount, $total))
    }
    foreach ($rr in $ruleRes) {
        $mark = if ([bool]$rr.Hit) { [string]$T.RuleTestHitMark } else { [string]$T.RuleTestMissMark }
        $desc = ('[{0}] {1}' -f [string]$rr.Type, [string]$rr.Target)
        if ([bool]$rr.Hit) {
            $size = if ([double]$rr.SizeMB -gt 0) { ('  {0:N1} MB' -f [double]$rr.SizeMB) } else { '' }
            [void]$lines.Add(('  [{0}] {1} -> {2}  [{3}]{4}' -f $mark, $desc, [string]$rr.HitTarget, [string]$rr.Severity, $size))
        } else {
            [void]$lines.Add(('  [{0}] {1}' -f $mark, $desc))
        }
    }
    if ($total -eq 0) { [void]$lines.Add([string]$T.RuleTestNoRules) }
    $refs['TxtRuleTestOut'].Text = [string]::Join([Environment]::NewLine, $lines.ToArray())
    Show-GuiToast ([string]$lines[0]) 4
}

function Invoke-GuiRuleNewVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $existing = @{}
    foreach ($it in $st.Items) { if ($null -ne $it) { $existing[([string]$it.Vendor).ToLowerInvariant()] = $true } }
    $n = 1
    $id = 'custom1'
    while ($existing.ContainsKey($id.ToLowerInvariant())) { $n++; $id = 'custom' + [string]$n }
    $raw = [pscustomobject]@{ vendor = $id; display = [string]$T.RuleNewVendor; presence = [pscustomobject]@{}; rules = @() }
    $item = ConvertTo-CnEditorVendor -Vendor $raw -Origin 'custom' -Enabled $true
    $st.Dirty = $true
    [void]$st.Items.Add($item)
    $script:GuiRuleSelItem = $item
    Update-GuiRules
}

function Invoke-GuiRuleCloneVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $src = $script:GuiRuleSelItem
    if ($null -eq $src) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    if ([string]$src.Origin -eq 'builtin') {
        # 内置厂商：原地转为可编辑覆盖项（保存时写入 vendors 覆盖内置）
        $src.Origin = 'override'
        $st.Dirty = $true
        Show-GuiToast ([string]$T.RuleCloned) 4
        Update-GuiRules
        return
    }
    $existing = @{}
    foreach ($it in $st.Items) { if ($null -ne $it) { $existing[([string]$it.Vendor).ToLowerInvariant()] = $true } }
    $baseId = [string]$src.Vendor
    $n = 2
    $newId = $baseId + '_copy'
    while ($existing.ContainsKey($newId.ToLowerInvariant())) { $newId = $baseId + '_copy' + [string]$n; $n++ }
    $raw = ConvertFrom-CnEditorVendor -Item $src
    $raw['vendor'] = $newId
    $raw['display'] = ([string]$src.Display + ' (' + [string]$T.RuleCopySuffix + ')')
    $item = ConvertTo-CnEditorVendor -Vendor $raw -Origin 'custom' -Enabled $true
    $st.Dirty = $true
    [void]$st.Items.Add($item)
    $script:GuiRuleSelItem = $item
    Update-GuiRules
}

function Invoke-GuiRuleDeleteVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    $id = [string]$it.Vendor
    $isBuiltin = $st.BuiltinMap.ContainsKey($id.ToLowerInvariant())
    if ($isBuiltin) {
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleDeleteBuiltinAsk) -f $id), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        $it.Enabled = $false
        $st.Dirty = $true
    } else {
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleDeleteAsk) -f $id), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        [void]$st.Items.Remove($it)
        $script:GuiRuleSelItem = $null
        $st.Dirty = $true
    }
    Update-GuiRules
}

function Invoke-GuiRuleToggleVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    $it.Enabled = (-not [bool]$it.Enabled)
    $st.Dirty = $true
    Update-GuiRules
}

function Invoke-GuiRuleAddRow {
    $refs = $script:GuiRefs
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $refs -or $null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    if ([string]$it.Origin -eq 'builtin' -or [string]$it.Origin -eq 'legacy') { return }
    Complete-GuiRuleGridEdit
    $row = New-GuiRuleRow
    $row.Type = 'folder'
    $row.Hive = ''
    $row.Path = ''
    $row.Name = ''
    $row.Severity = 'Medium'
    $row.Note = ''
    [void]$it.Rules.Add($row)
    $st.Dirty = $true
    $refs['RuleGrid'].ItemsSource = $null
    $refs['RuleGrid'].ItemsSource = $it.Rules
    try { $refs['RuleGrid'].ScrollIntoView($row) } catch { }
}

function Invoke-GuiRuleDelRow {
    $refs = $script:GuiRefs
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $refs -or $null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { return }
    if ([string]$it.Origin -eq 'builtin' -or [string]$it.Origin -eq 'legacy') { return }
    Complete-GuiRuleGridEdit
    $grid = $refs['RuleGrid']
    $row = $grid.SelectedItem
    if ($null -eq $row) { Show-GuiToast ([string]$T.RuleRowNeedSelect) 3; return }
    [void]$it.Rules.Remove($row)
    $st.Dirty = $true
    $grid.ItemsSource = $null
    $grid.ItemsSource = $it.Rules
    Set-GuiRuleButtons -Item $it -Locked $false -LegacyFile $false
}

function Initialize-GuiRuleGrid {
    param([hashtable]$T)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['RuleGrid']
    if ($null -eq $grid) { return }
    $grid.Columns.Clear()
    $defs = @(
        @{ H = $T.RuleColType; B = 'Type'; W = 86 },
        @{ H = $T.RuleColHive; B = 'Hive'; W = 58 },
        @{ H = $T.RuleColPath; B = 'Path'; W = 190 },
        @{ H = $T.RuleColName; B = 'Name'; W = 96 },
        @{ H = $T.RuleColSeverity; B = 'Severity'; W = 70 },
        @{ H = $T.RuleColNote; B = 'Note'; W = 100; Star = $true }
    )
    foreach ($d in $defs) {
        $col = New-Object System.Windows.Controls.DataGridTextColumn
        $col.Header = [string]$d.H
        $col.Binding = New-Object System.Windows.Data.Binding([string]$d.B)
        if ($d.ContainsKey('Star') -and [bool]$d.Star) {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]1, [System.Windows.Controls.DataGridLengthUnitType]::Star)
            $col.MinWidth = 100
        } else {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]$d.W)
            $col.MinWidth = [double]$d.W
            $col.MaxWidth = [double]$d.W
        }
        $grid.Columns.Add($col)
    }
}

# ── [M2] 体检视图安全审计面板 + 后台任务 ──
function Start-GuiAuditJob {
    if ($null -ne $script:GuiAuditJob) { return }
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $job = Start-GuiBackground -ScriptText $script:GuiAuditRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue)
    $job.Type = 'audit'
    $script:GuiAuditJob = $job
    $script:GuiAuditResult = $null
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['AuditList']) { $refs['AuditList'].Children.Clear() }
    Update-GuiAuditPanel
}

function Update-GuiAuditPanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    if ($null -ne $refs['BtnHealthAudit']) { $refs['BtnHealthAudit'].IsEnabled = ($null -eq $script:GuiAuditJob -and $null -eq $script:GuiJob) }
    $panel = $refs['AuditList']
    if ($null -eq $panel) { return }
    if ($null -eq $refs['TxtAuditSummary']) { return }
    if ($null -ne $script:GuiAuditJob) { $refs['TxtAuditSummary'].Text = [string]$T.AuditRunning; return }
    $res = $script:GuiAuditResult
    if ($null -eq $res) {
        $panel.Children.Clear()
        $refs['TxtAuditSummary'].Text = [string]$T.AuditIdle
        return
    }
    $panel.Children.Clear()
    $total = [int]$res.Total
    $tagged = [int]$res.Tagged
    $fmt = '{0} / {1} / {2:N2}'
    if ($null -ne $L -and $L.ContainsKey('AuditCliSummary')) { $fmt = [string]$L.AuditCliSummary }
    $refs['TxtAuditSummary'].Text = ($fmt -f $total, $tagged, [double]$res.Elapsed)
    if ($total -eq 0) {
        $txt = 'No startup items.'
        if ($null -ne $L -and $L.ContainsKey('AuditCliEmpty')) { $txt = [string]$L.AuditCliEmpty }
        [void]$panel.Children.Add((New-GuiText -Text $txt -Size 12.5 -Color '#69727D'))
        return
    }
    if ($tagged -eq 0) {
        $txt = 'No flagged startup items.'
        if ($null -ne $L -and $L.ContainsKey('AuditCliNone')) { $txt = [string]$L.AuditCliNone }
        [void]$panel.Children.Add((New-GuiText -Text $txt -Size 12.5 -Color '#12683F'))
        return
    }
    $shown = 0
    foreach ($e in @($res.Results)) {
        if ($shown -ge 200) { break }
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sp = New-Object System.Windows.Controls.StackPanel
        $head = New-Object System.Windows.Controls.StackPanel
        $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        foreach ($tg in @($e.Tags)) {
            $lbl = Get-AuditTagLabel -Id ([string]$tg.Id) -L $L
            [void]$head.Children.Add((New-GuiPill -Text $lbl -Bg '#FDF1DF' -Fg '#8A5308'))
        }
        [void]$sp.Children.Add($head)
        [void]$sp.Children.Add((New-GuiText -Text (('[' + [string]$e.Source + '] ' + [string]$e.Name)) -Size 12.5 -Weight 'SemiBold'))
        if (-not [string]::IsNullOrWhiteSpace([string]$e.Command)) {
            [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Command) -Size 11.5 -Color '#46525E' -Top 2 -Font (Get-GuiFontStack -Kind 'mono')))
        }
        foreach ($tg in @($e.Tags)) {
            if ([string]::IsNullOrWhiteSpace([string]$tg.Detail)) { continue }
            $lbl = Get-AuditTagLabel -Id ([string]$tg.Id) -L $L
            [void]$sp.Children.Add((New-GuiText -Text ('- ' + $lbl + ': ' + [string]$tg.Detail) -Size 11.5 -Color '#69727D' -Top 1))
        }
        $card.Child = $sp
        [void]$panel.Children.Add($card)
        $shown++
    }
}

# ── [M1] 空间分析视图（按需后台、只读统计；可勾选 24h 前文件走既有清理管线） ──
function Start-GuiSpaceJob {
    if ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['TxtSpaceSummary']) {
        $refs['TxtSpaceSummary'].Text = [string]$T.SpaceBusy
    }
    $script:GuiSpaceResult = $null
    $job = Start-GuiBackground -ScriptText $script:GuiSpaceRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue)
    $job.Type = 'space'
    $script:GuiSpaceJob = $job
    Update-GuiSpacePanel
}

function Update-GuiSpaceButtons {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $busy = ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob)
    $res = $script:GuiSpaceResult
    $cats = if ($null -ne $res) { @($res.Categories) } else { @() }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $sel = Get-SpaceSelectionSummary -Categories $cats -Selected $script:GuiSpaceSelected
    if ($null -ne $refs['BtnSpaceClean']) { $refs['BtnSpaceClean'].IsEnabled = (-not $busy -and [bool]$sel.HasSelection) }
    if ($null -ne $refs['BtnSpaceSelectAll']) { $refs['BtnSpaceSelectAll'].IsEnabled = (-not $busy -and $null -ne $res) }
    if ($null -ne $refs['BtnSpaceSelectNone']) { $refs['BtnSpaceSelectNone'].IsEnabled = (-not $busy -and [bool]$sel.HasSelection) }
}

function Update-GuiSpaceCardStates {
    $nodes = $script:GuiSpaceCardNodes
    if ($null -eq $nodes) { return }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    foreach ($id in @($nodes.Keys)) {
        $n = $nodes[$id]
        $key = [string]$id
        $sel = ($script:GuiSpaceSelected.ContainsKey($key) -and [bool]$script:GuiSpaceSelected[$key])
        if ($null -ne $n.Check) { $n.Check.IsChecked = $sel }
        if ($sel) {
            $n.Card.Background = New-GuiBrush '#EAF6F7'
            $n.Card.BorderBrush = New-GuiBrush '#0A5D63'
        } else {
            if ([bool]$n.Selectable) { $n.Card.Background = New-GuiBrush '#FFFFFF' } else { $n.Card.Background = New-GuiBrush '#FAFBFC' }
            $n.Card.BorderBrush = New-GuiBrush '#E3E7EC'
        }
    }
    Update-GuiSpaceButtons
}

function Invoke-GuiSpaceCardClick {
    param([string]$Id)
    if ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob) { return }
    $res = $script:GuiSpaceResult
    if ($null -eq $res) { return }
    $cat = $null
    foreach ($c in @($res.Categories)) { if ([string]$c.Id -eq $Id) { $cat = $c; break } }
    if ($null -eq $cat) { return }
    if (-not [bool]$cat.Cleanable -or [int]$cat.OldFiles -le 0) { return }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $cur = ($script:GuiSpaceSelected.ContainsKey($Id) -and [bool]$script:GuiSpaceSelected[$Id])
    $script:GuiSpaceSelected[$Id] = (-not $cur)
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Clear-GuiSpaceSelection {
    $script:GuiSpaceSelected = @{}
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Set-GuiSpaceSelectionAll {
    if ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob) { return }
    $script:GuiSpaceSelected = @{}
    $res = $script:GuiSpaceResult
    if ($null -ne $res) {
        foreach ($c in @($res.Categories)) {
            if ([bool]$c.Cleanable -and [int]$c.OldFiles -gt 0) { $script:GuiSpaceSelected[[string]$c.Id] = $true }
        }
    }
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Update-GuiSpaceImpactBody {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    $body = $refs['ImpactBody']
    if ($null -eq $body) { return }
    $body.Children.Clear()
    $res = $script:GuiSpaceResult
    $busy = ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob)
    $refs['TxtImpactTitle'].Text = [string]$T.ImpactTitle
    $refs['BtnImpactClear'].Content = [string]$T.ClearSel
    $refs['BtnImpactClean'].Content = [string]$T.SpaceCleanBtn
    $refs['BtnImpactClean'].ToolTip = [string]$T.SpaceImpactHint
    if ($null -eq $res) {
        $refs['BtnImpactClear'].IsEnabled = $false
        $refs['BtnImpactClean'].IsEnabled = $false
        [void]$body.Children.Add((New-GuiText -Text ([string]$T.SpaceImpactEmpty) -Size 12.5 -Color '#69727D'))
        return
    }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $sel = Get-SpaceSelectionSummary -Categories @($res.Categories) -Selected $script:GuiSpaceSelected
    if (-not [bool]$sel.HasSelection) {
        $refs['BtnImpactClear'].IsEnabled = $false
        $refs['BtnImpactClean'].IsEnabled = $false
        [void]$body.Children.Add((New-GuiText -Text ([string]$T.SpaceImpactNone) -Size 12.5 -Color '#69727D'))
        return
    }
    $refs['BtnImpactClear'].IsEnabled = $true
    $refs['BtnImpactClean'].IsEnabled = (-not $busy)
    [void]$body.Children.Add((New-GuiText -Text ($T.ImpactSummary -f [int]$sel.Files, [double]$sel.SizeMB) -Size 19 -Weight 'SemiBold' -Bottom 4))
    [void]$body.Children.Add((New-GuiText -Text ([string]$T.ImpactCats) -Size 11.5 -Color '#69727D' -Top 10 -Bottom 2))
    $wrap = New-Object System.Windows.Controls.WrapPanel
    foreach ($c in @($sel.Categories)) {
        $lbl = Get-SpaceCategoryLabel -Id ([string]$c.Id) -L $L
        [void]$wrap.Children.Add((New-GuiPill -Text ('{0}×{1}' -f $lbl, [int]$c.OldFiles) -Bg '#EEF2F6' -Fg '#3D4854'))
    }
    [void]$body.Children.Add($wrap)
    [void]$body.Children.Add((New-GuiText -Text ([string]$T.ImpactKinds) -Size 11.5 -Color '#69727D' -Top 8 -Bottom 2))
    $wrap2 = New-Object System.Windows.Controls.WrapPanel
    [void]$wrap2.Children.Add((New-GuiPill -Text ('{0}×{1}' -f [string]$T.SpaceImpactRecycle, [int]$sel.Files) -Bg '#E7F3F4' -Fg '#0A5D63'))
    [void]$body.Children.Add($wrap2)
    [void]$body.Children.Add((New-GuiInfoBar -Text ([string]$T.ImpactNoAdmin) -Bg '#E7F5EC' -Fg '#12683F' -Border '#CDE8D8'))
    $big = New-Object System.Collections.Generic.List[object]
    foreach ($f in @($res.TopFiles)) {
        if (-not [bool]$f.Cleanable) { continue }
        if ([double]$f.SizeMB -lt 1024) { continue }
        $fid = [string]$f.Category
        if (-not $script:GuiSpaceSelected.ContainsKey($fid) -or -not [bool]$script:GuiSpaceSelected[$fid]) { continue }
        [void]$big.Add($f)
    }
    if ($big.Count -gt 0) {
        $names = @(); $n = 0
        foreach ($f in $big) {
            if ($n -ge 3) { break }
            $names += [System.IO.Path]::GetFileName([string]$f.Path)
            $n++
        }
        $nameText = $names -join ', '
        if ($big.Count -gt 3) { $nameText = $nameText + '…' }
        [void]$body.Children.Add((New-GuiText -Text ([string]$T.ImpactBig) -Size 11.5 -Color '#69727D' -Top 12 -Bottom 2))
        [void]$body.Children.Add((New-GuiInfoBar -Text ($T.ImpactBigWarn -f $nameText) -Bg '#FDE8EC' -Fg '#A3243D' -Border '#F5C7CF'))
    }
    [void]$body.Children.Add((New-GuiInfoBar -Text ([string]$T.SpaceImpactHint) -Bg '#FDF6E7' -Fg '#8A5308' -Border '#F1DFC0'))
}

function Update-GuiSpacePanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    $busy = ($null -ne $script:GuiSpaceJob)
    $res = $script:GuiSpaceResult
    $refs['BtnSpaceRun'].IsEnabled = (-not $busy -and $null -eq $script:GuiJob)
    $refs['BtnSpaceRun'].Content = [string]$T.SpaceRunBtn
    if ($null -ne $res -and $T.ContainsKey('SpaceRunBtnAgain')) { $refs['BtnSpaceRun'].Content = [string]$T.SpaceRunBtnAgain }
    $catPanel = $refs['SpaceCatList']
    $topPanel = $refs['SpaceTopList']
    if ($null -eq $catPanel -or $null -eq $topPanel) { return }
    $catPanel.Children.Clear()
    $topPanel.Children.Clear()
    $script:GuiSpaceCardNodes = @{}
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    if ($null -eq $res) {
        if (-not $busy) { $refs['TxtSpaceSummary'].Text = [string]$T.SpaceIdle }
        Update-GuiSpaceButtons
        Update-GuiImpactBody
        return
    }
    $sum = [string]$T.SpaceSummary -f [int]$res.Categories.Count, [double]$res.TotalSizeMB, [double]$res.CleanableSizeMB, [int]$res.CleanableFiles, [int]$res.CleanHours, [double]$res.Elapsed
    if ([bool]$res.Truncated) { $sum = $sum + '  ' + [string]$T.SpaceTruncated }
    $refs['TxtSpaceSummary'].Text = $sum
    foreach ($c in @($res.Categories)) {
        $id = [string]$c.Id
        $selectable = ([bool]$c.Cleanable -and [int]$c.OldFiles -gt 0)
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $card.Tag = $id
        $sp = New-Object System.Windows.Controls.StackPanel
        $head = New-Object System.Windows.Controls.StackPanel
        $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $chk = New-Object System.Windows.Controls.CheckBox
        $chk.IsHitTestVisible = $false
        $chk.Focusable = $false
        $chk.Margin = [System.Windows.Thickness]::new(0, 0, 8, 0)
        $chk.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        if ([bool]$c.Cleanable) {
            $chk.IsEnabled = $selectable
            $chk.IsChecked = ($selectable -and $script:GuiSpaceSelected.ContainsKey($id) -and [bool]$script:GuiSpaceSelected[$id])
        } else {
            $chk.Visibility = [System.Windows.Visibility]::Collapsed
        }
        [void]$head.Children.Add($chk)
        [void]$head.Children.Add((New-GuiText -Text (Get-SpaceCategoryLabel -Id $id -L $L) -Size 13 -Weight 'SemiBold'))
        $tag = [string]$T.SpaceReadOnlyTag; $bg = '#EEF2F6'; $fg = '#3D4854'
        if ([bool]$c.HintOnly) { $tag = [string]$T.SpaceHintTag; $bg = '#FDF1DF'; $fg = '#8A5308' }
        elseif ([bool]$c.Cleanable -and [int]$c.OldFiles -gt 0) { $tag = [string]$T.SpaceCleanableTag; $bg = '#E2F2F3'; $fg = '#0A5D63' }
        elseif ([bool]$c.Cleanable) { $tag = [string]$T.SpaceNoOldFiles; $bg = '#EEF2F6'; $fg = '#69727D' }
        [void]$head.Children.Add((New-GuiPill -Text $tag -Bg $bg -Fg $fg))
        if ([bool]$c.Truncated) { [void]$head.Children.Add((New-GuiPill -Text ([string]$T.SpaceTruncated) -Bg '#FDE8EC' -Fg '#A3243D')) }
        [void]$sp.Children.Add($head)
        $fmtFiles = if ($L.ContainsKey('SpaceCatFiles')) { [string]$L.SpaceCatFiles } else { '{0:N1} MB · {1} files' }
        $line = $fmtFiles -f [double]$c.SizeMB, [int]$c.Files
        if ([bool]$c.Cleanable) {
            $fmtOld = if ($L.ContainsKey('SpaceCatOldFiles')) { [string]$L.SpaceCatOldFiles } else { 'Can clean: {0} old files / {1:N1} MB' }
            $line = $line + '  |  ' + ($fmtOld -f [int]$c.OldFiles, [double]$c.OldSizeMB)
        }
        [void]$sp.Children.Add((New-GuiText -Text $line -Size 12 -Color '#4B5763' -Top 3))
        if ([string]$c.Path) {
            $ptb = New-GuiText -Text ([string]$c.Path) -Size 11 -Color '#69727D' -Top 2 -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false
            $ptb.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
            $ptb.ToolTip = [string]$c.Path
            [void]$sp.Children.Add($ptb)
        }
        $card.Child = $sp
        if ($selectable) {
            $card.Cursor = [System.Windows.Input.Cursors]::Hand
            $card.Add_MouseLeftButtonDown({ param($s, $e) Invoke-GuiSpaceCardClick -Id ([string]$s.Tag) })
        } else {
            $card.Background = New-GuiBrush '#FAFBFC'
        }
        $script:GuiSpaceCardNodes[$id] = @{ Card = $card; Check = $chk; Selectable = $selectable }
        [void]$catPanel.Children.Add($card)
    }
    $top = @($res.TopFiles)
    if ($top.Count -eq 0) {
        [void]$topPanel.Children.Add((New-GuiText -Text ([string]$T.SpaceTopEmpty) -Size 12.5 -Color '#69727D'))
    } else {
        for ($i = 0; $i -lt $top.Count; $i++) {
            $f = $top[$i]
            $row = New-Object System.Windows.Controls.StackPanel
            $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 7)
            $headTxt = ('{0,2}. {1,9:N1} MB  ·  {2}' -f ($i + 1), [double]$f.SizeMB, (Get-SpaceCategoryLabel -Id ([string]$f.Category) -L $L))
            [void]$row.Children.Add((New-GuiText -Text $headTxt -Size 12 -Color $(if ([bool]$f.Cleanable) { '#0A5D63' } else { '#4B5763' }) -Wrap $false))
            $ptb = New-GuiText -Text ([string]$f.Path) -Size 11 -Color '#69727D' -Top 1 -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false
            $ptb.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
            $ptb.ToolTip = [string]$f.Path
            [void]$row.Children.Add($ptb)
            [void]$topPanel.Children.Add($row)
        }
    }
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Invoke-GuiSpaceClean {
    if ($null -ne $script:GuiJob -or $null -ne $script:GuiSpaceJob) { return }
    $T = $script:GuiTextCur
    $res = $script:GuiSpaceResult
    if ($null -eq $res) { Show-GuiToast ([string]$T.SpaceCleanSelectOne) 4; return }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $sel = Get-SpaceSelectionSummary -Categories @($res.Categories) -Selected $script:GuiSpaceSelected
    if (-not [bool]$sel.HasSelection) { Show-GuiToast ([string]$T.SpaceCleanSelectOne) 4; return }
    $catIds = @()
    foreach ($c in @($sel.Categories)) { $catIds += [string]$c.Id }
    $found = Get-SpaceCleanableFindings -Categories $catIds -CleanHours 24 -MaxFiles 20000 -L $script:GuiLangTable
    $items = @($found.Findings)
    if ($items.Count -eq 0) { Show-GuiToast ([string]$T.SpaceCleanNothing) 4; return }
    $mb = [math]::Round((($items | Measure-Object SizeMB -Sum).Sum), 1)
    Show-GuiToast (([string]$T.SpaceCleanToast) -f $items.Count, $mb) 4
    Show-GuiConfirm -Items $items
}

# ── [M3] Appx 孤儿目录审计（只读 + 打开目录，不删除） ──
function Start-GuiAppxJob {
    if ($null -ne $script:GuiAppxJob -or $null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['TxtAppxSummary']) { $refs['TxtAppxSummary'].Text = [string]$T.AppxRunning }
    $script:GuiAppxResult = $null
    $job = Start-GuiBackground -ScriptText $script:GuiAppxRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'appx'
    $script:GuiAppxJob = $job
    Update-GuiAppxPanel
}

function Update-GuiAppxPanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    if ($null -ne $refs['BtnHealthAppx']) { $refs['BtnHealthAppx'].IsEnabled = ($null -eq $script:GuiAppxJob -and $null -eq $script:GuiJob) }
    $panel = $refs['AppxList']
    if ($null -eq $panel) { return }
    $panel.Children.Clear()
    $res = $script:GuiAppxResult
    if ($null -ne $script:GuiAppxJob) { return }
    if ($null -eq $res) { return }
    $scope = if ([string]$res.Scope -eq 'AllUsers') { [string]$L.AppxScopeAll } else { [string]$L.AppxScopeUser }
    $fmt = if ($L.ContainsKey('AppxSummary')) { [string]$L.AppxSummary } else { '{0} / {1} / {2} / {3} / {4}' }
    $sum = $fmt -f $scope, [int]$res.Total, [int]$res.ThirdParty, [int]$res.Whitelisted, [int]$res.Orphans, [double]$res.Elapsed
    if ([bool]$res.Degraded) {
        $msg = if ([string]$res.DegradeReason -eq 'AllUsersFailed') { [string]$L.AppxDegradedFail } else { [string]$L.AppxDegradedAdmin }
        $sum = $sum + '  ' + $msg
    }
    $refs['TxtAppxSummary'].Text = $sum
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($p in @($res.Packages)) {
        [void]$items.Add(@{ Title = [string]$p.Name; Sub = [string]$p.Publisher; Path = [string]$p.InstallLocation; HasVhdx = [bool]$p.HasVhdx; Orphan = $false })
    }
    foreach ($o in @($res.OrphanDirs)) {
        [void]$items.Add(@{ Title = [string]$o.Name; Sub = [string]$L.AppxOrphanTitle; Path = [string]$o.Path; HasVhdx = [bool]$o.HasVhdx; Orphan = $true })
    }
    if ($items.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.AppxNone) -Size 12.5 -Color '#69727D'))
        return
    }
    $shown = 0
    foreach ($it in $items) {
        if ($shown -ge 120) { break }
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text ([string]$it.Title) -Size 12.5 -Weight 'SemiBold'))
        if ([string]$it.Sub) { [void]$sp.Children.Add((New-GuiText -Text ([string]$it.Sub) -Size 11.5 -Color '#69727D' -Top 2)) }
        if ([string]$it.Path) { [void]$sp.Children.Add((New-GuiText -Text ([string]$it.Path) -Size 11.5 -Color '#46525E' -Top 2 -Font (Get-GuiFontStack -Kind 'mono'))) }
        if ([bool]$it.HasVhdx) { [void]$sp.Children.Add((New-GuiText -Text ('! ' + [string]$L.AppxVhdxHint) -Size 11.5 -Color '#8A5308' -Top 2)) }
        if ([string]$it.Path -and (Test-Path -LiteralPath $it.Path -ErrorAction SilentlyContinue)) {
            $row = New-Object System.Windows.Controls.StackPanel
            $row.Orientation = [System.Windows.Controls.Orientation]::Horizontal
            $row.Margin = [System.Windows.Thickness]::new(0, 6, 0, 0)
            $btn = New-GuiButton -Text ([string]$T.AppxOpenDir) -StyleKey 'BtnSmallStyle'
            $btn.Tag = [string]$it.Path
            $btn.Add_Click({
                param($s, $e)
                $p = [string]$s.Tag
                if ($p -and (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) {
                    $fake = [pscustomobject]@{ Target = $p; RemoveData = $null }
                    $loc = Get-GuiOpenLocation -Item $fake
                    if ($null -ne $loc -and $loc.Path) { Start-Process explorer.exe -ArgumentList ('"' + $loc.Path + '"') }
                }
            })
            [void]$row.Children.Add($btn)
            [void]$sp.Children.Add($row)
        }
        $card.Child = $sp
        [void]$panel.Children.Add($card)
        $shown++
    }
}

# ── [M5] 字体 / 文件关联只读审计 ──
function Start-GuiAssocJob {
    if ($null -ne $script:GuiAssocJob -or $null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['TxtAssocSummary']) { $refs['TxtAssocSummary'].Text = [string]$T.AssocRunning }
    $script:GuiAssocResult = $null
    $job = Start-GuiBackground -ScriptText $script:GuiAssocRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'assoc'
    $script:GuiAssocJob = $job
    Update-GuiAssocPanel
}

function Update-GuiAssocPanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ($null -ne $refs['BtnHealthAssoc']) { $refs['BtnHealthAssoc'].IsEnabled = ($null -eq $script:GuiAssocJob -and $null -eq $script:GuiJob) }
    $panel = $refs['AssocList']
    if ($null -eq $panel) { return }
    $panel.Children.Clear()
    $res = $script:GuiAssocResult
    if ($null -ne $script:GuiAssocJob -or $null -eq $res) { return }
    $refs['TxtAssocSummary'].Text = ([string]$T.AssocSummary -f [int]$res.Count, [double]$res.Elapsed)
    if ([int]$res.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.AssocNone) -Size 12.5 -Color '#69727D'))
        return
    }
    $shown = 0
    foreach ($e in @($res.Entries)) {
        if ($shown -ge 40) { break }
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Title) -Size 12.5 -Weight 'SemiBold'))
        [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Target) -Size 11.5 -Color '#46525E' -Top 2 -Font (Get-GuiFontStack -Kind 'mono')))
        [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Detail) -Size 11.5 -Color '#69727D' -Top 2))
        $card.Child = $sp
        [void]$panel.Children.Add($card)
        $shown++
    }
    if ([bool]$res.Truncated) { [void]$panel.Children.Add((New-GuiText -Text ([string]$T.AssocTruncated) -Size 11.5 -Color '#8A5308' -Top 4)) }
}

# ── [M9] 体检页顶部评分卡 + 扣分明细 + 最近 12 次趋势 + 战报 ──
function Update-GuiHealthScore {
    $refs = $script:GuiRefs
    if ($null -eq $refs -or $null -eq $refs['HealthScoreCard']) { return }
    $card = $refs['HealthScoreCard']
    $card.Children.Clear()
    $L = $script:GuiLangTable
    $T = $script:GuiTextCur
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        [void]$card.Children.Add((New-GuiText -Text ([string]$T.HealthEmpty) -Size 13 -Color '#69727D'))
        return
    }
    $score = Get-HealthScore -Items $script:GuiItems
    $trend = @(Get-ScanHistoryTrend -Max 12)
    $battle = Get-CleanBattleReport
    $gradeKey = 'HealthGrade' + [string]$score.Grade
    $gradeLbl = if ($L.ContainsKey($gradeKey)) { [string]$L[$gradeKey] } else { [string]$score.Grade }
    $border = New-Object System.Windows.Controls.Border
    $border.Background = New-GuiBrush '#FFFFFF'
    $border.BorderBrush = New-GuiBrush '#E3E7EC'
    $border.BorderThickness = [System.Windows.Thickness]::new(1)
    $border.CornerRadius = [System.Windows.CornerRadius]::new(9)
    $border.Padding = [System.Windows.Thickness]::new(16, 13, 16, 13)
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GuiText -Text ([string]$L.HealthScoreTitle) -Size 14.5 -Weight 'SemiBold'))
    $head = New-Object System.Windows.Controls.StackPanel
    $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
    [void]$head.Children.Add((New-GuiText -Text ([string]$score.Score + ' / 100') -Size 22 -Weight 'Bold' -Color '#0A5D63' -Top 4))
    $bg = '#EEF2F6'; $fg = '#3D4854'
    if ($score.Score -ge 90) { $bg = '#E7F5EC'; $fg = '#12683F' }
    elseif ($score.Score -lt 50) { $bg = '#FDE8EC'; $fg = '#A3243D' }
    $pill = New-GuiPill -Text $gradeLbl -Bg $bg -Fg $fg
    $pill.Margin = [System.Windows.Thickness]::new(10, 8, 0, 0)
    [void]$head.Children.Add($pill)
    [void]$sp.Children.Add($head)
    $bar = New-Object System.Windows.Controls.ProgressBar
    $bar.Maximum = 100; $bar.Value = [double]$score.Score; $bar.Height = 8
    $bar.Margin = [System.Windows.Thickness]::new(0, 8, 0, 0)
    [void]$sp.Children.Add($bar)
    $fmt = if ($L.ContainsKey('HealthScoreLine')) { [string]$L.HealthScoreLine } else { '{0} ({1}) · {2} items · {3:N1} MB' }
    [void]$sp.Children.Add((New-GuiText -Text ($fmt -f [int]$score.Score, $gradeLbl, [int]$score.Count, [double]$score.SizeMB) -Size 12 -Color '#4B5763' -Top 6))
    if (@($score.Details).Count -eq 0) {
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + [string]$L.HealthScoreClean) -Size 12 -Color '#12683F' -Top 3))
    } else {
        foreach ($d in @($score.Details)) {
            $lbl = Get-HealthScoreDetailLabel -Id ([string]$d.Id) -L $L
            [void]$sp.Children.Add((New-GuiText -Text ('  - ' + $lbl + ': -' + [int]$d.Points) -Size 12 -Color '#8A5308' -Top 2))
        }
    }
    [void]$sp.Children.Add((New-GuiText -Text ([string]$L.HealthTrendTitle) -Size 12.5 -Weight 'SemiBold' -Top 10))
    if (@($trend).Count -eq 0) {
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + [string]$L.HealthTrendEmpty) -Size 11.5 -Color '#69727D' -Top 2))
    } else {
        foreach ($r in @($trend)) {
            $sc = if ($null -eq $r.Score) { [string]$L.HealthTrendLegacy } else { ('{0}' -f [int]$r.Score) }
            $line = ('  {0,-18}  {1,-6} | {2,4} items | {3,8:N1} MB | High {4}' -f [string]$r.Date, $sc, [int]$r.Count, [double]$r.SizeMB, [int]$r.High)
            [void]$sp.Children.Add((New-GuiText -Text $line -Size 11.5 -Color '#4B5763' -Top 1 -Font (Get-GuiFontStack -Kind 'mono')))
        }
    }
    if ($L.ContainsKey('HealthBattleLine')) {
        [void]$sp.Children.Add((New-GuiText -Text ([string]$L.HealthBattleTitle) -Size 12.5 -Weight 'SemiBold' -Top 10))
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + ([string]$L.HealthBattleLine -f [int]$battle.Batches, [int]$battle.Ok, [int]$battle.Fail)) -Size 11.5 -Color '#4B5763' -Top 2))
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + [string]$L.HealthBattleNote) -Size 11 -Color '#69727D' -Top 1))
    }
    $border.Child = $sp
    [void]$card.Children.Add($border)
}

# ── [M8] 备份治理后台任务 ──
function New-GuiButton {
    param([string]$Text, [string]$StyleKey = 'BtnStyle', [double]$PadX = 12, [double]$PadY = 5)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $script:GuiWindow.FindResource($StyleKey)
    $b.Content = $Text
    $b.Padding = [System.Windows.Thickness]::new($PadX, $PadY, $PadX, $PadY)
    return $b
}

function Start-GuiBackupJob {
    param([string]$Action, $Payload)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title ([string]$T.BackupBusyTitle) -Log ('[' + $Action + ']')
    $json = ''
    try { $json = ConvertTo-Json -InputObject $Payload -Depth 6 -Compress } catch { $json = '{}' }
    $job = Start-GuiBackground -ScriptText $script:GuiBackupRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiRoot, $script:GuiQueue, $Action, $json)
    $job.Type = 'backup'
    $script:GuiJob = $job
}

function Update-GuiView {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $v = [string]$script:GuiView
    Set-GuiVisible $refs['ViewScan'] ($v -eq 'scan')
    Set-GuiVisible $refs['ViewTasks'] ($v -eq 'tasks')
    Set-GuiVisible $refs['ViewBackup'] ($v -eq 'backup')
    Set-GuiVisible $refs['ViewIgnore'] ($v -eq 'ignore')
    Set-GuiVisible $refs['ViewRules'] ($v -eq 'rules')
    Set-GuiVisible $refs['ViewSpace'] ($v -eq 'space')
    Set-GuiVisible $refs['ViewExport'] ($v -eq 'export')
    Set-GuiVisible $refs['ViewSchedule'] ($v -eq 'schedule')
    Set-GuiVisible $refs['ViewHealth'] ($v -eq 'health')
    Set-GuiVisible $refs['ViewSnapshot'] ($v -eq 'snapshots')
    Set-GuiVisible $refs['ViewSettings'] ($v -eq 'settings')
    # 影响面面板只在有「待清理选择集」的视图显示（扫描结果 / 空间分析），其余视图隐藏并让出宽度
    $showImpact = ($v -eq 'scan' -or $v -eq 'space')
    Set-GuiVisible $refs['ImpactPanel'] $showImpact
    if ($null -ne $refs['ImpactCol']) {
        if ($showImpact) { $refs['ImpactCol'].Width = [System.Windows.GridLength]::new(318) }
        else { $refs['ImpactCol'].Width = [System.Windows.GridLength]::new(0) }
    }
    if ($v -eq 'tasks') { Update-GuiTasks }
    if ($v -eq 'schedule') { Update-GuiSchedule }
    if ($v -eq 'health') { Update-GuiHealth }
    if ($v -eq 'snapshots') { Update-GuiSnapshots }
    foreach ($pair in @(@('NavScan', 'scan'), @('NavTasks', 'tasks'), @('NavHealth', 'health'), @('NavSnapshots', 'snapshots'), @('NavBackup', 'backup'), @('NavIgnore', 'ignore'), @('NavRules', 'rules'), @('NavSpace', 'space'), @('NavExport', 'export'), @('NavSchedule', 'schedule'), @('NavSettings', 'settings'))) {
        $b = $refs[$pair[0]]
        if ($null -ne $b) {
            if ($v -eq $pair[1]) {
                $b.Background = New-GuiBrush '#DCE9EA'
                $b.Foreground = New-GuiBrush '#0A5D63'
                $b.FontWeight = [System.Windows.FontWeights]::SemiBold
            } else {
                $b.Background = New-GuiBrush '#00000000'
                $b.Foreground = New-GuiBrush '#4B5763'
                $b.FontWeight = [System.Windows.FontWeights]::Normal
            }
        }
    }
    if ($v -eq 'backup') { Update-GuiBackupList }
    elseif ($v -eq 'ignore') { Update-GuiIgnoreList }
    elseif ($v -eq 'rules') { Update-GuiRules }
    elseif ($v -eq 'space') { Update-GuiSpacePanel }
    elseif ($v -eq 'export') { Update-GuiExportInfo }
    elseif ($v -eq 'scan') { Update-GuiImpactBody }
}

function Get-GuiScheduleConfigFromUi {
    # 从界面控件读出计划配置（GUI 与 CLI 共用 wintrash.schedule.json）
    $refs = $script:GuiRefs
    $cfg = Get-ScheduleConfig
    if ($null -eq $refs) { return $cfg }
    $fi = $refs['CmbFreq'].SelectedItem
    if ($null -ne $fi -and $null -ne $fi.Tag) { $cfg.frequency = [string]$fi.Tag }
    $di = $refs['CmbDay'].SelectedItem
    if ($null -ne $di -and $null -ne $di.Tag) { $cfg.day = [int]$di.Tag }
    $wi = $refs['CmbWeekday'].SelectedItem
    if ($null -ne $wi -and $null -ne $wi.Tag) { $cfg.weekday = [int]$wi.Tag }
    $tm = [string]$refs['TxtSchedTime'].Text
    if ($tm.Trim()) { $cfg.time = $tm.Trim() }
    $nm = [string]$refs['TxtSchedName'].Text
    if ($nm.Trim()) { $cfg.taskName = $nm.Trim() }
    $cfg.scanOtherUsers = ($refs['ChkOtherUsers'].IsChecked -eq $true)
    $cfg.enabled = $true
    return $cfg
}

function Update-GuiSchedule {
    # [B3] 计划任务视图：读配置 -> 填控件 + 显示任务状态
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    $cfg = Get-ScheduleConfig

    $cmbF = $refs['CmbFreq']
    $cmbF.Items.Clear()
    $idxF = 0
    $fi = 0
    foreach ($k in @('monthly', 'weekly', 'daily')) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $label = [string]$k
        if ($null -ne $L -and $null -ne $L.SchedFreqs -and $L.SchedFreqs.ContainsKey($k)) { $label = [string]$L.SchedFreqs[$k] }
        $it.Content = $label
        $it.Tag = $k
        [void]$cmbF.Items.Add($it)
        if ($k -eq [string]$cfg.frequency) { $idxF = $fi }
        $fi++
    }
    $cmbF.SelectedIndex = $idxF

    $cmbD = $refs['CmbDay']
    $cmbD.Items.Clear()
    $idxD = 0
    for ($d = 1; $d -le 31; $d++) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $it.Content = [string]$d
        $it.Tag = $d
        [void]$cmbD.Items.Add($it)
        if ($d -eq [int]$cfg.day) { $idxD = $d - 1 }
    }
    $cmbD.SelectedIndex = $idxD

    $cmbW = $refs['CmbWeekday']
    $cmbW.Items.Clear()
    $idxW = 0
    for ($w = 0; $w -le 6; $w++) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $label = [string]$w
        if ($null -ne $L -and $null -ne $L.SchedWeekdays) {
            $lk = [string]$L.SchedWeekdays[[string]$w]
            if ($lk) { $label = $lk }
        }
        $it.Content = $label
        $it.Tag = $w
        [void]$cmbW.Items.Add($it)
        if ($w -eq [int]$cfg.weekday) { $idxW = $w }
    }
    $cmbW.SelectedIndex = $idxW

    $refs['TxtSchedTime'].Text = [string]$cfg.time
    $refs['TxtSchedName'].Text = [string]$cfg.taskName
    $refs['ChkOtherUsers'].IsChecked = ([bool]$cfg.scanOtherUsers)

    $task = $null
    try { $task = Get-ScheduleTask -TaskName ([string]$cfg.taskName) } catch { $task = $null }
    $state = $L.SchedNotExists
    if ($null -ne $task) { $state = $L.SchedExists }
    $summary = ''
    try { $summary = Get-ScheduleSummary -Config $cfg -L $L } catch { $summary = '' }
    $refs['TxtSchedState'].Text = ([string]$cfg.taskName + ' - ' + [string]$state + ' - ' + $summary)
    $refs['TxtSchedKind'].Text = [string]$T.TaskReadOnly
}

function Invoke-GuiScheduleSave {
    # [B3] 保存 wintrash.schedule.json
    $T = $script:GuiTextCur
    try {
        $cfg = Get-GuiScheduleConfigFromUi
        Save-ScheduleConfig -Config $cfg
        Show-GuiToast ($T.SchedSaved -f [string]$script:scheduleFile) 3.5
        Update-GuiSchedule
    } catch {
        Show-GuiToast ($T.SchedFail -f $_.Exception.Message) 5
    }
}

function Invoke-GuiScheduleApply {
    # [B3] 创建 / 更新计划任务（动作永远是 -Action scan）
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    try {
        $cfg = Get-GuiScheduleConfigFromUi
        Save-ScheduleConfig -Config $cfg
        $r = Invoke-ScheduleTaskApply -Config $cfg -ScriptPath $script:GuiSelfPath
        if ($r.Ok) {
            $summary = ''
            try { $summary = Get-ScheduleSummary -Config $cfg -L $L } catch { $summary = '' }
            Show-GuiToast ($L.SchedCreated -f [string]$cfg.taskName, $summary) 4.5
        } else {
            Show-GuiToast ($T.SchedFail -f [string]$r.Code) 5
        }
        Update-GuiSchedule
    } catch {
        Show-GuiToast ($T.SchedFail -f $_.Exception.Message) 5
    }
}

function Invoke-GuiScheduleDelete {
    # [B3] 删除计划任务
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    try {
        $cfg = Get-GuiScheduleConfigFromUi
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.DeleteTask + '? ' + [string]$cfg.taskName), $T.SchedTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        $r = Invoke-ScheduleTaskDelete -Config $cfg
        if ($r.Ok) { Show-GuiToast $T.SchedDeleted 4 }
        else { Show-GuiToast ($T.SchedFail -f [string]$r.Code) 5 }
        Update-GuiSchedule
    } catch {
        Show-GuiToast ($T.SchedFail -f $_.Exception.Message) 5
    }
}

function Invoke-GuiScheduleOpenFolder {
    # 打开配置文件所在目录
    try {
        $dir = Split-Path -Parent ([string]$script:scheduleFile)
        if ($dir -and (Test-Path -LiteralPath $dir)) {
            Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $dir + '"') | Out-Null
        }
    } catch { }
}

function Update-GuiTasks {
    # 任务视图：当前后台任务 + 备份快照
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['TaskList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur

    $row = New-Object System.Windows.Controls.Border
    $row.Background = New-GuiBrush '#FFFFFF'
    $row.BorderBrush = New-GuiBrush '#E3E7EC'
    $row.BorderThickness = [System.Windows.Thickness]::new(1)
    $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
    $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
    $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GuiText -Text ([string]$T.TaskState) -Size 13 -Weight 'SemiBold'))
    $state = '-'
    if ($null -ne $script:GuiJob) { $state = [string]$script:GuiJob.Type }
    [void]$sp.Children.Add((New-GuiText -Text $state -Size 12 -Color '#69727D'))
    [void]$sp.Children.Add((New-GuiText -Text ([string]$T.TaskKind + ': ' + [string]$T.TaskReadOnly) -Size 12 -Color '#69727D' -Top 3))
    $row.Child = $sp
    [void]$panel.Children.Add($row)

    $root = Join-Path $script:GuiRoot 'WinTrashBackups'
    $dirs = @()
    if (Test-Path -LiteralPath $root) {
        $dirs = @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    }
    if ($dirs.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.TaskEmpty) -Size 13 -Color '#69727D'))
        return
    }
    foreach ($d in $dirs) {
        $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
        $bytes = 0.0
        foreach ($f in $files) { $bytes += [double]$f.Length }
        $mb = [math]::Round($bytes / 1MB, 1)
        $r2 = New-Object System.Windows.Controls.Border
        $r2.Background = New-GuiBrush '#FFFFFF'
        $r2.BorderBrush = New-GuiBrush '#E3E7EC'
        $r2.BorderThickness = [System.Windows.Thickness]::new(1)
        $r2.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $r2.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $r2.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $sp2 = New-Object System.Windows.Controls.StackPanel
        [void]$sp2.Children.Add((New-GuiText -Text ([string]$T.Snapshots) -Size 12 -Weight 'SemiBold'))
        [void]$sp2.Children.Add((New-GuiText -Text ([string]$d.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Top 2))
        [void]$sp2.Children.Add((New-GuiText -Text ($T.BackupSubRow -f $files.Count, $mb) -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($sp2)
        $btns = New-Object System.Windows.Controls.StackPanel
        $btns.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $bRestore = New-Object System.Windows.Controls.Button
        $bRestore.Style = $script:GuiWindow.FindResource('BtnPrimaryStyle')
        $bRestore.Content = $T.Restore
        $bRestore.Padding = [System.Windows.Thickness]::new(12, 5, 12, 5)
        $bRestore.Tag = $d.FullName
        $bRestore.Add_Click({
            param($s, $e)
            $dir = [string]$s.Tag
            $T2 = $script:GuiTextCur
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T2.RestoreAsk -f $dir), $T2.RestoreTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
            if ($ans -eq [System.Windows.MessageBoxResult]::OK) { Start-GuiRestoreJob -Dir $dir }
        })
        [void]$btns.Children.Add($bRestore)
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        [void]$g.Children.Add($btns)
        $r2.Child = $g
        [void]$panel.Children.Add($r2)
    }
}

function Update-GuiHealth {
    # [C2] 一键体检：把扫描结果分成三步（基础清理 / 深度清理 / 安全审计）
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['HealthList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $busy = ($null -ne $script:GuiJob)
    $refs['BtnHealthRun'].IsEnabled = (-not $busy)
    $refs['BtnHealthRescan'].IsEnabled = (-not $busy)
    Update-GuiHealthScore
    Update-GuiAuditPanel
    Update-GuiAppxPanel
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.HealthEmpty) -Size 13 -Color '#69727D'))
        return
    }
    foreach ($rep in @(Get-HealthReport -Items $script:GuiItems)) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $card.Padding = [System.Windows.Thickness]::new(16, 13, 16, 13)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 10)
        $sp = New-Object System.Windows.Controls.StackPanel

        $head = New-Object System.Windows.Controls.StackPanel
        $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        [void]$head.Children.Add((New-GuiText -Text (Get-HealthStepTitle -Step $rep -L $T) -Size 14.5 -Weight 'SemiBold'))
        $riskLabel = Get-HealthRiskLabel -Risk ([string]$rep.Risk) -L $T
        $riskBg = '#EEF2F6'; $riskFg = '#3D4854'
        if ([string]$rep.Risk -eq 'High') { $riskBg = '#FDE8EC'; $riskFg = '#A3243D' }
        elseif ([string]$rep.Risk -eq 'Medium') { $riskBg = '#FDF1DF'; $riskFg = '#8A5308' }
        [void]$head.Children.Add((New-GuiPill -Text $riskLabel -Bg $riskBg -Fg $riskFg))
        [void]$sp.Children.Add($head)

        $desc = Get-HealthStepDesc -Step $rep -L $T
        if ($desc) { [void]$sp.Children.Add((New-GuiText -Text $desc -Size 12 -Color '#69727D' -Top 4)) }

        $sumText = ([string]$T.HealthStepSummary) -f ([int]$rep.Count), ([double]$rep.SizeMB), ([string]$riskLabel)
        [void]$sp.Children.Add((New-GuiText -Text $sumText -Size 12.5 -Color '#4B5763' -Top 6))
        if ($rep.Cleanable) {
            $cleanText = ([string]$T.HealthCleanable) -f ([int]$rep.Removable)
            [void]$sp.Children.Add((New-GuiText -Text $cleanText -Size 12 -Color '#0A5D63' -Top 2))
        } else {
            [void]$sp.Children.Add((New-GuiText -Text ([string]$T.HealthAuditOnly) -Size 12 -Color '#8A5308' -Top 2))
        }

        $shown = 0
        foreach ($it in @($rep.Items)) {
            if ($shown -ge 6) { break }
            if ($it.Ignored) { continue }
            [void]$sp.Children.Add((New-GuiText -Text ('• [' + [string]$it.CatLabel + '] ' + [string]$it.Name) -Size 12 -Color '#69727D' -Top 3 -Font (Get-GuiFontStack -Kind 'mono')))
            $shown++
        }

        if ($rep.Cleanable -and [int]$rep.Removable -gt 0) {
            $row = New-Object System.Windows.Controls.StackPanel
            $row.Orientation = [System.Windows.Controls.Orientation]::Horizontal
            $row.Margin = [System.Windows.Thickness]::new(0, 10, 0, 0)
            $btn = New-Object System.Windows.Controls.Button
            $btn.Style = $script:GuiWindow.FindResource('BtnPrimaryStyle')
            $btn.Content = [string]$T.HealthCleanBtn
            $btn.Padding = [System.Windows.Thickness]::new(12, 5, 12, 5)
            $btn.Tag = [string]$rep.Id
            $btn.Add_Click({ param($s, $e) Invoke-GuiHealthClean -Step ([string]$s.Tag) })
            [void]$row.Children.Add($btn)
            [void]$sp.Children.Add($row)
        }

        $card.Child = $sp
        [void]$panel.Children.Add($card)
    }
}

function Invoke-GuiHealthRun {
    # [C2] 开始体检：还没扫过就先扫一次，扫过就直接出报告
    if ($null -ne $script:GuiJob) { return }
    $script:GuiView = 'health'
    Update-GuiView
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        Start-GuiScan
        return
    }
    Update-GuiHealth
}

function Invoke-GuiHealthRescan {
    # [C2] 重新扫描后再体检
    if ($null -ne $script:GuiJob) { return }
    $script:GuiView = 'health'
    Update-GuiView
    Start-GuiScan
}

function Invoke-GuiHealthClean {
    # [C2][v1.9.4.2] 清理某一步：勾选本步目标并跳转到扫描结果，让用户复查筛选后自行点清理按钮
    param([string]$Step)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $rep = $null
    foreach ($r in @(Get-HealthReport -Items $script:GuiItems)) {
        if ([string]$r.Id -eq $Step) { $rep = $r; break }
    }
    if ($null -eq $rep -or -not [bool]$rep.Cleanable) { return }
    $targets = New-Object System.Collections.Generic.List[object]
    foreach ($it in $script:GuiItems) {
        $hit = $false
        foreach ($cat in @($rep.Categories)) {
            if ([string]$it.Category -eq [string]$cat) { $hit = $true; break }
        }
        if ($hit -and [string]$it.RemoveKind -ne 'None' -and -not $it.Ignored) { [void]$targets.Add($it) }
    }
    if ($targets.Count -eq 0) {
        Show-GuiToast ([string]$T.HealthNothing) 4
        return
    }
    $selHash = @{}
    foreach ($it in $targets) { $selHash[[string]$it.Id] = $true }
    foreach ($it in $script:GuiItems) {
        if (-not $it.Ignored -and $it.IsRemovable -and $selHash.ContainsKey([string]$it.Id)) {
            $it.IsSelected = $true
        } else {
            $it.IsSelected = $false
        }
    }
    $script:GuiConfirmItems = $null
    $script:GuiView = 'scan'
    Update-GuiView
    Update-GuiTable
    Refresh-GuiRowTint
    Update-GuiSelection
    Show-GuiToast (([string]$T.HealthCleanSelected) -f $targets.Count) 5
}

function Update-GuiSnapshots {
    # [C4] 快照对比与回滚中心：快照列表 + 最近两次差异 + 可回滚批次
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['SnapList']
    $bpanel = $refs['SnapBatchList']
    if ($null -eq $panel -or $null -eq $bpanel) { return }
    $panel.Children.Clear()
    $bpanel.Children.Clear()
    $T = $script:GuiTextCur

    $snapRoot = Join-Path $script:GuiRoot 'WinTrashSnapshots'
    $snaps = @(Get-SnapshotList -Root $snapRoot)
    if ($snaps.Count -ge 2) {
        $oldSnap = Get-SnapshotDetail -Path $snaps[1].Path
        $newSnap = Get-SnapshotDetail -Path $snaps[0].Path
        if ($null -ne $oldSnap -and $null -ne $newSnap) {
            $cmp = Compare-SnapshotState -Old $oldSnap -New $newSnap
            $parts = @(
                ([string]$T.SnapAdded -f @($cmp.Added).Count),
                ([string]$T.SnapRemoved -f @($cmp.Removed).Count),
                ([string]$T.SnapKept -f [int]$cmp.Kept),
                ([string]$T.SnapSysChanged -f @($cmp.SystemChanges).Count)
            )
            $refs['TxtSnapDiff'].Text = [string]::Join('   |   ', $parts)
        } else {
            $refs['TxtSnapDiff'].Text = [string]$T.SnapEmpty
        }
    } else {
        $refs['TxtSnapDiff'].Text = [string]$T.SnapEmpty
    }

    if ($snaps.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.SnapEmpty) -Size 13 -Color '#69727D'))
    } else {
        foreach ($s in $snaps) {
            $row = New-Object System.Windows.Controls.Border
            $row.Background = New-GuiBrush '#FFFFFF'
            $row.BorderBrush = New-GuiBrush '#E3E7EC'
            $row.BorderThickness = [System.Windows.Thickness]::new(1)
            $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
            $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
            $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
            $g = New-Object System.Windows.Controls.Grid
            $c1 = New-Object System.Windows.Controls.ColumnDefinition
            $c2 = New-Object System.Windows.Controls.ColumnDefinition
            $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
            $g.ColumnDefinitions.Add($c1)
            $g.ColumnDefinitions.Add($c2)
            $sp = New-Object System.Windows.Controls.StackPanel
            [void]$sp.Children.Add((New-GuiText -Text ([string]$s.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Bottom 2))
            $sub = ([string]$s.Date + ' · ' + [string]$s.Label + ' · ' + [string]$s.Total + ' items · ' + [string]$s.SizeMB + ' MB')
            [void]$sp.Children.Add((New-GuiText -Text $sub -Size 12 -Color '#69727D' -Wrap $false))
            [void]$g.Children.Add($sp)
            $bDel = New-Object System.Windows.Controls.Button
            $bDel.Style = $script:GuiWindow.FindResource('BtnStyle')
            $bDel.Content = $T.SnapDelete
            $bDel.Padding = [System.Windows.Thickness]::new(10, 5, 10, 5)
            $bDel.Tag = [string]$s.Path
            $bDel.Add_Click({
                param($s2, $e)
                [void](Remove-SnapshotState -Path ([string]$s2.Tag))
                Update-GuiSnapshots
            })
            [System.Windows.Controls.Grid]::SetColumn($bDel, 1)
            [void]$g.Children.Add($bDel)
            $row.Child = $g
            [void]$panel.Children.Add($row)
        }
    }

    $batches = @(Get-BackupBatchInfo -Root (Join-Path $script:GuiRoot 'WinTrashBackups'))
    if ($batches.Count -eq 0) {
        [void]$bpanel.Children.Add((New-GuiText -Text ([string]$T.SnapBatchEmpty) -Size 13 -Color '#69727D'))
        return
    }
    foreach ($b in $batches) {
        $row = New-Object System.Windows.Controls.Border
        $row.Background = New-GuiBrush '#FFFFFF'
        $row.BorderBrush = New-GuiBrush '#E3E7EC'
        $row.BorderThickness = [System.Windows.Thickness]::new(1)
        $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text ([string]$b.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Bottom 2))
        $sub = ([string]$b.Items + ' items · ' + [string]$b.Reg + ' reg · ' + [string]$b.Tasks + ' task · ' + [string]$b.SizeMB + ' MB')
        [void]$sp.Children.Add((New-GuiText -Text $sub -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($sp)
        $bRb = New-Object System.Windows.Controls.Button
        $bRb.Style = $script:GuiWindow.FindResource('BtnPrimaryStyle')
        $bRb.Content = $T.SnapRollback
        $bRb.Padding = [System.Windows.Thickness]::new(12, 5, 12, 5)
        $bRb.Tag = [string]$b.Dir
        $bRb.Add_Click({
            param($s3, $e)
            $dir = [string]$s3.Tag
            $T2 = $script:GuiTextCur
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T2.SnapRollbackAsk -f $dir), $T2.SnapTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
            if ($ans -eq [System.Windows.MessageBoxResult]::OK) { Start-GuiSnapshotRollbackJob -Dir $dir }
        })
        [System.Windows.Controls.Grid]::SetColumn($bRb, 1)
        [void]$g.Children.Add($bRb)
        $row.Child = $g
        [void]$bpanel.Children.Add($row)
    }
}

function Start-GuiSnapshotRollbackJob {
    # [C4] 整批回滚（后台 runspace，避免界面卡住）
    param([string]$Dir)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.SnapTitle -Log $T.SnapRollback
    $job = Start-GuiBackground -ScriptText $script:GuiSnapshotRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $Dir)
    $job.Type = 'rollback'
    $script:GuiJob = $job
}

function Show-GuiToast {
    param([string]$Text, [double]$Seconds = 2.8)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $refs['TxtToast'].Text = $Text
    $refs['Toast'].Visibility = [System.Windows.Visibility]::Visible
    if ($script:GuiToastTimer) {
        $script:GuiToastTimer.Stop()
        $script:GuiToastTimer.Interval = [TimeSpan]::FromSeconds($Seconds)
        $script:GuiToastTimer.Start()
    }
}

$script:GuiUpdateJob = $null
$script:GuiPendingUpdate = $null
$script:GuiUpdateStatusText = ''
$script:GuiUpdDlgActions = @{}
$script:GuiStageDir = ''

function Update-GuiSettingsAbout {
    $refs = $script:GuiRefs
    if ($null -eq $refs -or $null -eq $refs['TxtAboutDesc']) { return }
    $T = $script:GuiTextCur
    $refs['TxtAboutLabel'].Text = [string]$T.AboutLabel
    if ([string]$script:GuiUpdateStatusText -ne '') {
        $refs['TxtAboutDesc'].Text = [string]$script:GuiUpdateStatusText
    } else {
        $refs['TxtAboutDesc'].Text = ([string]$T.AboutDesc -f [string]$script:WinTrashVersion)
    }
    $refs['BtnCheckUpdate'].Content = [string]$T.BtnCheckUpdate
    $refs['BtnCheckUpdate'].IsEnabled = ($null -eq $script:GuiUpdateJob)
}

function Show-GuiUpdateDialog {
    param(
        [string]$Title, [string]$Body, [string]$Notes = '',
        [string]$MainText = '', [string]$AltText = '', [string]$CancelText = '',
        [bool]$ShowMain = $false, [bool]$ShowAlt = $false,
        [hashtable]$Actions = @{}
    )
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $script:GuiUpdDlgActions = $Actions
    $refs['TxtUpdDlgTitle'].Text = $Title
    $refs['TxtUpdDlgBody'].Text = $Body
    $refs['TxtUpdDlgNotes'].Text = $Notes
    $refs['UpdNotesBox'].Visibility = if ([string]::IsNullOrWhiteSpace($Notes)) { [System.Windows.Visibility]::Collapsed } else { [System.Windows.Visibility]::Visible }
    $refs['BtnUpdDlgMain'].Content = $MainText
    $refs['BtnUpdDlgMain'].Visibility = if ($ShowMain -and $MainText) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
    $refs['BtnUpdDlgAlt'].Content = $AltText
    $refs['BtnUpdDlgAlt'].Visibility = if ($ShowAlt -and $AltText) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
    $refs['BtnUpdDlgCancel'].Content = if ($CancelText) { $CancelText } else { [string]$T.UpdBtnCancel }
    $refs['UpdateOverlay'].Visibility = [System.Windows.Visibility]::Visible
}

function Close-GuiUpdateDialog {
    if ($script:GuiRefs -and $script:GuiRefs['UpdateOverlay']) {
        $script:GuiRefs['UpdateOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    }
    $script:GuiUpdDlgActions = @{}
}

function Show-GuiStarConfirm {
    $T = $script:GuiTextCur
    Show-GuiUpdateDialog -Title ([string]$T.StarTitle) -Body ([string]$T.StarBody) `
        -MainText ([string]$T.StarBtnOpen) -CancelText ([string]$T.UpdBtnCancel) `
        -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-star'; Cancel = 'close' }
}

function Show-GuiUpdateCheckConfirm {
    if ($null -ne $script:GuiUpdateJob) { Show-GuiToast ([string]$script:GuiTextCur.UpdateCheckingToast) 3; return }
    $T = $script:GuiTextCur
    Show-GuiUpdateDialog -Title ([string]$T.UpdCheckTitle) -Body ([string]$T.UpdCheckBody) `
        -MainText ([string]$T.UpdBtnConsent) -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnCancel) `
        -ShowMain $true -ShowAlt $true -Actions @{ Main = 'start-check'; Alt = 'open-releases'; Cancel = 'close' }
}

function Invoke-GuiOpenExternalUrl {
    param([string]$Url)
    $T = $script:GuiTextCur
    if (Open-WtRepoInBrowser -Url $Url) {
        Show-GuiToast ([string]$T.RepoOpenedToast) 3
    }
}

function Invoke-GuiUpdateDialogButton {
    param([string]$Slot)
    $act = ''
    if ($null -ne $script:GuiUpdDlgActions -and $script:GuiUpdDlgActions.ContainsKey($Slot)) {
        $act = [string]$script:GuiUpdDlgActions[$Slot]
    }
    Close-GuiUpdateDialog
    switch ($act) {
        'close' { return }
        'start-check' { Start-GuiUpdateCheckJob; return }
        'open-releases' { Invoke-GuiOpenExternalUrl -Url $script:WtReleaseLatestUrl; return }
        'open-release-tag' {
            $u = $script:WtReleaseLatestUrl
            if ($null -ne $script:GuiPendingUpdate -and [string]$script:GuiPendingUpdate.HtmlUrl) { $u = [string]$script:GuiPendingUpdate.HtmlUrl }
            Invoke-GuiOpenExternalUrl -Url $u
            return
        }
        'open-star' { Invoke-GuiOpenExternalUrl -Url $script:WtRepoUrl; return }
        'start-download' { Start-GuiUpdateDownloadJob; return }
        'open-stage' {
            $d = [string]$script:GuiStageDir
            if ($d -and (Test-Path -LiteralPath $d)) { Start-Process -FilePath 'explorer.exe' -ArgumentList @($d) | Out-Null }
            return
        }
        'open-current-dir' {
            $T = $script:GuiTextCur
            $cur = Split-Path -Parent $script:GuiSelfPath
            if ($cur -and (Test-Path -LiteralPath $cur)) { Start-Process -FilePath 'explorer.exe' -ArgumentList @($cur) | Out-Null }
            else { Show-GuiToast ([string]$T.UpdCurDirMissing) 3 }
            return
        }
    }
}

function Start-GuiUpdateCheckJob {
    if ($null -ne $script:GuiUpdateJob) { return }
    $T = $script:GuiTextCur
    $script:GuiUpdateStatusText = ([string]$T.UpdateChecking -f [string]$script:WinTrashVersion)
    Update-GuiSettingsAbout
    Show-GuiToast ([string]$T.UpdateCheckingToast) 3
    $job = Start-GuiBackground -ScriptText $script:GuiUpdateCheckRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'update-check'
    $script:GuiUpdateJob = $job
}

function Complete-GuiUpdateCheck {
    param($EventData)
    $T = $script:GuiTextCur
    if (-not [bool]$EventData.Ok -or $null -eq $EventData.Release) {
        Show-GuiUpdateDialog -Title ([string]$T.UpdFailTitle) -Body ([string]$T.UpdFailBody -f [string]$EventData.Error) `
            -MainText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnClose) `
            -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-releases'; Cancel = 'close' }
        return
    }
    $rel = $EventData.Release
    $script:GuiPendingUpdate = $rel
    $cmp = Get-WtUpdateComparison -Current $script:WinTrashVersion -Release $rel
    if ($cmp -eq 'UpdateAvailable') {
        $script:GuiUpdateStatusText = ([string]$T.AboutStatusFound -f [string]$script:WinTrashVersion, [string]$rel.Version)
        Update-GuiSettingsAbout
        $notes = Format-WtReleaseNotes -Body ([string]$rel.Notes) -MaxLines 8 -MaxChars 420
        $zip = Select-WtUpdateZipAsset -Release $rel
        $body = ([string]$T.UpdFoundBody -f [string]$rel.Version, [string]$script:WinTrashVersion)
        if ($null -ne $zip) {
            Show-GuiUpdateDialog -Title ([string]$T.UpdFoundTitle -f [string]$rel.Version) -Body $body -Notes $notes `
                -MainText ([string]$T.UpdBtnDownload) -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnLater) `
                -ShowMain $true -ShowAlt $true -Actions @{ Main = 'start-download'; Alt = 'open-release-tag'; Cancel = 'close' }
        } else {
            $body = $body + ([Environment]::NewLine) + [string]$T.UpdNoPkgHint
            Show-GuiUpdateDialog -Title ([string]$T.UpdFoundTitle -f [string]$rel.Version) -Body $body -Notes $notes `
                -MainText '' -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnLater) `
                -ShowMain $false -ShowAlt $true -Actions @{ Alt = 'open-release-tag'; Cancel = 'close' }
        }
    } elseif ($cmp -eq 'UpToDate') {
        Show-GuiUpdateDialog -Title ([string]$T.UpdUpToDateTitle) `
            -Body ([string]$T.UpdUpToDateBody -f [string]$script:WinTrashVersion, [string]$rel.Version) `
            -CancelText ([string]$T.UpdBtnOk) -ShowMain $false -ShowAlt $false -Actions @{ Cancel = 'close' }
    } else {
        Show-GuiUpdateDialog -Title ([string]$T.UpdNoRelTitle) -Body ([string]$T.UpdNoRelBody) `
            -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnOk) `
            -ShowMain $false -ShowAlt $true -Actions @{ Alt = 'open-release-tag'; Cancel = 'close' }
    }
}

function Start-GuiUpdateDownloadJob {
    if ($null -ne $script:GuiUpdateJob -or $null -eq $script:GuiPendingUpdate) { return }
    $T = $script:GuiTextCur
    $script:GuiUpdateStatusText = ([string]$T.UpdateDownloading -f [string]$script:WinTrashVersion)
    Update-GuiSettingsAbout
    Show-GuiToast ([string]$T.UpdateDownloadingToast) 3
    $job = Start-GuiBackground -ScriptText $script:GuiUpdateDownloadRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue, $script:GuiPendingUpdate, (Get-WtDataDir))
    $job.Type = 'update-dl'
    $script:GuiUpdateJob = $job
}

function Complete-GuiUpdateDownload {
    param($EventData)
    $T = $script:GuiTextCur
    if ([bool]$EventData.Ok) {
        $script:GuiStageDir = [string]$EventData.Dir
        $body = [string]$T.UpdDlDoneBody + ([Environment]::NewLine) + [string]$EventData.Dir
        Show-GuiUpdateDialog -Title ([string]$T.UpdDlDoneTitle) -Body $body `
            -MainText ([string]$T.UpdBtnOpenStage) -AltText ([string]$T.UpdBtnOpenCurDir) -CancelText ([string]$T.UpdBtnClose) `
            -ShowMain $true -ShowAlt $true -Actions @{ Main = 'open-stage'; Alt = 'open-current-dir'; Cancel = 'close' }
        return
    }
    $code = [string]$EventData.Code
    $reason = [string]$EventData.Error
    if ($code -eq 'NoZip') { $reason = [string]$T.UpdErrNoZip }
    elseif ($code -eq 'NoSha256') { $reason = [string]$T.UpdErrNoSha }
    elseif ($code -eq 'HashMismatch') { $reason = [string]$T.UpdErrHash }
    Show-GuiUpdateDialog -Title ([string]$T.UpdDlFailTitle) -Body ([string]$T.UpdDlFailBody -f $reason) `
        -MainText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnClose) `
        -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-releases'; Cancel = 'close' }
}

$script:GuiCleanCancel = $null

function Request-GuiCleanStop {
    # 仅置取消令牌，后台清理循环在当前项开始前检查并安全停下
    if ($null -eq $script:GuiCleanCancel -or $null -eq $script:GuiJob -or [string]$script:GuiJob.Type -ne 'clean') { return }
    if ($script:GuiCleanCancel.IsCancellationRequested) { return }
    $T = $script:GuiTextCur
    $script:GuiCleanCancel.Cancel()
    $refs = $script:GuiRefs
    if ($null -ne $refs) {
        $refs['BtnBusyCancel'].IsEnabled = $false
        $refs['BtnBusyCancel'].Content = $T.CleanStopping
        $refs['TxtBusyTitle'].Text = $T.CleanStoppingTitle
        $refs['TxtBusyLog'].Text = $T.CleanStoppingLog
    }
}

function Set-GuiBusy {
    param([bool]$Visible, [string]$Title = '', [string]$Log = '', [bool]$ShowCancel = $false)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ($Title) { $refs['TxtBusyTitle'].Text = $Title }
    if ($Log) { $refs['TxtBusyLog'].Text = $Log }
    if ($Visible) {
        $refs['BusyProgress'].Value = 0
        $btn = $refs['BtnBusyCancel']
        $btn.Content = $T.CleanStopBtn
        $btn.IsEnabled = $true
        $btn.Visibility = $(if ($ShowCancel) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed })
        $refs['BusyOverlay'].Visibility = [System.Windows.Visibility]::Visible
    } else {
        $refs['BusyOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
        $refs['BtnBusyCancel'].Visibility = [System.Windows.Visibility]::Collapsed
    }
}

function Start-GuiScan {
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.ScanBusyTitle -Log $T.ScanBusyPrep
    $script:GuiScanned = $false
    $script:GuiScanProg = $null
    $script:GuiCacheSelectedIds = @()
    $script:GuiFilterVendor = ''
    $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
    Update-GuiVendorFilter
    Update-GuiChips
    Update-GuiTable
    Update-GuiSelection
    Update-GuiScanStats
    $job = Start-GuiBackground -ScriptText $script:GuiScanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'scan'
    $script:GuiJob = $job
}

function Start-GuiCleanJob {
    param([object[]]$Items, [bool]$RestorePoint = $false)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $payload = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $Items) {
        $payload.Add([pscustomobject]@{
            Category = [string]$it.Category
            Severity = [string]$it.Severity
            Name = [string]$it.Name
            Target = [string]$it.Target
            Detail = [string]$it.Detail
            SizeMB = [double]$it.SizeMB
            RemoveKind = [string]$it.RemoveKind
            RemoveData = $it.RemoveData
            Source = [string]$it.Source
            Vendor = [string]$it.Vendor
        })
    }
    $json = ''
    try {
        $json = ConvertTo-Json -InputObject @($payload.ToArray()) -Depth 8 -Compress
    } catch {
        Show-GuiToast ($T.ErrorToast -f $_.Exception.Message) 5
        return
    }
    if ($null -ne $script:GuiCleanCancel) { try { $script:GuiCleanCancel.Dispose() } catch { } }
    $script:GuiCleanCancel = New-Object System.Threading.CancellationTokenSource
    Set-GuiBusy -Visible $true -Title $T.CleanBusyTitle -Log $T.CleanBusyPrep -ShowCancel $true
    $job = Start-GuiBackground -ScriptText $script:GuiCleanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $json, [bool]$RestorePoint, $script:GuiCleanCancel)
    $job.Type = 'clean'
    $script:GuiJob = $job
}

function Start-GuiRestoreJob {
    param([string]$Dir)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.RestoreTitle -Log $T.RestoreProgress
    $job = Start-GuiBackground -ScriptText $script:GuiRestoreRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $Dir)
    $job.Type = 'restore'
    $script:GuiJob = $job
}

function Show-GuiConfirm {
    param([object[]]$Items = $null)
    if ($null -ne $script:GuiJob) { return }
    if ($null -ne $Items -and @($Items).Count -gt 0) {
        $sel = @($Items)
        $script:GuiConfirmItems = $sel
    } else {
        $script:GuiConfirmItems = $null
        $sel = @(Get-GuiSelectedItems)
    }
    if ($sel.Count -eq 0) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    $sum = 0.0
    foreach ($it in $sel) { $sum += [double]$it.SizeMB }
    $mb = [math]::Round($sum, 1)
    $refs['TxtConfirmTitle'].Text = ($T.ConfirmTitle -f $sel.Count)
    $refs['TxtConfirmSummary'].Text = ($T.ConfirmSummary -f $sel.Count, $mb)
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $n = 0
    foreach ($it in $sel) {
        if ($n -ge 6) { break }
        $catLbl = [string]$it.CatLabel
        if (-not $catLbl) { $catLbl = [string]$it.Category }
        $lines.Add('• [' + $catLbl + '] ' + [string]$it.Name)
        $n++
    }
    if ($sel.Count -gt 6) { $lines.Add(($T.ConfirmMore -f ($sel.Count - 6))) }
    $refs['TxtConfirmList'].Text = [string]::Join([Environment]::NewLine, $lines.ToArray())
    $refs['TxtConfirmBackupLabel'].Text = $T.ConfirmBackup
    $refs['TxtConfirmBackupPath'].Text = 'WinTrashBackups' + [IO.Path]::DirectorySeparatorChar + (Get-Date -Format 'yyyyMMdd_HHmmss')
    $refs['TxtConfirmNote'].Text = $T.ConfirmNote
    $refs['ChkRestorePoint'].Content = $T.ConfirmRestorePoint
    $refs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Visible
}

$script:GuiElevateTimer = $null
$script:GuiElevatePending = $null

function Show-GuiElevateNotice {
    # [v1.9.4.2] 自动切换管理员模式前的纯提示：无确认按钮，短暂展示后自动提权
    param([int]$AdminCount, [hashtable]$LaunchInfo)
    $refs = $script:GuiRefs
    $T = $script:GuiTextCur
    if ($null -eq $refs -or -not $refs.ContainsKey('ElevateOverlay')) {
        Invoke-GuiElevateLaunch -LaunchInfo $LaunchInfo
        return
    }
    $refs['TxtElevateTitle'].Text = [string]$T.ElevateNoticeTitle
    $refs['TxtElevateBody'].Text = ($T.ElevateAsk -f $AdminCount)
    $refs['ElevateOverlay'].Visibility = [System.Windows.Visibility]::Visible
    $script:GuiElevatePending = $LaunchInfo
    if ($null -eq $script:GuiElevateTimer) {
        $script:GuiElevateTimer = New-Object System.Windows.Threading.DispatcherTimer
        $script:GuiElevateTimer.Interval = [TimeSpan]::FromMilliseconds(2200)
        $script:GuiElevateTimer.Add_Tick({
            $script:GuiElevateTimer.Stop()
            $script:GuiElevateTimer = $null
            if ($null -ne $script:GuiRefs) { $script:GuiRefs['ElevateOverlay'].Visibility = [System.Windows.Visibility]::Collapsed }
            $info = $script:GuiElevatePending
            $script:GuiElevatePending = $null
            Invoke-GuiElevateLaunch -LaunchInfo $info
        })
    }
    $script:GuiElevateTimer.Start()
}

function Invoke-GuiElevateLaunch {
    param([hashtable]$LaunchInfo)
    if ($null -eq $LaunchInfo) { return }
    try {
        Start-Process -FilePath $LaunchInfo.Exe -Verb RunAs -ArgumentList $LaunchInfo.ArgList | Out-Null
        Show-GuiToast ($LaunchInfo.Notice) 4
        $LaunchInfo.Window.Close()
    } catch {
        if ($LaunchInfo.CacheFile) { try { Remove-Item -LiteralPath $LaunchInfo.CacheFile -Force -ErrorAction SilentlyContinue } catch { } }
        Show-GuiToast ($LaunchInfo.FailFmt -f $_.Exception.Message) 5
    } finally {
        [Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
    }
}

function Confirm-GuiClean {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $wantRestorePoint = ($refs['ChkRestorePoint'].IsChecked -eq $true)
    $refs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    if ($null -ne $script:GuiJob) { return }
    $pending = $script:GuiConfirmItems
    $script:GuiConfirmItems = $null
    if ($null -ne $pending -and @($pending).Count -gt 0) { $sel = @($pending) } else { $sel = @(Get-GuiSelectedItems) }
    if ($sel.Count -eq 0) { return }
    $adminSel = @()
    foreach ($it in $sel) { if ($it.NeedsAdmin) { $adminSel += $it } }
    if (-not (Test-IsAdmin) -and $adminSel.Count -gt 0) {
        $cacheFile = ''
        try {
            $dir = Join-Path $script:GuiRoot 'WinTrashBackups'
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
            # 保留用户复查后的完整勾选集：提权窗口沿用同一批选择，避免丢掉非管理员项
            $ids = @()
            foreach ($it in $sel) { $ids += [string]$it.Id }
            $file = Join-Path $dir 'pending-clean.json'
            ConvertTo-Json -InputObject @($ids) | Set-Content -LiteralPath $file -Encoding UTF8
            # 已扫完的结果带过去：提权后不再重扫全量，只补扫管理员专属模块
            $cacheFile = Save-GuiScanCacheForElevate -IncludeSelection $false
            $exe = (Get-Process -Id $PID).Path
            $argList = @()
            if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
            $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui', '-Language', $script:GuiLang)
            $argList += @('-DataDir', ('"' + $script:GuiRoot + '"'))
            if ($cacheFile) { $argList += @('-GuiCachePath', ('"' + $cacheFile + '"')) }
            $launchInfo = @{
                Exe = $exe
                ArgList = $argList
                CacheFile = $cacheFile
                Window = $script:GuiWindow
                Notice = ($T.ElevateAsk -f $adminSel.Count)
                FailFmt = [string]$T.ElevateFail
            }
            Show-GuiElevateNotice -AdminCount $adminSel.Count -LaunchInfo $launchInfo
        } catch {
            if ($cacheFile) { try { Remove-Item -LiteralPath $cacheFile -Force -ErrorAction SilentlyContinue } catch { } }
            Show-GuiToast ($T.ElevateFail -f $_.Exception.Message) 5
        }
        return
    }
    Start-GuiCleanJob -Items $sel -RestorePoint $wantRestorePoint
}

function Start-GuiElevate {
    $T = $script:GuiTextCur
    $cacheFile = ''
    try {
        $cacheFile = Save-GuiScanCacheForElevate -IncludeSelection $true
        $exe = (Get-Process -Id $PID).Path
        $argList = @()
        if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
        $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui', '-Language', $script:GuiLang)
        if ($cacheFile) { $argList += @('-GuiCachePath', ('"' + $cacheFile + '"')) }
        Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argList | Out-Null
        $script:GuiWindow.Close()
    } catch {
        if ($cacheFile) { try { Remove-Item -LiteralPath $cacheFile -Force -ErrorAction SilentlyContinue } catch { } }
        [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.ElevateFail -f $_.Exception.Message), $T.Title, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
    } finally {
        [Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
    }
}

function Apply-GuiLanguage {
    $refs = $script:GuiRefs
    $item = $refs['CmbLang'].SelectedItem
    $code = ''
    if ($null -ne $item) { $code = [string]$item.Tag }
    if (-not $code) { return }
    if ($code -eq $script:GuiLang) { return }
    $script:GuiReloadLang = $code
    $script:GuiReload = $true
    $script:GuiWindow.Close()
}

function Invoke-GuiExport {
    param([string]$Kind)
    $T = $script:GuiTextCur
    try {
        if ($script:GuiItems.Count -eq 0) {
            Show-GuiToast $T.ExportNoData
            return
        }
        Sync-GuiFindings
        $stamp = Get-Date -Format 'yyyyMMdd_HHmm'
        $path = ''
        if ($Kind -eq 'html') {
            $path = Join-Path $script:GuiRoot ('wintrash-report_' + $stamp + '.html')
            Export-HtmlReport -Path $path
        } elseif ($Kind -eq 'csv') {
            $path = Join-Path $script:GuiRoot ('wintrash-findings_' + $stamp + '.csv')
            [void](Export-FindingsCsv -Path $path)
        } elseif ($Kind -eq 'json') {
            $path = Join-Path $script:GuiRoot ('wintrash-findings_' + $stamp + '.json')
            [void](Export-FindingsJson -Path $path)
        }
        if ($path) { Show-GuiToast ($T.ExportDone -f $path) 4 }
    } catch {
        Show-GuiToast ($T.ErrorToast -f $_.Exception.Message) 5
    }
}

function Invoke-GuiDiagnose {
    try {
        $pkg = New-WtDiagnosePackage -Root $script:GuiRoot -OutputDir $script:GuiRoot
        Show-GuiToast ($script:GuiTextCur.ExportDone -f $pkg.ZipPath) 5
    } catch {
        Show-GuiToast ($script:GuiTextCur.ErrorToast -f $_.Exception.Message) 5
    }
}

function Invoke-GuiRestoreBackup {
    param([string]$Dir, [scriptblock]$Progress)
    $r = Invoke-WtBackupRollbackCore -Dir $Dir -Progress $Progress
    if ($null -ne $Progress) { & $Progress @{ Type = 'restore-done'; Ok = [int]$r.Ok; Fail = [int]$r.Fail } }
}

function Check-GuiPendingClean {
    $dir = Join-Path $script:GuiRoot 'WinTrashBackups'
    $pending = Join-Path $dir 'pending-clean.json'
    if (-not (Test-Path -LiteralPath $pending)) { return }
    $ids = @()
    try { $ids = @(Get-Content -LiteralPath $pending -Raw | ConvertFrom-Json | ForEach-Object { $_ }) } catch { $ids = @() }
    try { Remove-Item -LiteralPath $pending -Force -ErrorAction SilentlyContinue } catch { }
    if ($ids.Count -eq 0) { return }
    $idHash = @{}
    foreach ($id in $ids) { $idHash[[string]$id] = $true }
    $count = 0
    foreach ($it in $script:GuiItems) {
        if ($it.IsRemovable -and $idHash.ContainsKey([string]$it.Id)) {
            $it.IsSelected = $true
            $count++
        }
    }
    Update-GuiSelection
    if ($count -gt 0) { Show-GuiConfirm }
}

# [S6] 右键「打开所在目录」：把一条发现的 Target / RemoveData 解析成可打开的本地位置
function Get-GuiOpenLocation {
    param($Item)
    if ($null -eq $Item) { return $null }
    $target = [string]$Item.Target
    $rd = $Item.RemoveData
    # 1) 文件 / 目录类：优先 RemoveData.Path
    if ($null -ne $rd) {
        $p = ''
        try { if ($rd.Path) { $p = [string]$rd.Path } } catch { }
        if ($p -and (Test-Path -LiteralPath $p)) {
            if (Test-Path -LiteralPath $p -PathType Container) { return @{ Kind = 'folder'; Path = $p } }
            return @{ Kind = 'select'; Path = $p }
        }
    }
    # 2) Target 本身是文件或目录
    if ($target -match '^[A-Za-z]:\\' -or $target.StartsWith('\\')) {
        $t = $target.Trim('"')
        if (Test-Path -LiteralPath $t) {
            if (Test-Path -LiteralPath $t -PathType Container) { return @{ Kind = 'folder'; Path = $t } }
            return @{ Kind = 'select'; Path = $t }
        }
        $parent = Split-Path $t -Parent -ErrorAction SilentlyContinue
        if ($parent -and (Test-Path -LiteralPath $parent)) { return @{ Kind = 'folder'; Path = $parent } }
        return $null
    }
    # 3) 注册表类：RemoveData 里的注册表路径或 Target 本身（去掉末尾注释括号）
    $regPath = ''
    if ($null -ne $rd) {
        try {
            if ($rd.PSPath) { $regPath = [string]$rd.PSPath }
            elseif ($rd.Paths) { $first = @($rd.Paths)[0]; if ($first) { $regPath = [string]$first } }
        } catch { }
    }
    if (-not $regPath -and $target -match '^(HKLM:|HKCU:|HKCR:|HKU:|Registry::|Microsoft\.PowerShell\.Core\\Registry::)') {
        $regPath = ($target -replace '\s+\([^)]*\)\s*$', '')
    }
    if ($regPath) {
        $exePath = (ConvertTo-RegExePath -PSPath $regPath) -replace '\s+\([^)]*\)\s*$', ''
        $hivePs = $regPath -replace '^Registry::', '' -replace '^Microsoft\.PowerShell\.Core\\Registry::', ''
        $hivePs = $hivePs -replace '^HKEY_LOCAL_MACHINE\\', 'HKLM:\' -replace '^HKEY_CURRENT_USER\\', 'HKCU:\'
        try {
            if (-not (Test-Path -Path $hivePs)) {
                $cut = $hivePs.LastIndexOf('\')
                if ($cut -gt 0) { $hivePs = $hivePs.Substring(0, $cut) }
            }
        } catch { }
        return @{ Kind = 'reg'; Path = $exePath }
    }
    return $null
}

function Initialize-GuiGrid {
    param($Window, [hashtable]$T)
    $grid = $Window.FindName('ResultsGrid')
    $grid.Columns.Clear()
    [void](Initialize-GuiRowModel)
    $ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"'
    # UpdateSourceTrigger=PropertyChanged：勾选框一翻转就回写行模型，不等 DataGrid 的单元格提交
    # （模板列的提交依赖可编辑单元格，最初两个疑点都栽在这里：只改 UI 不改数据）
    $checkX = '<DataTemplate ' + $ns + '><CheckBox IsChecked="{Binding IsSelected, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}" IsEnabled="{Binding IsRemovable}" HorizontalAlignment="Center" VerticalAlignment="Center" ToolTip="{Binding RowTip}"/></DataTemplate>'
    $sevX = '<DataTemplate ' + $ns + '><Border Background="{Binding SevBg}" CornerRadius="9" Padding="8,2" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="8,0"><TextBlock Text="{Binding SevLabel}" Foreground="{Binding SevFg}" FontSize="11" FontWeight="SemiBold"/></Border></DataTemplate>'
    $nameX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Name}" ToolTip="{Binding Name}" Margin="8,0" VerticalAlignment="Center" FontSize="12.5" FontWeight="SemiBold" Foreground="#1B1F24" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $catX = '<DataTemplate ' + $ns + '><Border Background="#EEF2F6" CornerRadius="5" Padding="7,2" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="8,0"><TextBlock Text="{Binding CatLabel}" Foreground="#4A5560" FontSize="11"/></Border></DataTemplate>'
    $monoFont = Get-GuiFontStack -Kind 'mono'
    $targetX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Target}" ToolTip="{Binding Target}" Margin="8,0" VerticalAlignment="Center" FontFamily="' + $monoFont + '" FontSize="11.5" Foreground="#2A3138" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $sourceX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Source}" ToolTip="{Binding Source}" Margin="8,0" VerticalAlignment="Center" FontFamily="' + $monoFont + '" FontSize="11" Foreground="#46525E" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $sizeX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding SizeText}" HorizontalAlignment="Right" Margin="0,0,8,0" VerticalAlignment="Center" FontSize="12" Foreground="#3D4854"/></DataTemplate>'
    $kindX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding KindLabel}" ToolTip="{Binding KindLabel}" Margin="8,0" VerticalAlignment="Center" FontSize="11.5" Foreground="#3D4854" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $cols = @(
        @{ H = ''; W = 34; X = $checkX; Star = $false; RO = $false; Key = '' },
        @{ H = $T.ColSev; W = 60; X = $sevX; Star = $false; RO = $true; Key = 'Severity' },
        @{ H = $T.ColName; W = 140; X = $nameX; Star = $false; RO = $true; Key = 'Name' },
        @{ H = $T.ColCat; W = 86; X = $catX; Star = $false; RO = $true; Key = 'Category' },
        @{ H = $T.ColTarget; W = 150; X = $targetX; Star = $true; RO = $true; Key = 'Target' },
        @{ H = $T.ColSource; W = 150; X = $sourceX; Star = $false; RO = $true; Key = 'Source' },
        @{ H = $T.ColSize; W = 58; X = $sizeX; Star = $false; RO = $true; Key = 'SizeMB' },
        @{ H = $T.ColKind; W = 92; X = $kindX; Star = $false; RO = $true; Key = 'RemoveKind' }
    )
    foreach ($cd in $cols) {
        $col = New-Object System.Windows.Controls.DataGridTemplateColumn
        $col.Header = $cd.H
        $col.CellTemplate = [System.Windows.Markup.XamlReader]::Parse($cd.X)
        $col.IsReadOnly = [bool]$cd.RO
        # [S6] 列头排序：SortMemberPath 作为排序键，真正的排序在 Sorting 事件里手工做
        if ($cd.Key) { $col.SortMemberPath = $cd.Key } else { $col.CanUserSort = $false }
        if ($cd.Star) {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]1, [System.Windows.Controls.DataGridLengthUnitType]::Star)
            $col.MinWidth = 150
        } else {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]$cd.W)
            $col.MinWidth = [double]$cd.W
            $col.MaxWidth = [double]$cd.W
        }
        $grid.Columns.Add($col)
    }
    # [S6] 列头排序：点同一列 asc -> desc -> 取消排序（恢复扫描顺序）
    $grid.add_Sorting({
        param($s, $e)
        $e.Handled = $true
        $key = [string]$e.Column.SortMemberPath
        if (-not $key) { return }
        if ([string]$script:GuiSortKey -eq $key) {
            if ($script:GuiSortAsc) { $script:GuiSortAsc = $false } else { $script:GuiSortKey = '' }
        } else {
            $script:GuiSortKey = $key
            $script:GuiSortAsc = $true
        }
        $g = $script:GuiRefs['ResultsGrid']
        foreach ($c in $g.Columns) { $c.SortDirection = $null }
        if ([string]$script:GuiSortKey) {
            $dir = if ($script:GuiSortAsc) { [System.ComponentModel.ListSortDirection]::Ascending } else { [System.ComponentModel.ListSortDirection]::Descending }
            $e.Column.SortDirection = $dir
        }
        Update-GuiTable
    })
    # [S6] 结果行右键菜单：忽略此项 / 打开所在目录 / 复制溯源
    $menu = New-Object System.Windows.Controls.ContextMenu
    $miIgnore = New-Object System.Windows.Controls.MenuItem
    $miIgnore.Header = [string]$T.CtxIgnore
    $miIgnore.Add_Click({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        if ($null -eq $it) { return }
        try {
            Add-ToIgnoreList -Ids @([string]$it.Id)
            Refresh-GuiIgnoreState
            Update-GuiIgnoreList
        } catch { }
    })
    [void]$menu.Items.Add($miIgnore)
    $miOpen = New-Object System.Windows.Controls.MenuItem
    $miOpen.Header = [string]$T.CtxOpenFolder
    $miOpen.Add_Click({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        if ($null -eq $it) { return }
        $loc = Get-GuiOpenLocation -Item $it
        if (-not $loc) { return }
        try {
            if ($loc.Kind -eq 'folder') {
                Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + [string]$loc.Path + '"') | Out-Null
            } elseif ($loc.Kind -eq 'select') {
                Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"' + [string]$loc.Path + '"') | Out-Null
            } elseif ($loc.Kind -eq 'reg') {
                Start-Process -FilePath 'regedit.exe' -ArgumentList ('"' + [string]$loc.Path + '"') | Out-Null
            }
        } catch { }
    })
    [void]$menu.Items.Add($miOpen)
    $miCopy = New-Object System.Windows.Controls.MenuItem
    $miCopy.Header = [string]$T.CtxCopySource
    $miCopy.Add_Click({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        if ($null -eq $it) { return }
        $lines = @(
            [string]$it.Name,
            [string]$it.CatLabel,
            [string]$it.Target,
            [string]$it.Detail,
            [string]$it.Source,
            ('RemoveKind: ' + [string]$it.RemoveKind)
        )
        try { [System.Windows.Clipboard]::SetText([string]::Join([Environment]::NewLine, $lines)) } catch { }
    })
    [void]$menu.Items.Add($miCopy)
    $menu.Add_Opened({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        foreach ($mi in $g.ContextMenu.Items) { $mi.IsEnabled = ($null -ne $it) }
        if ($null -ne $it) {
            $openMi = $g.ContextMenu.Items[1]
            $openMi.IsEnabled = [bool](Get-GuiOpenLocation -Item $it)
        }
    })
    $grid.ContextMenu = $menu
    # 右键点到哪一行就选中哪一行（WPF 默认不选中）；点空白处清掉选中，避免误操作旧行
    $grid.AddHandler([System.Windows.UIElement]::PreviewMouseRightButtonDownEvent, [System.Windows.Input.MouseButtonEventHandler]{
        param($s, $e)
        $g = $script:GuiRefs['ResultsGrid']
        if ($null -eq $g) { return }
        $g.SelectedItem = $null
        try {
            $dep = $e.OriginalSource
            $guard = 0
            while ($null -ne $dep -and -not ($dep -is [System.Windows.Controls.DataGridRow]) -and $guard -lt 30) {
                $dep = [System.Windows.Media.VisualTreeHelper]::GetParent($dep)
                $guard++
            }
            if ($dep -is [System.Windows.Controls.DataGridRow]) { $g.SelectedItem = $dep.Item }
        } catch { }
    }, $true)
    $grid.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
        param($s, $e)
        # 差异1：Click 是冒泡事件，sender 是挂着处理器的 DataGrid，真正的 CheckBox 在 OriginalSource。
        # 原写法 `if ($s -is [CheckBox])` 永远为假 → 勾选后没有任何代码被执行，这就是「勾选无反应」的根因。
        $src = $e.OriginalSource
        if (-not ($src -is [System.Windows.Controls.CheckBox])) { return }
        $it = $src.DataContext
        if ($null -eq $it -or -not $it.IsRemovable) { return }
        # 差异2：显式回写行模型，不依赖绑定（PSCustomObject 的 TwoWay 绑定不会回写）
        $it.IsSelected = [bool]$src.IsChecked
        $p = $src
        $guard = 0
        while ($null -ne $p -and -not ($p -is [System.Windows.Controls.DataGridRow]) -and $guard -lt 20) {
            $p = [System.Windows.Media.VisualTreeHelper]::GetParent($p)
            $guard++
        }
        if ($null -ne $p) {
            if ($it.IsSelected) { $p.Background = New-GuiBrush '#EDF7F8' } else { $p.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
        }
        Update-GuiSelection
    }, $true)
    $grid.add_LoadingRow({
        param($s, $e)
        $row = $e.Row
        if ($null -eq $row) { return }
        $it = $row.Item
        if ($null -ne $it -and $it.IsSelected) { $row.Background = New-GuiBrush '#EDF7F8' } else { $row.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
    })
    # “全选/清空”不经鼠标，看不到勾选框翻转，只能靠 PropertyChanged 刷新行底色
    $grid.add_CurrentCellChanged({
        param($s, $e)
        Refresh-GuiRowTint
    })
}

# 按行模型的 IsSelected 重刷底色：只处理虚拟化下已真实存在的行（滚动时由 LoadingRow 补上）
function Refresh-GuiRowTint {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['ResultsGrid']
    if ($null -eq $grid) { return }
    $rows = New-Object System.Collections.ArrayList
    $q = New-Object System.Collections.Queue
    try { $q.Enqueue($grid) } catch { return }
    $guard = 0
    while ($q.Count -gt 0 -and $guard -lt 20000) {
        $cur = $q.Dequeue()
        $guard++
        if ($cur -is [System.Windows.Controls.DataGridRow]) { [void]$rows.Add($cur); continue }
        $n = 0
        try { $n = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($cur) } catch { $n = 0 }
        for ($k = 0; $k -lt $n; $k++) {
            try { $q.Enqueue([System.Windows.Media.VisualTreeHelper]::GetChild($cur, $k)) } catch { }
        }
    }
    foreach ($row in $rows) {
        $it = $row.Item
        if ($null -ne $it -and $it.IsSelected) { $row.Background = New-GuiBrush '#EDF7F8' } else { $row.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
    }
}

function Show-GuiWindowOnce {
    param([string]$Lang)
    $Lang = Get-LangCode -Code $Lang   # [WinTrash-CN][B5] chuẩn hoá mã ngôn ngữ (zh-tw -> zh-TW)
    $T = Get-GuiLangText -Lang $Lang
    $script:GuiLang = $Lang
    $script:GuiTextCur = $T
    $script:GuiLangTable = Get-LangTable -Code $Lang
    $script:GuiQueue = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    $script:GuiJob = $null
    $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
    $script:GuiFilterCat = ''
    $script:GuiFilterSev = ''
    $script:GuiFilterVendor = ''
    $script:GuiVendorLoading = $false
    $script:GuiRuleState = $null
    $script:GuiRuleSelItem = $null
    $script:GuiRuleLoading = $false
    $script:GuiAuditJob = $null
    $script:GuiAuditResult = $null
    $script:GuiSpaceJob = $null
    $script:GuiSpaceResult = $null
    $script:GuiSpaceSelected = @{}
    $script:GuiSpaceCardNodes = $null
    $script:GuiConfirmItems = $null
    $script:GuiAppxJob = $null
    $script:GuiAppxResult = $null
    $script:GuiAssocJob = $null
    $script:GuiAssocResult = $null
    $script:GuiSearch = ''
    $script:GuiView = 'scan'
    $script:GuiScanElapsed = 0.0
    $script:GuiScanned = $false
    $script:GuiScanProg = $null
    $script:GuiCacheSelectedIds = @()
    $script:GuiCacheFile = ''
    # 命令行参数优先（提权子进程一定能拿到），环境变量仅作同进程兜底
    if ($script:GuiCacheArg -and (Test-Path -LiteralPath $script:GuiCacheArg)) { $script:GuiCacheFile = $script:GuiCacheArg }
    $script:GuiCacheArg = ''
    if (-not $script:GuiCacheFile) {
        $cacheEnv = [string]$env:WINTRASH_GUI_CACHE
        if ($cacheEnv -and (Test-Path -LiteralPath $cacheEnv)) { $script:GuiCacheFile = $cacheEnv }
    }
    [Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
    $script:GuiSortKey = ''
    $script:GuiSortAsc = $true
    $script:GuiVisible = $null
    $script:GuiReload = $false
    $script:GuiReloadLang = $Lang
    $guiPrefs = Get-GuiPrefs

    $window = [System.Windows.Markup.XamlReader]::Parse($script:GuiXaml)
    $script:GuiWindow = $window
    try {
        if ([double]$guiPrefs.Width -ge 720) { $window.Width = [double]$guiPrefs.Width }
        if ([double]$guiPrefs.Height -ge 480) { $window.Height = [double]$guiPrefs.Height }
        if ([bool]$guiPrefs.Maximized) { $window.WindowState = [System.Windows.WindowState]::Maximized }
    } catch { }

    $refNames = @('TxtSubtitle', 'TxtVersion', 'AdminBanner', 'TxtAdminBanner', 'BtnElevate', 'TxtSideFoot',
        'NavScan', 'NavTasks', 'NavHealth', 'NavBackup', 'NavIgnore', 'NavRules', 'NavSpace', 'NavExport', 'NavSchedule', 'NavSettings',
        'ViewTasks', 'TxtTasksTitle', 'TxtTasksTag', 'TxtTasksSub', 'TaskList',
        'ViewSchedule', 'TxtSchedTitle', 'TxtSchedTag', 'TxtSchedIntro', 'TxtSchedStateLabel', 'TxtSchedState', 'TxtSchedKind', 'TxtSchedCfgTitle',
        'TxtFreqLabel', 'CmbFreq', 'TxtDayLabel', 'CmbDay', 'TxtWeekLabel', 'CmbWeekday', 'TxtTimeLabel', 'TxtSchedTime', 'TxtTaskNameLabel', 'TxtSchedName',
        'TxtOtherLabel', 'ChkOtherUsers', 'BtnSchedSave', 'BtnSchedApply', 'BtnSchedDelete', 'BtnSchedFolder',
        'ViewHealth', 'TxtHealthTitle', 'TxtHealthTag', 'TxtHealthIntro', 'BtnHealthRun', 'BtnHealthRescan', 'BtnHealthAudit', 'BtnHealthAppx', 'HealthScoreCard', 'HealthList',
        'TxtAuditTitle', 'TxtAuditSummary', 'TxtAuditDisclaimer', 'AuditList',
        'TxtAppxTitle', 'TxtAppxSummary', 'TxtAppxDisclaimer', 'AppxList',
        'BtnHealthAssoc', 'TxtAssocTitle', 'TxtAssocSummary', 'TxtAssocDisclaimer', 'AssocList',
        'ViewSpace', 'TxtSpaceTitle', 'TxtSpaceIntro', 'BtnSpaceRun', 'BtnSpaceClean', 'BtnSpaceSelectAll', 'BtnSpaceSelectNone', 'TxtSpaceChkHint',
        'TxtSpaceSummary', 'TxtSpaceCatTitle', 'SpaceCatList', 'TxtSpaceTopTitle', 'SpaceTopList', 'TxtSpaceDisclaimer',
        'NavSnapshots', 'ViewSnapshot', 'TxtSnapTitle', 'TxtSnapTag', 'TxtSnapIntro', 'TxtSnapDiffTitle', 'TxtSnapDiff',
        'TxtSnapListTitle', 'SnapList', 'TxtSnapBatchTitle', 'SnapBatchList',
        'TxtSettingsSchedLabel', 'TxtSettingsSchedDesc', 'BtnSettingsSched',
        'ViewScan', 'TxtScanTitle', 'TxtScanStats', 'BtnRescan', 'BtnQuickHtml', 'CatChips', 'TxtSearch', 'SearchHint', 'CmbVendor', 'CmbSev', 'BtnSelectAll', 'BtnSelectNone', 'ResultsGrid', 'TxtSelStatus', 'TxtReadOnlyHint', 'BtnClean',
        'ViewBackup', 'TxtBackupTitle', 'TxtBackupSub', 'BackupList',
        'ViewIgnore', 'TxtIgnoreTitle', 'TxtIgnoreSub', 'BtnIgnoreClear', 'IgnoreList',
        'ViewRules', 'TxtRulesTitle', 'TxtRulesSub', 'TxtRuleNotice', 'BtnRuleSave', 'BtnRuleTest', 'BtnRuleConvert', 'BtnRuleReload',
        'RuleVendorList', 'TxtRuleFieldId', 'TxtRuleVendorId', 'TxtRuleFieldDisplay', 'TxtRuleDisplay', 'TxtRuleFieldPatterns', 'TxtRulePatterns',
        'TxtRuleFieldFolders', 'TxtRuleFolders', 'TxtRuleFieldRegKeys', 'TxtRuleRegKeys', 'BtnRuleNewVendor', 'BtnRuleCloneVendor', 'BtnRuleDeleteVendor',
        'BtnRuleToggleVendor', 'BtnRuleRestore', 'BtnRuleAddRow', 'BtnRuleDelRow', 'RuleGrid', 'TxtRuleTestOut',
        'ViewExport', 'TxtExportTitle', 'TxtExportSub', 'TxtExportInfo', 'TxtExportHtmlCard', 'TxtExportHtmlDesc', 'BtnExportHtml2', 'TxtExportCsvCard', 'TxtExportCsvDesc', 'BtnExportCsv', 'TxtExportJsonCard', 'TxtExportJsonDesc', 'BtnExportJson', 'TxtExportDiagCard', 'TxtExportDiagDesc', 'BtnExportDiag',
        'ViewSettings', 'TxtSettingsTitle', 'TxtSettingsSub', 'TxtLangLabel', 'TxtLangDesc', 'CmbLang', 'BtnApplyLang', 'TxtAboutLabel', 'TxtAboutDesc', 'BtnCheckUpdate', 'BtnStarRepo', 'UpdateOverlay', 'TxtUpdDlgTitle', 'TxtUpdDlgBody', 'UpdNotesBox', 'TxtUpdDlgNotes', 'BtnUpdDlgCancel', 'BtnUpdDlgAlt', 'BtnUpdDlgMain',
        'ImpactPanel', 'ImpactCol', 'TxtImpactTitle', 'ImpactBody', 'BtnImpactClear', 'BtnImpactClean',
        'BusyOverlay', 'TxtBusyTitle', 'BusyProgress', 'TxtBusyLog', 'BtnBusyCancel',
        'ConfirmOverlay', 'TxtConfirmTitle', 'TxtConfirmSummary', 'TxtConfirmList', 'TxtConfirmBackupLabel', 'TxtConfirmBackupPath', 'TxtConfirmNote', 'ChkRestorePoint', 'BtnCancelClean', 'BtnConfirmClean',
        'ElevateOverlay', 'TxtElevateTitle', 'TxtElevateBody',
        'Toast', 'TxtToast')
    $refs = @{}
    foreach ($n in $refNames) { $refs[$n] = $window.FindName($n) }
    $script:GuiRefs = $refs
    # [S6] 确认面板的「先创建还原点」勾选：沿用上次选择（默认不勾）
    if ($null -ne $refs['ChkRestorePoint']) {
        $refs['ChkRestorePoint'].Content = [string]$T.ConfirmRestorePoint
        $refs['ChkRestorePoint'].IsChecked = [bool]$guiPrefs.RestorePoint
    }

    # [WinTrash-CN][B5] đặt font theo ngôn ngữ (Ja/Ko/zh-TW cần font CJK tương ứng)
    try {
        $uiFont = New-Object System.Windows.Media.FontFamily (Get-GuiFontStack -Kind 'ui')
        $monoFontFamily = New-Object System.Windows.Media.FontFamily (Get-GuiFontStack -Kind 'mono')
        $window.FontFamily = $uiFont
        if ($refs['TxtBusyLog']) { $refs['TxtBusyLog'].FontFamily = $monoFontFamily }
        if ($refs['TxtConfirmBackupPath']) { $refs['TxtConfirmBackupPath'].FontFamily = $monoFontFamily }
    } catch { }

    $window.Title = $T.Title
    $refs['TxtSubtitle'].Text = $T.Subtitle
    $refs['TxtVersion'].Text = 'v' + [string]$script:WinTrashVersion
    $refs['NavScan'].Content = $T.NavScan
    $refs['NavBackup'].Content = $T.NavBackup
    $refs['NavIgnore'].Content = $T.NavIgnore
    $refs['NavRules'].Content = $T.NavRules
    $refs['NavSpace'].Content = $T.NavSpace
    $refs['NavExport'].Content = $T.NavExport
    $refs['NavSettings'].Content = $T.NavSettings
    $refs['NavTasks'].Content = $T.NavTasks
    $refs['NavSchedule'].Content = $T.NavSchedule
    $refs['NavHealth'].Content = $T.NavHealth
    $refs['TxtSideFoot'].Text = ([string]$T.SideFoot + [Environment]::NewLine + [string]$T.SideFoot2)
    $refs['TxtScanTitle'].Text = $T.ScanTitle
    $refs['BtnRescan'].Content = $T.Rescan
    $refs['BtnQuickHtml'].Content = $T.ExportHtml
    $refs['SearchHint'].Text = $T.SearchHint
    $refs['BtnSelectAll'].Content = $T.SelectAll
    $refs['BtnSelectNone'].Content = $T.SelectNone
    $refs['TxtReadOnlyHint'].Text = $T.ReadOnlyHint
    $refs['BtnClean'].Content = $T.CleanBtn
    $refs['TxtImpactTitle'].Text = $T.ImpactTitle
    $refs['BtnImpactClear'].Content = $T.ClearSel
    $refs['BtnImpactClean'].Content = $T.BackupClean
    $refs['BtnImpactClean'].ToolTip = $null
    $refs['TxtBackupTitle'].Text = $T.BackupTitle
    $refs['TxtBackupSub'].Text = $T.BackupSub
    $refs['TxtIgnoreTitle'].Text = $T.IgnoreTitle
    $refs['TxtIgnoreSub'].Text = $T.IgnoreSub
    $refs['BtnIgnoreClear'].Content = $T.IgnoreClear
    $refs['TxtExportTitle'].Text = $T.ExportTitle
    $refs['TxtExportSub'].Text = $T.ExportSub
    $refs['TxtExportHtmlCard'].Text = $T.ExportHtmlCard
    $refs['TxtExportHtmlDesc'].Text = $T.ExportHtmlDesc
    $refs['BtnExportHtml2'].Content = $T.ExportHtmlBtn
    $refs['TxtExportCsvCard'].Text = $T.ExportCsvCard
    $refs['TxtExportCsvDesc'].Text = $T.ExportCsvDesc
    $refs['BtnExportCsv'].Content = $T.ExportCsvBtn
    $refs['TxtExportJsonCard'].Text = $T.ExportJsonCard
    $refs['TxtExportJsonDesc'].Text = $T.ExportJsonDesc
    $refs['BtnExportJson'].Content = $T.ExportJsonBtn
    $refs['TxtExportDiagCard'].Text = $T.ExportDiagCard
    $refs['TxtExportDiagDesc'].Text = $T.ExportDiagDesc
    $refs['BtnExportDiag'].Content = $T.ExportDiagBtn
    $refs['TxtSettingsTitle'].Text = $T.SettingsTitle
    $refs['TxtSettingsSub'].Text = ($T.SettingsSub -f [string]$script:WinTrashVersion)
    $refs['TxtLangLabel'].Text = $T.LangLabel
    $refs['TxtLangDesc'].Text = $T.LangDesc
    $refs['BtnApplyLang'].Content = $T.ApplyLang
    Update-GuiSettingsAbout
    $refs['BtnStarRepo'].Content = $T.NavStar
    # [B3] GUI: 自动扫描计划（tác vụ = 计划任务）
    $refs['TxtTasksTitle'].Text = $T.TasksTitle
    $refs['TxtTasksTag'].Text = $T.G_Tasks
    $refs['TxtTasksSub'].Text = $T.TaskSub
    $refs['TxtSchedTitle'].Text = $T.SchedTitle
    $refs['TxtSchedTag'].Text = $T.G_Schedule
    $refs['TxtSchedIntro'].Text = $T.SchedIntro
    $refs['TxtSchedStateLabel'].Text = $T.TaskState
    $refs['TxtSchedCfgTitle'].Text = $T.SchedCfgTitle
    $refs['TxtFreqLabel'].Text = $T.SchedFreq
    $refs['TxtDayLabel'].Text = $T.SchedDay
    $refs['TxtWeekLabel'].Text = $T.SchedWeek
    $refs['TxtTimeLabel'].Text = $T.SchedTime
    $refs['TxtTaskNameLabel'].Text = $T.SchedTaskName
    $refs['TxtOtherLabel'].Text = $T.SchedOtherUsers
    $refs['BtnSchedSave'].Content = $T.SaveCfg
    $refs['BtnSchedApply'].Content = $T.ApplyTask
    $refs['BtnSchedDelete'].Content = $T.DeleteTask
    $refs['BtnSchedFolder'].Content = $T.SchedFolder
    $refs['TxtHealthTitle'].Text = $T.HealthTitle
    $refs['TxtHealthTag'].Text = '[C2]'
    $refs['TxtHealthIntro'].Text = $T.HealthIntro
    $refs['BtnHealthRun'].Content = $T.HealthRunBtn
    $refs['BtnHealthRescan'].Content = $T.HealthRescanBtn
    $refs['BtnHealthAudit'].Content = $T.HealthAuditBtn
    $refs['BtnHealthAppx'].Content = $T.AppxBtn
    $Lg0 = $script:GuiLangTable
    $refs['TxtAuditTitle'].Text = [string]$Lg0.AuditCliTitle
    $refs['TxtAuditSummary'].Text = [string]$T.AuditIdle
    $refs['TxtAuditDisclaimer'].Text = [string]$Lg0.AuditCliDisclaimer
    $refs['TxtAppxTitle'].Text = [string]$T.AppxTitle
    $refs['TxtAppxSummary'].Text = [string]$T.AppxRunning
    $refs['TxtAppxDisclaimer'].Text = [string]$Lg0.AppxDisclaimer
    $refs['BtnHealthAssoc'].Content = [string]$T.HealthAssocBtn
    $refs['TxtAssocTitle'].Text = [string]$T.AssocTitle
    $refs['TxtAssocSummary'].Text = [string]$T.AssocRunning
    $refs['TxtAssocDisclaimer'].Text = [string]$T.AssocDisclaimer
    # [M1] 空间分析视图
    $refs['TxtSpaceTitle'].Text = [string]$T.SpaceTitle
    $refs['TxtSpaceIntro'].Text = [string]$T.SpaceIntro
    $refs['BtnSpaceRun'].Content = [string]$T.SpaceRunBtn
    $refs['BtnSpaceClean'].Content = [string]$T.SpaceCleanBtn
    $refs['BtnSpaceClean'].ToolTip = [string]$T.SpaceImpactHint
    $refs['BtnSpaceSelectAll'].Content = [string]$T.SpaceSelectAllBtn
    $refs['BtnSpaceSelectNone'].Content = [string]$T.SpaceSelectNoneBtn
    $refs['TxtSpaceChkHint'].Text = [string]$T.SpaceChkHint
    $refs['TxtSpaceSummary'].Text = [string]$T.SpaceIdle
    $refs['TxtSpaceCatTitle'].Text = [string]$T.SpaceCatTitle
    $refs['TxtSpaceTopTitle'].Text = [string]$T.SpaceTopTitle
    $refs['TxtSpaceDisclaimer'].Text = [string]$T.SpaceDisclaimer
    # [S5] 规则编辑器视图
    $refs['TxtRulesTitle'].Text = [string]$T.RulesTitle
    $refs['TxtRulesSub'].Text = [string]$T.RulesSub
    $refs['TxtRuleNotice'].Text = [string]$T.RuleNotice
    $refs['BtnRuleSave'].Content = [string]$T.RuleSave
    $refs['BtnRuleTest'].Content = [string]$T.RuleTest
    $refs['BtnRuleConvert'].Content = [string]$T.RuleConvert
    $refs['BtnRuleReload'].Content = [string]$T.RuleReload
    $refs['TxtRuleFieldId'].Text = [string]$T.RuleFieldId
    $refs['TxtRuleFieldDisplay'].Text = [string]$T.RuleFieldDisplay
    $refs['TxtRuleFieldPatterns'].Text = [string]$T.RuleFieldPatterns
    $refs['TxtRuleFieldFolders'].Text = [string]$T.RuleFieldFolders
    $refs['TxtRuleFieldRegKeys'].Text = [string]$T.RuleFieldRegKeys
    $refs['BtnRuleNewVendor'].Content = [string]$T.RuleNewVendor
    $refs['BtnRuleCloneVendor'].Content = [string]$T.RuleCloneVendor
    $refs['BtnRuleDeleteVendor'].Content = [string]$T.RuleDeleteVendor
    $refs['BtnRuleToggleVendor'].Content = [string]$T.RuleToggleVendor
    $refs['BtnRuleRestore'].Content = [string]$T.RuleRestoreVendor
    $refs['BtnRuleAddRow'].Content = [string]$T.RuleAddRow
    $refs['BtnRuleDelRow'].Content = [string]$T.RuleDelRow
    $refs['TxtRuleTestOut'].Text = [string]$T.RuleTestHint
    $refs['NavSnapshots'].Content = $T.NavSnapshots
    $refs['TxtSnapTitle'].Text = $T.SnapTitle
    $refs['TxtSnapTag'].Text = $T.G_Snapshots
    $refs['TxtSnapIntro'].Text = $T.SnapIntro
    $refs['TxtSnapDiffTitle'].Text = $T.SnapDiffTitle
    $refs['TxtSnapListTitle'].Text = $T.SnapListTitle
    $refs['TxtSnapBatchTitle'].Text = $T.SnapBatchTitle
    $refs['TxtSettingsSchedLabel'].Text = $T.SettingsSchedLabel
    $refs['TxtSettingsSchedDesc'].Text = $T.SettingsSchedDesc
    $refs['BtnSettingsSched'].Content = $T.SettingsSchedBtn
    $refs['TxtConfirmBackupLabel'].Text = $T.ConfirmBackup
    $refs['TxtConfirmNote'].Text = $T.ConfirmNote
    $refs['BtnBusyCancel'].Content = $T.CleanStopBtn
    $refs['BtnCancelClean'].Content = $T.Cancel
    $refs['BtnConfirmClean'].Content = $T.ConfirmClean

    $L0 = $script:GuiLangTable
    if (Test-IsAdmin) {
        $refs['AdminBanner'].Background = New-GuiBrush '#E7F5EC'
        $refs['AdminBanner'].BorderBrush = New-GuiBrush '#CDE8D8'
        $refs['TxtAdminBanner'].Text = [string]$L0.AdminYes
        $refs['TxtAdminBanner'].Foreground = New-GuiBrush '#12683F'
        $refs['BtnElevate'].Visibility = [System.Windows.Visibility]::Collapsed
    } else {
        $refs['TxtAdminBanner'].Text = [string]$L0.AdminNo
        $refs['BtnElevate'].Content = $T.ElevateBtn
    }

    $cmb = $refs['CmbSev']
    $cmb.Items.Clear()
    [void]$cmb.Items.Add($T.SevAll)
    [void]$cmb.Items.Add($T.SevHigh)
    [void]$cmb.Items.Add($T.SevMed)
    [void]$cmb.Items.Add($T.SevInfo)
    $cmb.SelectedIndex = 0

    $cl = $refs['CmbLang']
    $cl.Items.Clear()
    # [WinTrash-CN][B5] danh sách ngôn ngữ lấy động từ $script:LangOrder
    $langItems = @()
    foreach ($lc in $script:LangOrder) {
        $langItems += , @{ Code = $lc; Label = (Get-LangName -Code $lc) }
    }
    $selIdx = 0
    for ($li = 0; $li -lt $langItems.Count; $li++) {
        $item = New-Object System.Windows.Controls.ComboBoxItem
        $item.Content = $langItems[$li].Label
        $item.Tag = $langItems[$li].Code
        [void]$cl.Items.Add($item)
        if ($langItems[$li].Code -eq $Lang) { $selIdx = $li }
    }
    $cl.SelectedIndex = $selIdx

    Initialize-GuiGrid -Window $window -T $T
    Initialize-GuiRuleGrid -T $T
    Update-GuiVendorFilter

    $refs['BtnRescan'].Add_Click({ Start-GuiScan })
    $refs['BtnQuickHtml'].Add_Click({ Invoke-GuiExport -Kind 'html' })
    $refs['BtnExportHtml2'].Add_Click({ Invoke-GuiExport -Kind 'html' })
    $refs['BtnExportCsv'].Add_Click({ Invoke-GuiExport -Kind 'csv' })
    $refs['BtnExportJson'].Add_Click({ Invoke-GuiExport -Kind 'json' })
    $refs['BtnExportDiag'].Add_Click({ Invoke-GuiDiagnose })
    $refs['BtnClean'].Add_Click({ Show-GuiConfirm })
    $refs['BtnImpactClean'].Add_Click({
        if ([string]$script:GuiView -eq 'space') { Invoke-GuiSpaceClean } else { Show-GuiConfirm }
    })
    $refs['BtnImpactClear'].Add_Click({
        if ([string]$script:GuiView -eq 'space') { Clear-GuiSpaceSelection } else { Set-GuiSelectionAll -Select $false }
    })
    $refs['BtnSelectAll'].Add_Click({ Set-GuiSelectionAll -Select $true })
    $refs['BtnSelectNone'].Add_Click({ Set-GuiSelectionAll -Select $false })
    $refs['BtnCancelClean'].Add_Click({
        $script:GuiConfirmItems = $null
        $script:GuiRefs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    })
    $refs['BtnConfirmClean'].Add_Click({ Confirm-GuiClean })
    $refs['BtnBusyCancel'].Add_Click({ Request-GuiCleanStop })
    $refs['BtnIgnoreClear'].Add_Click({ Clear-GuiIgnore })
    $refs['BtnApplyLang'].Add_Click({ Apply-GuiLanguage })
    $refs['BtnElevate'].Add_Click({ Start-GuiElevate })
    $refs['BtnSchedSave'].Add_Click({ Invoke-GuiScheduleSave })
    $refs['BtnSchedApply'].Add_Click({ Invoke-GuiScheduleApply })
    $refs['BtnSchedDelete'].Add_Click({ Invoke-GuiScheduleDelete })
    $refs['BtnSchedFolder'].Add_Click({ Invoke-GuiScheduleOpenFolder })
    $refs['BtnSettingsSched'].Add_Click({
        $script:GuiView = 'schedule'
        Update-GuiView
    })
    $refs['BtnStarRepo'].Add_Click({ Show-GuiStarConfirm })
    $refs['BtnCheckUpdate'].Add_Click({ Show-GuiUpdateCheckConfirm })
    $refs['BtnUpdDlgCancel'].Add_Click({ Invoke-GuiUpdateDialogButton -Slot 'Cancel' })
    $refs['BtnUpdDlgAlt'].Add_Click({ Invoke-GuiUpdateDialogButton -Slot 'Alt' })
    $refs['BtnUpdDlgMain'].Add_Click({ Invoke-GuiUpdateDialogButton -Slot 'Main' })
    $refs['BtnHealthRun'].Add_Click({ Invoke-GuiHealthRun })
    $refs['BtnHealthRescan'].Add_Click({ Invoke-GuiHealthRescan })
    $refs['BtnHealthAudit'].Add_Click({ Start-GuiAuditJob })
    $refs['BtnHealthAppx'].Add_Click({ Start-GuiAppxJob })
    $refs['BtnHealthAssoc'].Add_Click({ Start-GuiAssocJob })
    $refs['BtnSpaceRun'].Add_Click({ Start-GuiSpaceJob })
    $refs['BtnSpaceClean'].Add_Click({ Invoke-GuiSpaceClean })
    $refs['BtnSpaceSelectAll'].Add_Click({ Set-GuiSpaceSelectionAll })
    $refs['BtnSpaceSelectNone'].Add_Click({ Clear-GuiSpaceSelection })

    # [S5] 规则编辑器事件
    $refs['BtnRuleSave'].Add_Click({ Invoke-GuiRuleSave })
    $refs['BtnRuleReload'].Add_Click({ Invoke-GuiRuleReload })
    $refs['BtnRuleConvert'].Add_Click({ Invoke-GuiRuleConvert })
    $refs['BtnRuleTest'].Add_Click({ Invoke-GuiRuleTest })
    $refs['BtnRuleNewVendor'].Add_Click({ Invoke-GuiRuleNewVendor })
    $refs['BtnRuleCloneVendor'].Add_Click({ Invoke-GuiRuleCloneVendor })
    $refs['BtnRuleDeleteVendor'].Add_Click({ Invoke-GuiRuleDeleteVendor })
    $refs['BtnRuleToggleVendor'].Add_Click({ Invoke-GuiRuleToggleVendor })
    $refs['BtnRuleRestore'].Add_Click({ Invoke-GuiRuleRestore })
    $refs['BtnRuleAddRow'].Add_Click({ Invoke-GuiRuleAddRow })
    $refs['BtnRuleDelRow'].Add_Click({ Invoke-GuiRuleDelRow })
    $refs['RuleGrid'].Add_SelectionChanged({
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        $st = $script:GuiRuleState
        $legacyFile = ($null -ne $st -and [bool]$st.Legacy)
        $it = $script:GuiRuleSelItem
        $org = if ($null -ne $it) { [string]$it.Origin } else { '' }
        $locked = ($null -eq $it -or $org -eq 'builtin' -or $org -eq 'legacy' -or $legacyFile)
        Set-GuiRuleButtons -Item $it -Locked $locked -LegacyFile $legacyFile
    })
    $refs['RuleGrid'].Add_CellEditEnding({
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        $st = $script:GuiRuleState
        if ($null -ne $st) { $st.Dirty = $true }
    })
    $refs['RuleVendorList'].Add_SelectionChanged({
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        Complete-GuiRuleGridEdit
        $it = $null
        if ($null -ne $s.SelectedItem -and $null -ne $s.SelectedItem.Tag) { $it = $s.SelectedItem.Tag }
        $script:GuiRuleSelItem = $it
        Show-GuiRuleVendorDetail -Item $it
    })
    $ruleTextHandler = {
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        $it = $script:GuiRuleSelItem
        if ($null -eq $it) { return }
        $st = $script:GuiRuleState
        if ($null -eq $st -or [bool]$st.Legacy) { return }
        $org = [string]$it.Origin
        if ($org -eq 'builtin' -or $org -eq 'legacy') { return }
        $r = $script:GuiRefs
        $txt = [string]$s.Text
        if ([object]::ReferenceEquals($s, $r['TxtRuleVendorId'])) { $it.Vendor = $txt.Trim() }
        elseif ([object]::ReferenceEquals($s, $r['TxtRuleDisplay'])) { $it.Display = $txt }
        elseif ([object]::ReferenceEquals($s, $r['TxtRulePatterns'])) { $it.NamePatterns = $txt }
        elseif ([object]::ReferenceEquals($s, $r['TxtRuleFolders'])) { $it.Folders = $txt }
        elseif ([object]::ReferenceEquals($s, $r['TxtRuleRegKeys'])) { $it.RegistryKeys = $txt }
        $st.Dirty = $true
    }
    foreach ($rn in @('TxtRuleVendorId', 'TxtRuleDisplay', 'TxtRulePatterns', 'TxtRuleFolders', 'TxtRuleRegKeys')) {
        $refs[$rn].Add_TextChanged($ruleTextHandler)
    }

    # [M10] 厂商筛选下拉（Tag 存厂商名；每次新扫描重置为全部，不写偏好）
    $refs['CmbVendor'].Add_SelectionChanged({
        param($s, $e)
        if ($script:GuiVendorLoading) { return }
        $tag = ''
        if ($null -ne $s.SelectedItem -and $null -ne $s.SelectedItem.Tag) { $tag = [string]$s.SelectedItem.Tag }
        $script:GuiFilterVendor = $tag
        if ($null -ne $script:GuiRefs) { Update-GuiTable }
    })

    $navHandler = {
        param($s, $e)
        $script:GuiView = [string]$s.Tag
        Update-GuiView
    }
    foreach ($navName in @('NavScan', 'NavTasks', 'NavHealth', 'NavBackup', 'NavIgnore', 'NavRules', 'NavSpace', 'NavExport', 'NavSchedule', 'NavSnapshots', 'NavSettings')) {
        $refs[$navName].Add_Click($navHandler)
    }

    $refs['CmbSev'].Add_SelectionChanged({
        param($s, $e)
        $idx = [int]$s.SelectedIndex
        $sev = ''
        if ($idx -eq 1) { $sev = 'High' } elseif ($idx -eq 2) { $sev = 'Medium' } elseif ($idx -eq 3) { $sev = 'Info' }
        $script:GuiFilterSev = $sev
        if ($null -ne $script:GuiRefs) { Update-GuiTable }
    })
    $refs['TxtSearch'].Add_TextChanged({
        param($s, $e)
        $txt = [string]$s.Text
        $script:GuiSearch = $txt.Trim().ToLowerInvariant()
        if ($txt.Length -eq 0) { $script:GuiRefs['SearchHint'].Visibility = [System.Windows.Visibility]::Visible } else { $script:GuiRefs['SearchHint'].Visibility = [System.Windows.Visibility]::Collapsed }
        if ($null -ne $script:GuiRefs) { Update-GuiTable }
    })

    $script:GuiToastTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:GuiToastTimer.Interval = [TimeSpan]::FromSeconds(2.8)
    $script:GuiToastTimer.Add_Tick({
        $script:GuiToastTimer.Stop()
        if ($null -ne $script:GuiRefs) { $script:GuiRefs['Toast'].Visibility = [System.Windows.Visibility]::Collapsed }
    })
    $script:GuiTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:GuiTimer.Interval = [TimeSpan]::FromMilliseconds(120)
    $script:GuiTimer.Add_Tick({
        Update-GuiQueue
        Update-GuiScanProgressLive
    })
    $script:GuiTimer.Start()

    $window.Add_Loaded({
        param($s, $e)
        Update-GuiView
        Update-GuiScanStats
        Update-GuiSelection
        if ($script:GuiCacheFile) {
            if (Import-GuiScanCache -Path $script:GuiCacheFile) {
                Start-GuiAdminSupplementScan
            } else {
                Start-GuiScan
            }
        } else {
            Start-GuiScan
        }
    })
    $window.Add_Closing({
        param($s, $e)
        # [S6] 关闭时记住窗口尺寸 / 当前筛选 / 还原点勾选
        try {
            if ($null -ne $script:GuiRefs) {
                $w = $script:GuiWindow
                $isMax = ($w.WindowState -eq [System.Windows.WindowState]::Maximized)
                $rw = if ($isMax -and $w.RestoreBounds.Width -gt 0) { $w.RestoreBounds.Width } else { $w.ActualWidth }
                $rh = if ($isMax -and $w.RestoreBounds.Height -gt 0) { $w.RestoreBounds.Height } else { $w.ActualHeight }
                $ck = $script:GuiRefs['ChkRestorePoint']
                Save-GuiPrefs @{
                    Width = $rw; Height = $rh; Maximized = $isMax
                    Search = [string]$script:GuiRefs['TxtSearch'].Text
                    Severity = [int]$script:GuiRefs['CmbSev'].SelectedIndex
                    Category = [string]$script:GuiFilterCat
                    RestorePoint = ($null -ne $ck -and $ck.IsChecked -eq $true)
                }
            }
        } catch { }
        if ($script:GuiTimer) { $script:GuiTimer.Stop() }
        if ($script:GuiToastTimer) { $script:GuiToastTimer.Stop() }
        if ($script:GuiElevateTimer) { $script:GuiElevateTimer.Stop() }
        if ($null -ne $script:GuiCleanCancel) { try { $script:GuiCleanCancel.Cancel(); $script:GuiCleanCancel.Dispose() } catch { }; $script:GuiCleanCancel = $null }
        if ($null -ne $script:GuiElevatePending) {
            if ($script:GuiElevatePending.CacheFile) {
                try { Remove-Item -LiteralPath $script:GuiElevatePending.CacheFile -Force -ErrorAction SilentlyContinue } catch { }
            }
            try { Remove-Item -LiteralPath (Join-Path $script:GuiRoot 'WinTrashBackups\pending-clean.json') -Force -ErrorAction SilentlyContinue } catch { }
            $script:GuiElevatePending = $null
        }
        if ($script:GuiJob) {
            $j = $script:GuiJob
            $script:GuiJob = $null
            Stop-GuiJob -Job $j
        }
        if ($script:GuiAuditJob) {
            $aj = $script:GuiAuditJob
            $script:GuiAuditJob = $null
            Stop-GuiJob -Job $aj
        }
        if ($script:GuiSpaceJob) {
            $sj = $script:GuiSpaceJob
            $script:GuiSpaceJob = $null
            Stop-GuiJob -Job $sj
        }
        if ($script:GuiAppxJob) {
            $pj = $script:GuiAppxJob
            $script:GuiAppxJob = $null
            Stop-GuiJob -Job $pj
        }
        if ($script:GuiUpdateJob) {
            $uj = $script:GuiUpdateJob
            $script:GuiUpdateJob = $null
            Stop-GuiJob -Job $uj
        }
    })

    Update-GuiView
    Update-GuiScanStats
    Update-GuiSelection
    [void]$window.ShowDialog()
    if ($script:GuiTimer) { $script:GuiTimer.Stop() }
    if ($script:GuiToastTimer) { $script:GuiToastTimer.Stop() }
    if ($script:GuiReload) { return @{ Reload = $true; Lang = [string]$script:GuiReloadLang } }
    return @{ Reload = $false }
}

function Update-GuiQueue {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ($null -eq $script:GuiQueue) { return }
    while ($script:GuiQueue.Count -gt 0) {
        $ev = $script:GuiQueue.Dequeue()
        if ($null -eq $ev) { continue }
        $type = [string]$ev.Type
        if ($type -eq 'progress') {
            if ($null -eq $ev.Index) { continue }   # 'init' 事件没有 Index
            $idx = [int]$ev.Index
            $tot = [int]$ev.Total
            $nm = [string]$ev.Name
            if ($null -ne $ev.Elapsed) {
                # 记录模块起始时刻：Update-GuiScanProgressLive 用 120ms 计时器平滑刷新已用秒数
                $script:GuiScanProg = @{ Index = $idx; Total = $tot; Name = $nm; Base = [double]$ev.Elapsed; At = [DateTime]::UtcNow }
                $refs['TxtBusyLog'].Text = ($T.ScanBusyModuleElapsed -f $idx, $tot, $nm, [double]$ev.Elapsed)
            } else {
                $refs['TxtBusyLog'].Text = ($T.ScanBusyModule -f $idx, $tot, $nm)
            }
            $refs['BusyProgress'].Value = (100.0 * [double]$idx / [double][math]::Max(1, $tot))
        } elseif ($type -eq 'scan-done') {
            $arr = @($ev.Findings)
            $script:GuiScanProg = $null
            $isAdminSup = ($null -ne $script:GuiJob -and [string]$script:GuiJob.Type -eq 'scan-admin')
            if ($isAdminSup) {
                # 提权后的补充扫描：只合并新发现，保留缓存里的筛选 / 排序 / 选择
                [void](Merge-GuiFindings -Findings $arr)
                $script:GuiScanElapsed = [double]$script:GuiScanElapsed + [double]$ev.Seconds
                if (@($script:GuiCacheSelectedIds).Count -gt 0) {
                    $selHash = @{}
                    foreach ($id in $script:GuiCacheSelectedIds) { $selHash[[string]$id] = $true }
                    foreach ($it in $script:GuiItems) {
                        if ($it.IsRemovable -and $selHash.ContainsKey([string]$it.Id)) { $it.IsSelected = $true }
                    }
                }
                $script:GuiCacheSelectedIds = @()
                if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
                Set-GuiBusy -Visible $false
                Update-GuiVendorFilter
                Update-GuiChips
                Update-GuiTable
                Update-GuiSelection
                Update-GuiScanStats
                Show-GuiToast ($T.ScanDoneToast -f $script:GuiItems.Count, $script:GuiScanElapsed)
                if ($script:GuiView -eq 'health') { Update-GuiHealth }
                Check-GuiPendingClean
            } else {
                $script:GuiScanElapsed = [double]$ev.Seconds
                Set-GuiItemsFromFindings -Findings $arr
                Restore-GuiFilterPrefs
                $script:GuiScanned = $true
                Update-GuiVendorFilter
                Update-GuiChips
                Update-GuiTable
                Update-GuiSelection
                Update-GuiScanStats
                if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
                Set-GuiBusy -Visible $false
                Update-GuiSelection
                Show-GuiToast ($T.ScanDoneToast -f $script:GuiItems.Count, $script:GuiScanElapsed)
                if ($script:GuiView -eq 'health') { Update-GuiHealth }
                Check-GuiPendingClean
            }
        } elseif ($type -eq 'rp-ok') {
            Show-GuiToast ([string]$T.RpCreatedToast) 3
        } elseif ($type -eq 'rp-failed') {
            Show-GuiToast ($T.RpFailToast -f [string]$ev.Message) 5
        } elseif ($type -eq 'clean-ok') {
            $refs['TxtBusyLog'].Text = ($T.CleanBusyItem -f [int]$ev.Index, [int]$ev.Total, [string]$ev.Category, [string]$ev.Name)
            $refs['BusyProgress'].Value = (100.0 * [double]$ev.Index / [double][math]::Max(1, [int]$ev.Total))
        } elseif ($type -eq 'clean-fail') {
            $refs['TxtBusyLog'].Text = ($T.CleanBusyItem -f [int]$ev.Index, [int]$ev.Total, [string]$ev.Category, [string]$ev.Name)
            $refs['BusyProgress'].Value = (100.0 * [double]$ev.Index / [double][math]::Max(1, [int]$ev.Total))
        } elseif ($type -eq 'clean-done') {
            $ok = [int]$ev.Ok
            $fail = [int]$ev.Fail
            $bdir = [string]$ev.BackupDir
            $rem = if ($null -ne $ev.Remaining) { [int]$ev.Remaining } else { 0 }
            $isCancelled = ($null -ne $ev.Cancelled -and [bool]$ev.Cancelled)
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            if ($null -ne $script:GuiCleanCancel) { try { $script:GuiCleanCancel.Dispose() } catch { }; $script:GuiCleanCancel = $null }
            Set-GuiBusy -Visible $false
            if ($isCancelled) {
                # 独立「清理已停止」窗口，不沿用「清理完成」文案；不写 pending-clean.json，不自动续跑
                Show-GuiToast ($T.CleanStopToast -f $ok, $rem, $bdir) 4.5
                [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.CleanStopMsg -f $ok, $rem, $bdir), $T.CleanStopTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            } else {
                Show-GuiToast ($T.CleanDoneToast -f $ok, $fail, $bdir) 4.5
                [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.CleanDoneMsg -f $ok, $fail, $bdir), $T.CleanBusyTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            }
            foreach ($it in $script:GuiItems) { $it.IsSelected = $false }
            Update-GuiSelection
            if ($script:GuiView -eq 'space') { Start-GuiSpaceJob }
            Start-GuiScan
        } elseif ($type -eq 'restore-progress') {
            $refs['TxtBusyLog'].Text = [string]$ev.Text
        } elseif ($type -eq 'restore-done') {
            $ok = [int]$ev.Ok
            $fail = [int]$ev.Fail
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.RestoreDoneMsg -f $ok, $fail), $T.RestoreTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            Update-GuiBackupList
        } elseif ($type -eq 'rollback-done') {
            $ok = [int]$ev.Ok
            $fail = [int]$ev.Fail
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.SnapRollbackDone -f $ok, $fail), $T.SnapTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            Update-GuiSnapshots
        } elseif ($type -eq 'audit-done') {
            if ($script:GuiAuditJob) { Stop-GuiJob -Job $script:GuiAuditJob; $script:GuiAuditJob = $null }
            $script:GuiAuditResult = $ev
            Update-GuiAuditPanel
        } elseif ($type -eq 'audit-error') {
            if ($script:GuiAuditJob) { Stop-GuiJob -Job $script:GuiAuditJob; $script:GuiAuditJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiAuditPanel
        } elseif ($type -eq 'space-done') {
            if ($script:GuiSpaceJob) { Stop-GuiJob -Job $script:GuiSpaceJob; $script:GuiSpaceJob = $null }
            $script:GuiSpaceResult = $ev
            if ($script:GuiView -eq 'space') { Update-GuiSpacePanel }
        } elseif ($type -eq 'space-error') {
            if ($script:GuiSpaceJob) { Stop-GuiJob -Job $script:GuiSpaceJob; $script:GuiSpaceJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiSpacePanel
        } elseif ($type -eq 'appx-done') {
            if ($script:GuiAppxJob) { Stop-GuiJob -Job $script:GuiAppxJob; $script:GuiAppxJob = $null }
            $script:GuiAppxResult = $ev
            Update-GuiAppxPanel
        } elseif ($type -eq 'appx-error') {
            if ($script:GuiAppxJob) { Stop-GuiJob -Job $script:GuiAppxJob; $script:GuiAppxJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiAppxPanel
        } elseif ($type -eq 'assoc-done') {
            if ($script:GuiAssocJob) { Stop-GuiJob -Job $script:GuiAssocJob; $script:GuiAssocJob = $null }
            $script:GuiAssocResult = $ev
            Update-GuiAssocPanel
        } elseif ($type -eq 'assoc-error') {
            if ($script:GuiAssocJob) { Stop-GuiJob -Job $script:GuiAssocJob; $script:GuiAssocJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiAssocPanel
        } elseif ($type -eq 'update-check-done') {
            if ($script:GuiUpdateJob) { Stop-GuiJob -Job $script:GuiUpdateJob; $script:GuiUpdateJob = $null }
            $script:GuiUpdateStatusText = ''
            Update-GuiSettingsAbout
            Complete-GuiUpdateCheck -EventData $ev
        } elseif ($type -eq 'update-dl-done') {
            if ($script:GuiUpdateJob) { Stop-GuiJob -Job $script:GuiUpdateJob; $script:GuiUpdateJob = $null }
            $script:GuiUpdateStatusText = ''
            Update-GuiSettingsAbout
            Complete-GuiUpdateDownload -EventData $ev
        } elseif ($type -eq 'backup-op-progress') {
            $refs['TxtBusyLog'].Text = [string]$ev.Text
        } elseif ($type -eq 'backup-op-done') {
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            $act = [string]$ev.Action
            $okN = [int]$ev.Ok
            $failN = [int]$ev.Fail
            if ($okN -gt 0 -and $failN -eq 0) {
                if ($act -eq 'archive') { Show-GuiToast (($T.BackupArchiveDone) -f [string]$ev.Name, [int]$ev.Files, [int]$ev.Entries) 4.5 }
                elseif ($act -eq 'delete') { Show-GuiToast (($T.BackupDeleteDone) -f [string]$ev.Name) 4 }
                else { Show-GuiToast (($T.BackupMigrateDone) -f [string]$ev.Path, [int]$ev.Files) 5 }
            } else {
                if ($act -eq 'archive') { Show-GuiToast (($T.BackupArchiveFail) -f [string]$ev.Error) 5 }
                elseif ($act -eq 'delete') { Show-GuiToast (($T.BackupDeleteFail) -f [string]$ev.Error) 5 }
                else { Show-GuiToast (($T.BackupMigrateFail) -f [string]$ev.Error) 5 }
            }
            if ($script:GuiView -eq 'backup') { Update-GuiBackupList }
        } elseif ($type -eq 'error') {
            $msg = [string]$ev.Message
            $script:GuiScanProg = $null
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            if ($null -ne $script:GuiCleanCancel) { try { $script:GuiCleanCancel.Dispose() } catch { }; $script:GuiCleanCancel = $null }
            Set-GuiBusy -Visible $false
            Show-GuiToast ($T.ErrorToast -f $msg) 5
            Update-GuiSelection
        }
    }
}

function Show-WinTrashGui {
    param([hashtable]$L)
    $ap = [System.Threading.Thread]::CurrentThread.GetApartmentState()
    if ($ap -ne [System.Threading.ApartmentState]::STA) {
        try {
            $exe = (Get-Process -Id $PID).Path
            $argList = @()
            if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
            $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui')
            if ($script:Language) { $argList += @('-Language', [string]$script:Language) }
            Start-Process -FilePath $exe -ArgumentList $argList | Out-Null
        } catch { }
        return
    }
    Add-Type -AssemblyName PresentationFramework
    Add-Type -AssemblyName PresentationCore
    Add-Type -AssemblyName WindowsBase
    $prevGuiEnv = $env:WINTRASH_GUI
    $env:WINTRASH_GUI = '1'
    $lang = [string]$script:Language
    if (-not $lang) { $lang = 'zh' }
    try {
        while ($true) {
            $res = Show-GuiWindowOnce -Lang $lang
            if ($res -and $res.Reload) {
                $lang = [string]$res.Lang
                $script:Language = $lang
                continue
            }
            break
        }
    } finally {
        if ($null -eq $prevGuiEnv) { [Environment]::SetEnvironmentVariable('WINTRASH_GUI', $null) } else { $env:WINTRASH_GUI = $prevGuiEnv }
    }
}
