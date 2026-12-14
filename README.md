# ZEROLANE · 零号航线

一款正在规划的原创单机太空游戏。你驾驶自己的飞船，在空间站之间运货、探索，在变化的市场里寻找下一条赚钱的航线。

**当前进度**　已接通船坞改装和三道航标的单程试飞。交易、碰撞和手动泊入尚未实现。首发目标为 macOS，优先照顾低配置电脑，支持离线游玩。

## 第一个可玩场景

从空间站背光面出发，穿过稀疏的小行星带。转弯时，蓝色行星从站体背后升起，远处的暖色引航灯带你回到泊位。第一版只验证飞行手感、画面和性能。

- [架构、美术与性能预算](docs/design.md)
- [云端开工步骤与验收清单](docs/cloud.md)

## 开发路线

| 阶段 | 交付物 | 通过条件 |
|---|---|---|
| M0 | 可启动的 Godot 工程 | 云端无界面启动、退出和自动测试通过 |
| M1 | 一条往返试飞路线 | 可以飞回泊位，有固定路线截图及性能记录 |
| M2 | 两座站之间的交易 | 接单、买货、飞行、交货、存档、重载后账目一致 |
| M3 | 会变化的星系 | 商船到港改变库存和价格，远近模拟切换不重复结算 |

先完成单星系体验。多人联机、无缝降落星球和大规模银河模拟留到后续评估。

## 船坞预览

使用 Godot 4.7.2，首次使用先在仓库根目录执行 `godot --headless --import`，再运行 `godot --path .`。拖动旋转，滚轮缩放，点击右侧模块切换装配。性能数字为设计示例。空格键切换纯预览。飞船由项目代码实时生成，机库采用静态背景。

素材记录：`src/view/hangar.png` 由 OpenAI 图像生成工具为本项目生成，按 OpenAI 输出内容条款使用，无第三方素材。

- 组合与重置检查：`godot --headless --script tests/dock.gd`
- Linux 图形环境截图：`mkdir -p build && ZEROLANE_CAPTURE_DIR="$PWD/build" godot --path . -- --capture`

## 07 号航道试飞

在船坞按 Enter 离港。W 加速，S 减速，空格刹车。鼠标或 A、D 控制转向，上下方向键控制俯仰。按 R 重新起飞，Esc 直接回船坞并保留装配。依次飞过三道橙色航标即可完成计时。小行星和空间站仅作视觉参照。

自动试飞和手动驾驶共用 60 Hz 飞行逻辑。前 4 秒换翼、挂货舱，其后 14 秒自动飞行。机翼、引擎和货舱影响转向率或速度上限。音效由程序合成。星空、行星、航标、空间站和小行星均由项目代码生成。

在完成资源导入后，从仓库根目录运行：

```sh
godot --headless --script tests/dock.gd
godot --headless --script tests/flight.gd
godot --headless --script tests/launch.gd
godot --headless --fixed-fps 30 -- --demo
# 以下两条需要图形环境
godot --path . -- --demo
mkdir -p build
godot --write-movie "$PWD/build/flight.avi" --fixed-fps 30 -- --demo
```

Godot 4.7.2、云端 Linux、Compatibility 渲染器验证。录制使用固定帧率，实际性能和 Mac 操作手感待测。
