# 走个过场　给我留个座

**Godot 4.8 · 2D · Windows x86-64 · 1.2.0**

小祝在片场等着下班。电话那头的石榴姐昨天请了假，今天却拿到两百四十块。她想请小祝查清是谁替自己干了活。顺便，再问一声兰姨昨晚跟谁吃的饭。

这一章从雨棚接电话开始，到末班船和第二天的留言结束。场景里的东西能直接点，也能自己走过去。引导默认只标下一件事。左上角纸条能展开，走路时按 **G** 过去。**Q** 翻刚才的原话。**C** 去二〇三，**F10** 在现场改图和文字。

- 玩家第一次打开请看 [先读我](Design/先读我.txt)。
- 想改文字、插图、物品位置或引导请看 [改图和改字](Design/改图和改字.md)。
- 想接着写请看 [剧情约定](Design/剧情约定.md)，含全部谜底和结尾。
- 仓库保留可编辑的工程和游戏运行所需的素材。用 Godot 直接运行，或按下方步骤导出 Windows 程序。导出后请把程序和 `Book` 文件夹放在一起。

## 打开源码

用 Godot 4.8 导入 [Game/project.godot](Game/project.godot)，等待资源导入完成，按 **F5** 运行 [Game/Set.tscn](Game/Set.tscn)。纯 GDScript，标准版和 .NET 版编辑器均可使用，不需要安装插件。默认按 1600 × 900 设计，窗口按可用桌面缩放。保留 `Game/Book/.gdignore`，图片和文字从磁盘读取，避免打进资源包后无法替换。

以下命令在含有 `Game` 和 `tools` 的目录中，用 PowerShell 7 在 Windows 上运行。将 `$engine` 换成本机 Godot 4.8 控制台程序。仅从编辑器启动可以跳过这些命令。

```powershell
$engine = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
& $engine --headless --path Game --import
& $engine --path Game
```

存档目录为 `%APPDATA%\WalkOn_Retake`。早先的 `WalkOn` 工程另放，二者不共用存档。新工程和它导出的程序共用这份存档。切换工程版本前，可以单独备份上述目录。

## 导出程序

安装匹配的 Windows 4.8 导出模板。以下命令先导出带资源的程序，再复制外置内容、说明和许可文件。请选一个新目录，避免覆盖在试玩版里改过的文件。

```powershell
& ./tools/release.ps1 -Engine $engine -Destination Distribution
& ./tools/verify.ps1 -Executable Distribution/WalkOn2.exe
& ./tools/verify.ps1 -Executable Distribution/WalkOn2.exe -OpenGL
```

如果手上只有单独的模板，第一条命令加 `-Template "完整路径\windows_release_x86_64.exe"`。用纯 GDScript 的官方发布模板即可。脚本临时填入导出预设，结束后恢复原值。只改了外置资料，使用 `-DataOnly`。想保留目标目录里的内容，只更新程序，使用 `-BuildOnly`。目标目录下已有的同名内容如果被替换，脚本会把先前的 `Book` 文件存到 `dev/before-build`。目标中独有的文件不会被清除。

普通程序默认用 Godot Mobile 渲染器。若驱动不支持，试一下 `.\WalkOn2.exe --rendering-method gl_compatibility --rendering-driver opengl3`。

## 运行检查

```powershell
& ./tools/play.ps1 -Engine $engine -Mode rules -Headless
& ./tools/play.ps1 -Engine $engine -Mode routes -Headless
& ./tools/play.ps1 -Engine $engine -Mode motion -Headless
& ./tools/play.ps1 -Engine $engine -Mode types -Folder types -Size 1280x720 -Timeout 485
& ./tools/play.ps1 -Engine $engine -Mode complete -Folder walkthrough -Timeout 300
& ./tools/play.ps1 -Engine $engine -Mode mouse -Folder mouse -Timeout 300
& ./tools/play.ps1 -Engine $engine -Mode phonecase -Folder calls
& ./tools/play.ps1 -Engine $engine -Mode edit -Folder authors
```

- `rules` 试错配置、七种可恢复的操作、受损存档回退和小桌面窗口尺寸。`routes` 走三种工种、三种问法和三种晚饭安排的组合，另有三趟支线。检查不同进度的存读往返、六个人对六样物件的说法、216 种电话排列。
- `types` 让引擎用项目字体排版，检查标准字和大字。`motion` 用九种模拟帧率检查步态、落脚和重播。
- `complete` 通过输入事件走到片尾，`mouse` 只用鼠标，`phonecase` 检查电话回放和不同回答。`edit` 把 `Book` 复制到独立的测试目录后，才会试写入、换图、撤销和无效修改。
- `gear`、`tray`、`seating`、`council`、`scenes`、`sheets`、`roomtest`、`prints` 和 `pivot` 可按需要单独检查音效、抽屉、摆饭、二〇三、分镜、菜单、各地点和步态。
- 默认日志和截图在 `dev`，测试存档分目录放在 `rep-模式名`，避免覆盖正常进度。`verify.ps1` 另起测试配置，先启动导出的游戏检查封面和音频释放，再从头走到结尾。脚本检查可以发现断路和文字溢出，实际节奏还需要初次接触故事的玩家来判断。

## 录制与打包

录制可选。需要有 H.264 与 AAC 编码能力的 FFmpeg，以及 Python 3.10 或更新版。Godot 自己逐帧录制。短版和长版都按原帧率剪辑，保留现场声，片段之间省略了一段路程和部分对白。三个未压成 MP4 的录制文件大约占 3.1 GiB。修改对白长度后，请参照日志里的 `TAKE` 起止帧校正 `tools/reel.py` 的剪辑点。

```powershell
foreach ($take in "opening","negative","dailies") {
    & ./tools/play.ps1 -Engine $engine -Mode $take -Folder masters -Movie -Hz 60 -Size 1600x900 -Timeout 900
}
python tools/reel.py --ffmpeg ffmpeg
```

用 `python tools/pack.py --extract-check` 分别生成 Windows 包和源码包、校验文件 `SHA256SUMS.txt`。脚本对照源文件，验证压缩包并解压到 `dev` 的新目录，逐文件核对。打包仅需要标准库。Windows 包从 `Distribution` 取程序和外置内容，不带开发测试目录。

## 接手时从哪里读起

| 想改什么 | 对应文件 |
| --- | --- |
| 阅读、验证、保存 | `src/book.gd`、`fields.gd`、`save_check.gd`、`story.gd` |
| 漫画构图、气泡和角色动作 | `ink.gd`、`balloons.gd`、`actor.gd`、`street.gd` |
| 剪片、抽屉、饭桌、录音、纸条 | `cutting.gd`、`supper.gd`、`room203.gd`、`reel.gd`、`calls.gd`、`benches.gd` |
| 地图、笔记、读档、片尾 | `notebook.gd`、`pages.gd` |
| 混音和现场编辑 | `booth.gd`、`author.gd`、`gallery.gd`、`copydesk.gd` |
| 启动和输入 | `main.gd` |
| 测试与录制 | `Game/tests`、`tools` |

脚本位于 `Game/src`。20 份分场文本在 `Game/Book/lines`，13 份数据在 `Game/Book/data`。现场编辑可以替换常用内容。增加房间规则、谜题算法、镜头行为仍要修改脚本。

## 素材说明

雨棚里的海报是项目提供的原图，保留原签名。其余新插图用 OpenAI 图像工具制作。项目的 Sound 配乐和部分环境、动作声音沿用，五个高跟鞋落地声另存于 `Book/sound`。图像和声音的制作记录在 `Design`。Godot 和 Noto Sans SC 的许可说明在 `Legal`。工程中提供的参考图没有附带公开发行许可，向外发行前请核实授权或替换，并修改片尾说明。
