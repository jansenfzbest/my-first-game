# My First Game v0.1.1

这是一个使用 **Godot 4.8 和 GDScript** 制作的 2D 俯视角生存射击小原型。玩家在场地中移动、瞄准并射击追击自己的敌人，在生命值归零前尽可能获得更高分数。

当前版本使用程序化矢量美术呈现糖果色外星玩具战场、可爱玩家和独眼尖角怪物，仍使用默认 Godot 图标和已确认 CC0 许可的音频素材，不含正式外部美术资源。

## 运行 Windows 版本

1. 解压 `my-first-game-v0.1.1-windows-x86_64.zip`。
2. 保持以下两个文件位于同一个目录：
   - `my-first-game.exe`
   - `my-first-game.pck`
3. 双击 `my-first-game.exe` 启动游戏。

仓库内当前开发构建位于 `build/windows/`，同样需要保持 `my-first-game.exe` 与 `my-first-game.pck` 同目录。PCK 是游戏资源包，缺少它时程序无法正常运行。

## 操作方式

| 操作 | 输入 |
| --- | --- |
| 移动 | `W`、`A`、`S`、`D` 或方向键 |
| 瞄准 | 鼠标指针方向 |
| 射击 | 鼠标左键，按住可连续射击 |
| 暂停/继续 | 正常游玩时按 `Esc` |
| 失败后重开 | 失败界面按 `Enter` |

标题、暂停、设置和升级选项均通过鼠标点击按钮操作。

## 当前功能

- 标题界面：开始游戏、设置和退出。
- 基础战斗：移动、鼠标瞄准、连续射击、敌人从视口边缘生成并追击玩家。
- 敌对交互：子弹命中敌人后双方销毁、击败得分并继续补充敌人。
- 玩家状态：初始生命值 3，接触敌人扣 1 点生命并获得 1 秒无敌时间。
- 失败与重开：生命归零后停止战斗，显示最终得分和最高分，按 `Enter` 开始新一局。
- 基础反馈：受伤与无敌状态闪烁、命中/击败临时效果、轻微屏幕震动、音效和循环背景音乐。
- 程序化视觉：青绿色可爱玩家、紫红色独眼尖角怪物、鲜艳的糖果色外星玩具战场、带深色描边与高亮核心的子弹，以及提高失败结算可读性的深色背板。
- 三选一升级：每累计击败 3 个敌人触发一次，可选择快速射击、灵活移动或高速弹丸；每项均有次数上限。
- 暂停菜单：继续游戏、重新开始、设置、返回标题和退出。
- 设置：Master、Music、SFX 独立音量，静音和全屏开关。
- 本地持久化：设置保存到 `user://settings.cfg`，历史最高分保存到 `user://progress.cfg`。
- 简体中文界面，并使用系统字体回退显示中文。

在 Windows 中，用户数据通常位于：

`%APPDATA%\Godot\app_userdata\my-first-game\`

## 开发与运行

- 引擎版本：Godot 4.8 stable
- 语言：GDScript
- 渲染方式：GL Compatibility
- 主场景：`res://scenes/main.tscn`
- 导出预设：`Windows Desktop`，目标架构 `x86_64`，Release

在 Godot 4.8 编辑器中导入项目根目录的 `project.godot`，然后按 `F5` 运行。

如果 `godot` 未加入 `PATH`，且通过 WinGet 安装了 Godot，可在 PowerShell 中使用安装目录内的命令入口：

```powershell
$godotCmd = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\godot.cmd'
& $godotCmd --path .
```

重新导出 Windows Release：

```powershell
& $godotCmd --headless --path . --export-release "Windows Desktop" "build\windows\my-first-game.exe"
```

自动回归测试位于 `tests/test_*.gd`，当前验证结果和待人工确认事项见 `RELEASE_CHECKLIST.md`。

## 已知限制

- 当前版本使用程序化矢量占位美术和默认 Godot 图标，没有正式外部美术资源或角色配音。
- Windows 构建未进行代码签名，Windows 可能显示 SmartScreen 或未知发布者提示。
- 仅包含一种敌人、一种基础射击和三种基础升级。
- 当前没有通关胜利条件、存活时间显示、随存活时间增强的难度或分数排行。
- 不包含键位重绑定、语言/分辨率列表、云存档、账号、成就、联机或手柄适配。
- 当前发布包仅面向 Windows x86_64，其他平台尚未打包。
- 设置与最高分只保存在本机用户数据目录，不会自动跨设备同步。

## 音频许可

发布包附带 `THIRD_PARTY_NOTICES.md`，其内容来自项目现有的 `assets/audio/LICENSES.md`，记录全部背景音乐与音效的作者、来源、CC0 1.0 Universal 许可和文件校验值。CC0 不强制署名，但发布包保留完整来源记录。
### 平台信息

- 版本：`v0.1.1`
- 平台：Windows x86_64
- 类型：Release
- 音效与音乐许可：CC0 1.0 Universal，详见发布包内 `THIRD_PARTY_NOTICES.md`

### 已知限制

- 使用程序化矢量美术和默认 Godot 图标，未制作正式外部美术资源。
- 未进行代码签名；Windows 可能显示未知发布者或 SmartScreen 提示。
- 当前仍只有一种敌人、一种基础射击和三种基础升级。
- 当前分发仅覆盖 Windows x86_64；其他平台、云存档、成就、联机、手柄和键位重绑定未实现。
