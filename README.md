# WinTrash-CN

> **本项目 fork 自 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash)（MIT License），是在其基础上的二次创作，不是原创项目。**
> 上游版权与许可完整保留于 [LICENSE](LICENSE)；衍生声明见 [NOTICE.md](NOTICE.md)；本 fork 变更记录见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。

<<<<<<< HEAD
Windows 残留清理、注册表清理、卸载残留、垃圾清理、国产软件卸载残留、浏览器扩展清理；
=======
Windows 残留清理、注册表清理、卸载残留、垃圾清理、国产软件卸载残留、浏览器扩展清理;
Windows 应用残留清理工具箱 —— 保持上游「**扫描只读 → 逐项勾选 → 确认 → 备份后清理**」的安全哲学，面向中国用户增强：内置 45 家国产软件残留规则，新增浏览器扩展残留扫描，界面与报告全中文。

![扫描界面](assets/scan.png)

## 目录

- [这是什么](#这是什么)
- [下载安装](#下载安装)
- [快速开始](#快速开始)
- [交互操作](#交互操作)
- [命令行参数](#命令行参数)
- [扫描能力（20 个模块）](#扫描能力20-个模块)
- [中国软件适配](#中国软件适配)
- [浏览器扩展残留](#浏览器扩展残留)
- [安全机制](#安全机制)
- [报告与数据文件](#报告与数据文件)
- [自定义国产软件规则](#自定义国产软件规则)
- [常见问题](#常见问题)
- [从源码构建](#从源码构建)
- [许可与署名](#许可与署名)

## 这是什么

Windows 上卸载软件常常不干净：注册表键、服务、计划任务、PATH 条目、AppData 目录、防火墙规则、浏览器扩展目录都可能留下来。WinTrash-CN 把这些残留扫出来列成清单，**由你逐项勾选**，确认后才删除，删除前一律先备份。

它不做的事：

- 不自动删除任何东西（必须你按 Enter 确认并输入 `y`）
- 不改写浏览器配置文件、不碰正在运行的程序数据
- 不上传任何数据、不联网（除你自己触发的检查，且自更新通道在 fork 中已禁用）

单文件 PowerShell 脚本，无安装、无依赖，兼容 **Windows PowerShell 5.1** 与 **PowerShell 7+**。

## 下载安装

### 方式一：下载发布版（推荐）

1. 打开 [**Releases**](https://github.com/YukoZ1227/WinTrash/releases/latest) 页面
2. 在最新版本的 **Assets** 中下载 `WinTrash.ps1`（单个文件，约 240 KB）
3. 放到任意目录（例如 `D:\Tools\WinTrash\`）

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

## 快速开始

### 交互模式（推荐）

```powershell
.\WinTrash.ps1
```

按提示选择语言（中文）→ 角色（普通用户 / 开发者）→ 菜单功能。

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
| `-Language` | `vi` `en` `zh` `ru` | 界面语言，省略则询问（默认 `vi`） |
| `-Role` | `User` `Developer` | 角色，`Developer` 额外含工具链缓存扫描与开发工具安装 |
| `-Action` | 见下表 | 跳过菜单直接执行 |

### `-Action` 动作一览

| 动作 | 作用 |
|---|---|
| `scan` | 全量扫描 20 类残留 + 生成 HTML 报告（**只读**） |
| `clean` | 扫描 → 逐项勾选 → 备份后清理 |
| `clean-resume` | 供提权后的管理员窗口接续上次勾选（内部使用） |
| `restore` | 从 `WinTrashBackups\<时间>` 恢复（撤销某次清理） |
| `temp` | 清理超过 24 小时的临时文件 |
| `devscan` | 开发者模式：工具链缓存扫描（npm / pip / NuGet / Gradle…） |
| `ram` | 内存清理（温和压缩工作集 / 强力关闭指定应用后清理） |
| `license` | Windows 授权检查（**只读**，检测 KMS / MAS / HWID 等痕迹） |
| `downloads` | 整理下载文件夹（预览分组、可撤销） |
| `schedule` | 启用 / 停用每月自动扫描计划任务 |
| `export` | 只读扫描后导出 `wintrash-findings_*.csv` + `.json`（不上传、不改系统） |
| `ignore-manage` | 管理永久忽略列表：查看 / 按编号移除 / 一键清空 |
| `install-devradar` / `install-claudefy` | 安装上游作者的相关开发工具 |

示例：

```powershell
.\WinTrash.ps1 -Language zh -Role Developer -Action devscan
.\WinTrash.ps1 -Language zh -Action license
.\WinTrash.ps1 -Language zh -Action restore
```

## 扫描能力（20 个模块）

| 分类 | 模块 | 扫描内容 |
|---|---|---|
| 环境变量 | Path | PATH 中不存在的目录、空条目、重复项（区分系统 / 用户） |
| 环境变量 | EnvVars | 指向已失效路径的环境变量（如残留的 `JAVA_HOME`） |
| 磁盘 | Folders | 无法匹配任何已安装应用的 AppData / LocalLow / ProgramData 孤儿目录 |
| 启动项 | Services | 可执行文件已丢失的 Windows 服务 |
| 启动项 | Startup | Run / RunOnce 注册表项、启动文件夹快捷方式指向已丢失的程序（支持扫描其他用户） |
| 启动项 | Tasks | 计划任务指向已丢失的可执行文件 |
| 注册表 | Uninstall | 「添加/删除程序」里卸载程序已失效的幽灵条目 |
| 注册表 | AppPaths | 失效的 App Paths 注册（自动合并 WOW64 视图） |
| 注册表 | VendorReg | 不匹配任何在装软件的厂商注册表键 |
| 注册表 | Protocols | 指向已丢失程序的 URL 协议处理器 |
| 界面 | Shortcuts | 开始菜单 / 桌面里失效的快捷方式 |
| 安全 | Defender | 失效的 Defender 排除路径与排除进程（杀毒盲区） |
| 安全 | Certs | 抓包工具（Burp / Fiddler / mitmproxy…）遗留的根证书 |
| 安全 | IFEO | 指向已丢失程序的调试器劫持项 |
| 安全 | NativeMsg | Manifest 或宿主程序已丢失的浏览器原生消息主机注册 |
| 网络 | Firewall | 为已丢失程序创建的防火墙规则 |
| 容器 | Docker | 已卸载 Docker Desktop 残留的数据目录与 WSL 发行版注册 |
| 容器 | WSL | 数据目录丢失的发行版注册、未注册的 `ext4.vhdx`、WSL1 旧目录 |
| **浏览器** | **BrowserExt** | 浏览器扩展残留（本 fork 新增） |
| **国产软件** | **CnVendor** | 国产软件卸载后的目录 / 注册表 / 服务 / 协议残留（本 fork 新增） |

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

`BrowserExt` 模块扫描 **Chrome / Edge / Brave / Vivaldi / Opera**（Chromium 系）的扩展残留：

| 发现类型 | 判定依据 | 级别 |
|---|---|---|
| 浏览器整体残留 | 浏览器已卸载但 `User Data` 目录还在 | 高危 |
| 孤儿扩展目录 | `Extensions` 下有目录，但配置文件里没有登记 | 高危 |
| 扩展关联数据 | 孤儿扩展对应的 IndexedDB / 本地存储 | 中危 |
| 幽灵登记 | 配置文件有登记，但扩展目录已消失（**只报告，不改配置**） | 中危 |
| 旧版本堆积 | 同一扩展存在多个版本目录，旧版本可清理 | 提示 |

安全约束：**永不改写浏览器的 `Preferences` 文件**（该文件有 HMAC 校验，误写会导致浏览器重置配置）；正在运行中的浏览器 Profile 自动跳过，避免读到中间状态。

## 安全机制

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

## 报告与数据文件

| 文件 / 目录 | 说明 |
|---|---|
| `wintrash-report_<时间>.html` | 扫描报告（分类统计 + 逐条详情，中英双语表头） |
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

## 常见问题

**Q：提示「无法加载文件，未对文件进行数字签名」？**

先执行 `Unblock-File .\WinTrash.ps1`；若仍报「禁止运行脚本」，执行 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`，或临时用 `powershell -ExecutionPolicy Bypass -File .\WinTrash.ps1`。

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

**Q：支持 Firefox 扩展残留吗？**

当前版本（`BrowserExt`）覆盖 Chromium 系浏览器。Firefox 的 `.xpi` 扩展结构不同，在待办清单中。

## 从源码构建

源码按功能拆分为 `src/` 模块树，构建脚本合并成单文件：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build\merge.ps1
```

产物为仓库根目录的 `WinTrash.ps1`。模块清单见 `build/manifest.json`，构建顺序即清单顺序。

### 项目结构

```text
src/
  00-header.ps1          # 参数、版本、全局设置
  10-i18n/i18n.ps1       # 四语言文案（vi / en / zh / ru）
  20-ui/console.ps1      # 控制台 UI、spinner、复选框选择器
  30-core/               # 公共工具、发现项存储、忽略列表、扫描历史
  40-scan/               # 20 个扫描模块（每个模块一个文件）+ _registry.ps1 注册表
  45-dev/devscan.ps1     # 开发者工具链缓存扫描
  50-remove/removal.ps1  # 删除引擎（备份 / 回收站 / 注册表导出）
  60-flows/flows.ps1     # 流程编排、HTML 报告导出
  70-extras/             # 内存清理、授权检查、自更新（fork 中已禁用）
  80-main/main.ps1       # 入口、菜单、参数分发
build/
  manifest.json          # 合并顺序清单
  merge.ps1              # 构建脚本
  banner.txt             # 产物头部横幅
tests/                   # Pester 5 测试
docs/设计文档.md          # 设计文档（v1.0 正式版，含拓展规划）
```

### 测试

```powershell
Install-Module Pester -MinimumVersion 5.0 -Force -Scope CurrentUser
Invoke-Pester -Path ./tests
```

## 延伸阅读

- [设计文档（v1.0 正式版）](docs/设计文档.md) —— 架构设计、合规声明、实施状态、**后续拓展规划（A/B/C/D 四档 20 项，含成本与风险评估）**
- [CHANGELOG-CN.md](CHANGELOG-CN.md) —— 本 fork 的完整变更记录
- [NOTICE.md](NOTICE.md) —— 衍生声明与修改范围
- [上游 README](https://github.com/hasoftware/WinTrash) —— 原始项目说明

## 许可与署名

本项目为 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash) 的二次创作，遵循 **MIT License**：

- 上游版权：© 2026 HASOFTWARE (hoanganhdev)
- 本 fork 修改部分：© WinTrash-CN contributors

完整许可文本见 [LICENSE](LICENSE)，衍生说明见 [NOTICE.md](NOTICE.md)，本 fork 的全部变更见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。上游原始变更记录保留在 [CHANGELOG.md](CHANGELOG.md)。

致谢上游作者 HASOFTWARE 提供的优秀工具与清晰的安全设计。
