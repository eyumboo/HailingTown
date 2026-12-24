# 海铃镇 · 滨海草原

**Demo V0.1 · 0.1.4**　任选 A1 或 C2，从海铃镇东街进入滨海草原，接触野生精灵即可开战。用潮铃捕获新伙伴，带上自己挑选的队员去挑战下一只。再次启动后选择「继续旅行」可回到上次的探索位置。

[Windows x64 程序](build/Hailing-v0.1.4/Hailing.exe) · [完整压缩包](build/Hailing-v0.1.4-Windows.zip) · [按键和路线](PLAY.md) · [17 秒实机预览](build/Hailing-v0.1.4-preview.mp4)

- **G** 往返草原与小镇，回镇恢复 HP。**M** 查看六种精灵的栖息地和收集标记。
- **C** 捕获，**F** 逃跑，**5** 选择换人。野战结束后保留各自 HP。**B** 进入独立的两人组练习赛。
- **P** 查看队伍，选中队员按 Enter 设为首发。随身最多六只，满队后新伙伴自动入库。队伍页按 Tab 管理仓库。
- 单存档自动保存主角、地图位置、镜头、队伍、仓库和野生精灵的重现时间。战斗中关闭会从开战前的地图继续。存档路径和备份见[操作说明](PLAY.md)。

## 工程

- 用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/) 打开 [game/project.godot](game/project.godot)。本机已准备便携编辑器与 Windows x64 导出模板，位于 `.tools/godot/`。源代码、编辑器和游戏均可离线使用。
- [入口](game/main.tscn) 将[选角与探索界面](game/ui/outing.gd)、[移动模块](game/core/explorer.gd)、[海铃镇](game/world/town.gd)和[滨海草原](game/world/meadow.gd)连接起来。两张地图的底图均为 1536×1024，按角色脚下的像素坐标处理通行和接触。
- [地图底图来源与提示词](协作/海铃镇底图.md) · [角色点阵源稿](tools/art/walk.py)。角色采用四向逐帧动画，按行走距离换帧。选角图使用既有立绘试稿。中文环境优先使用系统微软雅黑。
- [行动条](game/battle/battle.gd)推进双方速度和 EP。[单局规则](game/battle/duel.gd)负责出招、换人、电脑决策与结果。[流程控制](game/battle/runner.gd)在玩家选择、动画或暂停时停止战斗计时。
- [战斗界面](game/ui/duel_view.gd)显示出战队员状态、技能消耗和预计伤害。[场景](game/ui/duel_field.gd)按命中时间展示受击与倒下，再切换贴图。[特效](game/battle/fx.gd)由当前进度驱动。见[对战接口](协作/对战接口.md)、[美术与生成提示词](协作/对战美术.md)。
- [物种数据](game/battle/species.gd)和[精灵图集](game/art/duel/coast.png)由地图、队伍和战斗共用。[队伍界面](game/ui/party_view.gd)提供首发、存取和满队交换。[旅行进度](game/core/journey.gd)负责持久化和备份恢复。见[滨海草原与美术记录](协作/滨海草原.md)。
- 炭团獾和浪花獭为试玩借用队员。正式初始精灵、暗雷、剧情、升级养成与音频均未接入。

## 复测和打包

在项目根目录打开 PowerShell 7。先执行第一条可只做测试，第二条会完整复测并重新生成试玩包。

```powershell
& .\tools\demo.ps1 -TestOnly
& .\tools\demo.ps1
```

换机器时可以追加 `-Godot '安装目录\Godot_v4.5.1-stable_win64_console.exe'` 指定同版控制台程序。导出需要对应的 Windows 模板。每轮测试和构建日志写入 `build/`。引擎、缓存、发行包和私人参考不纳入源码。

## P3 交付检查

- [野外流程与存档](tests/prairie.gd)在 Windows 成品上用两个独立进程完成 90 + 7 项检查。覆盖两图通行、逃跑、捕获成败、六种精灵收集、换人、满队入库、全队倒下、重启与备份。使用独立测试存档。
- 图形模式另通过 110 项检查，含 13 张画面保存检查。可查看[草原](build/p3-arrival.png)、[栖息地](build/p3-map.png)、[捕获](build/p3-capture.png)、[队伍](build/p3-team.png)、[仓库](build/p3-storage.png)与[读档](build/p3-resume.png)。
- [预览脚本](tests/prairie_trip.gd)在成品中按每秒 60 帧推进 1,009 帧，录下从出镇到灯囊螺首次出战的过程。仅录制时选取一次成功的随机种子，实际试玩仍逐次判定。视频无声。

## P2 练习赛回归及历史画面

| 范围 | 结果 |
| --- | --- |
| [练习队员](tools/duel_art/check.gd) | 4 张贴图均通过取区、像素、缓存及透明边界检查 |
| [对战规则](tests/battle/duel_test.gd) | 988 项通过，复现强攻胜、防御败、普攻败、换人胜及重开 |
| [流程控制](tests/runner/run.gd) | 272 项通过，覆盖行动顺序、暂停、击倒、重复提交与重开 |
| [界面联测](tests/duel_playtest.gd) | 源码和 Windows 成品无窗口各通过 419 项检查。两位主角各完成一胜一负，试过鼠标与键盘操作、局中暂停和重开、胜负后再战、回镇与再次进场 |
| [连续出招](tests/duel_motion.gd) | 按每秒 60 帧推进 1,033 帧，检查三种属性、命中帧、场地边界、镜头归位与再战。使用成品逐帧录制无声预览，时长约 17 秒 |

在 Windows 成品的图形模式下，自动化输入复测通过 438 项，其中 19 项为画面保存检查。实机画面有[选招](build/duel-choice.png)、[能量不足](build/duel-low-ep.png)、[水系命中](build/duel-impact-水.png)、[胜利](build/duel-win.png)和[失败](build/duel-loss.png)。9 次行动获胜和 28 次行动落败是两条测试路线的结果，游戏平衡仍待试玩。

## P1 回归检查

| 范围 | 结果 |
| --- | --- |
| [行走与碰撞](tests/movement/test_movement.gd) | 77 项检查通过，含单一速度、斜向等速、窄墙阻挡、滑动、换角、四向帧与镜头边界 |
| [路灯擦边](tests/movement/test_lamps.gd) | 两名主角共 26 条测试轨迹，无停步。广场从 (544,457) 持续向左、每秒 60 个物理步，原跑速下的 24 步中零位移从 14 次降至 0 次。另测正面阻挡和离开灯座 |
| [地图连通](tests/world/test_town.gd) | 285,375 个可站立整数坐标与起点连通。23 处路径、24 处阻挡检查通过。两名主角各自走通 7 条路线 |
| [交互复测](tests/playtest.gd) | Windows 导出程序无窗口测试通过 484 项检查，含选角、键盘移动、缩放、禁用输入、地图、重新选角与路灯遮挡 |
| [战斗原型](tests/battle/run.gd) | 50 项逻辑检查通过。仅用抽象数据 |

Windows 实机以屏幕外窗口运行默认入口和测试脚本，分别正常退出。另查阅[选角](build/01-selection.png)、[广场](build/03-wide-c2.png)、[凉亭](build/09-terrace.png)、[路灯](build/09-lamp.png)、[栈桥](build/09-turn.png)和[沙滩](build/07-point-6.png)等实际渲染结果。按键由程序模拟，手感留给首轮试玩评估。

Godot 引擎许可与第三方声明随包附带，源文件见 [LICENSE.txt](third_party/godot/LICENSE.txt) 和 [COPYRIGHT.txt](third_party/godot/COPYRIGHT.txt)。
