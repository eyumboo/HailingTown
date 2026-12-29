# 海铃镇 · Hailing Town

**[下载 Windows 试玩版 · v0.2.18 · 675 MB](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/Hailing-v0.2.18-Windows.zip)**　[41 秒实机短片](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/Hailing-v0.2.18-preview.mp4)　[逐版更新与影像](CHANGELOG.md)　[操作指南](PLAY.md)

解压到单独的目录，双击 `Hailing.exe` 即可游玩。无需安装 Godot 或登录 GitHub。已有存档的玩家可在选角页按 **S** 查看三个存档槽。

## 琥珀沙海与精灵列传

海铃镇的船早就进了港，怎么还有一根缆绳在拼命往回拉？沿着这条线索追到退潮石滩，你会遇见第一位列传伙伴。另一条路从浮空群岛的回风祭坛出发，穿过过去和现世的八张地图，修复日晷，挑战能让时间倒流的噬时沙龙。

**三大世界 · 43 个地区 · 120 族精灵 · 344 个进化阶段**

| 荷心汀 · 偶遇珍稀伙伴 | 永恒沙漏神殿 · 击破沙漏阻止回溯 |
| --- | --- |
| ![荷心汀 · 偶遇珍稀伙伴](docs/screenshots/Hailing-v0.2.18-scene.png) | ![永恒沙漏神殿 · 击破沙漏阻止回溯](docs/screenshots/Hailing-v0.2.18-boss.png) |
| **精灵列传 · 归港的最后一锚** | **巨兽腹地 · 探索共生林** |
| ![列传中的十个故事](docs/screenshots/Hailing-v0.2.18-tales.png) | ![巨兽腹地实机](docs/screenshots/Hailing-v0.2.17-scene.png) |

[看 20 族新伙伴的 108 个外观](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/Hailing-v0.2.18-families.png) · [下载 119 张实机图](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/Hailing-v0.2.12-to-0.2.18-Screenshots.zip) · [全部预发布文件](https://github.com/eyumboo/HailingTown/releases/tag/v0.2.18) · [SHA-256 校验清单](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/SHA256SUMS.txt)

## 第一次试玩

| 想体验什么 | 从哪里开始 |
| --- | --- |
| 从海铃镇出发 | 选好主角按 **Enter**。按 **M** 看地图、**Q** 查委托、**F** 翻图鉴。 |
| 先看新精灵 | 选角页按 **R → Tab**，输入 101–120 对照普通和珍稀外观。按 **U** 进终极技试映厅。 |
| 直达沙海 | 出发后在室外按 **F2 → F9** 进入临时旅行。再按一次 **F2 → F9**，带六只 40 级伙伴挑战噬时沙龙。 |
| 找限定伙伴 | 室外按 **F6** 查看列传。按 **F2 → F6** 可临时体验全部篇章。 |
| 返回自己的旅程 | 退出战斗与面板，在室外按 **F2 → Backspace**。临时旅行的收集和首胜不会写进原档。 |

## 从源码运行

用 Godot 4.5.1 导入 [game/project.godot](game/project.godot)，等待首次资源导入完成后按 **F5**。Windows 下可在项目根目录用 PowerShell 7 执行回归测试，将 `-Godot` 指向本机的控制台程序。

```powershell
.\tools\demo.ps1 -TestOnly -Godot 'C:\Godot\Godot_v4.5.1-stable_win64_console.exe'
```

安装同版 Windows 导出模板后，去掉 `-TestOnly` 可生成试玩包。可查阅[战斗系统](game/battle)、[世界与场景](game/world)、[精灵素材索引](素材资源库/精灵.md)和[测试脚本](tests)。

[当前版本的导入、回归与存档迁移记录](docs/p26-verify.txt) · [历史版本说明](CHANGELOG.md)

<details>
<summary>展开本地构建与测试记录（build/ 链接仅在本机生成对应产物后可用）</summary>

**本地试玩 0.2.18 · 琥珀沙海与精灵列传**　[启动游戏](build/Hailing-v0.2.18/Hailing.exe) · [Windows 压缩包](build/Hailing-v0.2.18-Windows.zip) · [41 秒实机](build/Hailing-v0.2.18-preview.mp4) · [二十族画册](策划/沙海新族0218/预览.html) · [108 个外观](build/Hailing-v0.2.18-families.png) · [操作说明](PLAY.md) · [联测](docs/p26-verify.txt)

重启回风祭坛后再次调查祭坛，前往日耀金砂与青金石铺成的琥珀沙海。往返过去和现世，在八张地图修复五座日晷，挑战守着永恒沙漏的噬时沙龙。新增 14 个野外家族、6 个列传限定家族。图鉴共 120 族、344 个阶段。

室外按 **F6** 读精灵列传，三界各有两位限定伙伴。想先试玩时按 **F2 → F6**，或 **F2 → F9** 去沙海，再按一次直达神殿。退出面板后 **F2 → Backspace** 回原档。选角页按 **R → Tab** 输入 101–120 看伙伴的普通和珍稀形态。

**0.2.17 · 巨兽腹地**　[启动游戏](build/Hailing-v0.2.17/Hailing.exe) · [Windows 压缩包](build/Hailing-v0.2.17-Windows.zip) · [30 秒实机](build/Hailing-v0.2.17-preview.mp4) · [72 个外观](build/Hailing-v0.2.17-families.png) · [十二族图册](策划/腹地新族0217/预览.html) · [操作说明](PLAY.md) · [联测](docs/p25-verify.txt)

重启回风祭坛后，在珊瑚墓园的干礁听鲸歌，穿过侧鳃浅滩和萤菌共生林，在蜜脉巢室挑战悬蜜双生兰。潮汐遗湾与浮空群岛各增加六个可捕获家族。图鉴共 100 族、290 个进化阶段，每个阶段都有普通和珍稀外观。

在室外按 **F2 → F7** 临时体验副本和十二族。按 **Esc** 退回珊瑚墓园，再按 **F2 → Backspace** 恢复正式旅行。选角页 **R → Tab** 输入 89–100 看新伙伴。

**0.2.16 · 重逢的航线**　[Windows 程序](build/Hailing-v0.2.16/Hailing.exe) · [压缩包](build/Hailing-v0.2.16-Windows.zip) · [33 秒实机](build/Hailing-v0.2.16-preview.mp4) · [两段支线短片](build/Hailing-v0.2.16-stories.mp4) · [九帧预览](build/Hailing-v0.2.16-scenes.png) · [操作说明](PLAY.md) · [联测](docs/p24-verify.txt)

首胜和支线进度会改变八处地图。八条支线共 25 个节点，三处可步行的室内各有一种机关。原有 20 处伙伴能力点补上动作，新增五个双属性装置、六个家族专属装置。通关后在航线大师赛挑战五类规则和十套阵容。沿用两个世界、88 族、40 级与 V16 的三个存档槽。

从地图按 **F1** 开旅行簿，**3** 看重逢与建筑，**4** 看协作，**5** 看探索和快旅，**6** 回看，**7** 进大师赛。室外按 **F2 → F1** 开临时旅行，回地图按 **F2 → Backspace** 还原。

**0.2.15 · 风带来的故事 · 全篇**　[Windows 程序](build/Hailing-v0.2.15-Story/Hailing.exe) · [压缩包](build/Hailing-v0.2.15-Story-Windows.zip) · [九段新片](build/Hailing-v0.2.15-Story-new.mp4) · [十二段连播](build/Hailing-v0.2.15-Story-full.mp4) · [沿途演出](build/Hailing-v0.2.15-Story-road.mp4) · [操作说明](PLAY.md) · [联测](docs/p23-verify.txt)

选角页按 **T** 进剧情试映，**N** 看新增九段，**P** 连播全篇，**Q / E** 翻页，**1–3** 播放本页短片，**Tab** 切换主角。主线七章，两位主角共用剧情。24 张地图首次到访时有六秒演出，**F8** 在当地重看，**V** 复听当地对白。36 族特色生态、22 张地图共 60 处固定互动与原有三个存档槽继续沿用。

**上一版 0.2.14 · 星界彼端**　[Windows 程序](build/Hailing-v0.2.14/Hailing.exe) · [压缩包](build/Hailing-v0.2.14-Windows.zip) · [操作说明](PLAY.md) · [35 秒实机](build/Hailing-v0.2.14-preview.mp4) · [造型对照](策划/浮空群岛0214/选稿.html) · [20 族图册](策划/浮空新族0214/预览.html)

浮空群岛开放八区、两城、四座风标、巡风使、空行赛和神殿。八区采用[霞光古树与东方云阁](策划/浮空群岛0214/场景B.png)的风格。苍穹神殿的吞日神鸟可以分别瞄准白昼翼和黑夜翼。20 个新家族各有三阶段、普通与珍稀两种外观，合计 88 族、254 阶段。上限 40 级，三段家族 10、20 级进化，两段家族 10 级进化。旧档已进化的伙伴保留原形态。

- **先体验**　走动时按 **F2 → F4** 带六名 36 级伙伴到星落平台，再按一次直达神殿。**F2 → Backspace** 还原正式旅行。选角页按 **R → Tab** 输入 **69–88**。
- **接着玩**　击败普通千腕灯母，在潮汐神殿北侧定位星界门，室外按 **F4 → 1 → Enter** 出发。已定位的旧档可直接前往。选角页按 **S** 管理 3 个槽位，旅途中按 **F5** 手动备份。
- [星界航图](build/Hailing-v0.2.14-chart.png) · [风向仪](build/Hailing-v0.2.14-calibrate.png) · [普通野战](build/Hailing-v0.2.14-wild-known.png) · [图鉴](build/Hailing-v0.2.14-collection.png) · [神鸟战](build/Hailing-v0.2.14-boss_choice.png) · [试玩验证](docs/p21-verify.txt)

**往期本地试玩 0.2.13 · 潮汐遗湾**　[Windows 程序](build/Hailing-v0.2.13/Hailing.exe) · [完整压缩包](build/Hailing-v0.2.13-Windows.zip) · [28 秒实机](build/Hailing-v0.2.13-preview.mp4) · [十族图册](策划/潮汐新族0213/预览.html) · [操作说明](PLAY.md) · [验证记录](docs/p20-verify.txt)

击败普通磁轨天牛后，室外按 **K → 1 → Enter** 去贝灯港。七个区域会随潮位开合，调潮闸可手动切换。集齐四枚潮印和门钥，挑战千腕灯母，定位星界门。0.2.13 仅记录坐标。新增十族，每族三个阶段和两套外观，共 68 族、194 个阶段。按 **P → Y** 查看个体来历，仓库可按形态筛选和搜索。V15 首次保存前保留 V14 原件。

想直达新内容，进入旅行后按 **F2 → 0** 测试贝灯港，再按一次 **F2 → 0** 直达神殿。**F2 → Backspace** 恢复正式档。选角页 **R → Tab** 可直接输入 **59–68** 对照新伙伴。

**往期本地试玩 0.2.12 · 珍稀精灵与野外寻踪**　[Windows 程序](build/Hailing-v0.2.12/Hailing.exe) · [压缩包](build/Hailing-v0.2.12-Windows.zip) · [实机短片](build/Hailing-v0.2.12-preview.mp4) · [玩法说明](PLAY.md) · [验证记录](docs/p19-verify.txt)

58 族 164 个珍稀阶段接入正式冒险。自然遭遇基础概率统一为 1%。在探索中按 **R** 或从普通图鉴按 **H** 登记寻踪，按 **J** 找生态异动，按 **C** 查看珍稀收藏。击败后个体消失，普通伙伴不能转换。存档升级为 V14，保留 V13 原件。

| 锈潮群山 · 废弃货运站 | 折锋竹螳迎战磁轨天牛 |
| --- | --- |
| ![车站广场与调查线索](docs/screenshots/rust-yard.png) | ![选择首领部位与预判出手顺序](docs/screenshots/rust-battle-boss.png) |
| **深海远征 · 选择潜航路线** | **珍稀形态 · 黑曜熔核进化链** |
| ![在六段远征中选择下一站](docs/screenshots/dive-route.png) | ![炭团獾、炭炉獾和炉脊巨獾的普通与珍稀形态](docs/screenshots/rare-compare.png) |

## 星界彼端复测

- [实际按键和跨界结算](tests/p21_trip.gd)从独立进度测试首领门锁、委托、首胜、再战与回城。苍穹神殿首次进入需在王城开启风门。另有[滑翔和碰撞](tests/p21_02.gd)、[普通野战自动与接管](tests/p21_00.gd)、[旧世界挑战](tests/p21_sync.gd)。
- [V15 跨版本验证](tests/p21_04_migrate.gd)使用 0.2.13 和本版成品分别写入、升级、重启读取。存档槽、备份及恢复详见[操作说明](PLAY.md)。[本次验证](docs/p21-verify.txt)列出测试覆盖和临时素材范围。

## 潮汐遗湾复测

- [旅行与存档](tests/p20_00.gd)、[地图与潮位](tests/p20_02.gd)、[首领战](tests/p20_03.gd)、[战斗界面](tests/p20_03_ui.gd)、[仓库](tests/p20_04.gd)及[主线流程](tests/p20_trip.gd)纳入源码和 Windows 成品回归。流程测试设置队伍和部分站位，操作调潮、潮印、水门、战斗、领奖及再战。带 `-- --shots` 可留图。
- [V14 迁移](tests/p20_migrate.gd)使用 0.2.12 成品写入独立样本，再分两次启动 0.2.13 检查升级与重读。[录制脚本](tests/p20_preview.gd)使用独立的临时旅行。[实测范围和校验值](docs/p20-verify.txt)。

## 珍稀玩法复测

- [规则与存档](tests/p19_00.gd)检查基础判定、寻踪阶梯、换族、异动、捕获、进化、入仓、奖励去重与损坏档恢复。[跨进程迁移](tests/p19_migrate.gd)在隔离目录用 0.2.11 写样本，再用 0.2.13 升级及重读，保留旧档原件。
- [实机输入](tests/p19_trip.gd)从研究所登记到草原捕获和首发跟随。传入 `-- --shots` 输出核对画面，再加 `--film` 录制 30 帧无声短片的源帧。演示使用指定异动、可复现的投铃随机种子和队伍进化预览。
- [全族验收](tests/p19_all.gd)在控制台临时旅行内逐族触发事件，移动到测试接触点，静观或交互后开战。首发预先升级，投铃使用固定种子。本项验证流程与标记，实际概率由独立的自然遭遇抽样检查。

## 海铃镇 · 珍稀形态展览馆

**Demo 0.2.11**　[Windows x64 程序](build/Hailing-v0.2.11/Hailing.exe) · [完整压缩包](build/Hailing-v0.2.11-Windows.zip) · [实机短片](build/Hailing-v0.2.11-preview.mp4) · [58 族放映室](build/Hailing-v0.2.11-review.html) · [离线图册](策划/珍稀形态量产0211/预览.html) · [操作](PLAY.md)

[放映室](build/Hailing-v0.2.11-review.html)与[影片](build/Hailing-v0.2.11-reel.mp4)放在同一目录。每族 5 秒，进化对照 1 秒、专属技 1.4 秒、终极技 2.6 秒。可点选、按招式搜索与单族循环。录像为 30 帧无声实机，使用[展览馆录制脚本](tools/rare_reel.gd)。

选角页按 **R** 或旅行中 **F2 → 8** 进馆。**Tab** 输入 01–58，**Q / E** 换家族，左右切阶段，**Enter** 放大，**V** 看六种动作与技能和地图比例，**M** 写阶段意见，**C** 复制汇总。独立验收簿 `user://rare_review_0211.cfg` 不参与 V13 旅行存档。获取、转换及正式投放待定。

- 58 族共 164 个阶段，五个终形直接使用 [01A、02A、03B、04B、05B](策划/珍稀形态量产0211/首批五族.png)。[本体索引](game/art/rare/catalog.gd)按家族和阶段取图，[技能试映](game/art/rare/performance.gd)共用原招名和定位，[地图试映](game/world/rare_walk.gd)使用真实场景和人物比例。制作分配为 30 族基础适配、20 族特效定制和 8 族独立演出。游戏不按制作投入划分稀有度。
- 运行 `python -X utf8 tools/rare_atlas.py --emit` 可由[美术原件](策划/珍稀形态量产0211/制作说明.md)与手工镜头表重建网页索引、Godot 取图数据和原件副本。依赖 Pillow 和 NumPy，仅读取像素，不改图。运行 `./tools/demo.ps1` 导入、回归和导出。用 Godot 4.5.1 的 `--headless --path game --script ../tests/p18_03.gd -- --audit` 另查六种动作的逐阶段关键帧。
- [总控联测](tests/p18_00.gd)覆盖全部映射、两个入口与旅行档隔离。[地图](tests/p18_02.gd)、[技能](tests/p18_03.gd)、[展馆](tests/p18_04.gd)、[跨进程验收簿](tests/p18_04_trip.gd)可单独运行。测试隔离应用数据目录。

[本次验证记录与文件校验值](build/p18-verify.txt)包含源码 126 组、Windows 成品 122 组、14,760 个动作关键帧的扩展检查，以及压缩包解压后的复测。图形模式直接用 `--quit-after` 中断会出现海浪和小镇音频释放警告，选角页同样可复现。以 [p15_boot.gd](tests/p15_boot.gd) 走展馆关窗与菜单退出，两种路径均正常结束。放映室和图册已核对首尾编号，网页标记与游戏验收簿独立。

**Demo 0.2.10**　[Windows x64 程序](build/Hailing-v0.2.10/Hailing.exe) · [完整压缩包](build/Hailing-v0.2.10-Windows.zip) · [35 秒实机](build/Hailing-v0.2.10-preview.mp4) · [58 招放映室](build/Hailing-v0.2.10-review.html) · [操作说明](PLAY.md) · [总控交接](协作/00-总控.md)

## 找到第七节车厢

普通轰雷巨鹿首胜后，在雾礁岛车站按 **B** 登车，或在室外按 **M → B → 1 → Enter** 进入废弃货运站。已有首胜的存档可以直接出发。想立即试玩可在走动时按 **F2 → 7**，选起点、任意一站或「满级队挑战天牛」。回到走动状态后按 **F2 → Backspace** 返回正式旅行。

| 目标 | 玩法 |
| --- | --- |
| [追查空车](build/rust-yard.png) | 先问站长、查货单。沿锈轨峡谷、赤铜矿场、沉船坞、地下维修区抵达海底轨道机库。风鸣栈桥和霜晶洞窟藏在两条支路上。 |
| [开动矿车](build/rust-driving.png) | 看货单提示，上下预选轨道，左右调整速度。升降台用 **E** 制动。道岔、绞盘、冰镜、配电盘可按 **H** 看提示。 |
| [调查八站](build/rust-region.png) | **B** 看地图，**Q** 看[四条委托](build/rust-journal.png)，**C / F / E** 分别查宝箱、足迹和属性互动。 |
| [挑战磁轨天牛](build/rust-battle-boss.png) | 在维修区断电可削弱装甲。**Q** 选本体，**W / E** 选两角，见蓄力可破角打断。普通首胜后开放过载挑战。 |
| [同行伙伴帮忙](build/rust-power-map.png) | 十种属性各两处互动。老图十处，群山十处。**P → H → U** 查队伍覆盖。匹配属性即可互动，不花 EP、不占招式位，奖励一次。 |

## 试映与实战

选角页按 **U**，或走动时按 **F2 → 5** 进入[试映厅](build/rust-browse.png)。**↑ / ↓** 按属性筛选，**Q / E** 翻页，**1–5** 单播，**空格** 连播本页，**V** 播放全部筛选结果。**T** 亲自试战，**U** 释放，**F6** 充满，**T** 返回。放映室网页与[分章视频](build/Hailing-v0.2.10-ultimates.mp4)放在同一目录即可点播。游戏内无需视频文件。

58 族都在 15 级解锁终极技。每方共用 100 点能量，换人保留、新战清零。施放占一次行动，免 EP。战中按 **O → 6** 切换完整、单场同族首次完整、简化。试映和试战固定完整。**F → G → U** 查看筛选条件。图鉴中选中已见家族按 **U → Enter** 预览，**P → B → Enter** 采用推荐配招。
- **P → E** [比较伙伴装备](build/awake-compare.png)，**X** 卸下。工坊新增 12 件进阶装备，共 38 件。
- 走动时 **F2 → 6** 打开[自选试战](build/awake-tune.png)，可选首领、队伍、难度、强化和能量。回到地图后 **F2 → Backspace** 恢复正式进度。

## 第一次下潜

1. 打赢普通轰雷巨鹿后，室外按 **M → T → R → Enter** 到磁砂海岸。进入北崖暗洞，敲响两片磁晶，在东北侧修复[潜艇](build/dive-dock.png)。已经拿到雾灯灯罩可直接登船。建议带 4–6 只 16–20 级伙伴。
2. 在[潜艇](build/awake-port.png)选普通、困难或大师，按 **Enter** 下潜。沿[航图](build/awake-route.png)探索[珊瑚沉船](build/dive-ruins.png)。第三、五段有随机岔路，第四段可选[失落观测站](build/dive-station.png)或[星砂天井](build/awake-sky.png)。在天井拓印日月双晷，再去[中央星盘](build/awake-dial.png)一笔连星。前五段各选一次[强化](build/awake-cards.png)。全程共有 24 种强化和 12 种随机事件。每段结算和选卡后自动保存。0.2.8 旧航次沿用原航图，下一次出航即可选择新路线。
3. [深渊涡轮鲸](build/dive-whale.png)有 17、19、20 级三档。**W** 瞄准涡轮，在蓄力中[击破](build/dive-break.png)可打断旋涡。**E** 破鸣囊以阻止吸取 EP，**Q** 回到本体。[困难通关](build/awake-result.png)得 1.5 倍金币，大师得 2 倍。首胜单独奖励鲸歌铜章和 200 金币。
4. **F3** 进入[声音设置](build/dive-mixer.png)，**Q / E** 试听五首主题。**P → I → K** 保存[三组配招](build/dive-loadout.png)。**P → Tab** 到仓库，**U** 查重复家族，**L** 预览整理。战斗 **X** 切换 1–4 倍速。
5. 快速试打可在走动时按 **F2 → 4 → F → B** 用临时满级队[挑战巨鲸](build/dive-sim.png)。要从头测试远征，按 **F2 → 2** 选择「满级六人队」，再次 **F2 → 2** 选择「深海远征」。回到走动状态后 **F2 → Backspace** 恢复正式档。

## 第一次去雾礁岛

1. 击败普通潮钟巨龟后，室外按 **M → T → 7 → Enter** 到潮汐站门口，按 **Enter** 进站，**T → Enter** [免费乘车](build/isle-ticket.png)。旧档已有首胜可直接出发。沿途和[小沫](build/isle-train.png)聊聊，到[岛站](build/isle-depot.png)交信、接通站台电源。按 **L** 查下一步目标。
2. 在[磁砂海岸](build/isle-coast.png)向北找[磁晶暗洞](build/isle-cave.png)，向东走上[高架铁路](build/isle-rail.png)。扳道岔后进入深海发电所。[泵房](build/isle-pump.png)可关进水阀再排水，或使用旁路。[配电层](build/isle-grid.png)将两闸转向中间，东南角接地能削弱首领。打赢守闸精英后向北乘升降机。
3. [轰雷巨鹿](build/isle-core.png)有普通 15 级与过载 20 级两档。**Q** 选本体，**W** 选护体的左角，**E** 选增伤的右角。看见引雷提示后[断角](build/isle-horn.png)能打断蓄力。过载第二阶段单角也能引雷。战后按 **B** 看[逐员战报](build/isle-report.png)。
4. 按 **O** 在镇上、工坊或岛站[买药和捕获铃](build/isle-shop.png)。战中 **I** 可用高级回血药、群体回血药和净化药。野战按 **B** 选铃，**C** 投掷。诱铃在我方第一次行动时加成，网铃在对手半血及以下时加成。

## 直接测试

走动时按 **F2** 打开[开发者控制台](build/isle-console.png)。第 1 页跳转 18 个地点，第 2 页补给、重置或解锁进度，第 3 页[按等级试用 58 族](build/isle-trial.png)。试打首领可先选 **2 → 满级六人队**，再按 **F2 → 1 → 深海机组**，靠近巨鹿按 **Enter**。首次执行指令会复制当前冒险。收起菜单继续测试，**F2 → Backspace** 返回正式档。关闭游戏也会丢弃临时进度。

## 海铃杯

室外按 **M → T → Enter** 到[海铃竞技场门口](build/cup-arrival.png)，按 **Enter** 进[大厅](build/cup-lobby.png)，向北走到[报名台](build/cup-desk.png)按 **Enter**。新档可带两只借用伙伴，再捕获一只就能参赛。

- **想先看三座场馆**　在报名台按 **V**，**1–3** 选场景，**Z** 放大。比赛会跟随对手分组换场，青铜和白银用 [A 钟楼花庭](build/cup-match.png)，黄金用 [B 落日帆船](build/cup-deck.png)，大师用 [C 鲸歌穹顶](build/cup-dome.png)。新版[海玻璃金铃指针](build/cup-pointer-detail.png)以箭尖为点击位置。
- **想直接挑战大师**　**Tab** 切自由赛，**← →** 选组，**↑ ↓** 换人。双方临时升至 20 级终形，每场可用两瓶回血药和一瓶复活药，原队伍、背包和闯关进度保持不变。两种模式都能按 **F** 切六选三和六对六，**1–6** 选人或设首发，**Enter** 开赛。
- **想拿齐四枚铃章**　选闯关赛，带实际队伍依次挑战 [12 位训练师](game/battle/cup_teams.gd)。战后全队恢复，两种规模分别记胜场，共享解锁和 1,290 金币首胜奖励。[赛程](game/core/cup.gd)和[分工](协作/海铃镇026.md)列有试玩参数。
- **战斗**　**I** 打开[道具](build/cup-item.png)，可给出战者或后备用药。成功用药和主动换人一样花一次行动，保留 EP，行动条回到 50%，用药者留场。**R** [接力](build/cup-relay.png)需 2 EP 和一次行动，每只每场可发动一次。**P → I → J** 配置[接力技能](build/cup-relay-setup.png)。
- **备战**　**P → H** 看[队伍分析](build/cup-analysis.png)，**P → T** 存取[三套阵容](build/cup-preset.png)。**F → G** 按属性、定位[筛选](build/cup-filters.png)，**F → V** 查看已见家族的[进化链](build/cup-chain.png)。

## 伙伴与栖息地

从小镇喷泉往北走，进入精灵研究所。找[研究员](build/habitats-researcher.png)按 **Enter** 交谈，按 **A → Enter** 接取《同一页上的脚印》。旧档选原主角继续旅行，野外可按 **G** 回镇。 按 **M → T** 在[世界地图](build/isle-atlas.png)查看路线和已开放的快旅点。

- **Q → A** 打开[收养手记](build/habitats-adoption.png)。队伍中带着两只借用伙伴，到[草原暖石坡](build/habitats-ember.png)、[石滩贝壳浅湾](build/habitats-tide-prints.png)各停一秒，顺序任选。回研究所找研究员签字[正式收养](build/habitats-signed.png)。借用只计已见，收养或野捕后计已获。原个体与培养记录保留。
- **F → B** 按 18 处地貌翻阅 [58 族、164 种形态](game/ui/ecology.gd)。旧展厅里的 50 族、当地六族和借用的两族都可以野外捕获。原展厅 50 族中，39 族只在一张地图可遇，11 族各有两张。**F → G** 可[按地区筛选](build/isle-filter.png)，**X** 切换栖息地。**I** 看[生态与成长](build/habitats-ecology.png)，**C** 看[七档里程碑](build/habitats-progress.png)，**N** 找未收集，**M** 定位。七档共 1,910 金币，不会重复发放。
- **M** 开[区域地图](build/habitats-meadow.png)，方向键切点，**Q / E** 翻页。五张野图有 21 处需要[循踪静观](build/habitats-tracks.png)。等[精灵现身](build/habitats-emerge.png)后走近，战斗时按 **C** [捕获](build/habitats-result.png)。另外八族分布在[潮池洞穴](build/habitats-jelly.png)与[林中秘境](build/habitats-grove-wing.png)，靠近按 **Enter**，可重复相遇。
- [旅行菜单](build/habitats-menu.png)换上挑战手册、委托簿与装备管理，日常入口不再展示旧验收、动作样板和独立练习赛。收养、栖息地、战斗与收集规则见[栖息地分工](协作/海铃镇025.md)。昼夜与天气仍暂缓。

## 小镇、委托和装备

- **M** 看[海铃镇地图](build/townlife-map.png)。小镇加入 10 位居民，三栋建筑有可行走的内景。[潮汐站](build/townlife-station.png)集中登记普通委托，[精灵研究所](build/townlife-lab.png)提供[个体鉴定](build/townlife-judge.png)，[工坊](build/townlife-trade.png)出售十件基础装备。
- **Q** 开[委托簿](build/townlife-board.png)。六张普通委托随身接取和结算，六张特殊委托从[居民](build/townlife-cafe.png)和石碑处发现。**Tab** 切栏目，**Enter** 接取、追踪或[领奖](build/townlife-gift.png)。物件可以先捡，原有个人收集、进化及普通首胜进度可直接计入。
- 从退潮石滩和海岸森林进入[潮池洞穴](build/townlife-grotto.png)、[林中秘境](build/townlife-grove.png)。各有四族可重复捕获的伙伴、一个宝箱和一次[特别遭遇](build/townlife-rare.png)，可捕获。进门后会记录原区域的返回点，重启时从门外继续。
- **U** 查看 20 件[装备](build/townlife-inventory.png)。**P → E** 给指定伙伴[穿戴](build/townlife-wear.png)。初始 120 金币，基础装备每件 80–150 金币。十件特殊装备来自四个委托、两处隐藏宝藏和四场首领首胜。同款效果固定，每只限一件，可自由拆换。现有装备和奖励来源见[目录](game/core/gear.gd)。
- 战中 **H** 查[双方状态与装备](build/townlife-effects.png)，战后 **B** 看[逐员伤害、承伤、治疗和击倒](build/townlife-stats.png)。澄汐的三只伙伴现均为 4 级，训练师连续换人受到限制。

## 战斗策略与队伍管理

- [深海蓝与海玻璃](build/tactics-battle.png)沿用选定的 [B 稿](策划/战斗界面023/B.png)。两侧圆表显示行动进度，左侧按当前速度和行动条推算后续四次出手顺序。冒险选招时可见预计伤害和克制，敌方下次选招隐藏，[首领蓄力](build/tactics-warning.png)会预警。
- **5** 打开[换人预览](build/tactics-reserve.png)。主动换人消耗本次行动、保留各自 EP，入场有 50% 行动条。冒险中出战伙伴倒下，有多名健康后备时[手选接替者](build/tactics-replace.png)，只有一名则自动补位，均从 0% 起步。
- 58 个冒险家族的本系 2 EP 招式增加[战术效果](game/battle/tactics.gd)。例如炭团獾的灼伤会削弱对手两次攻击，浪花獭的净潮能解除灼伤和破绽。按 **L** 回看[最近八条行动](build/tactics-log.png)，**O** 调[演出与倍速](build/tactics-settings.png)，**X** 切 1–4 倍速。出招或读条时按空格跳过当前阶段，选招时空格会确认。
- [阿禾](build/tactics-meadow.png)、[澄汐](build/tactics-shore.png)在当地首胜后可用 **N** 复战。普通青岚、灯塔寄居蟹、潮钟巨龟首胜分别解锁[进阶青岚](build/tactics-ranger.png)、[困难寄居蟹](build/tactics-crab.png)、[困难巨龟](build/tactics-warning.png)。五场新挑战战后全队恢复，战败按 **R** 重试，首胜各有纪念品，潮晶来源不变。
- 捕获后按 **I** 直接查看新伙伴。**P** 进入队伍，**Shift + ↑ / ↓** 或拖拽换序，**Tab** 切[仓库](build/tactics-storage.png)。**G** [筛选排序](build/tactics-filters.png)，**F** 收藏，**N** 改名，**C** 固定一只后再选另一只按 **C** [对比](build/tactics-compare.png)。

## 进化节奏与伙伴养成

探索时按 **P → I** 查看定位和六维，按 **R** 免费洗点、**Enter** 逐点投入、**A** 分配剩余点数。按 **Tab** 配招，允许把撞击换成专属技，防御可以是唯一的 0 EP 技能。


- [战后结算](build/training-gains.png)按 ← → 或 Tab 查看每只升级伙伴的本次投入。出场者拿全额经验，未出场的队员拿 50%，比本场最高等级参战者低至少 2 级时拿 75%。比较的是开战前等级，仓库不分经验。
- [自动加点](build/training-stats.png)每级分配新增 3 点。58 个冒险家族与两种练习精灵各有一组权重。每点按「属性权重 ÷（该项已投点数 × 2 ＋ 1）」选择得分最高项，平分时按面板顺序。手动投入越多，该项下次优先级越低。新捕获的高等级精灵入队或入仓时补齐点数，旧档余点留给玩家决定。
- [配招](build/training-moves.png)要求四招里至少一招不耗 EP。即使只剩防御能用，夜幕封招也会留下行动机会。战后结算只显示加点的变化，生命每点相当于 3 HP。
- [背包](build/training-crystal.png)显示下一形态和可用等级。新档潮晶来自灯塔寄居蟹首胜、遗窟隐藏宝箱拾取和潮钟巨龟首胜，每处仅 1 块。普通宝箱只给回血药和复活药。

## 家族专属技与伙伴同行

探索时从队伍或仓库选中伙伴，按 **R** 可预览该家族的进化路线。五级解锁的家族专属技可在培养页装备。

[四只幼体与进化对照](build/Hailing-v0.2.1-young.png) · [美术和分工](协作/第七阶段方案.md)

- [瓷白与海玻璃](策划/界面方案020/面板实装.md)用于[探索](build/glass-town.png)、[队伍](build/glass-party.png)、[背包](build/glass-bag.png)、[图鉴](build/glass-guide.png)和[菜单](build/glass-menu.png)。探索按 **Y** 切换首发跟随，**P → 选择队员 → Enter** 更换首发。首发体型随物种和进化阶段变化。
- **M** 选择野外栖息地，查看性情、活动和刷新时间。精灵会在领地内觅食、晒背、引光或守望。
- 同一家族的形态共用一套专属技演出，特写使用当前形态。实战 **X** 切换 1、2、3、4 倍速。

## 野外冒险

- **P → R** 预览伙伴进化。三段在 6、10 级自动进化，两段在 8 级自动进化。按空格跳过一段或按 Esc 跳过全部。
- 探索时按 **I → 4 → Enter** 开补给宝箱。按 1、2、3 选择回血药、复活药或潮晶，按 Enter 选择伙伴，再按 Enter 确认。每块潮晶最多提前 2 级进一段，等级不变。三段家族最早 4、8 级可用，两段家族最早 6 级可用。
- 青岚首胜后在东侧花径按 **Enter** 进遗窟。两座钟和桥头精英共同解除封印。留意巨龟蓄力提示，按防御应对下一击。遗窟中按 **L** 回森林。

- **G → L → L** 从海铃镇直达森林，或沿途步行过图。在森林按 **L** 查看青岚或已解锁的花径位置。走近她按 **Enter** 邀战，按 **P** 调整队伍。训练师双方各带一至六只，轮到你时按 5 再选队员。战后在原地恢复。首胜获得青岚叶章，再往东走进听潮花径。
- **F** 打开[冒险图鉴](game/ui/field_guide.gd)。Q / E 翻页，R 看形态，Tab 查[十属性克制表](协作/第五阶段方案.md)。
- **5 级**自动解锁物种专属招式，不覆盖当前四槽。按 **P → I → Tab**，先左右选槽，再上下选招式、Enter 装备。见[专属技清单](协作/03-战斗养成.md)。
- 按住移动键碰到灯座、花圃或栅栏时，角色会沿附近留有通道的一侧滑动。同时按侧向键可以指定方向。正对长墙或海岸且附近没有绕行空间时停下。
- **G** 从野外回镇恢复 HP。**M** 查看出口和栖息地，野外对战用 **C** 捕获，**F** 逃跑。
- **P** 查看队伍，Enter 设首发。携带上限六只，队伍满时新伙伴入库。队伍页按 Tab 管理仓库。选中队员按 **I** 进入培养页，Enter 加点，R 免费洗点，Tab 切换四个主动技能槽的配置。
- **J** 进入防波堤，P 调整部署，Enter 开战。Q、W、E 切换攻击本体、巨钳、灯塔。首胜可获纪念品「引潮灯芯」和潮晶 ×1。
- 单档保存主角、地图、队伍、仓库、培养和首胜进度。战中退出从开战前继续。升级 V1–V4 原档时分别留存 `.p3.bak` 至 `.p6.bak`，V5 原件留作 `.p9.bak`。V6 原件另存 `.p10.bak`，V7 原件另存 `.p11.bak`，V8 记录伙伴借用、收养和足迹。继续保留昵称、收藏和五场挑战胜场，展厅标记和演出偏好单存。V4 的每个未开箱一次性补入 1 块潮晶，原箱保留。进化形态不回退，已经领取的固定奖励不重发。路径见[操作说明](PLAY.md)。

## 工程

- 用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/) 打开 [game/project.godot](game/project.godot)。本机已准备便携编辑器与 Windows x64 导出模板，位于 `.tools/godot/`。源代码、编辑器和游戏均可离线使用。
- [入口](game/main.tscn) 将[选角与探索界面](game/ui/outing.gd)、[移动模块](game/core/explorer.gd)、[海铃镇](game/world/town.gd)、[滨海草原](game/world/meadow.gd)、[退潮石滩](game/world/shore.gd)、[海岸森林](game/world/forest.gd)和[潮钟遗窟](game/world/vault.gd)通过[相邻出口](game/world/route.gd)连接起来。五张地图的底图均为 1536×1024，按角色脚下的像素坐标处理通行和接触。
- [地图底图来源与提示词](协作/海铃镇底图.md) · [角色点阵源稿](tools/art/walk.py)。角色采用四向逐帧动画，按行走距离换帧。选角图使用既有立绘试稿。中文环境优先使用系统微软雅黑。
- [跨海进度](game/core/railway.gd)与[沿途交互](game/ui/rail_trip.gd)接入车厢、岛站、两张野图与发电所三层。场景与通路见[雾礁场景](协作/雾礁场景.md)、[图鉴联动](协作/雾礁图鉴.md)与[战斗界面](协作/雾礁战斗界面.md)。
- [行动条](game/battle/battle.gd)推进双方速度和 EP。[单局规则](game/battle/duel.gd)负责出招、换人、电脑决策与结果。[流程控制](game/battle/runner.gd)在玩家选择、动画或暂停时停止战斗计时。
- [挑战手册](game/ui/challenge_book.gd)读取[训练师阵容](game/battle/field_teams.gd)与胜场。[战斗界面](game/ui/duel_view.gd)接入[深海面板](game/ui/deep_sea.gd)、[战报与设置](game/ui/battle_tools.gd)和[替补选择](game/ui/reserve_picker.gd)。[场景](game/ui/duel_field.gd)按命中时间展示受击与倒下，再切换贴图。[特效](game/battle/fx.gd)由当前进度驱动。见[对战接口](协作/对战接口.md)、[美术与生成提示词](协作/对战美术.md)。
- [物种数据](game/battle/species.gd)和[精灵图集](game/art/duel/coast.png)由地图、队伍和战斗共用。[队伍界面](game/ui/party_view.gd)提供首发、存取和满队交换。[旅行进度](game/core/journey.gd)负责持久化和备份恢复。见[滨海草原与美术记录](协作/滨海草原.md)。
- 伙伴收养由[脚印登记](game/core/adoption.gd)、[手记](game/ui/adoption_card.gd)和[旅行档](game/core/journey.gd)共同处理。区分同族多个个体，收养仅更改原借用个体的标记。
- [成长规则](game/battle/growth.gd)派生六维与招式消耗，[培养面板](game/ui/growth_view.gd)支持队伍和仓库。[首领](game/battle/boss.gd)的部位、蓄力和阶段分开管理。见[首领美术](协作/首领美术.md)。
- 旧[展厅](game/ui/gallery.gd)、动作样板和固定练习赛仅保留在内部回归模式。程序在命令行传入 `-- --lab` 后可分别按 V、K、B 打开。正常启动时不会准备展厅缓存。旧验收记录单独存放。

## 复测和打包

在项目根目录打开 PowerShell 7。先执行第一条可只做测试，第二条会完整复测并重新生成试玩包。

```powershell
& .\tools\demo.ps1 -TestOnly
& .\tools\demo.ps1
```

换机器时可以追加 `-Godot '安装目录\Godot_v4.5.1-stable_win64_console.exe'` 指定同版控制台程序。导出需要对应的 Windows 模板。每轮测试和构建日志写入 `build/`。引擎、缓存、发行包和私人参考不纳入源码。

## 0.2.10 实机与专项检查

源码分段回归，最终 Windows 程序分四组实跑 [1–32](build/p17-final-coast.log)、[33–68](build/p17-final-teams.log)、[69–94](build/p17-final-isles.log)、[95–116](build/p17-final-ridge.log)。116 项全部通过。下表列出新增 11 组，源码与发行版各 20,880 次检查。构建入口仍为 [tools/demo.ps1](tools/demo.ps1)。

| 核对项 | 复测结果 |
| --- | --- |
| [美术](build/release-rust-01.log) · [战斗](build/release-rust-03.log) · [战斗界面](build/release-rust-bui.log) · [分层](build/release-rust-bui-art.log) | 4,279、3,925、1,297、15。双侧演出、58 族事件与 AI、天牛部位、简化演出和原画分层。自动战斗 127 场。 |
| [机关与剧情](build/release-rust-02.log) · [通路](build/release-rust-map.log) · [旅行档](build/release-rust-04.log) | 370、1,250、1,238。含两位主角的 129 条路线、变动地形与能力点。 |
| [图鉴](build/release-rust-guide.log) · [试映](build/release-rust-cast.log) · [能力互动](build/release-rust-field.log) · [地区流程](build/release-rust-route.log) | 7,948、309、139、110。含 58 招连播、20 个互动点、奖励只领一次、八站六机关、四委托、三名训练师和天牛、退出控制台恢复旅行。 |
| [旧版建档](build/p17-migrate-0.log) · [新版迁移](build/p17-migrate-1.log) · [再次启动](build/p17-migrate-2.log) | 0.2.9 → 0.2.10 实际跨进程读写，49 + 120 + 93 项。V12 升为 V13，保留原件 `.p16.bak` 与远征断点。 |
| [解压试映](build/p17-zip-cast.log) · [旅行](build/p17-zip-route.log) · [图鉴](build/p17-zip-guide.log) | 压缩包内四个文件逐个比对 SHA-256。解压后复跑三组，结果与发行程序一致。 |

[群山短片](build/p17-route-live.log)和[终极技全集](build/p17-cast-live.log)由 Windows 版录制，1280×720、60 帧，含游戏声音。短片用脚本队伍和按键，省略步行和部分战斗回合。全集按实际施放事件标记 58 章。已抽查关键画面并完整解码，逐招手感和难度留待玩家体验。

## 0.2.9 实机与专项检查

[构建脚本](tools/demo.ps1)已通过源码和导出程序回归。本版新增 11 组专项，两边各 17,710 项检查通过。后补的星盘、图鉴两组用相同版本单独复测并纳入后续构建。见[构建记录](build/p16-all.log)和[分工](协作/海铃镇029.md)。

| Windows 记录 | 覆盖内容 |
| --- | --- |
| [美术](build/release-awake-01.log) · [战斗界面](build/release-awake-bui.log) · [试映](build/release-awake-tour.log) | 我方与敌方的五段演出、简化模式、终极技按钮、试映与控制台、手动施放、退出保留正式进度。 |
| [战斗规则](build/release-awake-03.log) · [扩展对测](build/p16-release-audit.log) | 能量、五招、接力、装备和三种远征难度。独立扩展测试含 435 场自动对战，最长 148 次行动。结果用于排查卡死和异常，不能代表玩家胜率。 |
| [地图](build/release-awake-02.log) · [航图](build/release-awake-chart.log) · [流程](build/release-awake-run.log) | 三种星图与通路，24 项强化、12 种事件，三档难度各三次脚本远征。 |
| [困难航次](build/release-awake-sky.log) · [实机画面](build/p16-sky-shots.log) | [流程脚本](tests/p16_sky.gd)用临时队伍和自动战斗，检查星盘、取宝、19 级巨鲸、通关奖励、重开记录和原队恢复。 |
| [装备与存档](build/release-awake-04.log) · [图鉴与配招](build/release-awake-guide.log) · [入口](build/release-awake-inspect.log) | 38 件装备、58 族的配招与养成推荐、试映、横向比较与卸下。 |
| [0.2.8 写入](build/p16-migrate-0.log) · [0.2.9 升级](build/p16-migrate-1.log) · [重开](build/p16-migrate-2.log) | 两版 Windows 程序在同一隔离目录完成 189 项检查，覆盖 V11 原件备份、旧航次、队伍与配招。 |
| [解压试映](build/p16-zip-tour.log) · [困难远征](build/p16-zip-sky.log) · [图鉴配装](build/p16-zip-inspect.log) | 解压到独立目录，逐项比对四个文件的 SHA256，确认程序版本 0.2.9.0，三组共 86 项检查通过。 |

[五招连播](build/Hailing-v0.2.9-preview.mp4)用 Windows 程序录制，[试映脚本](tests/p16_tour.gd)从选角页模拟按键，实际扣能、结算伤害与治疗。使用独立 APPDATA，启动参数含 `--audio-driver Dummy --fixed-fps 60 --write-movie <绝对路径.avi> --script <p16_tour.gd绝对路径> -- --shots --film`，再转为 720p 60 帧 MP4，保留游戏声音。见[录制日志](build/p16-tour-shots.log)。[分镜表](build/Hailing-v0.2.9-storyboard.png)取自美术专项的独立绘制测试。

## 0.2.8 实机与专项检查

[完整构建](build/p15-all.log)先跑工程再复测 Windows 发行程序。远征由[航段与结算](game/core/dive_run.gd)、[场景切换](game/ui/dive_trip.gd)、[航图](game/ui/dive_chart.gd)与[探索地图](game/world/dive_site.gd)共同处理。见[本版分工与接口](协作/海铃镇028.md)。

| 检查 | 结果与范围 |
| --- | --- |
| [美术](build/release-dive-01.log) · [地图](build/release-dive-02.log) · [战斗](build/release-dive-03.log) · [存档](build/release-dive-04.log) | 分别通过 38、915、656、851 项。 |
| [航图](build/release-dive-chart.log) · [战斗界面](build/release-dive-bui.log) · [声音](build/release-dive-audio.log) | 分别通过 358、233、220 项。[引擎混音](build/p15-audio-mix.log)另测 21 项，覆盖小镇、海浪、远征、首领、命中和静音。 |
| [航线与结算](build/release-dive-run.log) · [远征全程](build/release-dive-tour.log) | 64 组固定种子以预设战果核对 16 种航线、8 种强化、4 个事件、撤离与读档，4,390 项通过。另用游戏实际战斗跑完远征，80 项通过。 |
| [旧版写入](build/p15-migrate-0.log) · [升级](build/p15-migrate-1.log) · [重开](build/p15-migrate-2.log) | 用 0.2.7 生成 V10 隔离存档，再用 0.2.8 升级至 V11 并重启，三步共 182 项。原档另存为 `.p14.bak`。 |
| [解压启动](build/p15-zip-start.log) · [解压全程](build/p15-zip-tour.log) | 四个文件的 SHA256 与发行目录一致。解压到新目录后独立启动，图形模式下声音设置与正常退出 7 项，无窗口远征 80 项。 |

[348 场模拟](build/p15-balance.log)让 58 族轮流带六只队员，初始 70% 生命，每次选第一张强化，不用药或主动换人。17 级直接打本体胜 46 场，先破涡轮胜 58 场，每组各 58 场。结果只用于比较固定战术。复跑时给 [p15_03.gd](tests/p15_03.gd) 追加 `-- --audit`。

[有声预览](build/Hailing-v0.2.8-preview.mp4)用 Windows 发行程序和[测试队伍、脚本输入](tests/p15_tour.gd)录制，省略走路与部分回合。[录制检查](build/p15-tour-shots.log)通过 103 项。视频 25.23 秒，1280 × 720，60 帧每秒，保留游戏立体声。

## 0.2.7 实机与专项检查

[复测脚本](tools/demo.ps1)先用源码，再用导出的 Windows 程序运行各阶段测试。见[本轮日志](build/p14-all.log)和[分工与接口](协作/海铃镇027.md)。专项用独立 APPDATA，旧版本资料按当时内容保留。

| 检查 | 复测范围 |
| --- | --- |
| [栖息地](build/release-isle-02.log) · [图鉴与旅行](build/release-isle-atlas.log) | 核对野外遭遇、静观、隐藏入口、双栖息地、区域筛选、地图定位与快旅条件。 |
| [岛上场景](build/release-isle-isle.log) · [跨海全程](build/release-isle-tour.log) | 验证可达性、机关、接地、两档首领与奖励。流程脚本模拟已胜普通巨龟，直接定位交互点，步行通路另测。 |
| [战斗规则](build/release-isle-03.log) · [界面](build/release-isle-bui.log) · [快速对局](build/release-isle-03_balance.log) | 破角和打断、物品、装备、接力、动画节奏、捕获铃与战报。 |
| [完整模拟](build/p14-balance.log) · [方案](协作/03-战斗养成.md) | 另以 `tests/p14_03_balance.gd -- --audit --boss` 运行 7,192 场。58 支固定战术队伍挑战已接地的困难巨鹿，拆角 41 胜，直攻 6 胜。仅用于对照策略。 |
| [存档与经济](build/release-isle-04.log) · [旧版写入](build/p14-migrate-0.log) · [升级](build/p14-migrate-1.log) · [重开](build/p14-migrate-2.log) | 用 0.2.6 生成 V9 隔离存档，再以 0.2.7 升级至 V10 并重启，三步共 213 项。保留原件 `.p13.bak`。 |
| [控制台](build/release-isle-console.log) · [独立解压启动](build/p14-zip-start.log) · [解压复测](build/p14-zip-tour.log) | 控制台覆盖地点、临时队伍与正式档隔离。压缩包另在新目录解压启动并运行全程脚本。 |

[预览](build/Hailing-v0.2.7-preview.mp4)由发行程序按[脚本](tests/p14_tour.gd)录制，使用测试队伍和自动输入。共 [1,374 帧，193 项检查](build/p14-tour-shots.log)，无声 H.264，1280 × 720，60 帧每秒。

## 0.2.6 实机与专项检查

[完整构建记录](build/p13-all.log)含源码和 Windows 发行程序的回归。下表为成品检查，均使用隔离的 APPDATA。

| 范围 | 验证结果 |
| --- | --- |
| [大厅与入口](build/release-cup-02.log) · [通行](build/release-cup-paths.log) | 659 项与 317 项通过。三片野区 13 条路线各跑两个方向和三种帧率，78 趟均未意外开战。主动靠近 35 处可见栖息点均可触发。 |
| [战斗](build/release-cup-03.log) · [赛制](build/release-cup-cup.log) · [逐关](build/release-cup-ladder.log) | 4,414 项战斗检查通过。48 场组合测试覆盖 58 族与 15 种接力。另用预置满级队伍打了 25 场，完成 12 人两种规模的 24 次胜利，逐关核对场地、首胜与重读。 |
| [备战](build/release-cup-lab.log) · [图鉴](build/release-cup-filter.log) · [界面](build/release-cup-ui.log) | 3,089、841、947 项通过，含分析、配招、进化链、道具和接力入口、12 张立绘与场景切换。 |
| [存档](build/release-cup-04.log) · [旧版写入](build/p13-migrate-0.log) · [升级](build/p13-migrate-1.log) · [重开](build/p13-migrate-2.log) | 618 项存档检查通过。[跨版本测试](tests/p13_04_transfer.gd)分别通过 5、32、23 项。0.2.5 程序写 V8，0.2.6 程序升级 V9 并重启，核对原个体、培养、借用关系、阵容、接力、杯赛进度与备份 `.p12.bak`。 |
| [发行目录](build/release-cup-tour.log) · [解压启动](build/p13-zip-start.log) · [解压复测](build/p13-zip-tour.log) | 解压后独立启动图形窗口，两个目录各通过 43 项[流程检查](tests/p13_tour.gd)。程序版本 0.2.6.0，包内程序、说明及两份许可文件与发行目录逐项核对 SHA-256。 |

[实机预览](build/Hailing-v0.2.6-preview.mp4)由发行程序按脚本录制，[68 项检查](build/p13-tour-shots.log)通过。无声 H.264，1280 × 720，60 帧每秒，1,436 帧约 24 秒。录制包含场景跳转。

[独立战斗模拟](tests/p13_cup_balance.gd)完成 3,306 场双向单挑、228 场配招对照和 720 场队伍赛，[全部在行动上限内结束](build/p13-balance.log)。自由赛六对六平均 127 次行动。挑战方使用固定配招，无装备、用药和主动换人，按即时伤害和回复选招。实际难度与耗时仍待试玩。

## 0.2.5 实机与专项检查

[完整构建记录](build/p12-all.log)包含源码回归、Windows x64 导出和发行程序复测。以下数字来自发行程序。复测均用隔离的 APPDATA。

| 检查 | 结果 |
| --- | --- |
| [生态与对白](build/release-habitat-01.log) · [野区](build/release-habitat-02.log) | 1,266、1,858 项通过。覆盖 164 形态、58 族线索以及三张野图的 56 个栖息点。 |
| [战斗与养成](build/release-habitat-03.log) · [借用与存档](build/release-habitat-04.log) | 3,464、327 项通过。含全族配招、定位、专属技及收养身份。 |
| [图鉴](build/release-habitat-guide.log) · [隐藏区](build/release-habitat-hidden.log) | 6,227、7,410 项通过。含地貌筛选、已见与已获、两处隐藏区的互动与重遇。 |
| [全收集](tests/p12_collection.gd) · [记录](build/release-habitat-collection.log) | 676 项通过。逐族到达栖息点，触发遭遇、战斗捕获，58 族全部登记，54 只进仓库。核对里程碑和存读档。 |
| [收养与探索](tests/p12_tour.gd) · [解压启动](build/p12-zip-start.log) · [解压复测](build/p12-zip-tour.log) | 发行目录与解压目录均通过 59 项流程检查。独立启动图形窗口成功，压缩包内程序、说明和两份许可文件逐项核对 SHA-256。 |
| [旧版写档](build/p12-migrate-0.log) · [升级](build/p12-migrate-1.log) · [重开](build/p12-migrate-2.log) | [跨版本检查](tests/p12_04_transfer.gd)分别通过 5、19、15 项。0.2.4 写入 V7，0.2.5 迁移 V8 后重启，核对原个体、仓库、装备、探索与原文备份 `.p11.bak`。 |

[实机预览](build/Hailing-v0.2.5-preview.mp4)由 Windows 发行程序按[脚本](build/p12-tour-shots.log)录制，88 项检查通过。无声 H.264，1280 × 720，60 帧每秒，1,995 帧共 33.25 秒。流程测试和录制会跳转地点并控制随机结果，不能用来估算步行时长或自然捕获率。

[离线栖息地图](build/Hailing-v0.2.5-Atlas.html)单独提供，包含隐藏地点。通过[导出脚本](tools/habitat_atlas.gd)读取游戏里的栖息点、图像、形态与招式，和存档互相独立。运行 `godot --headless --path game --script ../tools/habitat_atlas.gd` 可重新生成，需先导入游戏资源。已在本机浏览器逐项验证 5 张地图、66 个地点与 164 个形态的点选和切换。

以下小节保留各旧版当时的实测情况，当前按键和获取方式以[本版说明](PLAY.md)为准。

## 0.2.4 实机与专项检查

使用 [Godot 发行脚本](tools/demo.ps1) 在隔离的 APPDATA 跑源码、Windows 导出和发行程序回归。地图和美术分工见[本版专项接口](协作/海铃镇024.md)。以下为发行程序的检查结果。

| 范围 | 结果 |
| --- | --- |
| [居民、装备及物件图集](tests/p11_01.gd) | [684 项](build/release-life-01.log)，图标顺序、透明边缘和裁切 |
| [居民与路线](tests/p11_02.gd) · [内景](tests/p11_rooms.gd) | [14,745 项](build/release-life-02.log)和[306 项](build/release-life-rooms.log)，两位主角共 58 条室外路线，三栋建筑往返、两处隐藏区和互动点 |
| [装备规则](tests/p11_03.gd) · [战斗表现](tests/p11_hud.gd) | [5,021 项](build/release-life-03.log)和[301 项](build/release-life-hud.log)，20 件装备、预判、反伤、换人、状态悬停与逐员统计 |
| [存档和穿戴](tests/p11_04.gd) · [图鉴](tests/p11_guide.gd) | [301 项](build/release-life-04.log)和[1,784 项](build/release-life-guide.log)，商店确认、队伍与仓库穿脱、三野区栖息地和收集奖励 |
| [委托与收支](tests/p11_jobs.gd) | [279 项](build/release-life-jobs.log)，双主角完成 12 个委托，核对奖励来源和去重。指派出战与限员挑战运行真实对局，其他条件包含预设进度 |
| [全流程](tests/p11_tour.gd) | [无窗口 89 项](build/release-life-tour.log)，[窗口 118 项](build/p11-tour-shots.log)，1,777 帧，1280 × 720，60 fps。预览使用脚本输入、预设队伍和地点跳转，画面录自发行程序，无声 |
| [升级存档](tests/p11_04_transfer.gd) | 由 0.2.3 [写档](build/p11-migrate-0.log)，0.2.4 [迁移](build/p11-migrate-1.log)后[重启读取](build/p11-migrate-2.log)，三次启动共 27 项通过。V6 原件备份为 `.p10.bak`。旧档首胜与图鉴奖励首次进入时补发，已穿戴的装备不会重发 |
| [打包](build/p11-all.log) | 压缩包四个文件与发行目录逐个核对 SHA-256，再解压到独立目录[启动](build/p11-zip-start.log)和[复测](build/p11-zip-tour.log) |

[石滩难度对照](build/release-tactics-field.log)沿用固定个体和最高伤害出招策略。4 级三人队胜 3/12，4 级四人队胜 6/12，5 级三人队胜 12/12。只用于比较固定样本，玩家可以通过调整装备、配招和轮换改变结果。

**复跑**　使用临时 `APPDATA`。跨版测试在 0.2.3、0.2.4、0.2.4 依次传 `--headless --script <tests/p11_04_transfer.gd 绝对路径> -- <模式> <相同编号>`，模式按顺序用 `--write`、`--migrate`、`--read`。从项目根目录运行发行程序并传入 `--fixed-fps 60 --script <tests/p11_tour.gd 绝对路径> -- --shots --frames` 可复查画面。以下旧版条目保留当时的检查数字，通用日志会在重新打包时更新。

## 0.2.3 实机与专项检查

[本轮构建](build/p10-all.log)使用独立 APPDATA，含源码、导出和发行程序回归。解压后在独立目录[启动窗口](build/p10-zip-start.log)，再跑[完整试玩流程](build/p10-zip-tour.log)。压缩包内程序、说明和两份许可文件按 SHA-256 与发行目录逐一核对。

| 范围 | 发行程序结果 |
| --- | --- |
| [战斗界面](tests/p10_01.gd) | [无窗口 1,893 项](build/release-tactics-01.log)，[图形运行 1,900 项](build/release-tactics-hud.log)。240 个绘制帧，含展厅、野外、首领预警、按钮与文字边界 |
| [训练师](tests/p10_02.gd) | [2,114 项](build/release-tactics-02.log)，双主角接近路线、邀战、阵容切换和复战 |
| [战斗规则](tests/p10_03.gd) | [1,249 项](build/release-tactics-03.log)，主动换人、被动补位、状态与出手预测 |
| [队伍与仓库](tests/p10_04.gd) | [345 项](build/release-tactics-04.log)，拖拽、排序、收藏、比较与五场进度 |
| [难度对照](tests/p10_difficulty.gd) | [168 场进阶与困难战](build/release-tactics-difficulty.log)和[另测 72 场低等级切磋](build/release-tactics-field.log)，分别 1,609 项和 313 项。单测低等级场次时在脚本末尾追加 `-- --field` |
| [实机流程](tests/p10_tour.gd) | [无窗口 188 项](build/release-tactics-tour.log)，[图形运行 215 项](build/p10-tour-shots.log)。录像 1,649 帧，1280 × 720，60 fps。使用测试队伍和预设解锁进度，脚本操作并跳过部分战斗过程 |
| [跨版续玩](tests/p10_04_transfer.gd) | 用 0.2.2 [建档](build/p10-migrate-0.log)，0.2.3 [迁移](build/p10-migrate-1.log)并[重启读档](build/p10-migrate-2.log)。25 项通过，核对旧档原件、形态、配招与未用点数、背包、地图进度和新战绩 |

每组采用 12 个固定样本。迎战困难寄居蟹时，11 级三人队直攻本体 0 胜，按塔、钳、本体顺序拆解 12 胜。迎战困难巨龟时，12 级六人队连续选最高伤害招式 3 胜，预判蓄力后的出手再防御 12 胜。这些结果只反映指定阵容与策略。中文昵称经过输入框写入和读档检查，系统输入法候选窗未手测。

## 0.2.2 实机与专项检查

[构建脚本](tools/demo.ps1)通过源码与 Windows 成品回归，含 58 族 164 形态的 [2,010 项检查](build/release-glass-families.log)。[本版新增五组](build/p9-all.log)源码与成品各 4,697 项，均无错误。

| 专项 | 可复核结果 |
|---|---|
| [培养与背包](tests/p9_01.gd) | [265 项](build/release-care-01.log)，含键鼠、配招、提示边界与存档 |
| [定位、战斗与封招](tests/p9_03.gd) | [3,151 项](build/release-care-03.log)，含跨级、洗点预留、仅防御免费及训练师回能 |
| [进化、经验与旧档](tests/p9_04.gd) | [558 项](build/release-care-04.log)，含三处奖励去重、等级边界、满队捕获与坏档回退 |
| [战斗对照](tests/p9_balance.gd) | [96 场，677 项](build/release-care-balance.log)。每场对照使用相同队员、个体、词条和策略，比较保留空点与按定位分配 |
| [实机流程](tests/p9_tour.gd) | [无窗口 46 项](build/release-care-tour.log)，[图形模式 65 项](build/p9-tour-shots.log)。固定等级测试队走野战升级、逐只翻页、洗点重配、只留防御免费、首胜、提前进化与存读档 |
| [跨版本](tests/p9_upgrade.gd) | 独立 APPDATA 内由 0.2.1 [写档](build/p9-migrate-0.log)，用 0.2.2 [迁移](build/p9-migrate-1.log)和[重读](build/p9-migrate-2.log)。三次启动共 36 项，原件与旧箱权益保留 |
| Windows 压缩包 | 包内四份文件与构建目录逐项核对 SHA-256。另行解压后[正常启动](build/p9-zip-start.log)，[养成流程](build/p9-zip-tour.log)复跑通过 |

**平衡对照**　固定四组阵容，每组各 12 对样本。优先选可用的高伤害招式，遇巨龟蓄力时防御。青岚、灯塔、精英、巨龟的队伍等级分别为 5、5、7、8。对青岚从 9 胜提升到 12 胜，其余三组两边均 12 胜。8 级中形队无需潮晶，打巨龟的平均双方总行动数从 26.67 降至 24.92。本轮保留首领数值。结果仅适用于这些样本，手动配点和其他阵容仍需试玩。

**复跑**　额外的跨版检查依次给两个版本的 `Hailing.exe` 传入 `--headless --script <tests/p9_upgrade.gd 绝对路径> -- <模式> <同一测试编号>`。旧版用 `--write`，新版分别用 `--migrate`、`--read`，三次共用独立的测试 APPDATA。录制使用 `tests/p9_tour.gd` 及 `--fixed-fps 60 -- --shots --frames`，压缩演示中省略部分战斗回合。视频共 1,687 帧，1280×720，60 fps，无声。

## 0.2.1 实机与专项检查

[构建脚本](tools/demo.ps1)同时核对源工程和 Windows 成品。[成品记录](build/p8-all.log)含原有回归及下列检查。实际冒险、展厅与家族预览使用同一套技能演出。

| 检查 | 成品结果 |
|---|---|
| [家族与出招](tests/p8_families.gd) | [无窗口](build/release-glass-families.log)及[图形模式](build/p8-families-shots.log)各 1,878 项。逐形检查取图、切入、命中及收势。50 族展厅和 23 族冒险的可用形态实战核对技能槽、伤害预估和演出 |
| [沿海技能](tests/p8_coast_moves.gd)与[家族图案](tests/p8_crest.gd) | 4 族 1,957 项，49 族 23,700 项。另有[五只样板](tests/p7_03.gd) 2,466 项 |
| [面板](tests/p8_panels.gd)与[旅行](tests/p8_travel.gd) | 面板无窗口 28 项、[图形模式](build/p8-panels-shots.log) 67 项，旅行无窗口 154 项、[录制时](build/p8-travel-shots.log) 179 项。含 66 个冒险形态的跟随尺寸、五区脚印、换首发、折返让位、跟随开关读档、野外领地和停留 |
| [野区长测](build/p8-world-long.log) | 源工程 500,340 帧，1,906 项通过。月斑绒虫原复现点在 60 Hz 静止 10 秒翻面 1 次 |
| 旧档续玩 | [0.2.0 写档](build/p8-continue-0.log) 947 项，[0.2.1 读档](build/p8-continue-1.log) 12 项。独立测试目录核对队伍、物品和遗窟进度 |

[实机预览](build/Hailing-v0.2.1-preview.mp4)使用发行版和脚本输入。先看首发跟随与海玻璃界面，再看四只幼体和两族展厅来源精灵的出招。画面为 1280 × 720、60 帧每秒，无声，1,677 帧全部解码成功。[进化对照图](build/Hailing-v0.2.1-young.png)由[发行版图集绘制](tests/p8_lineup.gd)。

## 0.2.0 实机与专项检查

- [分层装配](game/ui/motion_set.gd)配合[分镜](game/ui/motion_comic.gd)，只对指定五个终形启用。选角、探索、[动作页](game/ui/motion_room.gd)和试战共用游戏资源。
- 源工程和 Windows 成品都通过[朝向](tests/p7_02.gd) 281 项、[特效](tests/p7_03.gd) 2,466 项、[含分镜的战斗倍速](tests/p7_04.gd) 262 项和[动作验收及存档隔离](tests/p7_motion.gd) 235 项。旧版 50 个展厅对象的绘制测试已覆盖静态和分层两条路径。
- [野区长测](协作/02-世界剧情.md)在源工程另加 `-- --long` 通过 1,906 项，累计 500,340 帧。海岸森林原复现点 60 Hz 静止 10 秒，月斑绒虫由 504 次翻面降到 1 次。[0.1.9 写入](build/p7-continue-0.log)与[0.2.0 续玩](build/p7-continue-1.log)使用独立测试档，检查了进化队伍、物品数量、遗窟机关、首胜和再战。
- [视频](build/Hailing-v0.2.0-preview.mp4)由 Windows 发行版按脚本输入录制，1280×720、60 帧每秒，无声。前五段为动作页，最后一段为试战。录制运行 269 项检查通过，1,778 帧全部解码成功。

## 0.1.9 实机与专项检查

- [进化路线](game/core/forms.gd) · [进化分镜](game/ui/evolution.gd) · [背包](game/ui/satchel.gd) · [副本](game/world/vault.gd) · [首领](game/battle/warden.gd) · [分工与美术记录](协作/第六阶段方案.md)。
- [地图与机关](tests/p6_02.gd) 15,470 项、[养成与战斗](tests/p6_03.gd) 1,823 项、[存档与图鉴](tests/p6_04.gd) 1,102 项通过。[菜单与重启](tests/p6_04_trip.gd)在成品两个进程通过 38 + 12 项。
- [跨系统流程](tests/p6_adventure.gd)在成品两个进程通过 947 + 12 项。核查 58 族共 164 个形态的取图、名称与等级，实战捕获、自动进化、潮晶、背包、训练师与副本、重启、再战。通过 [0.1.8 到 0.1.9 的跨版本验证](tools/verify_p6_upgrade.ps1)，首次与二次载入均核对队伍和原档备份。
- [八族图鉴](tests/p6_lineup.gd)与[32.73 秒实机预览](build/Hailing-v0.1.9-preview.mp4)由 Windows 发行版绘制。预览以脚本安排等级、位置和输入，省略练级和部分路程，战斗与道具经过实际游戏结算，1280×720、30 帧每秒、无声。

## 0.1.8 实机与专项检查

Windows 成品通过地图 5,752 项、战斗 413 项、存档和图鉴 432 项检查，完整流程分两次启动通过 112 + 24 项。图形模式另跑同一流程并留存 36 张关键帧，合计 172 项通过。0.1.7 写档后用 0.1.8 连续读取两次，旧档备份与原件一致。预览为 2,561 帧、约 43 秒的无声实录，分为 16 个章节。

- [四区路线](tests/p5_02.gd)检查两个主角的脚底碰撞、入口落点、追击和避让、NPC 碰撞与花径通行。[美术记录](协作/01-角色美术.md)提供两张地图、训练师和两张战场的来源。[地图交接](协作/02-世界剧情.md)记录门位和栖息地。
- [战斗专项](tests/p5_03.gd)逐格核对十属性表，测试十个旧物种的[专属招式](game/battle/signature.gd)、分区等级、六对六胜负和[青岚](game/battle/trainer.gd)的换人选择。正式冒险可培养两只借用队员和六种可捕获精灵，另两个旧物种仅在练习中出现。
- [存档与图鉴](tests/p5_04.gd)核对两代迁移、备份、分区刷新、特殊技能提醒、六只同时升级以及图鉴键鼠操作。旧版 0.1.7 和新版 0.1.8 同时在本机时，运行 [`& .\tools\verify_p5_upgrade.ps1`](tools/verify_p5_upgrade.ps1) 可在隔离的 APPDATA 下复查旧版写档、新版迁移和再次启动。
- [操作层联测](tests/p5_adventure.gd)使用隔离进度和模拟按键。新档击败两只、捕获四只，队伍满六只后由炭团獾学会并装备专属招，验证战败恢复、主动换人、首胜、开门、花径存档、重启和复战。附加 `-- --shots` 保存实机关键帧，另加 `--frames` 可输出每秒 60 帧的演示序列。预览使用确定可捕获的测试种子，跳过重复练级、部分战斗和路程。正式游戏仍按捕获率随机判定。
- [石滩](build/coast-tide-pools.png) · [森林路线](build/coast-forest-map.png) · [图鉴](build/coast-guide.png) · [属性表](build/coast-elements.png) · [专属技](build/coast-signature.png) · [青岚邀战](build/coast-lineup.png) · [首胜](build/coast-reward.png) · [听潮花径](build/coast-garden.png)

## 0.1.7 实机与专项检查

[45 只逐一出招预览](build/Hailing-v0.1.7-preview.mp4)

[50 格总览](build/wave2-gallery.png) · [抱烬小熊猫](build/wave2-detail-ex01.png) · [分虹翠鸟](build/wave2-launch-ex36.png) · [闪避](build/wave2-evade.png) · [三段针雷](build/wave2-triple.png) · [逆砂回流](build/wave2-heal.png)

- [第一批立绘](game/art/duel/wave1/)和[第二批立绘](game/art/duel/wave2/)由展厅、详情和战斗共用。[贴图检查](tests/wave2_01.gd)验证 50 格路径及透明边缘，另对浅色毛发、漂浮物和镂空处取样。首屏从选角页开始在主线程分帧取图，进入展厅时只补齐未加载的图片。
- [第二批技能测试](tests/wave2_03.gd)逐个验证特殊机制、伤害显示与复位。[试招示例](tests/trial_feedback.gd)在实际战斗界面走完 50 组示例，检查淬火、闪避、针雷、分虹、回砂。[演出](game/battle/trial_fx.gd)按编号和招式段数读取本次行动结果。
- [实机流程](tests/wave_trip.gd)按 N 连续查看并试用 45 只，复查首批，检验 U 跳转和两处滑动。脚本禁用玩家存档和标记。附加 `-- --shots` 写关键帧，另加 `--frames` 可录制第二批 45 只的详情与出招。预览为成品实录，略去等待行动条的时间，展示每只的首次出招。
- 备有 0.1.5、0.1.6、0.1.7 三个本地发行版时，运行 [`& .\tools\verify_reviews.ps1`](tools/verify_reviews.ps1) 可复查升级和回退。脚本在独立目录按 [六次启动顺序](tests/review_history.gd) 逐格读写模拟验收结果，不使用玩家档案。

## 0.1.6 历史检查

[总览](build/wave-gallery.png) · [新稿详情](build/wave-detail-ex18.png) · [专属招式](build/wave-hit-ex10.png) · [广场灯杆](build/wave-town.png) · [草原栅栏](build/wave-coast.png)

Windows 成品通过 55 项展厅与探索流程检查，图形模式另核对 18 张截图。男女主角在两张地图按 30、60、120 Hz 分别重走 20 条路线，共 120 次，14,073 项移动检查通过。广场灯座与草原斜栏两条实机路线均无停顿。

在隔离目录按 0.1.5 → 0.1.6 → 0.1.5 → 0.1.6 的顺序启动两版程序，每次核对 50 格。先后改动同编号的新稿和旧稿，重启后两份标记互不覆盖，其他 45 格与浏览位置保留。

- [展厅操作](tests/wave_02.gd)以真实贴图验证新稿顺序、鼠标键盘切换和标记互不影响。[五只试战](tests/wave_03.gd)检查技能、预估伤害、实战胜负与再战复位。
- [标记隔离](tests/wave_04.gd)检查旧标记升级、跨进程恢复、损坏配置与回退兼容。[移动测试](tests/movement/test_sliding.gd)覆盖男女主角、两张地图、正撞和贴边、松手与换向。
- [实机流程](tests/wave_trip.gd)从选角页打开验收厅，逐只查看和出招，再在两张地图实走。[0.1.6 实机预览](build/Hailing-v0.1.6-preview.mp4)略去试战等待和走到测试起点的路程。

## P4 交付检查 · 0.1.5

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

</details>
