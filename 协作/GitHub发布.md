# 海铃镇 · GitHub 发布交接

[公开仓库](https://github.com/eyumboo/HailingTown) · [v0.2.11 预发布](https://github.com/eyumboo/HailingTown/releases/tag/v0.2.11) · [对应源码](https://github.com/eyumboo/HailingTown/tree/4c426944ca9844930d2af6434a51d5925b9c4e38)

## 本次上传

按用户要求公开仓库，访客无需登录即可查看源码、开发记录和实机截图，并直接下载试玩包。默认分支为 `master`，远端为 `origin/master`。0.2.11 仍待试玩验收。预发布标签 `v0.2.11` 对应提交 `4c42694`，保留此前 6 次提交。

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

无新增玩法决定。珍稀形态的验收及正式投放仍由用户决定。
