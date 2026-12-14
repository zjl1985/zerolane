# 0.3.0 · 日蚀线验证记录

## 环境与范围

- 云端 Debian 13，x86-64。使用环境已有的 Godot 4.7.2 标准版，完整版本为 `4.7.2.stable.official.ed1daf0bf`。Linux 可执行文件 SHA-256 为 `8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e`。
- 安装时从 [官方发布页](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) 获取对应系统的标准版，按发布页提供的校验和检查压缩包，解压并将可执行文件以 `godot` 加入 PATH。运行 `godot --version` 核对版本。
- 打包另需同版本 `Godot_v4.7.2-stable_export_templates.tpz`。本次使用的官方导出模板 SHA-256 为 `f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011`。可在编辑器的「管理导出模板」中从文件安装。日常开发无需导出模板。
- Compatibility 渲染器。固定 1440 × 810 设计画布，窗口可缩放。高画质使用 2× MSAA。流畅模式降低三维分辨率、模型细节和远处岩石密度，保留全分辨率仪表。
- 云端没有独立 GPU。原生画面用 X11、Mesa llvmpipe，浏览器用 Chromium 156、WebGL 2 和 SwiftShader。这里只验证逻辑、构图、画面输出及操作链路。[目标硬件的帧率、显存与内存预算](design.md)仍需实测。

## 自动测试

在工程根目录执行 `python3 tools/verify.py`。只依赖 Python 标准库和 Godot，支持通过环境变量 `GODOT` 指定可执行文件。脚本执行资源导入、无界面编辑器启动、以下八组测试和三个启动检查。测试使用独立账本，不覆盖正常存档。已对不含旧导入缓存的 Git 文件快照重新执行整组检查。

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

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/run.gd
godot --headless --path . --quit-after 120
godot --headless --fixed-fps 30 -- --demo
godot --headless --fixed-fps 30 -- --checkride
```

## 实机画面

以下命令需要可用的图形环境。第一条跳过中间绘制帧，在固定任务时刻从游戏视口截取船坞、购舰预览和 24 张护航画面。第二条检查货运、进港和结算。第三条逐帧完整录制控制器驾驶的一局护航。第四条依赖带 libx264 和 AAC 的 FFmpeg、ffprobe，生成原速短片、移动版、移动版 ZIP 和整局 MP4。

```sh
godot --script tests/stills.gd -- --shots
godot --script tests/freight.gd -- --shots
godot --write-movie "$PWD/build/escort.avi" --fixed-fps 30 -- --checkride
python3 tools/highlights.py
```

- [实机截图](eclipse-line.jpg)取自第一波拦截。机库背景为静态图。预览船体、出港、地球着色、岩石、战斗、空间站、进港和仪表均由 Godot 实时绘制。
- 录制控制器 `src/mission/checkride.gd` 发出移动、选敌、开火和防护指令。模拟、镜头和音效按正常逻辑运行，不写生涯存档。录像保留原速和原声。整局 2,808 帧，固定每秒 30 帧，共 93.6 秒，包含结算停留。默认配置击退 17 架、回收 3 份补给、货船剩余耐久 67%、评级 A、报酬 1,543 CR。
- 18 秒片段共 540 帧，取自同局七段画面。固定帧率录制允许渲染比播放更慢。云端软件渲染的录制用时约 23 分钟，不能据此宣称硬件能实时跑到 30 FPS。

## 导出与浏览器试玩

```sh
godot --headless --import
mkdir -p build/web
godot --headless --export-release Web
godot --headless --export-release Linux
godot --headless --export-release macOS
(cd build && zip -q -5 Zerolane-linux.zip Zerolane.x86_64)
```

- Linux 发布版为内嵌资源包的 x86-64 可执行文件。已执行 `build/Zerolane.x86_64 --headless --fixed-fps 30 -- --checkride`。
- Mac 包为 Universal，校验过包标识、执行权限、x86-64 和 arm64 切片。使用 Godot 临时签名，未经 Apple 公证。未验证 Gatekeeper、Retina、触控板和 Metal 性能。
- Web 发布版为单线程 WebAssembly，需要 WebGL 2。单独预览可用 `python3 -m http.server 8080 --directory build/web`。浏览器检查包含加载、切换机翼、护航出港、暂停、返回。使用 Chromium 模拟 844 × 390 横屏触控，测试手册、出港、暂停、返港。尚未用实体手机测试。
- 集成试玩页需要先生成 Web 版和 `tests/stills.gd` 的截图。安装 Python 的 `aiohttp` 后执行 `python3 tools/preview.py --serve`，访问本机 3000 端口。游戏数据在点击「开始试玩」后加载，压缩传输约 43 MB。存在视频或原生包时会自动列出。服务按文件清单开放下载，支持分段播放。未安装服务器依赖时仍可单独运行游戏。

### 文件与播放复查

通过本地服务在 390、1024 和 1410 像素宽的浏览器窗口检查相册与两种录像入口。以 Chromium 下载全部六份文件，另用浏览器内存链接保存一次小体积视频，下载副本的 SHA-256 均与原件相同。三份 MP4 可完整解码，音频为 48 kHz 立体声 AAC，结尾画面停留在结算页。三个 ZIP 均通过完整性检查。

| 内容 | 尺寸与时长 | 本次文件大小 |
| --- | --- | --- |
| 高清片段 | 1440 × 810，18 秒 | 22.2 MB |
| 移动片段及其 ZIP | 960 × 540，18 秒 | 各 3.9 MB |
| 完整护航 | 1440 × 810，93.6 秒 | 75.4 MB |
| Linux | x86-64 | ZIP 60.3 MB |
| macOS | Universal | ZIP 92.4 MB |

## 再制作资产

[资产与许可证](../art/CREDITS.md)随工程分发。下列命令会重建对应运行时文件。重新生成后再执行导入和测试。

```sh
for model in fleet kestrel convoy warden port terminal slip; do
  blender --factory-startup --background --python-exit-code 1 --python "tools/forge/$model.py"
done
python3 tools/score.py
python3 tools/subset_font.py /path/to/NotoSansCJK-Regular.ttc
```

本次使用 Blender 4.3.2，单独重建的 11 个 GLB 与工程内文件逐字节相同。合成声音使用 NumPy、SciPy 与带 libvorbis 的 FFmpeg。生成 ZLDeck 使用 fontTools 及 Noto Sans CJK 的常规字重字体合集。新增中文界面文本后需要重新生成字体子集。

## 当前边界

护航是一条可重复的编队路线。自由飞行与货运使用独立航道。贸易采用两港合约，尚无实时全星系库存。自由飞行使用近景岩石包围球、舱壁、航标、轮缘和站轴的近似碰撞，装饰支架和远处碎屑不参与碰撞。后续优先在真实 Mac 和手机上校准操作、帧耗时和画质档位。
