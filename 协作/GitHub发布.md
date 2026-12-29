# 海铃镇 · GitHub 发布交接

[公开仓库](https://github.com/eyumboo/HailingTown) · [v0.2.18 预发布](https://github.com/eyumboo/HailingTown/releases/tag/v0.2.18) · [逐版更新与影像](../CHANGELOG.md)

## 12 月 29 日开发批次 · 0.2.12 至 0.2.18

按用户要求公开本轮成果。最新可玩包为 [Windows x64 0.2.18](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/Hailing-v0.2.18-Windows.zip)。本地共七个版本、八次打包，0.2.15 的样板与全篇分别记录。中间版本只有各自的成品和记录，源码按最终快照发布，未补造中间标签。

发布附件含最新试玩包、11 部视频、四张剧情或精灵总览、[119 张截图](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/Hailing-v0.2.12-to-0.2.18-Screenshots.zip)和[校验清单](https://github.com/eyumboo/HailingTown/releases/download/v0.2.18/SHA256SUMS.txt)。网页看图从首页和更新日志进入。联测范围见[原版记录](../docs/p26-verify.txt)。交给 00 留档，0.2.18 的试玩反馈和后续调整由用户决定。

## 首页展示

[README](../README.md) 面向试玩玩家，封面取自《风带来的故事》漂流信镜头。两处下载按钮指向同一个 Windows 包。网页中的循环预览为实机原片的无声 WebP 版本，有声 MP4 和四张宣传原图仍从版本页下载。预览素材在 [docs/showcase](../docs/showcase)，本地构建与历次测试说明移至 [DEVELOPMENT.md](../DEVELOPMENT.md)。

交给 00 与发布维护者。下次换版时同步首页版本、包体大小、两处下载地址、影片及图鉴缩略图，并检查 [更新日志](../CHANGELOG.md) 中的对应链接。此次展示更新不改变 0.2.18 标签和成品。

## 历史上传 · [v0.2.11 预发布](https://github.com/eyumboo/HailingTown/releases/tag/v0.2.11)

访客无需登录即可查看源码、开发记录和实机截图，并直接下载试玩包。默认分支为 `master`，远端为 `origin/master`。0.2.11 已通过试玩。预发布标签 `v0.2.11` 对应提交 `4c42694`，保留此前 6 次提交。

| 下载内容 | 打开方式 |
| --- | --- |
| [Windows x64 试玩包](https://github.com/eyumboo/HailingTown/releases/download/v0.2.11/Hailing-v0.2.11-Windows.zip) | 解压运行 `Hailing.exe`，选角页按 R 入馆 |
| [28 秒实机](https://github.com/eyumboo/HailingTown/releases/download/v0.2.11/Hailing-v0.2.11-preview.mp4) | 播放 MP4 |
| [58 族图册](https://github.com/eyumboo/HailingTown/releases/download/v0.2.11/Hailing-v0.2.11-Atlas.zip) | 解压打开 `预览.html` |
| [放映室](https://github.com/eyumboo/HailingTown/releases/download/v0.2.11/Hailing-v0.2.11-Theater.zip) | 解压后保持网页和视频同目录，打开 HTML 点播 |
| [SHA-256 清单](https://github.com/eyumboo/HailingTown/releases/download/v0.2.11/SHA256SUMS.txt) | 对照以上四个下载文件 |

## 核对与复跑

版本提交含 1,340 个文件。已核对远端提交、文件树及五个附件的大小和 SHA-256。用全新工程副本及隔离应用数据目录复测，Godot 4.5.1 导入成功，`P18_00` 共 1,391 项检查，0 错误。完整开发回归见[原版验证记录](../docs/p18-verify.txt)。

在单独检出的版本目录运行以下命令，`$Godot` 指向本机 Godot 4.5.1 控制台程序。

```powershell
git rev-parse v0.2.11
git ls-remote origin refs/tags/v0.2.11
& $Godot --headless --path game --import
& $Godot --headless --path game --quit-after 2400 --script ../tests/p18_00.gd
```

## 后续交接

- 交给 00 总控留档。若有新版本，按用户指定的范围同步代码与成品，仓库可见性和游戏验收状态分别处理。
- 发布维护时先看 `git status --short` 和 `git diff`。本机工作台保留对话编号，决策记录、V0.6 绘图提示词和珍稀形态 03 文档保留本机路径。远端这四份文档已去除这些字段。若有正文更新，只暂存需要同步的内容，保留本机原件。人物参考原图、存档、密钥、引擎及缓存留在本地。
- 新的 Windows 包和视频放到相应版本的 Releases。上传后比对文件大小和 SHA-256，核对标签所指提交。

## 待同步

无新增玩法决定。珍稀精灵已于 0.2.12 投放野外。
