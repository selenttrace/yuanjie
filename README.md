# 守护大树

> 文明已经熄灭，世界只剩一棵还在呼吸的大树。你不是在拯救一个数值，而是在决定——人类是否还值得被这棵树记住。

一款基于 **HarmonyOS ArkTS / ArkUI** 开发的**交互式剧情探索与多分支决策系统**（期末大作业主题一），改编自漫画《原目》第 124—131 话「树神篇」。玩家扮演单主角**沈垣**，在文明存亡的抉择中走出一条属于自己的时间线。

---

## 一、功能特性

| 模块 | 说明 |
|---|---|
| 六幕主线 | 序章 + 5 幕，共 28 个剧情节点，多条真分支 |
| 多分支决策 | 饥荒（开仓 / 关仓）、矿脉（封矿 / 深挖）、树神防线（正面牵制 / 下树根）等 |
| 五维数值 | 文明根基、虚拟人口（公开）+ 人性、树神根系、自我认同（隐藏） |
| 多结局 | 四结局（守护者的异化 / 文明断代 / 最后的守护者 / 隐藏·人类值得被救赎）+ 最终抉择（砍倒神树 / 继续守护神树） |
| 8 回合战斗 | 树神防线回合制牵制战，牵制 BOSS / 加固树根 / 集中火力 / 救援伤员 |
| 三套装备 | 守护者（→天使，前期弱后期强）/ 神树共鸣 / 灰烬征服者，四部位 + 套装觉醒 |
| 命运轨迹 | 路线分支可视化，两条核心倾向（守护人类 / 守护神树） |
| 人物档案 | 老木匠 / 小女孩 / 年轻士兵的关系状态与关键事件 |
| 存档持久化 | Preferences 本地存档，退出重进可恢复，旧档缺字段自动兼容 |
| 横屏电影感 | 强制横屏 + 场景背景图 + 逐字显示 + 章节题记 + BGM/环境音 |

## 二、世界观与主题

开局一个声音在白色空间里发问：**「如果人类注定会重复自己的错误，你还认为他们值得被拯救吗？」**

你的初始回答，将决定后期获得的力量（套装路线），决定最终抉择的倾向（砍倒神树 / 继续守护神树），也决定这条时间线的真正结局。木头小鸟、木牌、粮仓钥匙、树根、名单五个意象贯穿全篇，让每个选择都有回响。

## 三、页面截图

> 截图存放于 `docs/screenshots/`，替换下方路径即可。

| 页面 | 截图 |
|---|---|
| 主菜单 | ![主菜单](docs/screenshots/home.png) |
| 剧情对话 | ![剧情](docs/screenshots/story.png) |
| 树神战斗 | ![战斗](docs/screenshots/battle.png) |
| 命运轨迹 | ![命运轨迹](docs/screenshots/fate.png) |
| 装备档案 | ![装备](docs/screenshots/armor.png) |
| 结局 | ![结局](docs/screenshots/ending.png) |

## 四、开发环境

| 项目 | 版本 |
|---|---|
| DevEco Studio | 5.x（含 hvigor / hdc / ohpm） |
| HarmonyOS SDK | API 26（模拟器 Pura 90 Pro） |
| 语言 | ArkTS（TypeScript 方言） |
| UI 框架 | ArkUI 声明式 |
| 数据持久化 | `@ohos.data.preferences` |
| 媒体播放 | `@ohos.multimedia.media`（AVPlayer） |
| bundleName | `com.yuanmu.shushen` |

## 五、运行方式

### 1. 编译（命令行）

在 PowerShell 中，先设置环境变量，再执行 hvigor 构建：

```powershell
$env:DEVECO_SDK_HOME="<DevEco Studio 安装目录>\sdk"
$env:NODE_HOME="<DevEco Studio 安装目录>\tools\node"
$env:JAVA_HOME="<DevEco Studio 安装目录>\jbr"
$env:PATH="$env:JAVA_HOME\bin;$env:PATH"

& "<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.bat" `
  --mode module -p product=default -p module=entry@default -p buildMode=debug `
  assembleHap --no-daemon
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`

也可以在 DevEco Studio 中直接点击 **Run**。

### 2. 部署到模拟器 / 真机

```powershell
$hdc = "<DevEco Studio 安装目录>\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc install -r "entry\build\default\outputs\default\entry-default-unsigned.hap"
& $hdc shell aa start -a EntryAbility -b com.yuanmu.shushen
```

### 3. 运行单元测试

```powershell
# 首次先安装测试依赖
& "<DevEco Studio 安装目录>\tools\ohpm\bin\ohpm.bat" install

& "<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.bat" `
  --mode module -p product=default -p module=entry@default -p buildMode=debug test --no-daemon
```

测试用例位于 `entry/src/test/GameEngine.test.ets`，覆盖正常 / 边界 / 异常三类，共 19 个用例，全部通过。

## 六、操作录屏

> 录屏文件存放于 `docs/video/`，替换下方链接即可。

- 完整通关流程（含多结局演示）：`docs/video/demo.mp4`

## 七、工程结构

```
entry/src/main/ets/
├── pages/Index.ets            # 主页面：流程控制与页面编排
├── entryability/EntryAbility.ets  # 入口：强制横屏 + 深色系统栏
├── model/
│   ├── StoryData.ets          # 28 个剧情节点数据 + 场景媒体映射
│   ├── GameTypes.ets          # Choice / StoryNode / GameState 等数据结构
│   ├── GameEngine.ets         # 数值结算 / 结局判定 / 存档恢复
│   ├── SaveManager.ets        # Preferences 存档
│   └── ArmorData.ets          # 三套装备数据
├── components/
│   ├── HomeView.ets           # 主菜单
│   ├── BattleView.ets         # 8 回合战斗
│   ├── FateMapView.ets        # 命运轨迹
│   ├── CharacterArchiveView.ets  # 人物档案
│   ├── ArmorView.ets          # 装备档案
│   └── ResourceBar.ets / CharacterStatusRow.ets
└── common/Theme.ets           # 暗黑奇幻配色常量

entry/src/main/resources/
├── base/media/                # 场景图 / 结局图 / 启动图标
└── rawfile/audio/             # BGM / 环境音

entry/src/test/                # 单元测试（Mock 打桩）
```

## 八、软件需求说明书

完整需求分析见 [《软件需求说明书》](docs/软件需求说明书.md)。
