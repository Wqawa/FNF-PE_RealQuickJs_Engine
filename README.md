# FNF-PE_RealQuickJs_Engine
(代替傻逼开发的[PE-QuickJs-Engine](https://github.com/rongtang2026/PE-QuickJs-Engine)，烂完了还敢发，态度还恶劣)

在 Psych Engine 1.0.4 的 fork 的基础上添加了其他侧引擎 ，靠 `engine.txt` 切换；主要目标是让 0.6.3 / 0.7.3 的老 mod 跑在新版的PE上面(前辈:[NovaFlare Engine](https://github.com/NovaFlare-Engine-Concentration/FNF-NovaFlare-Engine))，同时在保留lua的基础上支持js用于嘲讽

JS 侧分转译器和解释器两个版本(对应游戏内js运行设置为Troll和QuickJS) —— 针对 [rongtang2026/PE-QuickJs-Engine](https://github.com/rongtang2026/PE-QuickJs-Engine) 不但拿QuickJS作为根本没人用切低效率的脚本支持、违反开源协议，还给lua一脚踢飞。

# 特色速览

设置界面：
<img width="943" height="560" alt="image" src="https://github.com/user-attachments/assets/6314a107-0817-4a29-89c1-21fce1553483" />
<img width="641" height="530" alt="image" src="https://github.com/user-attachments/assets/12630206-373c-4c84-ad0c-8b801cf1ba24" />

被高度整理的设置界面（抱歉这里面带着点私人恩怨  --WQ）

旧版行为选项
<img width="552" height="96" alt="image" src="https://github.com/user-attachments/assets/5b624ee5-6617-42e4-b20a-eae0ff31dc5a" /> 

启用旧版UI: 将PE1.0.4新版UI切换为旧版，具体为新版UI代码会给 `camHUD`中的血条等组件打入Group中，导致旧版lua的设置显示图层代码失效，血条皮肤与小图标显示图层出现故障，具体表现
<img width="688" height="119" alt="image" src="https://github.com/user-attachments/assets/c5d2f155-5a96-4bb1-885e-7cd1981c5f33" />
<img width="435" height="116" alt="image" src="https://github.com/user-attachments/assets/3670e068-c205-4748-9066-6f90071f3474" />

而启用后
<img width="427" height="113" alt="image" src="https://github.com/user-attachments/assets/04487bea-16bc-419f-acd9-14a5bb6175ae" />
<img width="708" height="131" alt="image" src="https://github.com/user-attachments/assets/7901d6c4-7a57-4721-ab96-8544c048888e" />

如图所示，直接修复了

<img width="534" height="95" alt="image" src="https://github.com/user-attachments/assets/ad7c65e0-6a2e-4799-83e8-b538c2707d17" />

启用旧版血量增加: 没什么好说的，其实就是给血量改成063-版本的 0.023（1.15%）

<img width="420" height="105" alt="image" src="https://github.com/user-attachments/assets/38ec7c08-94d9-4e19-9dd4-60fdd0cb087b" />

启用旧版小图标裁剪：对于情况复杂的小图标，PE1.0.4会导致裁切错误

<img width="91" height="91" alt="image" src="https://github.com/user-attachments/assets/3541c329-aa34-41f2-a5ac-ffd5f419d6ef" />

<img width="91" height="91" alt="image" src="https://github.com/user-attachments/assets/47f94b1d-3bd0-482b-bc47-0b7e9a643d60" />

修复后的

<img width="91" height="92" alt="image" src="https://github.com/user-attachments/assets/fcb02967-f06f-4617-aea8-0d503cb6ae5f" />
<img width="91" height="91" alt="image" src="https://github.com/user-attachments/assets/711530be-46c7-4462-8f3f-b94110b7c023" />


而在Graphics中新增6个选项
<img width="574" height="314" alt="image" src="https://github.com/user-attachments/assets/9a0006e5-ec9c-4060-b327-4eff32580317" />
Stream Audio（流式音频）:音频加载变成边加载边播放，会稍微缓解Freeplay界面按空格预览歌曲时的卡顿

Segmented Loading（分段加载）：顾名思义，用在Playstage加载时防止PE一次性加载过大贴图干崩自己

Clear Old Textures（清理旧材质）：好像没什么大用，就是清理一些过期的贴图防止占内存

<img width="590" height="295" alt="image" src="https://github.com/user-attachments/assets/c525eb5b-4569-47f1-a11e-b45c865c76a5" />
对！我们也和NF一样分离了计算和绘画帧

Window Size：用于游戏启动时候的快速缩放窗口大小，当然不影响手动缩放
PS：和NF一起过来的还有这个<img width="551" height="86" alt="image" src="https://github.com/user-attachments/assets/224370ef-5304-4959-914e-d6154055b2f6" />
具体看NF更新报告吧 nwn

！压轴！
<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/90da6c71-fff6-435c-9fea-bddb1140ae7f" />

FPS控制器：可观测宇宙内FNF圈最好玩的FPS编辑器，不但可以随心调整位置，还能自定义按下切换键时候的其他界面，更可以自由搭配显示内容（默认F3，可以去自定义）<img width="802" height="80" alt="image" src="https://github.com/user-attachments/assets/48e4d958-a48d-45eb-94d9-c8c8d3d5e228" />

<img width="168" height="73" alt="image" src="https://github.com/user-attachments/assets/3965d908-2625-45c1-8bd8-a539679c655a" />
<img width="247" height="319" alt="image" src="https://github.com/user-attachments/assets/451c04b9-d187-4d67-bf3a-c649af980169" />
<img width="246" height="109" alt="image" src="https://github.com/user-attachments/assets/e6bcf277-c672-43b0-90c1-e8aa5255b2e1" />
<img width="157" height="57" alt="image" src="https://github.com/user-attachments/assets/bb391cd3-85b0-4e90-9baa-aee5ec7e4e44" />
<img width="287" height="523" alt="image" src="https://github.com/user-attachments/assets/2d6a591b-48f0-4722-8f19-665bf5bfd88e" />

！加载内容跳过！：这个好说，还在因为一次性加载巨量贴图卡崩难受，只是想打铺子吗？又或者因为脚本而难堪吗？
<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/b348d094-e000-45af-a777-b2c515b87eef" />

你可以在这里勾选上你想跳过加载的脚本或者贴图类型，或者限制脚本的计算资源

（全跳过贴图演示）
<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/ca58fae8-9d4f-4b14-85be-9964692fbf96" />
<img width="205" height="155" alt="image" src="https://github.com/user-attachments/assets/2c5a7f84-278f-456c-a2e9-ecbd6a38de7b" />
<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/f81ee1bf-ad87-4db4-9aec-fefb15545ee2" />
<img width="250" height="352" alt="image" src="https://github.com/user-attachments/assets/46978880-edc8-420f-b410-186b41110f43" />
（注意仍有部分贴图是必须加载的）

（全跳过脚本演示）
<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/44226abc-bee4-44b2-b748-9439eb82e67f" />
<img width="335" height="381" alt="image" src="https://github.com/user-attachments/assets/f1772742-4876-4c63-98c6-fd06fa2106b0" />
<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/ffd83655-f434-4fca-a1ee-7e01aafe45b9" />
（你背景也是脚本驱动的所以标准结局）


---


### 切换引擎

<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/4d4ecddb-596d-4dda-9128-d7ba2e7181b6" />


`Options → Switch Engine`，选完会写在 exe 旁边的 `engine.txt` 内并退出。三个值代表三个引擎侧：

| `engine.txt` | 侧 | 源码 | 资产 | mod |
|---|---|---|---|---|
| `body`（默认） | 本仓 fork | `source_body/body/` | `assets/body/` | `mods/body/` |
| `vanilla` | 原版 PE 1.0.4 | `source_vanilla/vanilla/` | `assets/1.0.4/` | `mods/1.0.4/` |
| `pe063` | Psych Engine 0.6.3 | `source_063/pe063/` | `assets/0.6.3/` | `mods/0.6.3/` |

(注意PE0.6.3是一个修改版本，为了适应PE新版编译环境的情况下制作的，可见本仓库[dev_0.6.3](https://github.com/Wqawa/FNF-PE_RealQuickJs_Engine/tree/dev_0.6.3)分支)


### LUA伪装引擎版本

因为有些 mod 的 Lua 里写 `if version == '0.6.3' then ...`，所以在 1.0.4 上会走进错误分支。为lua文件的文件名添加  `(%run_v_x.x.x)`后缀，就能让**被修改脚本**看到目标版本：

实例
```
mods/xxx/scripts/legacy-thing (%run_v_0.6.3) .lua
```


## 崩溃屏

<img width="940" height="559" alt="image" src="https://github.com/user-attachments/assets/97564ce8-c724-4c7d-93b9-6d6e31d8a855" />

共用一个拦截器（`source/backend/EngineCrash.hx`）, 但是无法拦截hxCpp的报错，请注意

- 先 `crash/PsychEngine_<时间>.txt`（错误 + 调用栈），再切到引擎内崩溃屏
- 崩溃屏幕会显示引擎、时间、错误和调用栈；
- **QUIT** 退出，**MAIN MENU** 或 **M / ESC** 返回当前侧主菜单
- `Ctrl+Alt+Shift+Q` 手动触发

---

## 目录结构

```
manage.sh / manage.bat                 中心脚本入口
.workbuddy/toolchain/                  安卓 JDK17 + SDK + NDK（不入库）
.workbuddy/upstream/                   上游参照（pe063 / pe073 / pe104 / novaflare）
.workbuddy/memory/                     逐日流水账

source/                                公共层，只许依赖 flixel / lime / std
├── Main.hx                            入口，读 engine.txt 分叉
├── Engine.hx                          engine.txt 读写
└── backend/{EngineCrash,CrashState}.hx 崩溃拦截 + 崩溃屏（三棵树共用）

source_body/body/                      改版 1.0.4（本体），包 backend.* / states.*，启动类在 body.Main
├── backend/                           Paths / Song / ClientPrefs / ScriptClassAliases
├── psychlua/                          FunkinLua / FunkinJS / JavaScriptUtils（校验锚点）
├── jsruntime/                         真 QuickJS-NG 运行时
├── objects/Bar.hx                     尺寸 / 填充方向兼容
├── options/EngineSelectSubState.hx    引擎切换界面
└── states/PlayState.hx                uiGroup 展开、旧容器、退出清理

source_vanilla/vanilla/                原版 1.0.4，全部 vanilla.* 前缀
└── psychlua/IsolatedImports.hx        import 别名表（manage.sh 功能 5 重建）

source_063/pe063/                      Psych Engine 0.6.3，全部 pe063.* 前缀

docs/                                  见下一节
third_party/quickjs-ng/                JS 运行时源码 + 静态库（产物不入库）
export/<mode>/windows/bin/             构建产物，engine.txt 在这里
```

---

## 文档

| 文件 | AI含量巨高，等我重写 |
|---|---|
| `docs/AI_HANDOFF.md` | 总交接：目录约定、修复索引、文档导航。改兼容层先看它 |
| `docs/LUA_COMPAT.md` | Lua 兼容层逐条修复记录（改兼容层必须同步更新） |
| `docs/HANDOFF_DUAL_ENGINE.md` | 0.6.3 移植 + 原版 1.0.4 并进同一 exe 的交接 |
| `docs/JS_QUICKJS.md` | QuickJS 桥协议、加宿主函数的步骤、已知限制。动 `jsruntime/` 前先看 |
| `docs/JS_TRANSPILE_HISTORY.md` | Troll 转译器原始说明 + 30 条 issue 存档 |
| `docs/SCRIPT_ISOLATION_AUDIT.md` | 三棵树脚本隔离问题表。动 `Paths` / 别名表前先看 |
| `docs/COMPAT_REVIEW.md` | 挑刺式审查，项目定位说明 |
| `docs/BUILDING.md` | 三端本地构建、锁定库版本、手动触发的 CI 出包说明 |

---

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
  <sub>Lanli 为 Maopou 使用 画世界pro 绘制的 Programmer 名片。这个仓库兼容层的好几个思路是从那边学的。</sub>
</p>

## 致谢与许可

- [Psych Engine](https://github.com/ShadowMario/FNF-PsychEngine) —— 上游
- [NovaFlare Engine](https://github.com/NovaFlare-Engine-Concentration/FNF-NovaFlare-Engine) —— 前辈(被吸血的项目)

本仓库 Apache-2.0（`LICENSE`）；`third_party/quickjs-ng` MIT（见其目录下 `LICENSE`）。
