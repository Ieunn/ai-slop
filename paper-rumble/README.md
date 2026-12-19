# 猛男寨 开打！ · Paper Rumble 3.0

用八组纸偶打三局两胜的横版格斗游戏。支持单人对战、同屏双人、训练、局域网直连和自建联机大厅。贾诩和 JK 搭档出场。

[快速上手](快速上手.txt) · [出招表](reference/经典出招表.png) · [招式怎么打、怎么防](对战设计.md) · [角色和梗的出处](角色取材.md) · [腾讯云开服](server/腾讯云部署.md)

## 开一局

拿到 `PaperRumble-Win64.zip` 后整个解压，打开 `PaperRumble.exe`。从主菜单连按三次 Enter 可以直接跟电脑打。源码仓库里打开 [game/project.godot](game/project.godot)，等 Godot 4.8 导入资源后按 F5 运行。

- **经典**默认用 WASD 移动、UIO 出拳、JKL 出脚，H 投、空格招架、P 迸发、N 冲刺。面向右时，下、右下、右加拳就是奎恩的秦家枪。
- **现代**在选人时按 C 切换，2P 按 V。JKL 是轻中重，U 必杀，I 辅助，O 超杀。手柄按下右摇杆切换。键盘、手柄、摇杆和 Hit Box 可在 F3 改键。
- **查招**在游戏里按 F5，选中一招按 Enter 看演示。F7 换边、Tab 慢放、F2 显示判定范围。自由训练里按三次 F9 选专属技巧，F8 看示范，R 复位。

![八组角色的经典操作出招表，面朝右](reference/经典出招表.png)

## 各自的打法

| 角色 | 先试这一手 |
| --- | --- |
| 奎恩 | 枪尖控制距离，等对手抢招，弹反成功后跳起来追打 |
| 獭耳 | 我在我在第一拍碰到人，临时决定接低扫还是绕背 |
| 三三老师 | 先画墨星，开泥头车撞星，打乱对方防守节奏 |
| 韦天 | 用装甲吃一拳，趁对方还在身边改成抱摔 |
| 老吴 | 酒馆三连三张全中变金，选突进、对空或盖章追击 |
| 机皇 | 埋好定时禁言，等它自己触发，或再出一次提前发动 |
| 肯尼 | 空中扔剑封路，自己跟着俯冲 |
| 贾诩和 JK | 用 JK 远端戳中，借尾流追上。能量回收两段全中返一格斗气 |

## 群友联机

**有地址的玩家**进“好友联机”，选“联机大厅”。填地址或粘贴邀请，可以排快速匹配，也能用六位房号约战。两台电脑在同一局域网时可以直接创建、加入直连。

**开服的人**按[腾讯云轻量应用服务器部署指南](server/腾讯云部署.md)只拉取 `paper-rumble/server`。大厅可用 Docker Compose 或 Python 3.10+ 启动，默认只用 TCP 36143。客户端和大厅使用同一版协议 `PAPER-5`。进程只负责配对和中转输入，房号用于找房，适合小群熟人游玩。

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

[角色与指令](game/scripts/cast.gd)、[专属分支](game/scripts/styles.gd)、[战斗模拟](game/scripts/duel.gd)、[输入](game/scripts/commands.gd)和[回滚](game/scripts/rollback.gd)独立维护。[纸偶](game/scripts/puppets.gd)提供每帧的手脚、武器与笔尖位置，[道具](game/scripts/props.gd)和[轨迹](game/scripts/trails.gd)沿这些点绘制。

[音乐](tools/music.py)和[音效](tools/audio.py)均由程序合成。曲目和字库已经放在工程里。只在重新生成时需要 NumPy、SciPy、SoundFile，或为[字库工具](tools/font.py)安装 fontTools 并指定 Noto Sans SC 可变字体。美术与录播出处见[角色取材](角色取材.md)，字体和引擎的授权文本见 [licenses](licenses)。本作是非官方同好作品。
