# Release Checklist — v0.1.0

发布日期：2026-12-19
目标平台：Windows x86_64 Release

## 已通过自动验证

- [x] Godot 版本确认为 `4.8.stable.official.6b1d9928d`。
- [x] 使用 Godot 4.8 执行项目加载检查，退出码 `0`，日志无脚本或资源解析错误。
- [x] M1、M2、M3a、M3b、M3c、M4a、M4b、M4c、M5a、M5b、M5c、M5d-UI 共 12 项回归全部通过，退出码均为 `0`，输出均包含 `PASS`。
- [x] 中文界面回归检查覆盖标题、HUD、暂停、设置、升级和失败界面的全部可见文本。
- [x] 中文界面回归确认已有 `high_score=720` 读取/显示为 `最高分：720`，数值未被重置。
- [x] 主题字体字符覆盖检查通过，无方框、缺字或乱码；真实 Windows OpenGL 窗口渲染检查了六种界面。
- [x] Windows Desktop x86_64 Release 构建存在：`my-first-game.exe` 与 `my-first-game.pck`。
- [x] 导出版 `.exe` 已分别通过无界面 `--quit-after 10` 和隐藏窗口 `--quit-after 60` 冒烟，退出码均为 `0`，日志无 `SCRIPT ERROR`、`ERROR` 或泄漏。
- [x] 发布 ZIP 已解压到临时目录进行复核，解压后的 `my-first-game.exe` 与 `my-first-game.pck` 同目录。
- [x] 解压后的 `my-first-game.exe` 已分别通过无界面和隐藏窗口冒烟，退出码均为 `0`，日志无脚本错误或泄漏。
- [x] 发布 ZIP 条目已核对，不包含 `tests/`、`.godot/`、源码工程文件、临时文件或开发配置。
- [x] 发布包包含 `README.md`、`RELEASE_NOTES.md`、`THIRD_PARTY_NOTICES.md`、可执行文件和资源包。
- [x] `THIRD_PARTY_NOTICES.md` 来自现有 `assets/audio/LICENSES.md`，保留了真实作者、来源、CC0 许可与校验信息。
- [x] 最终 ZIP、EXE、PCK 的大小和 SHA-256 已记录在交付报告中。

## 待人工确认

- [ ] 在最终解压目录中双击 `my-first-game.exe`，确认 Windows 启动流程和可能出现的未知发布者/SmartScreen 提示。
- [ ] 实际点击标题界面的开始游戏、设置、退出，并确认鼠标焦点和点击反馈。
- [ ] 实际完成移动、瞄准、连续射击、受伤、击败敌人、升级选择、暂停、继续、重新开始和返回标题流程。
- [ ] 试听背景音乐与各音效，确认主观响度平衡、循环衔接和静音恢复。
- [ ] 在目标显示器与缩放比例下测试窗口、全屏切换、按钮可点击性和中文显示。
- [ ] 完整退出并重新启动游戏，确认本机设置和历史最高分保留。
- [ ] 进行较长一局试玩，确认三选一节奏、升级上限、敌人追击与整体难度手感。
- [ ] 若面向公开用户分发，另行决定是否购买/配置代码签名证书并进行安全扫描。
