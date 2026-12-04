# FNF-PE_RealQuickJs_Engine ![status: beta](<https://img.shields.io/badge/status-beta-orange?logoColor=black>)

> 代替傻逼开发的 [PE-QuickJs-Engine](<https://GitHub.com/rongtang2026/PE-QuickJs-Engine>)，烂完了还敢发，态度还恶劣。

![Haxe: 4.3.2](<https://img.shields.io/badge/Haxe-4.3.2-orange?logoColor=black>)
![JavaScript: ES2022](<https://img.shields.io/badge/JavaScript-ES2022-f7df1e?logo=JavaScript&logoColor=black>)

![archived: IDK](<https://img.shields.io/badge/archived-IDK-lightgrey?logoColor=black>)

[![license: Apache--2.0](<https://img.shields.io/badge/license-Apache----2.0-green?logoColor=black>)](#)
![license: MIT](<https://img.shields.io/badge/license-MIT-blue>)

[![Platform](<https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-lightgrey.svg>)](#)

> [!NOTE]
> 基于 [Psych Engine 1.0.4](<https://GitHub.com/ShadowMario/FNF-PsychEngine/releases/tag/1.0.4>)

> [!CAUTION]
> 本项目是讽刺向作品，用于证明&嘲讽 [rongtang2026/PE-QuickJs-Engine](<https://GitHub.com/rongtang2026/PE-QuickJs-Engine>)
>
> 同样 100% LLM 但是做的就是比 Ta 好

主要功能：让 **0.6.3 / 0.7.3 年代的 mod 可以直接在新版 PE 上运行**
（前辈：[NovaFlare Engine](<https://GitHub.com/NovaFlare-Engine-Concentration/FNF-NovaFlare-Engine>)），同时在
**保留 Lua** 的前提下支持 JavaScript。

JS 运行分 **转译器** 和 **解释器** 两个版本（对应游戏内 `jsEngine` 设置：`Troll` / `QuickJS`）—— 针对 [rongtang2026/PE-QuickJs-Engine](<https://GitHub.com/rongtang2026/PE-QuickJs-Engine>)

使用 `QuickJS` 作为 `JavaScript` 脚本解释器 （ FNF圈根本没有用JS作为脚本的引擎和开发者 ）、违反开源协议，给 `LuaJit`  **一脚踢飞** 。

| `jsEngine` | 实现 | 源码 |
|---|---|---|
| `Troll`（默认） | luaJit | [`source_body/body/psychlua/FunkinJS.hx`](source_body/body/psychlua/FunkinJS.hx) |
| `QuickJS` | QuickJS-NG | [`source_body/body/jsruntime/`](source_body/body/jsruntime/) |

---

## 本页导航

- [特色速览](#特色速览)
  - [设置界面整理](#设置界面整理)
  - [旧版行为（0.6.3 兼容）](#旧版行为063-兼容)
  - [Graphics 新增项](#graphics-新增项)
  - [FPS 控制器](#fps-控制器)
  - [加载内容跳过](#临时加载内容跳过)
- [切换引擎](#切换引擎)
- [Lua 伪装引擎版本](#lua-伪装引擎版本)
- [崩溃屏](#崩溃屏)
- [仓库结构](#仓库结构)
- [文档](#文档)
- [构建](#构建)
- [参与者](#参与者)
- [致谢与许可](#致谢与许可)

---

## 特色速览

### 设置界面整理

被高度整理过的设置界面（抱歉这里面带点私人恩怨 —— WQ）：

<table>
  <tr>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/6314a107-0817-4a29-89c1-21fce1553483" alt="设置界面 1"></td>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/12630206-373c-4c84-ad0c-8b801cf1ba24" alt="设置界面 2"></td>
  </tr>
</table>

### 旧版行为（0.6.3 兼容）

<img width="552" src="https://GitHub.com/user-attachments/assets/5b624ee5-6617-42e4-b20a-eae0ff31dc5a" alt="旧版行为选项">

 `Options → Gameplay` 代码 [`ClientPrefs.hx`](source_body/body/backend/ClientPrefs.hx) 的 `compatLegacyUI` / `compatLegacyHealth` / `compatLegacyIcons`。

#### 启用旧版 UI

将 PE 1.0.4 的新版 UI 还原旧版。

新版 UI 会把 `camHUD` 里的血条等组件打入 `uiGroup`，导致旧 Lua 中"设置显示图层" 出现问题：

| 1.0.4 默认 | 启用后 |
|---|---|
| <img width="300" src="https://GitHub.com/user-attachments/assets/c5d2f155-5a96-4bb1-885e-7cd1981c5f33" alt="错乱 1"> | <img width="300" src="https://GitHub.com/user-attachments/assets/04487bea-16bc-419f-acd9-14a5bb6175ae" alt="修复 1"> |
| <img width="300" src="https://GitHub.com/user-attachments/assets/3670e068-c205-4748-9066-6f90071f3474" alt="错乱 2"> | <img width="300" src="https://GitHub.com/user-attachments/assets/7901d6c4-7a57-4721-ab96-8544c048888e" alt="修复 2"> |

本质摊平 `uiGroup` [`states/PlayState.hx`](source_body/body/states/PlayState.hx) ，让 Lua 能按 member 索引排序。

#### 启用旧版血量增加

<img width="534" src="https://GitHub.com/user-attachments/assets/ad7c65e0-6a2e-4799-83e8-b538c2707d17" alt="启用旧版 UI">

没什么好说的，就是把血量增加改回 `0.6.3` 版本的 `0.023`（`1.15%`）。代码 [`states/play/PlayStateJudge.hx`](source_body/body/states/play/PlayStateJudge.hx)：`if (ClientPrefs.data.compatLegacyHealth) ps.health += 0.023 * ps.healthGain;`

#### 启用旧版小图标裁剪

<img width="420" src="https://GitHub.com/user-attachments/assets/38ec7c08-94d9-4e19-9dd4-60fdd0cb087b" alt="启用旧版血量增加">

对复杂的小图标，PE 1.0.4 会出现裁切问题，启用后会回退为 0.6.3 版本的裁剪 [`objects/HealthIcon.hx`](source_body/body/objects/HealthIcon.hx)。

| 1.0.4 默认 | 启用后 |
|---|---|
| <img width="91" src="https://GitHub.com/user-attachments/assets/3541c329-aa34-41f2-a5ac-ffd5f419d6ef" alt="裁错 1"> <img width="91" src="https://GitHub.com/user-attachments/assets/47f94b1d-3bd0-482b-bc47-0b7e9a643d60" alt="裁错 2"> | <img width="91" src="https://GitHub.com/user-attachments/assets/fcb02967-f06f-4617-aea8-0d503cb6ae5f" alt="修复 1"> <img width="91" src="https://GitHub.com/user-attachments/assets/711530be-46c7-4462-8f3f-b94110b7c023" alt="修复 2"> |

### Graphics 新增项

<img width="574" src="https://GitHub.com/user-attachments/assets/9a0006e5-ec9c-4060-b327-4eff32580317" alt="Graphics 新增项">

| 选项 | 字段 | 作用 |
|---|---|---|
| `Stream Audio` | `streamAudio` | 允许音频边加载边播放，稍缓解 Freeplay 预览歌曲时的卡顿（ [`Paths.streamSound`](source_body/body/backend/Paths.hx)） |
| `Segmented Loading` | `segmentedLoading` | 分段加载，缓解 PlayState 一次加载负载过重导致卡住（ `LoadingState.dispatchSegment()`） |
| `Clear Old Textures` | `clearOldAssets` | 清理一些不需要的材质，缓解内存问题；但是下一首加载会略慢，实际作用有限 |
| `Draw Framerate` | `drawFramerate` | 游戏**绘画**帧数（10–240） |
| `Upd. Framerate` | `updateFramerate` | 游戏**计算**帧数（60–240）|
| `Window Size` | `windowScale` | 窗口大小快捷缩放，当然不影响手动缩放 |

对的，和 NF 一样**把计算帧和绘画帧拆开了**：

<table>
  <tr>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/c525eb5b-4569-47f1-a11e-b45c865c76a5" alt="Draw / Upd Framerate"></td>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/224370ef-5304-4959-914e-d6154055b2f6" alt="NF 同期项"></td>
  </tr>
</table>

> PS：和 NF 一起过来的还有右边这个功能，具体看 NF 1.2.5 的更新报告吧 nwn

### FPS 控制器

压轴 —— **可观测宇宙内 FNF 圈最好玩的 FPS 显示**：可以调整位置，还能自定义其他界面，以及自定义其他界面显示内容（默认 `F3` 切换）。

<img width="940" src="https://GitHub.com/user-attachments/assets/90da6c71-fff6-435c-9fea-bddb1140ae7f" alt="FPS 控制器主界面">
<img width="802" src="https://GitHub.com/user-attachments/assets/48e4d958-a48d-45eb-94d9-c8c8d3d5e228" alt="FPS 控制器设置项">

<table>
  <tr>
    <td><img width="168" src="https://GitHub.com/user-attachments/assets/3965d908-2625-45c1-8bd8-a539679c655a" alt="FPS 1"></td>
    <td><img width="247" src="https://GitHub.com/user-attachments/assets/451c04b9-d187-4d67-bf3a-c649af980169" alt="FPS 2"></td>
    <td><img width="246" src="https://GitHub.com/user-attachments/assets/e6bcf277-c672-43b0-90c1-e8aa5255b2e1" alt="FPS 3"></td>
    <td><img width="157" src="https://GitHub.com/user-attachments/assets/bb391cd3-85b0-4e90-9baa-aee5ec7e4e44" alt="FPS 4"></td>
    <td><img width="287" src="https://GitHub.com/user-attachments/assets/2d6a591b-48f0-4722-8f19-665bf5bfd88e" alt="FPS 5"></td>
  </tr>
</table>

[`debug/FPSCounter.hx`](source_body/body/debug/FPSCounter.hx) 与 [`options/FpsPositionState.hx`](source_body/body/options/FpsPositionState.hx)。

FPS显示的内容是不同模块拼起来的 —— 不同界面的 `compact:fps,mem`位置都是独立的，可以在 `ClientPrefs.fpsPages` 中找到具体数据。

可用选择名：

`fps` / `perf` / `mem` / `engine` / `game` / `audio` / `scripts` / `textures` / `chars` / `shaders`

DIY只要在 [`debug/fps/FpsSections.hx`](source_body/body/debug/fps/FpsSections.hx) 里编辑 `register()` 即可。

### 临时加载内容跳过

因为一次加载巨量贴图导致PE卡崩难受，只是想打谱子？ 又或者被拉跨优化的脚本拖垮帧数了吗？

<img width="940" src="https://GitHub.com/user-attachments/assets/b348d094-e000-45af-a777-b2c515b87eef" alt="加载内容跳过主界面">

Freeplay 进歌前会弹一次选择框，可以勾掉 **这一次** 不想加载的东西：

- **贴图分类**：`Stage` / `Characters` / `Arrows / notes` / `Note splashes` / `UI / icons / bars` / `Other images`
- **脚本**：按路径逐条勾选，或者限制脚本的计算资源。

当然被跳过加载的贴图并不会真的消失，游戏会使用一个透明贴图进行占位、保留原来的 frame 尺寸，应对判定和坐标跑偏。
[`backend/LoadSkip.hx`](source_body/body/backend/LoadSkip.hx) 与 [`LoadPickerSubState.hx`](source_body/body/substates/LoadPickerSubState.hx)。

**全跳过贴图演示**（注意：仍有部分贴图是必须加载的）：

<table>
  <tr>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/ca58fae8-9d4f-4b14-85be-9964692fbf96" alt="跳过贴图 1"></td>
    <td><img width="205" src="https://GitHub.com/user-attachments/assets/2c5a7f84-278f-456c-a2e9-ecbd6a38de7b" alt="跳过贴图 2"></td>
  </tr>
  <tr>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/f81ee1bf-ad87-4db4-9aec-fefb15545ee2" alt="跳过贴图 3"></td>
    <td><img width="250" src="https://GitHub.com/user-attachments/assets/46978880-edc8-420f-b410-186b41110f43" alt="跳过贴图 4"></td>
  </tr>
</table>

**全跳过脚本演示**（因为你背景也是脚本驱动的，所以标准结局）：

<table>
  <tr>
    <td><img width="470" src="https://GitHub.com/user-attachments/assets/44226abc-bee4-44b2-b748-9439eb82e67f" alt="跳过脚本 1"></td>
    <td><img width="335" src="https://GitHub.com/user-attachments/assets/f1772742-4876-4c63-98c6-fd06fa2106b0" alt="跳过脚本 2"></td>
  </tr>
  <tr>
    <td colspan="2"><img width="940" src="https://GitHub.com/user-attachments/assets/ffd83655-f434-4fca-a1ee-7e01aafe45b9" alt="跳过脚本 3"></td>
  </tr>
</table>

---

## 切换引擎

<img width="940" src="https://GitHub.com/user-attachments/assets/4d4ecddb-596d-4dda-9128-d7ba2e7181b6" alt="Switch Engine">

进入`Options → Switch Engine`，选择完后游戏会写入一段字符串到 exe 旁边的 `engine.txt` 文件中并自动退出。不同字符串代表不同引擎侧（方便引擎区分自己应启动哪个版本）：

| `engine.txt` | 侧 | 源码 | 资产 | mod |
|---|---|---|---|---|
| `body`（默认） | 本仓 fork | [`source_body/body/`](source_body/body/) | `assets/body/` | `mods/body/` |
| `vanilla` | Psych Engine 1.0.4 | [`source_vanilla/vanilla/`](source_vanilla/vanilla/) | `assets/1.0.4/` | `mods/1.0.4/` |
| `pe063` | Psych Engine 0.6.3 | [`source_063/pe063/`](source_063/pe063/) | `assets/0.6.3/` | `mods/0.6.3/` |

引导到不同引擎侧的判断代码位于 [`source/Main.hx`](source/Main.hx) 的 `main()` 里：`Engine.isVanilla()` / `Engine.isPe063()` 选择对应版本 `Main`，否则进入 `body` —— 如果出现 文件不存在、空值、或者异常值 等问题，引擎会自动降级到`body`。

当然资产路径也会更着同步以适应这种多引擎方式：`body` 用 [`Paths.VERSION_DIR = 'body'`](source_body/body/backend/Paths.hx)，`vanilla` 用 [`Paths.VERSION_DIR = '1.0.4'`](source_vanilla/vanilla/backend/Paths.hx)，`pe063` 则在 [`pe063/Paths.hx`](source_063/pe063/Paths.hx) 里把 `assets/0.6.3/` 和 `mods/0.6.3/` 直接写死。

> 注意：`pe063` 是个改造过的 0.6.3，为了适配新版 PE 的编译环境而做，见 [`dev_0.6.3`](<https://GitHub.com/Wqawa/FNF-PE_RealQuickJs_Engine/tree/dev_0.6.3>) 分支，毕竟让0.6.3那套烂烂的代码强行跑在新版1.0.4编译环境肯定会有很多问题，抱歉......

## Lua 伪装引擎版本

有些 mod 的 Lua 会要求自己执行在 Psych Engine 正确版本。
所以给文件名加 `(%run_v_x.x.x)` 后缀，就能让**被修改的那一个脚本**拿到 Psych Engine 的伪造版本（未命名的正常运行）：

```text
mods/xxx/scripts/legacy-thing (%run_v_0.6.3).lua
```

实现方式就是一条正则匹配 `~/\(%run_v_([^)]+)\)/`，匹配到的第一组内容直接当 `version` 传给 Lua：

- Lua：[`psychlua/FunkinLua.hx`](source_body/body/psychlua/FunkinLua.hx) → `VERSION_TAG`
- HScript：[`psychlua/HScript.hx`](source_body/body/psychlua/HScript.hx) → `VERSION_TAG` （同名注意）

## 崩溃屏

<img width="940" src="https://GitHub.com/user-attachments/assets/97564ce8-c724-4c7d-93b9-6d6e31d8a855" alt="崩溃屏">

三个引擎侧共用一个拦截，所以不用担心只有body才会生效 [`source/backend/EngineCrash.hx`](source/backend/EngineCrash.hx)，但请注意，崩溃屏幕**无法拦截 hxCpp 层面报错** ，如果真出现这种情况那还是该崩溃就崩溃。

- 生成崩溃日志 `crash/PsychEngine_<时间>.txt`（错误 + 调用栈），随后跳转到引擎内崩溃屏；
- 崩溃屏会显示一些基本信息；
- **QUIT** 退出；**MAIN MENU** 或 `M` / `ESC` 返回当前侧主菜单；
- 可以通过`Ctrl+Alt+Shift+Q` 手动触发。

---

## 仓库结构

```text
manage.sh / manage.bat                 中心脚本
.workbuddy/toolchain/                  安卓 JDK17 + SDK + NDK（已废弃）
.workbuddy/upstream/                   上游参照（pe063 / pe073 / pe104 / novaflare）
.workbuddy/memory/                     逐日流水账
.workbuddy/*.log                       历次构建/运行日志，排查时翻

source/                                公共层
├── Main.hx                            入口
├── Engine.hx                          engine.txt 读写
└── backend/
    ├── EngineCrash.hx                 崩溃拦截（三棵树共用）
    ├── CrashState.hx                  崩溃屏
    └── ScriptConstants.hx             脚本常量

source_body/body/                      改版 1.0.4（本体），包 backend.* / states.*，启动类在 body.Main
├── backend/                           Paths / Song / ClientPrefs / LoadSkip / ScriptClassAliases
├── psychlua/                          FunkinLua / FunkinJS / HScript / JavaScriptUtils（校验锚点）
├── jsruntime/                         真 QuickJS-NG 运行时（JSScriptHost / QJSShaders）
├── objects/Bar.hx                     尺寸 / 填充方向兼容
├── debug/FPSCounter.hx                FPS / 调试浮层
├── options/EngineSelectSubState.hx    引擎切换界面
└── states/PlayState.hx                uiGroup 展开、旧容器、退出清理

source_vanilla/vanilla/                Psych Engine 0.6.3
└── psychlua/IsolatedImports.hx        import 别名表

source_063/pe063/                      Psych Engine 0.6.3

docs/                                  见下一节
third_party/quickjs-ng/                JS 运行时源码 + 静态库
export/<mode>/<platform>/bin/          构建产物
```

资产和 mod 按引擎侧分目录：`assets/<VERSION_DIR>/` 与 `mods/<VERSION_DIR>/`。`body` / `vanilla` 走 `Paths.VERSION_DIR`，`pe063` 是写死的 `0.6.3`。

## 文档

> ⚠️ 这批文档 AI 含量巨高，等我重写。

| 文件 | 内容 |
|---|---|
| [`docs/AI_HANDOFF.md`](docs/AI_HANDOFF.md) | 总交接：目录约定、修复索引、文档导航。改兼容层先看它 |
| [`docs/LUA_COMPAT.md`](docs/LUA_COMPAT.md) | Lua 兼容层逐条修复记录（改兼容层必须同步更新） |
| [`docs/HANDOFF_DUAL_ENGINE.md`](docs/HANDOFF_DUAL_ENGINE.md) | 0.6.3 移植 + 原版 1.0.4 并进同一 exe 的交接 |
| [`docs/JS_QUICKJS.md`](docs/JS_QUICKJS.md) | QuickJS 桥协议、加宿主函数的步骤、已知限制。动 `jsruntime/` 前先看 |
| [`docs/JS_TRANSPILE_HISTORY.md`](docs/JS_TRANSPILE_HISTORY.md) | `Troll` 转译器原始说明 + 30 条 issue 存档 |
| [`docs/SCRIPT_ISOLATION_AUDIT.md`](docs/SCRIPT_ISOLATION_AUDIT.md) | 三棵树脚本隔离问题表。动 `Paths` / 别名表前先看 |
| [`docs/COMPAT_REVIEW.md`](docs/COMPAT_REVIEW.md) | 挑刺式审查，项目定位说明 |
| [`docs/BUILDING.md`](docs/BUILDING.md) | 三端本地构建、锁定库版本、手动触发的 CI 出包说明 |

> [`docs/ANDROID_TODO.md`](docs/ANDROID_TODO.md) 是安卓构建线的遗物 —— 2026-11-21 废弃了，留着当纪念品（WHat？） ，**别照着敲命令,不然我咬死你**。

## 构建

入口 → [`manage.sh`](manage.sh) / [`manage.bat`](manage.bat) ：

```bash
./manage.sh --zh                    # 交互菜单（1 体检 / 2 编译 / 3 素材 / 4 Lua 审计 / 5 import 表 / 6 QuickJS）
./manage.sh --zh release            # 当前平台，增量 release
./manage.sh --zh linux release      # Linux → export/release/linux/bin
PE_PLATFORM=mac ./manage.sh --zh release   # macOS → export/release/macos/bin
./manage.sh --zh clean              # 全量重编
./manage.sh --zh audit 1            # Lua 兼容审计，基准 1 = 0.6.3（2 = 0.7.3）
```

JS 侧编译会需要 [QuickJS-NG](<https://GitHub.com/quickjs-ng/quickjs-ng>) 静态库（可以通过 `./manage.sh --zh quickjs` 单独编译）。细节、锁定版本、踩坑请见 [`docs/BUILDING.md`](docs/BUILDING.md)。

## 参与者

<table>
  <tr>
    <td align="center" valign="top" width="33%">
      <img src="docs/contributors/deepseek.png" width="150"><br>
      <b>DeepSeek</b><br>
      <sub>主要开发 · Developer</sub>
    </td>
    <td align="center" valign="top" width="33%">
      <img src="docs/contributors/wq.png" width="150"><br>
      <b>WQ</b><br>
      <sub>监督 · Supervision</sub>
    </td>
    <td align="center" valign="top" width="33%">
      <img src="docs/contributors/maopou.png" width="150"><br>
      <b>Maopou</b><br>
      <sub>特别感谢 · Special Thanks</sub><br>
      <sub>NovaFlare Engine</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/contributors/maopou-card.jpg" width="420"><br>
  <sub>WQ 为 Maopou 使用 画世界pro 绘制的 Programmer 名片。感谢前辈托举。</sub>
</p>

LLM：[![Deepseek: V4.1-Flash](<https://img.shields.io/badge/Deepseek-V4.1--Flash-blue?logoColor=white>)](<https://chat.deepseek.com/>)

人员：[![Bilibili: WQ](https://img.shields.io/badge/Bilibili-WQ-blue?logo=bilibili&logoColor=blue)](https://space.bilibili.com/485738021)

## 致谢与许可

- [Psych Engine](<https://GitHub.com/ShadowMario/FNF-PsychEngine>) —— 上游
- [NovaFlare Engine](<https://GitHub.com/NovaFlare-Engine-Concentration/FNF-NovaFlare-Engine>) —— 兼容层思路参考`FlxTween.globalManager.clear()`
- [QuickJS-NG](<https://GitHub.com/quickjs-ng/quickjs-ng>) —— JS 解释器

本仓库主体使用 [Apache-2.0](LICENSE)；`third_party/quickjs-ng` 为 MIT（见 [`LICENSE`](third_party/quickjs-ng/LICENSE)）。
