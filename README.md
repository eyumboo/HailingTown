# 海铃镇 · Demo V0.1

首个里程碑是任选 A1 或 C2，从同一座广场出发，在海铃镇自由行走。正式游戏名未定。

**本次更新 0.1.1**　直接移动的速度为每秒 168 个地图像素。擦过灯座时沿边绕开，正面顶住灯座仍会停下。Z 切换远近。M 地图只提供地点和位置参考。

**本机试玩**　[Windows x64 程序](build/Hailing/Hailing.exe) · [含说明的完整压缩包](build/Hailing-v0.1-P1-Windows.zip) · [按键和路线](PLAY.md)

## 工程

- 用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/) 打开 [game/project.godot](game/project.godot)。本机已准备便携编辑器与 Windows x64 导出模板，位于 `.tools/godot/`。源代码、编辑器和游戏均可离线使用。
- [入口](game/main.tscn) 将[选角与探索界面](game/ui/outing.gd)、[移动模块](game/core/explorer.gd)和[海铃镇](game/world/town.gd)连接起来。地图底图为 1536×1024，通行区域以像素坐标多边形描述。本阶段使用一张连续场景，未实现建筑室内、完整图块编辑或跨场景切换。
- [地图底图来源与提示词](协作/海铃镇底图.md) · [角色点阵源稿](tools/art/walk.py)。角色采用四向逐帧动画，按行走距离换帧。选角图使用既有立绘试稿。中文环境优先使用系统微软雅黑。
- [战斗逻辑](game/battle/battle.gd)独立自测，发布预设将其排除。剧情、初始精灵、正式养成、存档和声音均未接入本阶段。

## 复测和打包

在项目根目录打开 PowerShell 7。先执行第一条可只做测试，第二条会完整复测并重新生成试玩包。

```powershell
& .\tools\demo.ps1 -TestOnly
& .\tools\demo.ps1
```

换机器时可以追加 `-Godot '安装目录\Godot_v4.5.1-stable_win64_console.exe'` 指定同版控制台程序。导出需要对应的 Windows 模板。每轮测试和构建日志写入 `build/`。引擎、缓存、发行包和私人参考不纳入源码。

## P1 交付检查

| 范围 | 结果 |
| --- | --- |
| [行走与碰撞](tests/movement/test_movement.gd) | 77 项检查通过，含单一速度、斜向等速、窄墙阻挡、滑动、换角、四向帧与镜头边界 |
| [路灯擦边](tests/movement/test_lamps.gd) | 两名主角共 26 条测试轨迹，无停步。广场从 (544,457) 持续向左、每秒 60 个物理步，原跑速下的 24 步中零位移从 14 次降至 0 次。另测正面阻挡和离开灯座 |
| [地图连通](tests/world/test_town.gd) | 285,375 个可站立整数坐标与起点连通。23 处路径、24 处阻挡检查通过。两名主角各自走通 7 条路线 |
| [交互复测](tests/playtest.gd) | Windows 导出程序无窗口测试通过 484 项检查，含选角、键盘移动、缩放、禁用输入、地图、重新选角与路灯遮挡 |
| [战斗原型](tests/battle/run.gd) | 50 项逻辑检查通过。仅用抽象数据 |

Windows 实机以屏幕外窗口运行默认入口和测试脚本，分别正常退出。另查阅[选角](build/01-selection.png)、[广场](build/03-wide-c2.png)、[凉亭](build/09-terrace.png)、[路灯](build/09-lamp.png)、[栈桥](build/09-turn.png)和[沙滩](build/07-point-6.png)等实际渲染结果。按键由程序模拟，手感留给首轮试玩评估。

Godot 引擎许可与第三方声明随包附带，源文件见 [LICENSE.txt](third_party/godot/LICENSE.txt) 和 [COPYRIGHT.txt](third_party/godot/COPYRIGHT.txt)。
