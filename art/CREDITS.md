# 零号航线 · 美术与声音来源

## 原创内容

雨燕号、夜隼号、鹗号、拦截机、守望者、空间站和引航设施由项目内的 `tools/forge/` 脚本建模。Godot 使用分部件的 glTF 网格和自定义着色器。标志、仪表、粒子、护盾和航道布局均为项目原创。机库背景 `src/view/hangar.png` 由 OpenAI 图像生成工具为本项目生成，按 OpenAI 输出内容条款使用。航行与交火时的飞船、天体、石块、站体和特效均由游戏运行时渲染。

配乐《日蚀线》《港湾》、引擎和交互音效由 `tools/score.py` 与 `src/flight/sound.gd` 用振荡器、滤波器和噪声合成，无外部录音采样。

## 地球与月球

| 文件 | 来源 |
| --- | --- |
| `sky/august.jpg` | [NASA Earth Observatory, Blue Marble Next Generation](https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/)，2004 年 8 月，含地形及水深数据。NASA / Reto Stöckli、Robert Simmon。[源图](https://assets.science.nasa.gov/dynamicimage/assets/science/esd/eo/images/bmng/bmng-topography-bathymetry/august/world.topo.bathy.200408.3x5400x2700.jpg?w=5400&h=2700&fit=clip) |
| `sky/night.jpg` | [NASA Earth Observatory, Black Marble 2016](https://assets.science.nasa.gov/content/dam/science/esd/eo/images/imagerecords/144000/144898/BlackMarble_2016_01deg.jpg)，Suomi NPP / VIIRS 夜光观测。 |
| `sky/weather.jpg` | NASA EOSDIS [Global Imagery Browse Services (GIBS)](https://www.earthdata.nasa.gov/eosdis/science-system-description/eosdis-components/gibs) 通过 NASA LANCE 提供的 NOAA-20 VIIRS 真彩色反射率观测，2024-09-18。[WMS 原始请求](https://gibs.earthdata.nasa.gov/wms/epsg4326/best/wms.cgi?SERVICE=WMS&REQUEST=GetMap&VERSION=1.1.1&LAYERS=VIIRS_NOAA20_CorrectedReflectance_TrueColor&STYLES=&SRS=EPSG:4326&BBOX=-180,-90,180,90&WIDTH=7168&HEIGHT=3584&FORMAT=image/jpeg&TIME=2024-09-18) |
| `sky/lroc_color_2k.jpg`、`sky/ldem_3_8bit.jpg` | [CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/)，NASA's Scientific Visualization Studio。使用月球勘测轨道飞行器的 [LROC 颜色图](https://svs.gsfc.nasa.gov/vis/a000000/a004700/a004720/lroc_color_2k.jpg) 和 [LOLA 地形图](https://svs.gsfc.nasa.gov/vis/a000000/a004700/a004720/ldem_3_8bit.jpg)。游戏夸大了月球的视直径。 |

按 [NASA 媒体使用指南](https://www.nasa.gov/nasa-brand-center/images-and-media/) 使用公开科学影像。游戏将不同时期的图层合成，单独处理云影、光照和大气散射。画面经艺术处理，不用于观测，相关机构未参与本项目或为其背书。

## 材质与扫描模型

下列 Poly Haven 资产均按 [CC0 1.0](https://polyhaven.com/license) 发布。保留原始比例和纹理坐标，在运行时重新缩放、照明并组合材质。

- [Moon Rock 02](https://polyhaven.com/a/moon_rock_02)、[03](https://polyhaven.com/a/moon_rock_03)、[05](https://polyhaven.com/a/moon_rock_05)、[06](https://polyhaven.com/a/moon_rock_06) 的 1K glTF。Greg Zaal、Rico Cilliers 拍摄，Jenelle van Heerden 处理。
- Rob Tuytel 的 [Blue Metal Plate](https://polyhaven.com/a/blue_metal_plate) 1K 漫反射与 OpenGL 法线贴图，分别用于 `ships/patina.jpg` 和 `ships/grain.jpg`。
- Rob Tuytel 的 [Rock 06](https://polyhaven.com/a/rock_06) 1K OpenGL 法线贴图，用于 `stones/fissures.jpg` 的近景岩层细节。

## 字体与引擎

- [Noto Sans CJK SC](https://github.com/notofonts/noto-cjk) © 2014–2021 Adobe。按 SIL Open Font License 1.1 精简字符集并更名为 ZLDeck，见 [许可](type/Noto-LICENSE.txt)。
- [Barlow Condensed SemiBold](https://github.com/jpt/barlow) © 2017 The Barlow Project Authors。按 SIL Open Font License 1.1 使用，见 [许可](type/Barlow-LICENSE.txt)。
- [Godot Engine](https://godotengine.org/license/) 4.7.2，MIT 许可。游戏内的飞行手册包含引擎和依赖项的许可文本。
