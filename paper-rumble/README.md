# 猛男寨 开打！ · Paper Rumble 4.0

用八组纸偶打三局两胜的横版格斗游戏。支持单人对战、同屏双人、训练、局域网直连和自建联机大厅。贾诩和 JK 搭档出场。

[快速上手](快速上手.txt) · [出招表](reference/经典出招表.png) · [招式怎么打、怎么防](对战设计.md) · [角色和梗的出处](角色取材.md) · [腾讯云开服](server/腾讯云部署.md)

## 开一局

拿到 `PaperRumble-Win64.zip` 后整个解压，打开 `PaperRumble.exe`。从主菜单连按三次 Enter 可以直接跟电脑打。源码仓库里打开 [game/project.godot](game/project.godot)，等 Godot 4.8 导入资源后按 F5 运行。

- **经典**默认用 WASD 移动、UIO 出拳、JKL 出脚，空格投、H 蓝防、Y 迸发、N 冲刺。面向右时，下、右下、右加拳就是奎恩的秦家枪。
- **现代**在选人时按 C 切换，2P 按 V。JKL 是轻中重，U 必杀，I 辅助，O 超杀。手柄按下右摇杆切换。键盘、手柄、摇杆和 Hit Box 可在 F3 改键。
- **查招**按 F5，选中招式、前投、后投或空投，按 Enter 看演示。上下换力度，F7 换边，Tab 慢放，F2 看判定。出现 F4 提示时能切换存稿、券、电量、捞剑、韦天的强化状态或残血 CA。
- **练习**进入自由训练。F7 练中下段精防、反迸、拆投、斗反和力竭守角。R 重试，F1 回自由训练。F9 切连招路线，F8 看示范。
- **选歌**在设置里调对战音乐。默认跟随擂台，打成一比一时换成《One to One》。也可全程跟随擂台，或固定一首。选曲只影响本机。

![八组角色的经典操作出招表，面朝右](reference/经典出招表.png)

## 各自的打法

| 角色 | 先试这一手 |
| --- | --- |
| 奎恩 | 枪尖控制距离，等对手抢招，弹反成功后跳起来追打 |
| 獭耳 | 我在我在第一拍碰到人，临时决定接低扫还是绕背 |
| 三三老师 | 下下脚丢手绢存稿。跟着轻波走，中波拦跳，重波花稿穿弹，泥头车提前引爆手绢 |
| 韦天 | 轻指令投抓得远，重版伤害高。扛招后按投，或用跑投抓后退。二级超杀强化十秒 |
| 老吴 | 盖章拿券。第一张解锁二段突进，第二张强化对空，第三张出金卡。本局持续有效 |
| 机皇 | 斜后下同时蓄两个方向，前拳发低波，上脚对空。定时禁言可以自己提前启动 |
| 肯尼 | 二段跳调整落点，空中扔剑接俯冲捞回，贴身还有空投 |
| 贾诩和 JK | 保持长距离，停步回电，重版借电量超车。远端命中还能免费前冲 |

## 群友联机

**升级到 4.0 时要一起换客户端和大厅。** 沿用原来的端口与地址即可。按 [腾讯云更新步骤](server/腾讯云部署.md#upgrade) 拉取并重建或重启，私房检查应显示 `OK PAPER-6`。等群友打完再切换版本。

**有地址的玩家**进“好友联机”，选“联机大厅”。填地址或粘贴邀请，可以排快速匹配，也能用六位房号约战。两台电脑在同一局域网时可以直接创建、加入直连。

**开服的人**按[腾讯云轻量应用服务器部署指南](server/腾讯云部署.md)只拉取 `paper-rumble/server`。大厅可用 Docker Compose 或 Python 3.10+ 启动，默认只用 TCP 36143。客户端和大厅使用同一版协议 `PAPER-6`。进程只负责配对和中转输入，房号用于找房，适合小群熟人游玩。

**发给群友**前可以在装有 Python 的 Windows 电脑上，把玩家包拖到 [制作群友包.cmd](server/制作群友包.cmd)，填一次地址。生成的 `PaperRumble-Win64-Group.zip` 会带上这个地址。保留服务器目录给开服的人即可。

## 从源码打包

在这个 README 所在的目录运行。需要 PowerShell 7、Python 3.10+、Godot 4.8 及匹配的 Windows x86_64 导出模板。Windows 下建议把 `godot` 换成带 `console` 的引擎程序完整路径。

```powershell
pwsh -NoProfile -File tools/build.ps1 -Godot godot -Python python
pwsh -NoProfile -File tools/verify.ps1
python tests/peers.py --group --jitter
```

- [构建脚本](tools/build.ps1)导入资源，测试输入、专属技巧、招式演示、全角色对阵、回滚、多人流程和大厅，导出后解压再运行。生成 `dist/PaperRumble-Win64.zip` 和 `dist/PaperRumble-Lobby.zip`。传 `-NoNetwork` 可跳过套接字测试。
- [画面检查](tools/verify.ps1)从解压版启动，检查场景、音频和练习功能。[双端测试](tests/peers.py)启动本地大厅和两个独立游戏进程，检查地址预填、延迟下的回滚、胜负一致和重新选人。临时产物都在 `.work/`。
- [拍摄工具](tools/capture.ps1)可用 `-Set timing` 检查出招轨迹，或用 `-Set chart -Resolution 1920x1080` 重新排出招表。输出在 `.work/evidence/`。

## 工程入口

[角色与指令](game/scripts/cast.gd)、[角色资源](game/scripts/talents.gd)、[追击分支](game/scripts/styles.gd)、[斗气](game/scripts/drive.gd)、[投技](game/scripts/throws.gd)和[飞行道具](game/scripts/shots.gd)分开维护。[战斗模拟](game/scripts/duel.gd)只依赖[输入](game/scripts/commands.gd)与可[回滚](game/scripts/rollback.gd)的对局状态。调手感看[对战设计](对战设计.md)。

[纸偶](game/scripts/puppets.gd)提供手脚、武器与笔尖的位置。[招式动作](game/scripts/choreo.gd)、[轨迹](game/scripts/trails.gd)、[打击效果](game/scripts/impact_art.gd)和[超杀演出](game/scripts/cinema.gd)使用这些位置。美术与节目来源见[角色取材](角色取材.md)，字体和引擎许可见 [licenses](licenses)。

## 音乐和维护工具

六首立体声音乐、63 个音效和字库均已放在工程中。构建和游玩直接读取成品，无需模型或联网。

- 《Right Back》是标题曲。雪夜、球场和寨门分别配《白い息と無線》《Baseline》和《Last Ferry》。决胜曲是《One to One》。设置里还能选《Let the Last Train Go》。
- [歌词与制作参数](tools/score.json)包括每首曲子的提示、种子和实测循环切点。演唱及器乐由 [ACE-Step 1.5](https://github.com/ace-step/ACE-Step-1.5) 生成。复做时在独立的 ComfyUI 0.18 Python 环境中把 ComfyUI 根目录加入 `PYTHONPATH`，在空的输出目录运行 [render_score.py](tools/render_score.py)，参数为 [Turbo 单文件模型](https://huggingface.co/Comfy-Org/ACE-Step-1.5) 的完整路径。仓库不含权重与制作中间文件。
- 回到项目目录，运行 `python tools/music.py 渲染目录` 输出 Ogg。需要 NumPy、SciPy 和带 Vorbis 支持的 SoundFile 0.13+。模型和运行环境可能改变节奏，换音源后应重新试听循环接缝。音效由 [audio.py](tools/audio.py) 合成。
- [font.py](tools/font.py) 用 fontTools 从 Noto Sans SC 可变字体提取游戏用字。加新文案后先更新字库，再导入 Godot。

非官方同好作品。
