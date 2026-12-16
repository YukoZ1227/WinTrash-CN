# ════════════════════════ WPF GUI (C1) ════════════════════════
# [WinTrash-CN] C1 - 图形界面（WPF，零依赖，复用扫描/清理/导出/忽略/备份引擎）
# 入口：WinTrash.ps1 -Action gui  |  主菜单「打开图形界面」
# 设计稿：docs/gui-preview.html

$script:GuiSelfPath = $PSCommandPath
$script:GuiRoot = $PSScriptRoot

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
单文件 · 无安装 · 无联网"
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
        ConfirmNote = '清理前会自动备份；目录与文件进入回收站，超过 4 GB 的目录进入备份目录而非回收站。可随时用「备份与恢复」撤销。'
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
        ExportDone = '已导出：{0}'
        ExportNoData = '还没有扫描结果，请先扫描。'
        SettingsTitle = '设置'
        SettingsSub = 'WinTrash-CN v{0} · 上游 hasoftware/WinTrash（MIT）'
        LangLabel = '界面语言'
        LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（应用后重新打开界面）'
        ApplyLang = '应用并重新打开'
        AboutLabel = '自更新'
        AboutDesc = 'fork 已禁用上游自更新通道'
        Disabled = '已禁用'
        ScanBusyTitle = '正在扫描…'
        ScanBusyPrep = '准备扫描模块…'
        ScanBusyModule = '[{0}/{1}] {2} …'
        CleanBusyTitle = '正在清理…'
        CleanBusyPrep = '准备清理…'
        CleanBusyItem = '[{0}/{1}] {2}: {3}'
        CleanDoneToast = '清理完成：成功 {0} 项，失败 {1} 项 · 备份：{2}'
        CleanDoneMsg = '清理完成：成功 {0} 项，失败 {1} 项。备份目录：{2}（详见 cleanup.log）'
        ErrorToast = '操作出错：{0}'
        ElevateAsk = '其中 {0} 项需要管理员权限，将以管理员身份重新打开并继续。'
        ElevateFail = '无法以管理员身份启动：{0}'
        ScanDoneToast = '扫描完成：{0} 项 · {1:N1} s'
        NotRemovableTip = '仅报告，不可清理'
        IgnoredHiddenTip = '已按忽略列表隐藏 {0} 项'
        AllCats = '全部'
        RestoreProgress = '正在从备份恢复…'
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
Single file · no install · no network"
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
        ConfirmNote = 'Backup is automatic before cleaning; folders/files go to the Recycle Bin, folders over 4 GB go to the backup dir instead. Undo anytime from Backup & restore.'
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
        ExportDone = 'Exported: {0}'
        ExportNoData = 'No scan results yet. Scan first.'
        SettingsTitle = 'Settings'
        SettingsSub = 'WinTrash-CN v{0} · upstream hasoftware/WinTrash (MIT)'
        LangLabel = 'Interface language'
        LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (the window reopens after applying)'
        ApplyLang = 'Apply & reopen'
        AboutLabel = 'Self-update'
        AboutDesc = 'The upstream self-update channel is disabled in this fork'
        Disabled = 'Disabled'
        ScanBusyTitle = 'Scanning…'
        ScanBusyPrep = 'Preparing scan modules…'
        ScanBusyModule = '[{0}/{1}] {2} …'
        CleanBusyTitle = 'Cleaning…'
        CleanBusyPrep = 'Preparing clean…'
        CleanBusyItem = '[{0}/{1}] {2}: {3}'
        CleanDoneToast = 'Clean finished: {0} ok, {1} failed · backup: {2}'
        CleanDoneMsg = 'Clean finished: {0} ok, {1} failed. Backup folder: {2} (see cleanup.log)'
        ErrorToast = 'Operation failed: {0}'
        ElevateAsk = '{0} items need administrator rights; reopening as administrator to continue.'
        ElevateFail = 'Cannot start as administrator: {0}'
        ScanDoneToast = 'Scan finished: {0} items · {1:N1} s'
        NotRemovableTip = 'Report only, cannot be cleaned'
        IgnoredHiddenTip = '{0} items hidden by the ignore list'
        AllCats = 'All'
        RestoreProgress = 'Restoring from backup…'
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
単一ファイル · インストール不要 · ネットワーク不要"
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
    ConfirmNote = 'クリーン前に自動でバックアップします。フォルダ/ファイルはゴミ箱へ、4 GB を超えるフォルダは代わりにバックアップ先へ移動します。「バックアップと復元」からいつでも元に戻せます。'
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
    ExportDone = 'エクスポートしました: {0}'
    ExportNoData = 'スキャン結果がありません。先にスキャンしてください。'
    SettingsTitle = '設定'
    SettingsSub = 'WinTrash-CN v{0} · 上流 hasoftware/WinTrash (MIT)'
    LangLabel = '表示言語'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（適用後にウィンドウが再起動します）'
    ApplyLang = '適用して開き直す'
    AboutLabel = '自動更新'
    AboutDesc = 'このフォークでは上流の自動更新チャネルは無効です'
    Disabled = '無効'
    ScanBusyTitle = 'スキャン中…'
    ScanBusyPrep = 'スキャンモジュールを準備中…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'クリーン中…'
    CleanBusyPrep = 'クリーンを準備中…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'クリーン完了: 成功 {0} 件、失敗 {1} 件 · バックアップ: {2}'
    CleanDoneMsg = 'クリーン完了: 成功 {0} 件、失敗 {1} 件。バックアップフォルダー: {2}（cleanup.log 参照）'
    ErrorToast = '操作に失敗しました: {0}'
    ElevateAsk = '{0} 件は管理者権限が必要です。管理者として開き直して続行します。'
    ElevateFail = '管理者として起動できません: {0}'
    ScanDoneToast = 'スキャン完了: {0} 件 · {1:N1} 秒'
    NotRemovableTip = '報告のみ（クリーンできません）'
    IgnoredHiddenTip = '無視リストにより {0} 件を非表示'
    AllCats = 'すべて'
    RestoreProgress = 'バックアップから復元中…'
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
단일 파일 · 설치 불필요 · 네트워크 불필요"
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
    ConfirmNote = '정리 전에 자동으로 백업합니다. 폴더/파일은 휴지통으로, 4 GB 를 넘는 폴더는 대신 백업 폴더로 이동합니다. "백업 및 복원"에서 언제든지 되돌릴 수 있습니다.'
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
    ExportDone = '내보냈습니다: {0}'
    ExportNoData = '아직 검사 결과가 없습니다. 먼저 검사하세요.'
    SettingsTitle = '설정'
    SettingsSub = 'WinTrash-CN v{0} · 상류 hasoftware/WinTrash (MIT)'
    LangLabel = '인터페이스 언어'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (적용 후 창이 다시 열립니다)'
    ApplyLang = '적용 후 다시 열기'
    AboutLabel = '자동 업데이트'
    AboutDesc = '이 포크에서는 상류 자동 업데이트 채널이 비활성화되어 있습니다'
    Disabled = '비활성화'
    ScanBusyTitle = '검사 중…'
    ScanBusyPrep = '검사 모듈 준비 중…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = '정리 중…'
    CleanBusyPrep = '정리 준비 중…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = '정리 완료: 성공 {0} 개, 실패 {1} 개 · 백업: {2}'
    CleanDoneMsg = '정리 완료: 성공 {0} 개, 실패 {1} 개. 백업 폴더: {2} (cleanup.log 참고)'
    ErrorToast = '작업 실패: {0}'
    ElevateAsk = '{0} 개 항목에 관리자 권한이 필요합니다. 관리자로 다시 열어 계속합니다.'
    ElevateFail = '관리자로 시작할 수 없습니다: {0}'
    ScanDoneToast = '검사 완료: {0} 개 항목 · {1:N1} 초'
    NotRemovableTip = '보고만 가능 (정리할 수 없음)'
    IgnoredHiddenTip = '무시 목록으로 {0} 개 항목 숨김'
    AllCats = '전체'
    RestoreProgress = '백업에서 복원 중…'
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
單一檔案 · 免安裝 · 免連網"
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
    ConfirmNote = '清理前會自動備份；目錄與檔案進入資源回收筒，超過 4 GB 的目錄改進入備份目錄。可隨時從「備份與還原」復原。'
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
    ExportDone = '已匯出：{0}'
    ExportNoData = '還沒有掃描結果，請先掃描。'
    SettingsTitle = '設定'
    SettingsSub = 'WinTrash-CN v{0} · 上游 hasoftware/WinTrash（MIT）'
    LangLabel = '介面語言'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（套用後會重新開啟視窗）'
    ApplyLang = '套用並重新開啟'
    AboutLabel = '自動更新'
    AboutDesc = '此分支已停用上游的自動更新管道'
    Disabled = '已停用'
    ScanBusyTitle = '正在掃描…'
    ScanBusyPrep = '準備掃描模組…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = '正在清理…'
    CleanBusyPrep = '準備清理…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = '清理完成：成功 {0} 項，失敗 {1} 項 · 備份：{2}'
    CleanDoneMsg = '清理完成：成功 {0} 項，失敗 {1} 項。備份目錄：{2}（詳見 cleanup.log）'
    ErrorToast = '操作失敗：{0}'
    ElevateAsk = '其中 {0} 項需要系統管理員權限，將以系統管理員身分重新開啟並繼續。'
    ElevateFail = '無法以系統管理員身分啟動：{0}'
    ScanDoneToast = '掃描完成：{0} 項 · {1:N1} 秒'
    NotRemovableTip = '僅報告，不可清理'
    IgnoredHiddenTip = '已依忽略清單隱藏 {0} 項'
    AllCats = '全部'
    RestoreProgress = '正在從備份還原…'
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
        Tệp đơn · không cài đặt · không mạng"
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
    ConfirmNote = 'Backup tự động trước khi dọn; thư mục/tệp vào Recycle Bin, thư mục trên 4 GB chuyển vào thư mục backup thay thế. Hoàn tác bất cứ lúc nào trong mục Backup và khôi phục.'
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
    ExportDone = 'Đã xuất: {0}'
    ExportNoData = 'Chưa có kết quả quét. Hãy quét trước.'
    SettingsTitle = 'Cài đặt'
    SettingsSub = 'WinTrash-CN v{0} · nguồn gốc hasoftware/WinTrash (MIT)'
    LangLabel = 'Ngôn ngữ giao diện'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (cửa sổ sẽ mở lại sau khi áp dụng)'
    ApplyLang = 'Áp dụng và mở lại'
    AboutLabel = 'Tự cập nhật'
    AboutDesc = 'Kênh tự cập nhật của bản gốc đã bị tắt trong bản fork này'
    Disabled = 'Đã tắt'
    ScanBusyTitle = 'Đang quét…'
    ScanBusyPrep = 'Đang chuẩn bị các mô-đun quét…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'Đang dọn…'
    CleanBusyPrep = 'Đang chuẩn bị dọn…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'Dọn xong: {0} thành công, {1} lỗi · backup: {2}'
    CleanDoneMsg = 'Dọn xong: {0} thành công, {1} lỗi. Thư mục backup: {2} (xem cleanup.log)'
    ErrorToast = 'Thao tác thất bại: {0}'
    ElevateAsk = '{0} mục cần quyền Administrator; sẽ mở lại với quyền Administrator để tiếp tục.'
    ElevateFail = 'Không thể khởi động với quyền Administrator: {0}'
    ScanDoneToast = 'Quét xong: {0} mục · {1:N1} giây'
    NotRemovableTip = 'Chỉ báo cáo, không thể dọn'
    IgnoredHiddenTip = '{0} mục bị ẩn theo danh sách bỏ qua'
    AllCats = 'Tất cả'
    RestoreProgress = 'Đang khôi phục từ backup…'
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
        Один файл · без установки · без сети"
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
    ConfirmNote = 'Бэкап выполняется автоматически перед очисткой; папки и файлы отправляются в корзину, папки больше 4 ГБ — в каталог бэкапа. Отменить можно в любой момент в разделе «Бэкап и восстановление».'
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
    ExportDone = 'Экспортировано: {0}'
    ExportNoData = 'Результатов сканирования пока нет. Сначала выполните сканирование.'
    SettingsTitle = 'Настройки'
    SettingsSub = 'WinTrash-CN v{0} · исходный проект hasoftware/WinTrash (MIT)'
    LangLabel = 'Язык интерфейса'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (окно переоткроется после применения)'
    ApplyLang = 'Применить и переоткрыть'
    AboutLabel = 'Автообновление'
    AboutDesc = 'Канал автообновлений исходного проекта отключён в этом форке'
    Disabled = 'Отключено'
    ScanBusyTitle = 'Сканирование…'
    ScanBusyPrep = 'Подготовка модулей сканирования…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'Очистка…'
    CleanBusyPrep = 'Подготовка очистки…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'Очистка завершена: успешно {0}, ошибок {1} · бэкап: {2}'
    CleanDoneMsg = 'Очистка завершена: успешно {0}, ошибок {1}. Каталог бэкапа: {2} (см. cleanup.log)'
    ErrorToast = 'Операция не удалась: {0}'
    ElevateAsk = '{0} пунктов требуют прав администратора; окно будет открыто с правами администратора, чтобы продолжить.'
    ElevateFail = 'Не удалось запустить от имени администратора: {0}'
    ScanDoneToast = 'Сканирование завершено: {0} пунктов · {1:N1} с'
    NotRemovableTip = 'Только отчёт, очистить нельзя'
    IgnoredHiddenTip = 'Скрыто пунктов по списку игнорирования: {0}'
    AllCats = 'Все'
    RestoreProgress = 'Восстановление из бэкапа…'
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
    'CnVendor' = 'Программы китайских поставщиков'
    'DevTrash' = 'Кэши инструментов разработки'
}

$script:GuiScanRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $Queue.Enqueue(@{ Type = 'progress'; Text = 'init' })
    . $ScriptPath
    $mods = @($scanModules)
    $i = 0
    foreach ($m in $mods) {
        $i++
        $Queue.Enqueue(@{ Type = 'progress'; Index = $i; Total = $mods.Count; Name = [string]$m.Name })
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
        })
    }
    $Queue.Enqueue(@{ Type = 'scan-done'; Findings = @($list.ToArray()); Seconds = [double]$sw.Elapsed.TotalSeconds })
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiCleanRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $FindingsJson)
try {
    . $ScriptPath
    $items = @()
    if ($FindingsJson) {
        try { $items = @(ConvertFrom-Json -InputObject $FindingsJson) } catch { $items = @() }
    }
    $tbl = Get-LangTable -Code $Lang
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    Remove-SelectedFindings -Selected $items -L $tbl -Progress $Progress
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
    <ScrollViewer Grid.Row="2" HorizontalScrollBarVisibility="Auto" VerticalScrollBarVisibility="Disabled">
    <Grid MinWidth="1160">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="196"/>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="318"/>
      </Grid.ColumnDefinitions>
      <Border Grid.Column="0" Background="#EEF1F4" BorderBrush="#E3E7EC" BorderThickness="0,0,1,0">
        <DockPanel LastChildFill="True">
          <TextBlock x:Name="TxtSideFoot" DockPanel.Dock="Bottom" Foreground="#69727D" FontSize="11" Margin="12,0,10,12" TextWrapping="Wrap"/>
          <StackPanel Margin="8,12,8,8">
            <Button x:Name="NavScan" Tag="scan" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavBackup" Tag="backup" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavIgnore" Tag="ignore" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavExport" Tag="export" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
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
            </Grid.ColumnDefinitions>
            <Grid Grid.Column="0">
              <TextBox x:Name="TxtSearch" Style="{StaticResource InputBoxStyle}"/>
              <TextBlock x:Name="SearchHint" Foreground="#9AA4AE" Margin="11,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False" FontSize="12.5"/>
            </Grid>
            <ComboBox x:Name="CmbSev" Grid.Column="1" Width="112" Height="30" Margin="8,0,0,0" FontSize="12.5" VerticalContentAlignment="Center"/>
            <Button x:Name="BtnSelectAll" Grid.Column="2" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnSelectNone" Grid.Column="3" Style="{StaticResource BtnSmallStyle}" Margin="6,0,0,0"/>
          </Grid>
          <Border Grid.Row="3" Margin="18,0,18,0" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9">
            <DataGrid x:Name="ResultsGrid" Style="{StaticResource GridStyle}"/>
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
          </StackPanel>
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
                  <TextBlock x:Name="TxtAboutLabel" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtAboutDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Border Grid.Column="1" Background="#EEF1F4" CornerRadius="6" Padding="9,3" VerticalAlignment="Center">
                  <TextBlock x:Name="TxtDisabled" Foreground="#69727D" FontSize="12"/>
                </Border>
              </Grid>
            </Border>
          </StackPanel>
        </Grid>
      </Grid>
      <Border Grid.Column="2" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1,0,0,0">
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
    </ScrollViewer>
    <Grid x:Name="BusyOverlay" Grid.RowSpan="3" Background="#66161E26" Visibility="Collapsed">
      <Border Width="460" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtBusyTitle" FontSize="15" FontWeight="SemiBold"/>
          <ProgressBar x:Name="BusyProgress" Style="{StaticResource BarStyle}" Margin="0,12,0,8"/>
          <TextBlock x:Name="TxtBusyLog" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" Foreground="#69727D" TextTrimming="CharacterEllipsis"/>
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
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
            <Button x:Name="BtnCancelClean" Style="{StaticResource BtnStyle}" Margin="0,0,8,0"/>
            <Button x:Name="BtnConfirmClean" Style="{StaticResource BtnPrimaryStyle}"/>
          </StackPanel>
        </StackPanel>
      </Border>
    </Grid>
    <Border x:Name="Toast" Grid.RowSpan="3" Background="#1F2937" CornerRadius="8" Padding="16,9" HorizontalAlignment="Center" VerticalAlignment="Bottom" Margin="0,0,0,30" Visibility="Collapsed">
      <TextBlock x:Name="TxtToast" Foreground="#FFFFFF" FontSize="12.5"/>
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
        }
        $script:findings.Add($f)
    }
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

function Update-GuiTable {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['ResultsGrid']
    $filtered = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        if ($script:GuiFilterCat -and [string]$it.Category -ne $script:GuiFilterCat) { continue }
        if ($script:GuiFilterSev -and [string]$it.Severity -ne $script:GuiFilterSev) { continue }
        if ($script:GuiSearch) {
            $hay = ([string]$it.Name + ' ' + [string]$it.Target + ' ' + [string]$it.Source + ' ' + [string]$it.Category + ' ' + [string]$it.CatLabel).ToLowerInvariant()
            if ($hay.IndexOf([string]$script:GuiSearch) -lt 0) { continue }
        }
        [void]$filtered.Add($it)
    }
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
    $refs['BtnImpactClean'].IsEnabled = ($sel.Count -gt 0) -and ($null -eq $script:GuiJob)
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
    $body = $refs['ImpactBody']
    $T = $script:GuiTextCur
    $body.Children.Clear()
    $sel = Get-GuiSelectedItems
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
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored -or -not $it.IsRemovable) { $it.IsSelected = $false; continue }
        $it.IsSelected = $Select
    }
    Update-GuiSelection
}

function Update-GuiBackupList {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['BackupList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $root = Join-Path $script:GuiRoot 'WinTrashBackups'
    $dirs = @()
    if (Test-Path -LiteralPath $root) {
        $dirs = @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    }
    if ($dirs.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text $T.BackupEmpty -Size 13 -Color '#69727D'))
        return
    }
    foreach ($d in $dirs) {
        $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
        $bytes = 0.0
        foreach ($f in $files) { $bytes += [double]$f.Length }
        $mb = [math]::Round($bytes / 1MB, 1)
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
        [void]$sp.Children.Add((New-GuiText -Text ([string]$d.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Bottom 2))
        [void]$sp.Children.Add((New-GuiText -Text ($T.BackupSubRow -f $files.Count, $mb) -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($sp)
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
        $bOpen = New-Object System.Windows.Controls.Button
        $bOpen.Style = $script:GuiWindow.FindResource('BtnStyle')
        $bOpen.Content = $T.OpenDir
        $bOpen.Padding = [System.Windows.Thickness]::new(10, 5, 10, 5)
        $bOpen.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bOpen.Tag = $d.FullName
        $bOpen.Add_Click({
            param($s, $e)
            try { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + [string]$s.Tag + '"') | Out-Null } catch { }
        })
        [void]$btns.Children.Add($bOpen)
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        [void]$g.Children.Add($btns)
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}

function Refresh-GuiIgnoreState {
    $hash = @{}
    foreach ($id in @(Get-IgnoreList)) { $hash[[string]$id] = $true }
    foreach ($it in $script:GuiItems) {
        $it.Ignored = $hash.ContainsKey([string]$it.Id)
        if ($it.Ignored) { $it.IsSelected = $false }
    }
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

function Update-GuiView {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $v = [string]$script:GuiView
    Set-GuiVisible $refs['ViewScan'] ($v -eq 'scan')
    Set-GuiVisible $refs['ViewBackup'] ($v -eq 'backup')
    Set-GuiVisible $refs['ViewIgnore'] ($v -eq 'ignore')
    Set-GuiVisible $refs['ViewExport'] ($v -eq 'export')
    Set-GuiVisible $refs['ViewSettings'] ($v -eq 'settings')
    foreach ($pair in @(@('NavScan', 'scan'), @('NavBackup', 'backup'), @('NavIgnore', 'ignore'), @('NavExport', 'export'), @('NavSettings', 'settings'))) {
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
    elseif ($v -eq 'export') { Update-GuiExportInfo }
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

function Set-GuiBusy {
    param([bool]$Visible, [string]$Title = '', [string]$Log = '')
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    if ($Title) { $refs['TxtBusyTitle'].Text = $Title }
    if ($Log) { $refs['TxtBusyLog'].Text = $Log }
    if ($Visible) {
        $refs['BusyProgress'].Value = 0
        $refs['BusyOverlay'].Visibility = [System.Windows.Visibility]::Visible
    } else {
        $refs['BusyOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    }
}

function Start-GuiScan {
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.ScanBusyTitle -Log $T.ScanBusyPrep
    $script:GuiScanned = $false
    $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
    Update-GuiChips
    Update-GuiTable
    Update-GuiSelection
    Update-GuiScanStats
    $job = Start-GuiBackground -ScriptText $script:GuiScanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'scan'
    $script:GuiJob = $job
}

function Start-GuiCleanJob {
    param([object[]]$Items)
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
        })
    }
    $json = ''
    try {
        $json = ConvertTo-Json -InputObject @($payload.ToArray()) -Depth 8 -Compress
    } catch {
        Show-GuiToast ($T.ErrorToast -f $_.Exception.Message) 5
        return
    }
    Set-GuiBusy -Visible $true -Title $T.CleanBusyTitle -Log $T.CleanBusyPrep
    $job = Start-GuiBackground -ScriptText $script:GuiCleanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $json)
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
    if ($null -ne $script:GuiJob) { return }
    $sel = Get-GuiSelectedItems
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
        $lines.Add('• [' + [string]$it.CatLabel + '] ' + [string]$it.Name)
        $n++
    }
    if ($sel.Count -gt 6) { $lines.Add(($T.ConfirmMore -f ($sel.Count - 6))) }
    $refs['TxtConfirmList'].Text = [string]::Join([Environment]::NewLine, $lines.ToArray())
    $refs['TxtConfirmBackupLabel'].Text = $T.ConfirmBackup
    $refs['TxtConfirmBackupPath'].Text = 'WinTrashBackups' + [IO.Path]::DirectorySeparatorChar + (Get-Date -Format 'yyyyMMdd_HHmmss')
    $refs['TxtConfirmNote'].Text = $T.ConfirmNote
    $refs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Visible
}

function Confirm-GuiClean {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $refs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    if ($null -ne $script:GuiJob) { return }
    $sel = @(Get-GuiSelectedItems)
    if ($sel.Count -eq 0) { return }
    $adminSel = @()
    foreach ($it in $sel) { if ($it.NeedsAdmin) { $adminSel += $it } }
    if (-not (Test-IsAdmin) -and $adminSel.Count -gt 0) {
        try {
            $dir = Join-Path $script:GuiRoot 'WinTrashBackups'
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
            $ids = @()
            foreach ($it in $adminSel) { $ids += [string]$it.Id }
            $file = Join-Path $dir 'pending-clean.json'
            ConvertTo-Json -InputObject @($ids) | Set-Content -LiteralPath $file -Encoding UTF8
            $exe = (Get-Process -Id $PID).Path
            $argList = @()
            if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
            $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui', '-Language', $script:GuiLang)
            Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argList | Out-Null
            Show-GuiToast ($T.ElevateAsk -f $adminSel.Count) 4
            $script:GuiWindow.Close()
        } catch {
            Show-GuiToast ($T.ElevateFail -f $_.Exception.Message) 5
        }
        return
    }
    Start-GuiCleanJob -Items $sel
}

function Start-GuiElevate {
    $T = $script:GuiTextCur
    try {
        $exe = (Get-Process -Id $PID).Path
        $argList = @()
        if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
        $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui', '-Language', $script:GuiLang)
        Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argList | Out-Null
        $script:GuiWindow.Close()
    } catch {
        [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.ElevateFail -f $_.Exception.Message), $T.Title, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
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

function Invoke-GuiRestoreBackup {
    param([string]$Dir, [scriptblock]$Progress)
    $ok = 0
    $fail = 0
    $regFiles = @(Get-ChildItem -LiteralPath $Dir -Filter '*.reg' -File -ErrorAction SilentlyContinue)
    foreach ($regFile in $regFiles) {
        & reg.exe import $regFile.FullName 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   ' + $regFile.Name) } }
        } else {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL ' + $regFile.Name) } }
        }
    }
    $manifest = Join-Path $Dir 'tasks_manifest.txt'
    if (Test-Path -LiteralPath $manifest) {
        foreach ($line in @(Get-Content -LiteralPath $manifest)) {
            $parts = @([string]$line -split '\|')
            if ($parts.Count -lt 3) { continue }
            $xmlPath = Join-Path $Dir $parts[0]
            if (-not (Test-Path -LiteralPath $xmlPath)) { continue }
            try {
                Register-ScheduledTask -Xml (Get-Content -LiteralPath $xmlPath -Raw) -TaskPath $parts[1] -TaskName $parts[2] -Force -ErrorAction Stop | Out-Null
                $ok++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   task ' + $parts[1] + $parts[2]) } }
            } catch {
                $fail++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL task ' + $parts[2] + ' - ' + $_.Exception.Message) } }
            }
        }
    }
    foreach ($scope in @('Machine', 'User')) {
        $pathFile = Join-Path $Dir ('PATH_' + $scope + '.txt')
        if (-not (Test-Path -LiteralPath $pathFile)) { continue }
        try {
            $raw = (Get-Content -LiteralPath $pathFile -Raw).TrimEnd([char]13, [char]10)
            $subKey = 'Environment'
            if ($scope -eq 'Machine') { $subKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' }
            $root = [Microsoft.Win32.Registry]::CurrentUser
            if ($scope -eq 'Machine') { $root = [Microsoft.Win32.Registry]::LocalMachine }
            $key = $root.OpenSubKey($subKey, $true)
            try { $key.SetValue('Path', $raw, [Microsoft.Win32.RegistryValueKind]::ExpandString) } finally { $key.Close() }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   PATH ' + $scope) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL PATH ' + $scope + ' - ' + $_.Exception.Message) } }
        }
    }
    if ($null -ne $Progress) { & $Progress @{ Type = 'restore-done'; Ok = $ok; Fail = $fail } }
}

function Check-GuiPendingClean {
    $dir = Join-Path $script:GuiRoot 'WinTrashBackups'
    $pending = Join-Path $dir 'pending-clean.json'
    if (-not (Test-Path -LiteralPath $pending)) { return }
    $ids = @()
    try { $ids = @(Get-Content -LiteralPath $pending -Raw | ConvertFrom-Json) } catch { $ids = @() }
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

function Initialize-GuiGrid {
    param($Window, [hashtable]$T)
    $grid = $Window.FindName('ResultsGrid')
    $grid.Columns.Clear()
    $ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"'
    $checkX = '<DataTemplate ' + $ns + '><CheckBox IsChecked="{Binding IsSelected, Mode=TwoWay}" IsEnabled="{Binding IsRemovable}" HorizontalAlignment="Center" VerticalAlignment="Center" ToolTip="{Binding RowTip}"/></DataTemplate>'
    $sevX = '<DataTemplate ' + $ns + '><Border Background="{Binding SevBg}" CornerRadius="9" Padding="8,2" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="8,0"><TextBlock Text="{Binding SevLabel}" Foreground="{Binding SevFg}" FontSize="11" FontWeight="SemiBold"/></Border></DataTemplate>'
    $nameX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Name}" ToolTip="{Binding Name}" Margin="8,0" VerticalAlignment="Center" FontSize="12.5" FontWeight="SemiBold" Foreground="#1B1F24" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $catX = '<DataTemplate ' + $ns + '><Border Background="#EEF2F6" CornerRadius="5" Padding="7,2" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="8,0"><TextBlock Text="{Binding CatLabel}" Foreground="#4A5560" FontSize="11"/></Border></DataTemplate>'
    $monoFont = Get-GuiFontStack -Kind 'mono'
    $targetX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Target}" ToolTip="{Binding Target}" Margin="8,0" VerticalAlignment="Center" FontFamily="' + $monoFont + '" FontSize="11.5" Foreground="#2A3138" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $sourceX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Source}" ToolTip="{Binding Source}" Margin="8,0" VerticalAlignment="Center" FontFamily="' + $monoFont + '" FontSize="11" Foreground="#46525E" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $sizeX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding SizeText}" HorizontalAlignment="Right" Margin="0,0,8,0" VerticalAlignment="Center" FontSize="12" Foreground="#3D4854"/></DataTemplate>'
    $kindX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding KindLabel}" ToolTip="{Binding KindLabel}" Margin="8,0" VerticalAlignment="Center" FontSize="11.5" Foreground="#3D4854" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $cols = @(
        @{ H = ''; W = 34; X = $checkX; Star = $false; RO = $false },
        @{ H = $T.ColSev; W = 60; X = $sevX; Star = $false; RO = $true },
        @{ H = $T.ColName; W = 140; X = $nameX; Star = $false; RO = $true },
        @{ H = $T.ColCat; W = 86; X = $catX; Star = $false; RO = $true },
        @{ H = $T.ColTarget; W = 150; X = $targetX; Star = $true; RO = $true },
        @{ H = $T.ColSource; W = 150; X = $sourceX; Star = $false; RO = $true },
        @{ H = $T.ColSize; W = 58; X = $sizeX; Star = $false; RO = $true },
        @{ H = $T.ColKind; W = 92; X = $kindX; Star = $false; RO = $true }
    )
    foreach ($cd in $cols) {
        $col = New-Object System.Windows.Controls.DataGridTemplateColumn
        $col.Header = $cd.H
        $col.CellTemplate = [System.Windows.Markup.XamlReader]::Parse($cd.X)
        $col.IsReadOnly = [bool]$cd.RO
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
    $grid.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
        param($s, $e)
        if ($s -is [System.Windows.Controls.CheckBox]) {
            $it = $s.DataContext
            if ($null -ne $it -and $it.IsRemovable) {
                $it.IsSelected = [bool]$s.IsChecked
                $p = $s
                $guard = 0
                while ($null -ne $p -and -not ($p -is [System.Windows.Controls.DataGridRow]) -and $guard -lt 20) {
                    $p = [System.Windows.Media.VisualTreeHelper]::GetParent($p)
                    $guard++
                }
                if ($null -ne $p) {
                    if ($it.IsSelected) { $p.Background = New-GuiBrush '#EDF7F8' } else { $p.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
                }
                Update-GuiSelection
            }
        }
    }, $true)
    $grid.add_LoadingRow({
        param($s, $e)
        $row = $e.Row
        if ($null -eq $row) { return }
        $it = $row.Item
        if ($null -ne $it -and $it.IsSelected) { $row.Background = New-GuiBrush '#EDF7F8' } else { $row.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
    })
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
    $script:GuiSearch = ''
    $script:GuiView = 'scan'
    $script:GuiScanElapsed = 0.0
    $script:GuiScanned = $false
    $script:GuiReload = $false
    $script:GuiReloadLang = $Lang

    $window = [System.Windows.Markup.XamlReader]::Parse($script:GuiXaml)
    $script:GuiWindow = $window

    $refNames = @('TxtSubtitle', 'TxtVersion', 'AdminBanner', 'TxtAdminBanner', 'BtnElevate', 'TxtSideFoot',
        'NavScan', 'NavBackup', 'NavIgnore', 'NavExport', 'NavSettings',
        'ViewScan', 'TxtScanTitle', 'TxtScanStats', 'BtnRescan', 'BtnQuickHtml', 'CatChips', 'TxtSearch', 'SearchHint', 'CmbSev', 'BtnSelectAll', 'BtnSelectNone', 'ResultsGrid', 'TxtSelStatus', 'TxtReadOnlyHint', 'BtnClean',
        'ViewBackup', 'TxtBackupTitle', 'TxtBackupSub', 'BackupList',
        'ViewIgnore', 'TxtIgnoreTitle', 'TxtIgnoreSub', 'BtnIgnoreClear', 'IgnoreList',
        'ViewExport', 'TxtExportTitle', 'TxtExportSub', 'TxtExportInfo', 'TxtExportHtmlCard', 'TxtExportHtmlDesc', 'BtnExportHtml2', 'TxtExportCsvCard', 'TxtExportCsvDesc', 'BtnExportCsv', 'TxtExportJsonCard', 'TxtExportJsonDesc', 'BtnExportJson',
        'ViewSettings', 'TxtSettingsTitle', 'TxtSettingsSub', 'TxtLangLabel', 'TxtLangDesc', 'CmbLang', 'BtnApplyLang', 'TxtAboutLabel', 'TxtAboutDesc', 'TxtDisabled',
        'TxtImpactTitle', 'ImpactBody', 'BtnImpactClear', 'BtnImpactClean',
        'BusyOverlay', 'TxtBusyTitle', 'BusyProgress', 'TxtBusyLog',
        'ConfirmOverlay', 'TxtConfirmTitle', 'TxtConfirmSummary', 'TxtConfirmList', 'TxtConfirmBackupLabel', 'TxtConfirmBackupPath', 'TxtConfirmNote', 'BtnCancelClean', 'BtnConfirmClean',
        'Toast', 'TxtToast')
    $refs = @{}
    foreach ($n in $refNames) { $refs[$n] = $window.FindName($n) }
    $script:GuiRefs = $refs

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
    $refs['NavExport'].Content = $T.NavExport
    $refs['NavSettings'].Content = $T.NavSettings
    $refs['TxtSideFoot'].Text = $T.SideFoot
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
    $refs['TxtSettingsTitle'].Text = $T.SettingsTitle
    $refs['TxtSettingsSub'].Text = ($T.SettingsSub -f [string]$script:WinTrashVersion)
    $refs['TxtLangLabel'].Text = $T.LangLabel
    $refs['TxtLangDesc'].Text = $T.LangDesc
    $refs['BtnApplyLang'].Content = $T.ApplyLang
    $refs['TxtAboutLabel'].Text = $T.AboutLabel
    $refs['TxtAboutDesc'].Text = $T.AboutDesc
    $refs['TxtDisabled'].Text = $T.Disabled
    $refs['TxtConfirmBackupLabel'].Text = $T.ConfirmBackup
    $refs['TxtConfirmNote'].Text = $T.ConfirmNote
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

    $refs['BtnRescan'].Add_Click({ Start-GuiScan })
    $refs['BtnQuickHtml'].Add_Click({ Invoke-GuiExport -Kind 'html' })
    $refs['BtnExportHtml2'].Add_Click({ Invoke-GuiExport -Kind 'html' })
    $refs['BtnExportCsv'].Add_Click({ Invoke-GuiExport -Kind 'csv' })
    $refs['BtnExportJson'].Add_Click({ Invoke-GuiExport -Kind 'json' })
    $refs['BtnClean'].Add_Click({ Show-GuiConfirm })
    $refs['BtnImpactClean'].Add_Click({ Show-GuiConfirm })
    $refs['BtnImpactClear'].Add_Click({ Set-GuiSelectionAll -Select $false })
    $refs['BtnSelectAll'].Add_Click({ Set-GuiSelectionAll -Select $true })
    $refs['BtnSelectNone'].Add_Click({ Set-GuiSelectionAll -Select $false })
    $refs['BtnCancelClean'].Add_Click({ $script:GuiRefs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Collapsed })
    $refs['BtnConfirmClean'].Add_Click({ Confirm-GuiClean })
    $refs['BtnIgnoreClear'].Add_Click({ Clear-GuiIgnore })
    $refs['BtnApplyLang'].Add_Click({ Apply-GuiLanguage })
    $refs['BtnElevate'].Add_Click({ Start-GuiElevate })

    $navHandler = {
        param($s, $e)
        $script:GuiView = [string]$s.Tag
        Update-GuiView
    }
    foreach ($navName in @('NavScan', 'NavBackup', 'NavIgnore', 'NavExport', 'NavSettings')) {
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
    $script:GuiTimer.Add_Tick({ Update-GuiQueue })
    $script:GuiTimer.Start()

    $window.Add_Loaded({
        param($s, $e)
        Update-GuiView
        Update-GuiScanStats
        Update-GuiSelection
        Start-GuiScan
    })
    $window.Add_Closing({
        param($s, $e)
        if ($script:GuiTimer) { $script:GuiTimer.Stop() }
        if ($script:GuiToastTimer) { $script:GuiToastTimer.Stop() }
        if ($script:GuiJob) {
            $j = $script:GuiJob
            $script:GuiJob = $null
            Stop-GuiJob -Job $j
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
            $refs['TxtBusyLog'].Text = ($T.ScanBusyModule -f [int]$ev.Index, [int]$ev.Total, [string]$ev.Name)
            $refs['BusyProgress'].Value = (100.0 * [double]$ev.Index / [double][math]::Max(1, [int]$ev.Total))
        } elseif ($type -eq 'scan-done') {
            $arr = @($ev.Findings)
            $script:GuiScanElapsed = [double]$ev.Seconds
            $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
            $ignoreHash = @{}
            foreach ($id in @(Get-IgnoreList)) { $ignoreHash[[string]$id] = $true }
            foreach ($f in $arr) {
                $item = [pscustomobject]@{
                    Category = [string]$f.Category
                    Severity = [string]$f.Severity
                    Name = [string]$f.Name
                    Target = [string]$f.Target
                    Detail = [string]$f.Detail
                    SizeMB = [double]$f.SizeMB
                    RemoveKind = [string]$f.RemoveKind
                    RemoveData = $f.RemoveData
                    Source = [string]$f.Source
                    Id = ([string]$f.Category + '|' + [string]$f.Name + '|' + [string]$f.Target)
                    IsSelected = $false
                    IsRemovable = ([string]$f.RemoveKind -ne 'None')
                    CatLabel = (Get-GuiLangLabel ([string]$f.Category))
                    KindLabel = (Get-GuiKindLabel ([string]$f.RemoveKind))
                    NeedsAdmin = [bool](Test-FindingNeedsAdmin -Finding $f)
                    SizeText = ([math]::Round([double]$f.SizeMB, 1)).ToString('0.#')
                    SevLabel = ''
                    SevBg = '#EEF2F6'
                    SevFg = '#4A5560'
                    RowTip = ''
                    Ignored = $false
                }
                $sev = [string]$f.Severity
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
                if ($ignoreHash.ContainsKey([string]$item.Id)) { $item.Ignored = $true }
                [void]$script:GuiItems.Add($item)
            }
            $script:GuiFilterCat = ''
            $script:GuiFilterSev = ''
            $refs['CmbSev'].SelectedIndex = 0
            $refs['TxtSearch'].Text = ''
            $script:GuiSearch = ''
            $script:GuiScanned = $true
            Update-GuiChips
            Update-GuiTable
            Update-GuiSelection
            Update-GuiScanStats
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            Update-GuiSelection
            Show-GuiToast ($T.ScanDoneToast -f $script:GuiItems.Count, $script:GuiScanElapsed)
            Check-GuiPendingClean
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
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            Show-GuiToast ($T.CleanDoneToast -f $ok, $fail, $bdir) 4.5
            [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.CleanDoneMsg -f $ok, $fail, $bdir), $T.CleanBusyTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            foreach ($it in $script:GuiItems) { $it.IsSelected = $false }
            Update-GuiSelection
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
        } elseif ($type -eq 'error') {
            $msg = [string]$ev.Message
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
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
        if ($null -eq $prevGuiEnv) { Remove-Item Env:WINTRASH_GUI -ErrorAction SilentlyContinue } else { $env:WINTRASH_GUI = $prevGuiEnv }
    }
}
