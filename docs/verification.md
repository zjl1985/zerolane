# 0.4.0 · 近地星域验证记录

## 环境与范围

- 云端 Debian 13，x86-64。使用环境已有的 Godot 4.7.2 标准版，完整版本为 `4.7.2.stable.official.ed1daf0bf`。Linux 可执行文件 SHA-256 为 `8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e`。
- 安装时从 [官方发布页](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) 获取对应系统的标准版，按发布页提供的校验和检查压缩包，解压并将可执行文件以 `godot` 加入 PATH。运行 `godot --version` 核对版本。
- 打包另需同版本 `Godot_v4.7.2-stable_export_templates.tpz`。本次使用的官方导出模板 SHA-256 为 `f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011`。可在编辑器的「管理导出模板」中从文件安装。日常开发无需导出模板。
- Compatibility 渲染器。固定 1440 × 810 设计画布，窗口可缩放。高画质使用 2× MSAA。流畅模式降低三维分辨率、模型细节和远处岩石密度，保留全分辨率仪表。
- 云端没有独立 GPU。原生画面用 X11、Mesa llvmpipe，浏览器用 Chromium 156、WebGL 2 和 SwiftShader。这里只验证逻辑、构图、画面输出及操作链路。[目标硬件的帧率、显存与内存预算](design.md)仍需实测。

## 自动测试

在工程根目录执行 `python3 tools/verify.py`。只依赖 Python 标准库和 Godot，支持通过环境变量 `GODOT` 指定可执行文件。脚本执行资源导入、无界面编辑器启动、以下十二组测试和三个启动检查。测试使用独立账本，不覆盖正常存档。已对不含旧导入缓存的 Git 文件快照重新执行整组检查。

| 脚本 | 通过的检查 |
| --- | --- |
| `tests/run.gd` | 6 种模拟显示频率下的 60 Hz 物理步进、128 种载货进场组合、错过航标后重新进场、舱壁与航标碰撞 |
| `tests/dock.gd` | 8 种装配与重置 |
| `tests/flight.gd` | 静止、加速、限速、刹车和 12 组航标路线 |
| `tests/trade.gd` | 12 趟存档交货、退款、升级、近岩碰撞和 30 组进港参数 |
| `tests/freight.gd` | 装船、禁止超载拆舱、两港往返、交货、读档后余额 3,232 CR |
| `tests/launch.gd` | 8 种装配下离港、重飞和返港的相机与场景状态 |
| `tests/escort.gd` | 8 种装配通关、货船或玩家损毁、护盾、补给、撞击、写入失败回滚与防止重复结算 |
| `tests/carrier.gd` | 通过游戏的按键、鼠标和模拟多点触控进入战斗、暂停、失败、重试、结算、买船、切换、兼容旧存档与再次出港 |
| `tests/arsenal.gd` | 三种武器各三级单独通过整局护航。核对射程、射速、连锁、范围、削盾、过热、切换冷却、费用、存档校验及回滚 |
| `tests/sector.gd` | 自由转向、翻滚、加力、配电、遮挡、碰撞、脱离战斗、自定航点、四次无开火打捞、三次全据点巡航、混合货运和重复结算保护 |
| `tests/routes.gd` | 从两个港口出发，按固定随机种子测试 230 处自定终点。单独驱动飞行控制器，排除战斗干扰。检查绕行、近障碍终点拦截与到达速度 |
| `tests/patrol.gd` | 通过输入事件操作工坊、星图、调高、取消、触控驾驶、战斗、结算、升级、暂停、重飞和放弃 |

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/run.gd
godot --headless --path . --quit-after 120
godot --headless --fixed-fps 30 -- --demo
godot --headless --fixed-fps 30 -- --checkride
```

### 数值复测

使用初始雨燕号，分别锁定一种一级武器。依次清理废弃中继站、裂谷深处和王冠哨所，收齐白沙残骸四个补给箱，到远岬站靠泊。三趟均击落 8 架，无碰撞。命中次数只计直接命中，连锁和范围伤害不作为额外发射。

| 武器 | 模拟用时 | 直接命中 / 开火 | 净收益 |
| --- | ---: | ---: | ---: |
| 星流 | 90.3 秒 | 261 / 280 | 3,270 CR |
| 棱镜 | 86.8 秒 | 112 / 112 | 3,270 CR |
| 日冕 | 78.8 秒 | 38 / 41 | 3,270 CR |

三处据点共 2,525 CR，白沙残骸共 700 CR，每个额外补给 45 CR。手动驾驶、换装与路线选择都会影响时间和实际拾取量。路线专项测试中，17 处终点离障碍过近，213 条有效路线全部到达，其中 112 条需要绕行。

另用初始 2,400 CR 做了一趟 30 吨货运。买货后余额 540 CR。先减速原港靠泊，验证保留运单。再次出港，回收四个补给箱，到对港返还 1,860 CR 货款、支付 1,020 CR 利润及 700 CR 打捞费。余额达到 4,120 CR，购入夜隼号后为 1,120 CR。测试还覆盖了写盘失败、重试、拒绝超载拆舱和重复领款保护。

## 实机画面与录像

以下命令需要可用的图形环境。转码需带 libx264 和 AAC 的 FFmpeg 与 ffprobe。

```sh
# 自由巡航
godot --script tests/sector_capture.gd -- --shots
godot --write-movie "$PWD/build/sector.avi" --fixed-fps 30 --script tests/sector_capture.gd
python3 tools/highlights.py --sector

# 编队护航与航标货运
godot --script tests/stills.gd -- --shots
godot --script tests/freight.gd -- --shots
godot --write-movie "$PWD/build/escort.avi" --fixed-fps 30 -- --checkride
python3 tools/highlights.py
```

- [自由巡航](orbit.jpg)、[武器工坊](workshop.jpg)、[自定航点](chart.jpg)取自 Godot 视口。机库背景为静态图。预览船体、出港、地球、月球、空间站、小行星、无人机、补给和仪表均由游戏实时绘制。
- `tests/sector_pilot.gd` 用普通控制指令驾驶夜隼号，装巡弋前掠翼、双联增压引擎、内置货舱，动力一级。星流一级，棱镜和日冕二级。测试预置这些装备，独立于玩家账本。18 秒连续录像共 1,080 个物理步、540 帧。自动驾驶在两处据点间切换武器和配电，开火 36 次，击落 5 架。结束时 1,095 CR 尚未靠港结算。
- 自由巡航视频保留游戏原速和声音，只裁掉结束录制的多余帧，在最后 0.4 秒淡出音频。固定帧率录制允许渲染比播放更慢。云端软件渲染录制约用时 4 分钟。
- 另保留 0.3.0 的[日蚀线护航](eclipse-line.jpg)整局录像，2,808 帧，93.6 秒，包含结算停留。控制器 `src/mission/checkride.gd` 负责移动、选敌、开火和防护。该次默认配置击退 17 架、回收 3 份补给、货船剩余耐久 67%、评级 A、报酬 1,543 CR。无参数的 `tools/highlights.py` 可从护航录像另制七段原速剪辑。

## 导出与浏览器试玩

```sh
godot --headless --import
mkdir -p build/web
godot --headless --export-release Web
godot --headless --export-release Linux
godot --headless --export-release macOS
godot --headless --export-release Windows
(cd build && zip -q -5 Zerolane-linux.zip Zerolane.x86_64)
(cd build && zip -q -5 Zerolane-Windows.zip Zerolane.exe)
```

- Linux 发布版为内嵌资源包的 x86-64 可执行文件。已执行 `build/Zerolane.x86_64 --headless --fixed-fps 30 -- --checkride`。
- Windows 发布版为 x86-64，检查了 ZIP 内程序和内嵌资源包。未签名，未在 Windows 上运行。
- macOS 包为 Universal，校验过包标识、执行权限、内嵌资源、x86-64 和 arm64 切片。使用 Godot 临时签名，未经 Apple 公证。未在 macOS 上运行。
- Web 发布版为单线程 WebAssembly，需要 WebGL 2。单独预览可用 `python3 -m http.server 8080 --directory build/web`。Chromium 已检查买武器、出港、改道、暂停、返港、刷新页面后保留购置记录、再次出港和战斗。另用 844 × 390 模拟横屏触控，检查手册、工坊、购买日冕、巡航、星图选点、配电、暂停和返港。尚未用实体手机测试。
- 集成试玩页需要先生成 Web 版和 `tests/sector_capture.gd` 的截图。安装 Python 的 `aiohttp` 后执行 `python3 tools/preview.py --serve`，访问本机 3000 端口。游戏数据在点击「开始试玩」后加载，压缩传输约 45 MB。存在视频或原生包时会自动列出。服务按文件清单开放下载，支持分段播放。未安装服务器依赖时仍可单独运行游戏。

### 文件与播放复查

在本机服务上用 390、1024 和 1410 像素宽的窗口检查相册、放大显示与两种录像入口。以 Chromium 下载七份文件，另用浏览器内存链接保存一次移动版视频，下载副本的 SHA-256 均与原件相同。两份自由巡航视频通过完整解码检查，音频为 48 kHz 立体声 AAC。四个 ZIP 均检查过完整性。

| 内容 | 尺寸与时长 | 本次文件大小 |
| --- | --- | --- |
| 高清自由巡航 | 1440 × 810，18 秒 | 23.0 MB |
| 移动版及其 ZIP | 960 × 540，18 秒 | 各 4.0 MB |
| 完整护航（0.3.0） | 1440 × 810，93.6 秒 | 75.4 MB |
| Linux | x86-64 | ZIP 62.6 MB |
| macOS | Universal | ZIP 94.7 MB |
| Windows | x86-64 | ZIP 72.4 MB |

## 再制作资产

[资产与许可证](../art/CREDITS.md)随工程分发。下列命令会重建对应运行时文件。重新生成后再执行导入和测试。

```sh
for model in fleet kestrel convoy warden port terminal slip salvage; do
  blender --factory-startup --background --python-exit-code 1 --python "tools/forge/$model.py"
done
python3 tools/score.py
python3 tools/subset_font.py /path/to/NotoSansCJK-Regular.ttc
```

本次使用 Blender 4.3.2。用 `tools/forge/salvage.py` 重新生成的中继站与补给舱 GLB 已与工程内文件逐字节比较。合成声音使用 NumPy、SciPy 与带 libvorbis 的 FFmpeg。生成 ZLDeck 使用 fontTools 及 Noto Sans CJK 的常规字重字体合集。新增中文界面文本后需要重新生成字体子集。

## 当前边界

当前可探索一个近地星域。两港贸易采用合约报价。自由巡航没有强制边界，星图显示两港周围区域。每次离港据点和补给重置，飞行中的位置、临时航点和战斗进度不跨局保存。编队护航和三道航标航道各自使用独立的路线。

领航按主要岩石和设施的简化碰撞体计算路径，找不到路线时可改换高度或手动飞行。远处碎屑、细支架和背景交通不参与碰撞。后续优先在真实 Windows、Mac 和手机上校准操作、帧耗时和画质档位。
