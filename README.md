# 海铃镇 · 灯塔寄居蟹

**Demo V0.1 · 0.1.5**　去滨海草原捕获并培养伙伴，在防波堤挑战水属性首领灯塔寄居蟹。也可直接在选角页进入 50 格精灵验收厅。

[Windows x64 程序](build/Hailing-v0.1.5/Hailing.exe) · [完整压缩包](build/Hailing-v0.1.5-Windows.zip) · [按键和路线](PLAY.md) · [21 秒实机预览](build/Hailing-v0.1.5-preview.mp4)

- **V** 进入[精灵验收厅](协作/精灵验收册.md)，0 / 1 / 2 标记待验收、通过、待改，T 试战，4 发动专属招式，5 回到原格。50 只为独立样本，不占冒险队伍位置。
- **G** 往返滨海草原与海铃镇，回镇恢复 HP。**M** 查看栖息地，**C** 捕获，**F** 逃跑。**B** 进入独立练习赛。
- **P** 查看队伍，Enter 设首发。携带上限六只，队伍满时新伙伴入库。队伍页按 Tab 管理仓库。选中队员按 **I** 进入培养页，Enter 加点，R 免费洗点，Tab 切换四个主动技能槽的配置。
- **J** 进入防波堤，P 调整部署，Enter 开战。Q、W、E 切换攻击本体、巨钳、灯塔。首胜可获纪念品「引潮灯芯」。
- 单档保存主角、地图、队伍、仓库、培养和首胜进度。战中退出从开战前继续。P3 原档升级时单独留存，展厅标记单存。路径见[操作说明](PLAY.md)。

## 工程

- 用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/) 打开 [game/project.godot](game/project.godot)。本机已准备便携编辑器与 Windows x64 导出模板，位于 `.tools/godot/`。源代码、编辑器和游戏均可离线使用。
- [入口](game/main.tscn) 将[选角与探索界面](game/ui/outing.gd)、[移动模块](game/core/explorer.gd)、[海铃镇](game/world/town.gd)和[滨海草原](game/world/meadow.gd)连接起来。两张地图的底图均为 1536×1024，按角色脚下的像素坐标处理通行和接触。
- [地图底图来源与提示词](协作/海铃镇底图.md) · [角色点阵源稿](tools/art/walk.py)。角色采用四向逐帧动画，按行走距离换帧。选角图使用既有立绘试稿。中文环境优先使用系统微软雅黑。
- [行动条](game/battle/battle.gd)推进双方速度和 EP。[单局规则](game/battle/duel.gd)负责出招、换人、电脑决策与结果。[流程控制](game/battle/runner.gd)在玩家选择、动画或暂停时停止战斗计时。
- [战斗界面](game/ui/duel_view.gd)显示出战队员状态、技能消耗和预计伤害。[场景](game/ui/duel_field.gd)按命中时间展示受击与倒下，再切换贴图。[特效](game/battle/fx.gd)由当前进度驱动。见[对战接口](协作/对战接口.md)、[美术与生成提示词](协作/对战美术.md)。
- [物种数据](game/battle/species.gd)和[精灵图集](game/art/duel/coast.png)由地图、队伍和战斗共用。[队伍界面](game/ui/party_view.gd)提供首发、存取和满队交换。[旅行进度](game/core/journey.gd)负责持久化和备份恢复。见[滨海草原与美术记录](协作/滨海草原.md)。
- 炭团獾和浪花獭为试玩借用队员。正式初始精灵、暗雷、剧情、进化、装备、接力与音频均未接入。
- [成长规则](game/battle/growth.gd)派生六维与招式消耗，[培养面板](game/ui/growth_view.gd)支持队伍和仓库。[首领](game/battle/boss.gd)的部位、蓄力和阶段分开管理。见[首领美术](协作/首领美术.md)。
- [展厅](game/ui/gallery.gd)按编号展示[样本数据](game/battle/showcase.gd)与[图集](game/art/duel/cases.gd)。试战以独立副本计算招式并返回选中的格子。

## 复测和打包

在项目根目录打开 PowerShell 7。先执行第一条可只做测试，第二条会完整复测并重新生成试玩包。

```powershell
& .\tools\demo.ps1 -TestOnly
& .\tools\demo.ps1
```

换机器时可以追加 `-Godot '安装目录\Godot_v4.5.1-stable_win64_console.exe'` 指定同版控制台程序。导出需要对应的 Windows 模板。每轮测试和构建日志写入 `build/`。引擎、缓存、发行包和私人参考不纳入源码。

## P4 交付检查

| 范围 | 复测结果 |
| --- | --- |
| [战场绘制](tests/p4_01.gd) | 234 帧，检查部位落点、十属性效果、50 只样本的朝向和显示范围 |
| [展厅](tests/p4_02.gd) | 1,759 项，含模拟数据、按键、鼠标、标记和 50 组文案排版 |
| [战斗](tests/p4_03.gd) | 337 项，覆盖预估伤害、主动轮换、部位、打断、再战和奖励 |
| [成长和存档](tests/p4_04.gd) | 134 项，覆盖等级、属性、技能、捕获、旧档和备份 |
| [真实界面与重启](tests/p4_journey.gd) | Windows 成品以两次独立进程运行，226 + 6 项检查通过。读入构造的第三阶段存档、验收 50 格、逐只出招、培养、败北重整、首胜，再次启动读取队伍、配招、奖励和验收记录。图形模式另通过 249 项，含 23 张截图 |

[首次挑战路线](tests/p4_trip.gd)另从无存档开始，按固定随机种子测试。自动操作跳过地图路程，在栖息地接触精灵，累计 10 次潮铃判定捕获盐穗牛与磁砂蚤。10 场野战训练后队伍为 7、5、5、5 级，战中破坏灯塔与巨钳后取胜。此为一条可达路线，难度以玩家体验为准。无声预览由 Windows 成品中选取的 1,281 帧组成，60 帧每秒，略去练级和部分交战过程。

[全图鉴](build/p4-gallery.png) · [展厅详情](build/p4-detail-38.png) · [培养](build/p4-growth.png) · [配招](build/p4-moves.png) · [备战](build/p4-brief.png) · [首领](build/p4-boss.png) · [狂潮](build/p4-enraged.png) · [首胜](build/p4-win.png)

## P3 回归及历史画面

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
