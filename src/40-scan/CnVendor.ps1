# ════════════════════════ CN VENDOR（中国软件残留规则包） ════════════════════════
# 数据驱动：内置规则 JSON 见下方 $script:CnVendorRulesJson；可选外部覆盖文件 wintrash.cn-rules.json（脚本同目录）。
# 判定：先查应用是否仍安装（卸载表 DisplayName 正则 + exe/目录存在性），appAbsent 才上报；
# 上报即候选，仍走人工勾选 + 备份删除管线。新增厂商只需改数据，不改代码。

$script:CnVendorRulesJson = @'
{
  "schema": 1,
  "vendors": [
    {"vendor":"WeChat","display":"微信","presence":{"namePatterns":["微信","WeChat","Weixin"],"folders":["%ProgramFiles%\\Tencent\\WeChat","%ProgramFiles(x86)%\\Tencent\\WeChat"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeChat","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WeChat","severity":"High"},{"type":"folder","path":"%APPDATA%\\Tencent\\WeChatAppEx","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeChat","severity":"High"}]},
    {"vendor":"QQ","display":"QQ / TIM","presence":{"namePatterns":["QQ(?!浏览器)","TIM","QQNT"],"folders":["%ProgramFiles%\\Tencent\\QQNT","%ProgramFiles(x86)%\\Tencent\\QQNT"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQ","severity":"High"},{"type":"folder","path":"%APPDATA%\\Tencent\\QQNT","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQ","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQ","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQNT","severity":"High"}]},
    {"vendor":"WeCom","display":"企业微信","presence":{"namePatterns":["企业微信","WXWork","WeCom"],"folders":["%ProgramFiles%\\WXWork","%ProgramFiles(x86)%\\WXWork"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WXWork","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WXWork","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WXWork","severity":"High"}]},
    {"vendor":"TencentMeeting","display":"腾讯会议","presence":{"namePatterns":["腾讯会议","Tencent Meeting","wemeet","WeMeet"],"folders":["%ProgramFiles%\\Tencent\\WeMeet","%ProgramFiles(x86)%\\Tencent\\WeMeet"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeMeet","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WeMeet","severity":"High"}]},
    {"vendor":"QQMusic","display":"QQ 音乐","presence":{"namePatterns":["QQ音乐","QQMusic"],"folders":["%ProgramFiles%\\Tencent\\QQMusic","%ProgramFiles(x86)%\\Tencent\\QQMusic"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQMusic","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQMusic","severity":"High"}]},
    {"vendor":"QQBrowser","display":"QQ 浏览器","presence":{"namePatterns":["QQ浏览器","QQBrowser"],"folders":["%ProgramFiles%\\Tencent\\QQBrowser","%ProgramFiles(x86)%\\Tencent\\QQBrowser"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQBrowser","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQBrowser","severity":"High"}]},
    {"vendor":"TencentVideo","display":"腾讯视频","presence":{"namePatterns":["腾讯视频","QQLive"],"folders":["%ProgramFiles%\\Tencent\\QQLive","%ProgramFiles(x86)%\\Tencent\\QQLive"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQLive","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQLive","severity":"High"}]},
    {"vendor":"QQInput","display":"QQ 拼音输入法","presence":{"namePatterns":["QQ拼音","QQPinyin"],"folders":["%ProgramFiles%\\Tencent\\QQPinyin","%ProgramFiles(x86)%\\Tencent\\QQPinyin"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQPinyin","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQPinyin","severity":"Medium"}]},
    {"vendor":"QQPCMgr","display":"腾讯电脑管家","presence":{"namePatterns":["电脑管家","QQPCMgr"],"folders":["%ProgramFiles%\\Tencent\\QQPCMgr","%ProgramFiles(x86)%\\Tencent\\QQPCMgr"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQPCMgr","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Tencent\\QQPCMgr","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQPCMgr","severity":"Medium"}]},
    {"vendor":"DingTalk","display":"钉钉","presence":{"namePatterns":["钉钉","DingTalk"],"folders":["%ProgramFiles%\\DingDing","%ProgramFiles(x86)%\\DingDing"]},"rules":[{"type":"folder","path":"%APPDATA%\\DingTalk","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\DingTalk","severity":"High"},{"type":"folder","path":"%ProgramData%\\DingTalk","severity":"Medium"}]},
    {"vendor":"Feishu","display":"飞书 / Lark","presence":{"namePatterns":["飞书","Feishu","Lark"],"folders":["%ProgramFiles%\\Lark","%ProgramFiles(x86)%\\Lark"]},"rules":[{"type":"folder","path":"%APPDATA%\\Feishu","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Feishu","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Lark","severity":"High"}]},
    {"vendor":"WPS","display":"WPS / 金山","presence":{"namePatterns":["WPS","Kingsoft","金山"],"folders":["%ProgramFiles%\\Kingsoft","%ProgramFiles(x86)%\\Kingsoft"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Kingsoft","severity":"High","note":"含 WPS 配置与云文档缓存"},{"type":"folder","path":"%APPDATA%\\Kingsoft","severity":"High"},{"type":"folder","path":"%ProgramData%\\Kingsoft","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Kingsoft","severity":"High"},{"type":"registryKey","hive":"HKLM","path":"Software\\Kingsoft","severity":"Medium"}]},
    {"vendor":"Thunder","display":"迅雷","presence":{"namePatterns":["迅雷","Thunder","XLDownload"],"folders":["%ProgramFiles%\\Thunder Network","%ProgramFiles(x86)%\\Thunder Network"]},"rules":[{"type":"folder","path":"%APPDATA%\\Thunder Network","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Thunder Network","severity":"High"},{"type":"folder","path":"%ProgramData%\\Thunder Network","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Thunder Network","severity":"High"}]},
    {"vendor":"BaiduNetdisk","display":"百度网盘","presence":{"namePatterns":["百度网盘","BaiduNetdisk"],"folders":["%ProgramFiles%\\Baidu\\BaiduNetdisk","%ProgramFiles(x86)%\\Baidu\\BaiduNetdisk"]},"rules":[{"type":"folder","path":"%APPDATA%\\baidu\\BaiduNetdisk","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\baidu\\BaiduNetdisk","severity":"High"}]},
    {"vendor":"AliyunDrive","display":"阿里云盘","presence":{"namePatterns":["阿里云盘","aDrive"],"folders":["%ProgramFiles%\\aDrive","%ProgramFiles(x86)%\\aDrive"]},"rules":[{"type":"folder","path":"%APPDATA%\\aDrive","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\aDrive","severity":"High"}]},
    {"vendor":"123pan","display":"123 云盘","presence":{"namePatterns":["123云盘","123pan"],"folders":["%ProgramFiles%\\123pan","%ProgramFiles(x86)%\\123pan"]},"rules":[{"type":"folder","path":"%APPDATA%\\123pan","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\123pan","severity":"High"}]},
    {"vendor":"Weiyun","display":"腾讯微云","presence":{"namePatterns":["微云","Weiyun"],"folders":["%ProgramFiles%\\Tencent\\Weiyun","%ProgramFiles(x86)%\\Tencent\\Weiyun"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\Weiyun","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\Weiyun","severity":"Medium"}]},
    {"vendor":"Nutstore","display":"坚果云","presence":{"namePatterns":["坚果云","Nutstore"],"folders":["%ProgramFiles%\\Nutstore","%ProgramFiles(x86)%\\Nutstore"]},"rules":[{"type":"folder","path":"%APPDATA%\\Nutstore","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Nutstore","severity":"High"}]},
    {"vendor":"ToDesk","display":"ToDesk","presence":{"namePatterns":["ToDesk"],"folders":["%ProgramFiles%\\ToDesk","%ProgramFiles(x86)%\\ToDesk"]},"rules":[{"type":"folder","path":"%APPDATA%\\ToDesk","severity":"High"},{"type":"service","name":"ToDesk_Service","severity":"High"}]},
    {"vendor":"Sunlogin","display":"向日葵","presence":{"namePatterns":["向日葵","Sunlogin","Oray"],"folders":["%ProgramFiles%\\Oray\\SunLogin","%ProgramFiles(x86)%\\Oray\\SunLogin"]},"rules":[{"type":"folder","path":"%ProgramData%\\Oray","severity":"Medium"},{"type":"service","name":"SunloginService","severity":"High"}]},
    {"vendor":"Doubao","display":"豆包","presence":{"namePatterns":["豆包","Doubao"],"folders":["%ProgramFiles%\\Doubao","%ProgramFiles(x86)%\\Doubao"]},"rules":[{"type":"folder","path":"%APPDATA%\\Doubao","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Doubao","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Doubao","severity":"Medium"},{"type":"protocol","name":"doubao","severity":"Medium"}]},
    {"vendor":"LDPlayer","display":"雷电模拟器","presence":{"namePatterns":["雷电","LDPlayer","leidian"],"folders":["%ProgramFiles%\\LDPlayer","%ProgramFiles(x86)%\\LDPlayer"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\leidian","severity":"High"},{"type":"folder","path":"%APPDATA%\\leidian","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\leidian","severity":"High"}]},
    {"vendor":"MuMu","display":"MuMu 模拟器","presence":{"namePatterns":["MuMu","Nemu"],"folders":["%ProgramFiles%\\Netease\\MuMuPlayer-12.0","%ProgramFiles%\\Netease\\MuMuPlayer"]},"rules":[{"type":"registryKey","hive":"HKCU","path":"Software\\Nemu","severity":"High"},{"type":"folder","path":"%ProgramData%\\Netease\\MuMuPlayer-12.0","severity":"Medium"}]},
    {"vendor":"Microvirt","display":"逍遥模拟器","presence":{"namePatterns":["逍遥","Microvirt","MEmu"],"folders":["%ProgramFiles%\\Microvirt","%ProgramFiles(x86)%\\Microvirt"]},"rules":[{"type":"folder","path":"%ProgramData%\\Microvirt","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Microvirt","severity":"Medium"}]},
    {"vendor":"Nox","display":"夜神模拟器","presence":{"namePatterns":["夜神","Nox"],"folders":["%ProgramFiles%\\Nox","%ProgramFiles(x86)%\\Nox"]},"rules":[{"type":"folder","path":"%ProgramData%\\Nox","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Nox","severity":"Medium"}]},
    {"vendor":"360","display":"360 全家桶","presence":{"namePatterns":["360安全","360杀毒","360压缩","360浏览器","360软件管家","360驱动"],"folders":["%ProgramFiles%\\360","%ProgramFiles(x86)%\\360"]},"rules":[{"type":"registryKey","hive":"HKCU","path":"Software\\360Safe","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\360zip","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\360safe","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\360safe","severity":"Medium"}]},
    {"vendor":"Huorong","display":"火绒安全","presence":{"namePatterns":["火绒","Huorong"],"folders":["%ProgramFiles%\\Huorong","%ProgramFiles(x86)%\\Huorong"]},"rules":[{"type":"folder","path":"%ProgramData%\\Huorong","severity":"Medium"},{"type":"registryKey","hive":"HKLM","path":"Software\\Huorong","severity":"Medium"}]},
    {"vendor":"KingsoftAntivirus","display":"金山毒霸","presence":{"namePatterns":["金山毒霸","duba","Kingsoft Antivirus"],"folders":["%ProgramFiles%\\Kingsoft\\Antivirus","%ProgramFiles(x86)%\\Kingsoft\\Antivirus"]},"rules":[{"type":"folder","path":"%ProgramData%\\Kingsoft\\antivirus","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\kingsoft\\antivirus","severity":"Medium"}]},
    {"vendor":"SogouInput","display":"搜狗输入法","presence":{"namePatterns":["搜狗输入法","Sogou"],"folders":["%ProgramFiles%\\SogouInput","%ProgramFiles(x86)%\\SogouInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\SogouInput","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\SogouInput","severity":"High"},{"type":"folder","path":"%ProgramData%\\SogouInput","severity":"Medium"}]},
    {"vendor":"SogouExplorer","display":"搜狗浏览器","presence":{"namePatterns":["搜狗浏览器","SogouExplorer"],"folders":["%ProgramFiles%\\SogouExplorer","%ProgramFiles(x86)%\\SogouExplorer"]},"rules":[{"type":"folder","path":"%APPDATA%\\SogouExplorer","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\SogouExplorer","severity":"High"}]},
    {"vendor":"BaiduIME","display":"百度输入法","presence":{"namePatterns":["百度输入法","BaiduInput"],"folders":["%ProgramFiles%\\Baidu\\BaiduInput","%ProgramFiles(x86)%\\Baidu\\BaiduInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\Baidu\\BaiduInput","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Baidu\\BaiduInput","severity":"Medium"}]},
    {"vendor":"YoudaoDict","display":"有道词典","presence":{"namePatterns":["有道词典","Youdao"],"folders":["%ProgramFiles%\\Youdao\\Dict","%ProgramFiles(x86)%\\Youdao\\Dict"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Youdao\\Dict","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Youdao","severity":"Medium"}]},
    {"vendor":"YoudaoNote","display":"有道云笔记","presence":{"namePatterns":["有道云笔记","YNote"],"folders":["%ProgramFiles%\\Youdao\\YNote","%ProgramFiles(x86)%\\Youdao\\YNote"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\YNote","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\YNote","severity":"Medium"}]},
    {"vendor":"EvernoteCN","display":"印象笔记","presence":{"namePatterns":["印象笔记","Evernote","Yinxiang"],"folders":["%ProgramFiles%\\Evernote","%ProgramFiles(x86)%\\Evernote"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Yinxiang","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Evernote","severity":"Medium"}]},
    {"vendor":"Yuque","display":"语雀","presence":{"namePatterns":["语雀","Yuque"],"folders":["%ProgramFiles%\\Yuque","%ProgramFiles(x86)%\\Yuque"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Yuque","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Yuque","severity":"Medium"}]},
    {"vendor":"2345","display":"2345 全家桶","presence":{"namePatterns":["2345"],"folders":["%ProgramFiles%\\2345Soft","%ProgramFiles(x86)%\\2345Soft"]},"rules":[{"type":"folder","path":"%APPDATA%\\2345Explorer","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\2345Explorer","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\2345Soft","severity":"Medium"}]},
    {"vendor":"DriverGenius","display":"驱动精灵","presence":{"namePatterns":["驱动精灵","DriverGenius"],"folders":["%ProgramFiles%\\DriverGenius","%ProgramFiles(x86)%\\DriverGenius"]},"rules":[{"type":"folder","path":"%APPDATA%\\DriverGenius","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\DriverGenius","severity":"Medium"}]},
    {"vendor":"Maxthon","display":"傲游浏览器","presence":{"namePatterns":["傲游","Maxthon"],"folders":["%ProgramFiles%\\Maxthon","%ProgramFiles(x86)%\\Maxthon"]},"rules":[{"type":"folder","path":"%APPDATA%\\Maxthon3","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Maxthon3","severity":"Medium"}]},
    {"vendor":"Quark","display":"夸克","presence":{"namePatterns":["夸克","Quark"],"folders":["%ProgramFiles%\\Quark","%ProgramFiles(x86)%\\Quark"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Quark","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Quark","severity":"Medium"}]},
    {"vendor":"UCBrowser","display":"UC 浏览器","presence":{"namePatterns":["UC浏览器","UCBrowser"],"folders":["%ProgramFiles%\\UCBrowser","%ProgramFiles(x86)%\\UCBrowser"]},"rules":[{"type":"folder","path":"%APPDATA%\\UCBrowser","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\UCBrowser","severity":"Medium"}]},
    {"vendor":"Bilibili","display":"哔哩哔哩","presence":{"namePatterns":["哔哩哔哩","bilibili"],"folders":["%ProgramFiles%\\bilibili","%ProgramFiles(x86)%\\bilibili"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\bilibili","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\bilibili","severity":"Medium"}]},
    {"vendor":"JianyingPro","display":"剪映","presence":{"namePatterns":["剪映","Jianying"],"folders":["%ProgramFiles%\\JianyingPro","%ProgramFiles(x86)%\\JianyingPro"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\JianyingPro","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\JianyingPro","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\JianyingPro\\User Data","severity":"High","note":"含草稿工程"}]},
    {"vendor":"NetEaseCloudMusic","display":"网易云音乐","presence":{"namePatterns":["网易云音乐","CloudMusic"],"folders":["%ProgramFiles%\\Netease\\CloudMusic","%ProgramFiles(x86)%\\Netease\\CloudMusic"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Netease\\CloudMusic","severity":"High"},{"type":"folder","path":"%APPDATA%\\Netease\\CloudMusic","severity":"High"},{"type":"folder","path":"%ProgramData%\\Netease\\CloudMusic","severity":"Medium"}]},
    {"vendor":"Douyu","display":"斗鱼","presence":{"namePatterns":["斗鱼","Douyu"],"folders":["%ProgramFiles%\\Douyu","%ProgramFiles(x86)%\\Douyu"]},"rules":[{"type":"folder","path":"%APPDATA%\\douyu","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\douyu","severity":"Medium"}]},
    {"vendor":"AliWangwang","display":"阿里旺旺","presence":{"namePatterns":["阿里旺旺","AliWangWang","千牛"],"folders":["%ProgramFiles%\\AliWangWang","%ProgramFiles(x86)%\\AliWangWang"]},"rules":[{"type":"folder","path":"%APPDATA%\\AliWangWang","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\AliWangWang","severity":"Medium"}]},
    {"vendor":"Douyin","display":"抖音","presence":{"namePatterns":["抖音","Douyin"],"folders":["%ProgramFiles%\\Douyin","%ProgramFiles(x86)%\\Douyin"]},"rules":[{"type":"folder","path":"%APPDATA%\\Douyin","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Douyin","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Douyin","severity":"Medium"}]},
    {"vendor":"Kuaishou","display":"快手","presence":{"namePatterns":["快手","Kuaishou"],"folders":["%ProgramFiles%\\Kuaishou","%ProgramFiles(x86)%\\Kuaishou"]},"rules":[{"type":"folder","path":"%APPDATA%\\Kuaishou","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Kuaishou","severity":"Medium"}]},
    {"vendor":"Xiaohongshu","display":"小红书","presence":{"namePatterns":["小红书","Xiaohongshu","RedNote"],"folders":["%ProgramFiles%\\Xiaohongshu","%LOCALAPPDATA%\\Xiaohongshu"]},"rules":[{"type":"folder","path":"%APPDATA%\\xhslive","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\xhslive","severity":"Medium"}]},
    {"vendor":"Iqiyi","display":"爱奇艺","presence":{"namePatterns":["爱奇艺","iQIYI","Qiyi"],"folders":["%ProgramFiles%\\IQIYI","%ProgramFiles(x86)%\\IQIYI"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\IQIYI","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\IQIYI","severity":"Medium"}]},
    {"vendor":"Youku","display":"优酷","presence":{"namePatterns":["优酷","Youku"],"folders":["%ProgramFiles%\\Youku","%ProgramFiles(x86)%\\Youku"]},"rules":[{"type":"folder","path":"%APPDATA%\\Youku","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Youku","severity":"Medium"}]},
    {"vendor":"MangoTV","display":"芒果 TV","presence":{"namePatterns":["芒果TV","MangoTV"],"folders":["%ProgramFiles%\\MangoTV","%ProgramFiles(x86)%\\MangoTV"]},"rules":[{"type":"folder","path":"%APPDATA%\\MangoTV","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\MangoTV","severity":"Medium"}]},
    {"vendor":"Kugou","display":"酷狗音乐","presence":{"namePatterns":["酷狗","Kugou"],"folders":["%ProgramFiles%\\KuGou","%ProgramFiles(x86)%\\KuGou"]},"rules":[{"type":"folder","path":"%APPDATA%\\KuGou8","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\KuGou8","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\KuGou8","severity":"Medium"}]},
    {"vendor":"Kuwo","display":"酷我音乐","presence":{"namePatterns":["酷我","Kuwo"],"folders":["%ProgramFiles%\\Kuwo","%ProgramFiles(x86)%\\Kuwo"]},"rules":[{"type":"folder","path":"%APPDATA%\\kuwo","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\kuwo","severity":"Medium"}]},
    {"vendor":"MiguMusic","display":"咪咕音乐","presence":{"namePatterns":["咪咕音乐","MiguMusic"],"folders":["%ProgramFiles%\\MiguMusic","%ProgramFiles(x86)%\\MiguMusic"]},"rules":[{"type":"folder","path":"%APPDATA%\\MiguMusic","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\MiguMusic","severity":"Medium"}]},
    {"vendor":"IflytekInput","display":"讯飞输入法","presence":{"namePatterns":["讯飞输入法","iFlytek Input"],"folders":["%ProgramFiles%\\iFlytek\\iFlytekInput","%ProgramFiles(x86)%\\iFlytek\\iFlytekInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\iFlytek","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\iFlytek","severity":"Medium"}]},
    {"vendor":"WeChatInput","display":"微信输入法","presence":{"namePatterns":["微信输入法","WeChat Input"],"folders":["%ProgramFiles%\\Tencent\\WeChatInput","%ProgramFiles(x86)%\\Tencent\\WeChatInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeChatInput","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeChatInput","severity":"Medium"}]},
    {"vendor":"LuDaShi","display":"鲁大师","presence":{"namePatterns":["鲁大师","Ludashi"],"folders":["%ProgramFiles%\\Ludashi","%ProgramFiles(x86)%\\Ludashi"]},"rules":[{"type":"folder","path":"%APPDATA%\\Ludashi","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Ludashi","severity":"Medium"}]},
    {"vendor":"DriverLife","display":"驱动人生","presence":{"namePatterns":["驱动人生","DriverLife"],"folders":["%ProgramFiles%\\DriverLife","%ProgramFiles(x86)%\\DriverLife"]},"rules":[{"type":"folder","path":"%APPDATA%\\DriverLife","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\DriverLife","severity":"Medium"}]},
    {"vendor":"LenovoPCMgr","display":"联想电脑管家","presence":{"namePatterns":["联想电脑管家","Lenovo PC Manager"],"folders":["%ProgramFiles%\\Lenovo\\PCManager","%ProgramFiles(x86)%\\Lenovo\\PCManager"]},"rules":[{"type":"folder","path":"%APPDATA%\\Lenovo\\PCManager","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Lenovo\\PCManager","severity":"Medium"}]},
    {"vendor":"HuaweiPCMgr","display":"华为电脑管家","presence":{"namePatterns":["华为电脑管家","Huawei PCManager"],"folders":["%ProgramFiles%\\Huawei\\PCManager","%ProgramFiles(x86)%\\Huawei\\PCManager"]},"rules":[{"type":"folder","path":"%APPDATA%\\Huawei\\PCManager","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Huawei\\PCManager","severity":"Medium"}]},
    {"vendor":"WeGame","display":"WeGame","presence":{"namePatterns":["WeGame","腾讯游戏平台"],"folders":["%ProgramFiles%\\Tencent\\WeGame","%ProgramFiles(x86)%\\Tencent\\WeGame"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeGame","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeGame","severity":"Medium"}]},
    {"vendor":"UUAccelerator","display":"网易 UU 加速器","presence":{"namePatterns":["UU加速器","UU Accelerator"],"folders":["%ProgramFiles%\\Netease\\UU","%ProgramFiles(x86)%\\Netease\\UU"]},"rules":[{"type":"folder","path":"%APPDATA%\\Netease\\UU","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Netease\\UU","severity":"Medium"}]},
    {"vendor":"TianyiCloud","display":"天翼云盘","presence":{"namePatterns":["天翼云盘","TianyiCloud"],"folders":["%ProgramFiles%\\TianyiCloud","%ProgramFiles(x86)%\\TianyiCloud"]},"rules":[{"type":"folder","path":"%APPDATA%\\TianyiCloud","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\TianyiCloud","severity":"Medium"}]},
    {"vendor":"Pan115","display":"115 网盘","presence":{"namePatterns":["115网盘","115Browser"],"folders":["%ProgramFiles%\\115","%ProgramFiles(x86)%\\115"]},"rules":[{"type":"folder","path":"%APPDATA%\\115","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\115","severity":"Medium"}]},
    {"vendor":"TencentDocs","display":"腾讯文档","presence":{"namePatterns":["腾讯文档","Tencent Docs"],"folders":["%ProgramFiles%\\Tencent\\Docs","%ProgramFiles(x86)%\\Tencent\\Docs"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\Docs","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\Docs","severity":"Medium"}]},
    {"vendor":"KingsoftDocs","display":"金山文档","presence":{"namePatterns":["金山文档","Kingsoft Docs","WPS 云文档"],"folders":["%ProgramFiles%\\Kingsoft\\Docs","%ProgramFiles(x86)%\\Kingsoft\\Docs"]},"rules":[{"type":"folder","path":"%APPDATA%\\Kingsoft\\Docs","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Kingsoft\\Docs","severity":"Medium"}]},
    {"vendor":"SiYuan","display":"思源笔记","presence":{"namePatterns":["思源笔记","SiYuan"],"folders":["%ProgramFiles%\\SiYuan","%ProgramFiles(x86)%\\SiYuan"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\SiYuan","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\SiYuan","severity":"Medium"}]},
    {"vendor":"Pgyer","display":"贝锐蒲公英","presence":{"namePatterns":["蒲公英","PgyVisitor","Oray Pgy"],"folders":["%ProgramFiles%\\Oray\\PgyVisitor","%ProgramFiles(x86)%\\Oray\\PgyVisitor"]},"rules":[{"type":"folder","path":"%APPDATA%\\Oray\\PgyVisitor","severity":"Medium"},{"type":"service","name":"PgyVisitorService","severity":"Medium"}]},
    {"vendor":"AnyDesk","display":"AnyDesk","presence":{"namePatterns":["AnyDesk"],"folders":["%ProgramFiles%\\AnyDesk","%ProgramFiles(x86)%\\AnyDesk"]},"rules":[{"type":"folder","path":"%APPDATA%\\AnyDesk","severity":"Medium"},{"type":"service","name":"AnyDesk","severity":"Medium"}]},
    {"vendor":"RustDesk","display":"RustDesk","presence":{"namePatterns":["RustDesk"],"folders":["%ProgramFiles%\\RustDesk","%ProgramFiles(x86)%\\RustDesk"]},"rules":[{"type":"folder","path":"%APPDATA%\\RustDesk","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\RustDesk","severity":"Medium"}]},
    {"vendor":"Ximalaya","display":"喜马拉雅","presence":{"namePatterns":["喜马拉雅","Ximalaya"],"folders":["%ProgramFiles%\\Ximalaya","%ProgramFiles(x86)%\\Ximalaya"]},"rules":[{"type":"folder","path":"%APPDATA%\\Ximalaya","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Ximalaya","severity":"Medium"}]},
    {"vendor":"QQPlayer","display":"QQ 影音","presence":{"namePatterns":["QQ影音","QQPlayer"],"folders":["%ProgramFiles%\\Tencent\\QQPlayer","%ProgramFiles(x86)%\\Tencent\\QQPlayer"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQPlayer","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQPlayer","severity":"Medium"}]},
    {"vendor":"FormatFactory","display":"格式工厂","presence":{"namePatterns":["格式工厂","FormatFactory"],"folders":["%ProgramFiles%\\FreeTime\\FormatFactory","%ProgramFiles(x86)%\\FreeTime\\FormatFactory"]},"rules":[{"type":"folder","path":"%APPDATA%\\FreeTime\\FormatFactory","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\FreeTime\\FormatFactory","severity":"Medium"}]},
    {"vendor":"Meitu","display":"美图秀秀","presence":{"namePatterns":["美图秀秀","MeituXiuxiu"],"folders":["%ProgramFiles%\\Meitu\\MeituXiuxiu","%ProgramFiles(x86)%\\Meitu\\MeituXiuxiu"]},"rules":[{"type":"folder","path":"%APPDATA%\\Meitu","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Meitu","severity":"Medium"}]},
    {"vendor":"Wondershare","display":"万兴喵影 / 万兴","presence":{"namePatterns":["万兴喵影","Filmora","Wondershare"],"folders":["%ProgramFiles%\\Wondershare","%ProgramFiles(x86)%\\Wondershare"]},"rules":[{"type":"folder","path":"%APPDATA%\\Wondershare","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Wondershare","severity":"Medium"}]},
    {"vendor":"FoxitPDF","display":"福昕 PDF","presence":{"namePatterns":["福昕","Foxit"],"folders":["%ProgramFiles%\\Foxit Software","%ProgramFiles(x86)%\\Foxit Software"]},"rules":[{"type":"folder","path":"%APPDATA%\\Foxit Software","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Foxit Software","severity":"Medium"}]},
    {"vendor":"TeamViewer","display":"TeamViewer","presence":{"namePatterns":["TeamViewer"],"folders":["%ProgramFiles%\\TeamViewer","%ProgramFiles(x86)%\\TeamViewer"]},"rules":[{"type":"folder","path":"%APPDATA%\\TeamViewer","severity":"Medium"},{"type":"service","name":"TeamViewer","severity":"Medium"}]},
    {"vendor":"Zoom","display":"Zoom","presence":{"namePatterns":["Zoom"],"folders":["%ProgramFiles%\\Zoom","%ProgramFiles(x86)%\\Zoom"]},"rules":[{"type":"folder","path":"%APPDATA%\\Zoom","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Zoom","severity":"Medium"}]},
    {"vendor":"miHoYo","display":"米哈游 / 原神","presence":{"namePatterns":["米哈游","miHoYo","原神","崩坏"],"folders":["%ProgramFiles%\\miHoYo","%ProgramFiles(x86)%\\miHoYo"]},"rules":[{"type":"folder","path":"%APPDATA%\\miHoYo","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\miHoYo","severity":"Medium"}]},
    {"vendor":"JD","display":"京东","presence":{"namePatterns":["京东","JD.com","京麦"],"folders":["%ProgramFiles%\\JD","%ProgramFiles(x86)%\\JD"]},"rules":[{"type":"folder","path":"%APPDATA%\\JD","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\JD","severity":"Medium"}]},
    {"vendor":"PDD","display":"拼多多","presence":{"namePatterns":["拼多多","Pinduoduo"],"folders":["%ProgramFiles%\\Pinduoduo","%ProgramFiles(x86)%\\Pinduoduo"]},"rules":[{"type":"folder","path":"%APPDATA%\\Pinduoduo","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Pinduoduo","severity":"Medium"}]},
    {"vendor":"HuaweiAppGallery","display":"华为应用市场","presence":{"namePatterns":["华为应用市场","AppGallery"],"folders":["%ProgramFiles%\\Huawei\\AppGallery","%ProgramFiles(x86)%\\Huawei\\AppGallery"]},"rules":[{"type":"folder","path":"%APPDATA%\\Huawei\\AppGallery","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Huawei\\AppGallery","severity":"Medium"}]},
    {"vendor":"LenovoDriver","display":"联想驱动管理","presence":{"namePatterns":["联想驱动管理","Lenovo Driver"],"folders":["%ProgramFiles%\\Lenovo\\Driver","%ProgramFiles(x86)%\\Lenovo\\Driver"]},"rules":[{"type":"folder","path":"%ProgramData%\\Lenovo\\Driver","severity":"Medium"},{"type":"registryKey","hive":"HKLM","path":"Software\\Lenovo\\Driver","severity":"Medium"}]},
    {"vendor":"HonorPCMgr","display":"荣耀电脑管家","presence":{"namePatterns":["荣耀电脑管家","Honor PCManager"],"folders":["%ProgramFiles%\\Honor\\PCManager","%ProgramFiles(x86)%\\Honor\\PCManager"]},"rules":[{"type":"folder","path":"%APPDATA%\\Honor\\PCManager","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Honor\\PCManager","severity":"Medium"}]},
    {"vendor":"SteamCN","display":"Steam 客户端","presence":{"namePatterns":["Steam"],"folders":["%ProgramFiles%\\Steam","%ProgramFiles(x86)%\\Steam"]},"rules":[{"type":"folder","path":"%APPDATA%\\Steam","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Valve\\Steam","severity":"Medium"}]},
    {"vendor":"EpicGames","display":"Epic 客户端","presence":{"namePatterns":["Epic Games","EpicGamesLauncher"],"folders":["%ProgramFiles%\\Epic Games","%ProgramFiles(x86)%\\Epic Games"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\EpicGamesLauncher","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Epic Games","severity":"Medium"}]},
    {"vendor":"XunleiPlayer","display":"迅雷影音","presence":{"namePatterns":["迅雷影音","Xunlei Player"],"folders":["%ProgramFiles%\\Thunder Network\\Xunlei Player","%ProgramFiles(x86)%\\Thunder Network\\Xunlei Player"]},"rules":[{"type":"folder","path":"%APPDATA%\\Thunder Network\\Xunlei Player","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Thunder Network\\Xunlei Player","severity":"Medium"}]}
  ]
}
'@

$script:cnInstalledNames = $null
function Get-CnInstalledNames {
    if ($null -ne $script:cnInstalledNames) { return $script:cnInstalledNames }
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($p in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
        foreach ($app in (Get-ItemProperty $p -ErrorAction SilentlyContinue)) {
            if ($app.DisplayName) { $names.Add([string]$app.DisplayName) }
        }
    }
    $script:cnInstalledNames = $names.ToArray()
    return $script:cnInstalledNames
}

function Test-CnVendorPresent {
    param($Vendor)
    if ($null -eq $Vendor) { return $false }
    foreach ($pat in @($Vendor.presence.namePatterns)) {
        if (-not $pat) { continue }
        foreach ($n in (Get-CnInstalledNames)) {
            try { if ($n -match [string]$pat) { return $true } } catch { }
        }
    }
    foreach ($f in @($Vendor.presence.folders)) {
        $expanded = if ($f) { Expand-SafePath -Path ([string]$f) } else { $null }
        if ($expanded -and (Test-Path -LiteralPath $expanded)) { return $true }
    }
    # [S5 schema v2] presence.registryKeys：任一注册表键存在即视为「仍安装」
    foreach ($rk in @($Vendor.presence.registryKeys)) {
        if (-not $rk) { continue }
        $ps = ConvertTo-CnPresenceRegPath -Spec ([string]$rk)
        if ($ps -and (Test-Path -LiteralPath $ps)) { return $true }
    }
    return $false
}

function ConvertTo-ComparePath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    $p = $Path.Trim().TrimEnd('\')
    if ($p -match '^(HKCU|HKLM)\\(.+)$') { $p = ('{0}:\{1}' -f $Matches[1], $Matches[2]) }
    return $p.ToLowerInvariant()
}

function Test-FindingPathCovered {
    param([string]$Path)
    $target = ConvertTo-ComparePath $Path
    foreach ($f in $script:findings) {
        $t = ConvertTo-ComparePath ([string]$f.Target)
        if (-not $t) { continue }
        if ($target -eq $t) { return $true }
        if ($target.StartsWith($t + '\')) { return $true }
    }
    return $false
}

function Test-CnRemoveDup {
    param([string]$Kind, [string]$Name)
    foreach ($f in $script:findings) {
        if ([string]$f.RemoveKind -ne $Kind) { continue }
        if ($f.RemoveData -and [string]$f.RemoveData.Name -eq $Name) { return $true }
    }
    return $false
}

function Invoke-ScanCnVendor {
    # [S5] 读取配置（schema 2 与内置合并 / schema 1 整体覆盖），逐厂商判定在场后执行规则
    $cfg = Get-CnVendorRulesConfig
    foreach ($v in @($cfg.Vendors)) {
        if ($null -eq $v) { continue }
        if ($v.disabled -eq $true) { continue }
        if (Test-CnVendorPresent -Vendor $v) { continue }
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        foreach ($r in @($v.rules)) {
            if ($null -eq $r) { continue }
            $hit = Get-CnVendorRuleHit -Rule $r -Label $label -Dedupe
            if ($null -eq $hit) { continue }
            Add-Finding -Category 'CnVendor' -Name ([string]$hit.Name) -Target ([string]$hit.Target) -Detail ([string]$hit.Detail) -Severity ([string]$hit.Severity) -SizeMB ([double]$hit.SizeMB) -RemoveKind ([string]$hit.RemoveKind) -RemoveData $hit.RemoveData -Source ([string]$hit.Source) -Vendor $label
        }
    }
}

# ════════════════════════ [S5] SCHEMA v2 规则引擎 ════════════════════════
# schema 2（外部 wintrash.cn-rules.json）与内置合并：
#   - 同名 vendor 覆盖内置；新 vendor 追加；"disabled": [id,...] 或 vendor 上 disabled:true 禁用内置
#   - "replace": true 时退回整体替换（仅用文件里的厂商）
# schema 1 文件保持旧语义（整体替换）只读兼容，编辑器可一键「转为 v2（合并）」。
# 规则类型：folder / file / registryKey / service / protocol / shortcut /
#           envVar / firewallRule / task / fileAssoc / shellExt（全部映射到现有 RemoveKind）

function Get-CnVendorRulesFile {
    return (Join-Path (Get-WtDataDir) 'wintrash.cn-rules.json')
}

function Get-CnVendorBuiltinConfig {
    try { return ($script:CnVendorRulesJson | ConvertFrom-Json) } catch { return $null }
}

function Get-CnRegPSPaths {
    # 把 (hive, 子键路径) 转成 PowerShell 注册表路径候选列表；HKCR 同时给 HKLM / HKCU 两个 Classes 视图
    param([string]$Hive, [string]$SubPath)
    $sub = ([string]$SubPath).Trim().TrimStart('\').TrimEnd('\')
    if (-not $sub) { return @() }
    $h = ([string]$Hive).Trim().ToUpperInvariant().Replace('_', '')
    if ($h -eq 'HKCU' -or $h -eq 'HKEY_CURRENT_USER') { return @('HKCU:\' + $sub) }
    if ($h -eq 'HKLM' -or $h -eq 'HKEY_LOCAL_MACHINE') { return @('HKLM:\' + $sub) }
    if ($h -eq 'HKCR' -or $h -eq 'HKEY_CLASSES_ROOT') {
        return @(('HKLM:\Software\Classes\' + $sub), ('HKCU:\Software\Classes\' + $sub))
    }
    return @('HKLM:\' + $sub)
}

function Get-CnPresenceRegPaths {
    # presence.registryKeys 的规格串（如 "HKCU\Software\Foo" / "HKLM:\Software\Bar"）-> 候选 PS 路径
    param([string]$Spec)
    if ([string]::IsNullOrWhiteSpace($Spec)) { return @() }
    $s = ([string]$Spec).Trim()
    if ($s -match '^(HKCU|HKLM|HKCR|HKEY_CURRENT_USER|HKEY_LOCAL_MACHINE|HKEY_CLASSES_ROOT):?\\(.+)$') {
        return @(Get-CnRegPSPaths -Hive $Matches[1] -SubPath $Matches[2])
    }
    return @()
}

function ConvertTo-CnPresenceRegPath {
    param([string]$Spec)
    $paths = @(Get-CnPresenceRegPaths -Spec $Spec)
    if ($paths.Count -gt 0) { return [string]$paths[0] }
    return ''
}

function Get-CnShortcutTarget {
    param([string]$Path)
    try {
        $ws = New-Object -ComObject WScript.Shell
        $sc = $ws.CreateShortcut($Path)
        return [string]$sc.TargetPath
    } catch { return '' }
}

function Get-CnVendorRulesConfig {
    # 返回 @{ Vendors; Disabled; Mode('builtin'|'merge'|'replace'|'legacy'); Schema; Replace; ExtVendors; File; FileExists; Invalid }
    param([string]$File = '')
    if ([string]::IsNullOrWhiteSpace($File)) { $File = Get-CnVendorRulesFile }
    $builtin = Get-CnVendorBuiltinConfig
    $builtinVendors = @()
    if ($null -ne $builtin -and $null -ne $builtin.vendors) { $builtinVendors = @($builtin.vendors | Where-Object { $null -ne $_ }) }
    $ext = $null
    $fileExists = $false
    if (Test-Path -LiteralPath $File) {
        $fileExists = $true
        try { $ext = Get-Content -LiteralPath $File -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $ext = $null }
    }
    if ($null -eq $ext) {
        return @{ Vendors = $builtinVendors; Disabled = @(); Mode = 'builtin'; Schema = 0; Replace = $false; ExtVendors = @(); File = $File; FileExists = $fileExists; Invalid = $fileExists }
    }
    $schema = 1
    if ($null -ne $ext.schema) { try { $schema = [int]$ext.schema } catch { $schema = 1 } }
    $extVendors = @()
    if ($null -ne $ext.vendors) { $extVendors = @($ext.vendors | Where-Object { $null -ne $_ }) }
    if ($schema -lt 2) {
        # schema 1 兼容：整体替换内置规则（旧语义，只读）
        return @{ Vendors = $extVendors; Disabled = @(); Mode = 'legacy'; Schema = $schema; Replace = $true; ExtVendors = $extVendors; File = $File; FileExists = $true; Invalid = $false }
    }
    $replaceFlag = $false
    if ($null -ne $ext.replace) { $replaceFlag = [bool]$ext.replace }
    if ($replaceFlag) {
        $active = @($extVendors | Where-Object { $_.disabled -ne $true })
        return @{ Vendors = $active; Disabled = @(); Mode = 'replace'; Schema = $schema; Replace = $true; ExtVendors = $extVendors; File = $File; FileExists = $true; Invalid = $false }
    }
    $disabled = [System.Collections.Generic.List[string]]::new()
    foreach ($d in @($ext.disabled)) {
        if (-not $d) { continue }
        $ds = [string]$d
        if ($disabled -notcontains $ds) { [void]$disabled.Add($ds) }
    }
    $overrides = @{}
    foreach ($ev in $extVendors) {
        $id = [string]$ev.vendor
        if (-not $id) { continue }
        $overrides[$id.ToLowerInvariant()] = $ev
        if ($ev.disabled -eq $true -and $disabled -notcontains $id) { [void]$disabled.Add($id) }
    }
    $merged = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    foreach ($bv in $builtinVendors) {
        $id = [string]$bv.vendor
        if (-not $id) { continue }
        $k = $id.ToLowerInvariant()
        $seen[$k] = $true
        if ($disabled -contains $id) { continue }
        if ($overrides.ContainsKey($k)) { [void]$merged.Add($overrides[$k]) } else { [void]$merged.Add($bv) }
    }
    foreach ($ev in $extVendors) {
        $k = ([string]$ev.vendor).ToLowerInvariant()
        if (-not $k -or $seen.ContainsKey($k)) { continue }
        if ($ev.disabled -eq $true) { continue }
        [void]$merged.Add($ev)
    }
    return @{ Vendors = $merged.ToArray(); Disabled = $disabled.ToArray(); Mode = 'merge'; Schema = $schema; Replace = $false; ExtVendors = $extVendors; File = $File; FileExists = $true; Invalid = $false }
}

function Get-CnVendorRuleHit {
    # 单条规则的命中判定（只读）；命中返回统一结构，不命中返回 $null。
    # -Dedupe：扫描模式下去重（路径已被覆盖 / 同服务或协议已报过）。
    param($Rule, [string]$Label, [switch]$Dedupe)
    if ($null -eq $Rule) { return $null }
    $kind = [string]$Rule.type
    if (-not $kind) { return $null }
    $sev = if ($Rule.severity) { [string]$Rule.severity } else { 'Medium' }
    $note = if ($Rule.note) { [string]$Rule.note } else { '' }
    $suffix = if ($note) { '——' + $note } else { '' }
    switch ($kind) {
        'folder' {
            $path = Expand-SafePath -Path ([string]$Rule.path)
            if (-not $path) { return $null }
            if (-not (Test-Path -LiteralPath $path)) { return $null }
            if ($Dedupe -and (Test-FindingPathCovered -Path $path)) { return $null }
            $lastWrite = ''
            try { $lastWrite = (Get-Item -LiteralPath $path).LastWriteTime.ToString('yyyy-MM-dd') } catch { $lastWrite = '' }
            return @{
                RemoveKind = 'RecycleDir'; RemoveData = @{ Path = $path }
                Name = ('{0}: {1}' -f $Label, (Split-Path $path -Leaf))
                Target = $path
                Detail = ('应用已卸载后的残留目录' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；目录最后写入 ' + $lastWrite)
                Severity = $sev; SizeMB = (Get-DirSizeMB -Path $path)
            }
        }
        'file' {
            $path = Expand-SafePath -Path ([string]$Rule.path)
            if (-not $path) { return $null }
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
            $mb = 0.0
            try { $mb = [math]::Round((Get-Item -LiteralPath $path).Length / 1MB, 2) } catch { $mb = 0.0 }
            return @{
                RemoveKind = 'RecycleFile'; RemoveData = @{ Path = $path }
                Name = ('{0}: {1}' -f $Label, (Split-Path $path -Leaf))
                Target = $path
                Detail = ('应用已卸载后的残留文件' + $suffix)
                Source = '在场判定: 卸载表与安装目录均未命中（规则命中残留文件）'
                Severity = $sev; SizeMB = $mb
            }
        }
        'shortcut' {
            $path = Expand-SafePath -Path ([string]$Rule.path)
            if (-not $path) { return $null }
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
            $tgt = Get-CnShortcutTarget -Path $path
            if ([string]::IsNullOrWhiteSpace($tgt)) { return $null }
            $expandedTgt = Expand-SafePath -Path $tgt
            if (-not $expandedTgt) { return $null }
            if (Test-Path -LiteralPath $expandedTgt) { return $null }   # 目标仍存在 = 快捷方式有效，不报
            return @{
                RemoveKind = 'RecycleFile'; RemoveData = @{ Path = $path }
                Name = ('{0}: {1}' -f $Label, (Split-Path $path -Leaf))
                Target = $path
                Detail = ('应用已卸载后的残留快捷方式（目标已不存在：' + $tgt + '）' + $suffix)
                Source = '在场判定: 卸载表与安装目录均未命中；快捷方式目标缺失'
                Severity = $sev; SizeMB = 0
            }
        }
        'registryKey' {
            foreach ($psPath in @(Get-CnRegPSPaths -Hive ([string]$Rule.hive) -SubPath ([string]$Rule.path))) {
                if (-not (Test-Path -LiteralPath $psPath)) { continue }
                if ($Dedupe -and (Test-FindingPathCovered -Path $psPath)) { continue }
                return @{
                    RemoveKind = 'RegKey'; RemoveData = @{ PSPath = $psPath }
                    Name = ('{0}: {1}' -f $Label, [string]$Rule.path)
                    Target = $psPath
                    Detail = ('应用已卸载后的残留注册表项' + $suffix)
                    Source = '在场判定: 卸载表与安装目录均未命中（规则命中残留键）'
                    Severity = $sev; SizeMB = 0
                }
            }
            return $null
        }
        'fileAssoc' {
            $sub = ([string]$Rule.path).Trim().TrimStart('\')
            if (-not $sub) { return $null }
            if ($sub -notmatch '^(?i)Software\\Classes(\\|$)') { $sub = 'Software\Classes\' + $sub }
            foreach ($psPath in @(Get-CnRegPSPaths -Hive ([string]$Rule.hive) -SubPath $sub)) {
                if (-not (Test-Path -LiteralPath $psPath)) { continue }
                if ($Dedupe -and (Test-FindingPathCovered -Path $psPath)) { continue }
                return @{
                    RemoveKind = 'RegKey'; RemoveData = @{ PSPath = $psPath }
                    Name = ('{0}: 文件关联 {1}' -f $Label, [string]$Rule.path)
                    Target = $psPath
                    Detail = ('应用已卸载后的残留文件关联' + $suffix)
                    Source = '在场判定: 卸载表与安装目录均未命中（规则命中文件关联键）'
                    Severity = $sev; SizeMB = 0
                }
            }
            return $null
        }
        'shellExt' {
            foreach ($psPath in @(Get-CnRegPSPaths -Hive ([string]$Rule.hive) -SubPath ([string]$Rule.path))) {
                if (-not (Test-Path -LiteralPath $psPath)) { continue }
                if ($Dedupe -and (Test-FindingPathCovered -Path $psPath)) { continue }
                return @{
                    RemoveKind = 'RegKey'; RemoveData = @{ PSPath = $psPath }
                    Name = ('{0}: 右键扩展 {1}' -f $Label, [string]$Rule.path)
                    Target = $psPath
                    Detail = ('应用已卸载后的残留右键扩展' + $suffix)
                    Source = '在场判定: 卸载表与安装目录均未命中（规则命中 Shell 扩展键）'
                    Severity = $sev; SizeMB = 0
                }
            }
            return $null
        }
        'service' {
            $svcName = [string]$Rule.name
            if (-not $svcName) { return $null }
            if ($Dedupe -and (Test-CnRemoveDup -Kind 'Service' -Name $svcName)) { return $null }
            $svc = $null
            try { $svc = Get-CimInstance Win32_Service -Filter ("Name='" + ($svcName -replace "'", "''") + "'") -ErrorAction SilentlyContinue } catch { $svc = $null }
            if ($null -eq $svc) { return $null }
            return @{
                RemoveKind = 'Service'; RemoveData = @{ Name = $svcName }
                Name = ('{0}: 服务 {1}' -f $Label, $svcName)
                Target = ('服务 ' + $svcName)
                Detail = ('应用已卸载后残留的系统服务' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；服务键仍存在: ' + $svcName)
                Severity = $sev; SizeMB = 0
            }
        }
        'protocol' {
            $proto = [string]$Rule.name
            if (-not $proto) { return $null }
            if ($Dedupe -and (Test-CnRemoveDup -Kind 'ProtocolKey' -Name $proto)) { return $null }
            $present = (Test-Path ('HKCU:\Software\Classes\' + $proto)) -or (Test-Path ('HKLM:\Software\Classes\' + $proto))
            if (-not $present) { return $null }
            return @{
                RemoveKind = 'ProtocolKey'; RemoveData = @{ Name = $proto }
                Name = ('{0}: 协议 {1}://' -f $Label, $proto)
                Target = ('协议 ' + $proto)
                Detail = ('应用已卸载后残留的 URL 协议注册' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；协议键仍存在: ' + $proto)
                Severity = $sev; SizeMB = 0
            }
        }
        'firewallRule' {
            $ruleName = [string]$Rule.name
            if (-not $ruleName) { return $null }
            $fw = $null
            try { $fw = Get-NetFirewallRule -Name $ruleName -ErrorAction Stop } catch { $fw = $null }
            if ($null -eq $fw) { return $null }
            $display = [string]$ruleName
            try { if ($fw.DisplayName) { $display = [string]$fw.DisplayName } } catch { }
            return @{
                RemoveKind = 'Firewall'; RemoveData = @{ RuleName = $ruleName }
                Name = ('{0}: 防火墙规则 {1}' -f $Label, $display)
                Target = ('防火墙规则 ' + $ruleName)
                Detail = ('应用已卸载后残留的防火墙规则' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；防火墙规则仍存在: ' + $ruleName)
                Severity = $sev; SizeMB = 0
            }
        }
        'task' {
            $taskName = [string]$Rule.name
            if (-not $taskName) { return $null }
            $taskPath = if ($Rule.path) { [string]$Rule.path } else { '\' }
            if (-not $taskPath.StartsWith('\')) { $taskPath = '\' + $taskPath }
            if (-not $taskPath.EndsWith('\')) { $taskPath = $taskPath + '\' }
            $tk = $null
            try { $tk = Get-ScheduledTask -TaskName $taskName -TaskPath $taskPath -ErrorAction Stop } catch { $tk = $null }
            if ($null -eq $tk) { return $null }
            return @{
                RemoveKind = 'Task'; RemoveData = @{ TaskPath = $taskPath; TaskName = $taskName }
                Name = ('{0}: 计划任务 {1}' -f $Label, $taskName)
                Target = ('计划任务 ' + $taskPath + $taskName)
                Detail = ('应用已卸载后残留的计划任务' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；计划任务仍存在: ' + $taskPath + $taskName)
                Severity = $sev; SizeMB = 0
            }
        }
        'envVar' {
            $valName = [string]$Rule.name
            if (-not $valName) { return $null }
            $hive = ([string]$Rule.hive).ToUpperInvariant()
            $psPath = if ($hive -eq 'HKLM' -or $hive -eq 'HKEY_LOCAL_MACHINE') { 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'HKCU:\Environment' }
            $val = $null
            try { $val = (Get-ItemProperty -Path $psPath -Name $valName -ErrorAction Stop).$valName } catch { $val = $null }
            if ($null -eq $val) { return $null }
            $valStr = [string]$val
            if ([string]::IsNullOrWhiteSpace($valStr)) { return $null }
            if ($valStr -notmatch '[\\/]') { return $null }      # 非路径型变量不按残留处理
            $expandedVal = Expand-SafePath -Path $valStr
            if (-not $expandedVal) { return $null }
            if (Test-Path -LiteralPath $expandedVal) { return $null }
            return @{
                RemoveKind = 'RegValue'; RemoveData = @{ PSPath = $psPath; Value = $valName }
                Name = ('{0}: 环境变量 {1}' -f $Label, $valName)
                Target = ($psPath + ' :: ' + $valName)
                Detail = ('应用已卸载后残留的环境变量（指向不存在的路径：' + $valStr + '）' + $suffix)
                Source = '在场判定: 卸载表与安装目录均未命中；环境变量值路径缺失'
                Severity = $sev; SizeMB = 0
            }
        }
    }
    return $null
}

function Get-CnVendorRuleTargetText {
    # 单条规则目标的可读描述（试跑逐条反馈用）
    param($Rule)
    if ($null -eq $Rule) { return '' }
    $kind = [string]$Rule.type
    $hive = [string]$Rule.hive
    $path = [string]$Rule.path
    $name = [string]$Rule.name
    switch ($kind) {
        'registryKey' { if ($hive -and $path) { return ($hive + '\' + $path) } return ($hive + $path) }
        'fileAssoc' { if ($hive -and $path) { return ($hive + '\' + $path) } return ($hive + $path) }
        'shellExt' { if ($hive -and $path) { return ($hive + '\' + $path) } return ($hive + $path) }
        'envVar' { if ($hive -and $name) { return ($hive + ' :: ' + $name) } return $name }
        'task' {
            $tp = if ($path) { $path } else { '\' }
            if (-not $tp.StartsWith('\')) { $tp = '\' + $tp }
            if (-not $tp.EndsWith('\')) { $tp = $tp + '\' }
            return ($tp + $name)
        }
        'service' { return $name }
        'protocol' { return $name }
        'firewallRule' { return $name }
    }
    if ($path) { return $path }
    return $name
}

function Invoke-CnVendorRuleTest {
    # 规则试跑（只读）：不写 findings、不改系统；返回在场判定 + 逐条规则命中/未命中结果 + 命中项
    param($Vendor, [string]$Label = '')
    if ($null -eq $Vendor) { return $null }
    if (-not $Label) { $Label = if ($Vendor.display) { [string]$Vendor.display } else { [string]$Vendor.vendor } }
    $present = Test-CnVendorPresent -Vendor $Vendor
    $hits = [System.Collections.Generic.List[object]]::new()
    $results = [System.Collections.Generic.List[object]]::new()
    $idx = 0
    foreach ($r in @($Vendor.rules)) {
        if ($null -eq $r) { continue }
        $idx++
        $hit = $null
        try { $hit = Get-CnVendorRuleHit -Rule $r -Label $Label } catch { $hit = $null }
        $isHit = ($null -ne $hit)
        $sev = if ($r.severity) { [string]$r.severity } else { 'Medium' }
        $rr = [pscustomobject]@{
            Index = $idx
            Type = [string]$r.type
            Target = (Get-CnVendorRuleTargetText -Rule $r)
            Severity = $sev
            Hit = $isHit
            HitName = ''
            HitTarget = ''
            SizeMB = 0.0
        }
        if ($isHit) {
            $rr.HitName = [string]$hit.Name
            $rr.HitTarget = [string]$hit.Target
            $rr.SizeMB = [double]$hit.SizeMB
            if (-not $present) {
                [void]$hits.Add([pscustomobject]@{
                    Type = [string]$r.type
                    Name = [string]$hit.Name
                    Target = [string]$hit.Target
                    Severity = [string]$hit.Severity
                    RemoveKind = [string]$hit.RemoveKind
                    SizeMB = [double]$hit.SizeMB
                    Detail = [string]$hit.Detail
                })
            }
        }
        [void]$results.Add($rr)
    }
    return [pscustomobject]@{ Vendor = [string]$Vendor.vendor; Label = $Label; Present = $present; Hits = $hits.ToArray(); RuleResults = $results.ToArray(); RuleCount = $idx }
}

# ════════════════════════ [E8] 规则自检（-Action rules，只读） ════════════════════════
function Get-CnVendorRulesCheck {
    param([string]$File = '', [switch]$IncludeHits)
    $cfg = Get-CnVendorRulesConfig -File $File
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($v in @($cfg.Vendors)) {
        if ($null -eq $v) { continue }
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        $rulesN = 0; $hitsN = 0; $present = $false
        if ($IncludeHits) {
            $r = Invoke-CnVendorRuleTest -Vendor $v -Label $label
            if ($null -eq $r) { continue }
            $rulesN = @($r.RuleResults).Count
            $hitsN = @($r.Hits).Count
            $present = [bool]$r.Present
        } else {
            $rulesN = @($v.rules).Count
            $present = Test-CnVendorPresent -Vendor $v
        }
        [void]$rows.Add([pscustomobject]@{
            Vendor  = [string]$v.vendor
            Display = $label
            Present = $present
            Rules   = $rulesN
            Hits    = $hitsN
            Disabled = ([bool]$v.disabled)
        })
    }
    return [pscustomobject]@{
        Mode         = [string]$cfg.Mode
        Schema       = [int]$cfg.Schema
        Invalid      = [bool]$cfg.Invalid
        Total        = $rows.Count
        PresentCount = @($rows | Where-Object { $_.Present }).Count
        HitTotal     = @($rows | Measure-Object Hits -Sum).Sum
        Rows         = $rows.ToArray()
    }
}

function Show-CnVendorRulesCheck {
    param($Result, [switch]$OnlyHits)
    if ($null -eq $Result) { return }
    Write-Host ('厂商规则自检：共 {0} 家，仍安装 {1} 家，可清理命中 {2} 条（模式 {3}）。' -f [int]$Result.Total, [int]$Result.PresentCount, [int]$Result.HitTotal, [string]$Result.Mode) -ForegroundColor Cyan
    if ([bool]$Result.Invalid) { Write-Host '注意：外部规则文件解析失败，已回退内置规则。' -ForegroundColor Yellow }
    $lines = @($Result.Rows | Where-Object { (-not $OnlyHits) -or ($_.Hits -gt 0) })
    foreach ($r in $lines) {
        $state = if ($r.Present) { '仍安装' } else { '未安装' }
        $color = if ($r.Hits -gt 0) { 'Yellow' } elseif ($r.Present) { 'DarkGray' } else { 'Gray' }
        Write-Host ('  {0,-22} {1,-10} 规则 {2,2}  命中 {3,2}  {4}' -f $r.Display, $state, [int]$r.Rules, [int]$r.Hits, $r.Vendor) -ForegroundColor $color
    }
    Write-Host '只读自检：不写扫描历史、不删除任何项目。' -ForegroundColor DarkGray
}

function Invoke-FlowVendorRules {
    param($L)
    $res = Get-CnVendorRulesCheck -IncludeHits
    Show-CnVendorRulesCheck -Result $res -OnlyHits
    return $res
}
