# Manual Verification

## 固定回归场景

下列场景使用 `scripts/rebuild_and_run_app.sh` 构建并启动的应用包验证。测试输入只使用合成内容；不得为验证修改生产剪贴板历史、凭据或权限数据。固定场景用于保留已修复问题的验证方法，降低复发概率，不代表可以保证没有回归。

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `PANEL-RESIZE-001` 主面板缩放 | 分别打开设置、剪贴板和翻译。可见玻璃首次打开为 `720 × 480 pt`（含透明外沿的窗口为 `732 × 492 pt`）；从四条直边中点、四个圆角的可见边缘分别拖动，先向外放大再向内缩小。无约束时拖动 `80 pt`，对应宽或高变化应为 `80 ± 2 pt`，对边位置变化不超过 `2 pt`；角部拖动须同时改变宽高。继续缩小可见玻璃不得低于 `600 × 414 pt`（窗口为 `612 × 426 pt`）。松手后移动鼠标，尺寸不得继续变化；关闭重开保持尺寸。 |
| `PANEL-EDGE-HIT-001` 边缘防穿透 | 将设置、剪贴板、翻译分别覆盖在仅含合成内容的其他应用窗口上。从四条直边最外侧、可见玻璃外侧 `2 pt`、`4 pt` 及四个圆角周围的透明区域分别开始拖动，主面板应正常缩放，底层应用不得收到点击或获得焦点；放大、缩小后立即重复。距可见玻璃矩形边界外 `12 pt` 的点击仍应正常交给底层应用。明暗背景下均不得新增标题栏占位、灰框或矩形背板。 |
| `PANEL-RESIZE-PERF-001` 连续缩放 | 在同一显示器上对设置、剪贴板和翻译各执行慢速拖动、快速来回拖动和触及最小尺寸后回拖。边框与内容持续跟随鼠标，返回起点时不漂移，松手立即停在最终位置，失焦或关闭后不再跳动。性能对照使用相同内容、窗口尺寸、显示器刷新率与构建模式，记录输入事件数、实际尺寸更新数和显示刷新回调间隔 p50/p95；每个刷新周期最多应用一次最新尺寸，松手允许立即应用最终位置。回调间隔只作为调度指标，不能代替实际跟手和画面检查。 |
| `TEXT-EDIT-001` 基础编辑 | 在剪贴板搜索框、收藏标签编辑框和翻译输入中输入合成短语：⌘A 选中全文；⌘C 仅复制选区且原文不变；⌘X 删除并复制选区；⌘V 在光标处插入或替换选区；⌘Z 撤销一次编辑，⇧⌘Z 重做。关闭重开后重复，确认每条命令只执行一次，普通字母和额外修饰键不会误触发。翻译 Return/Shift+Return、剪贴板 ⌘Return 保持原有动作。 |
| `PANEL-SURFACE-001` 玻璃表面 | 设置、剪贴板和翻译面板分别在默认、放大、最小尺寸及失焦状态下覆盖明暗背景，检查全部四角：圆弧外无灰框、标题栏残留、矩形阴影或背板；选中行保留内侧同心圆角。拖动过程中及结束后均须满足。 |
| `PANEL-FOCUS-001` 焦点与操作 | 面板边缘拖动只改变尺寸，内容区的文字选择、按钮和滚动正常。拖动背景移动面板后，用快捷键和菜单栏分别重开设置、剪贴板、翻译，位置保持；退出重启后首次居中。点击外部应用能正常转移焦点，再次打开剪贴板后搜索可编辑；Escape 关闭主面板。标签 Popover 内的方向键、Return 和 Escape 不得触发分类切换、粘贴或关闭主面板。 |

### 改动与必跑场景

| 改动范围 | 必跑场景 |
| --- | --- |
| 主面板、窗口样式、宿主视图、公共 DesignSystem | 上述六项 |
| 滚动条与窗口背景拖动 | `CLIPBOARD-SCROLL-001`、`PANEL-FOCUS-001`、`PANEL-RESIZE-001` |
| 菜单栏用量显示 | `MENU-USAGE-001` |
| 截图贴图 | `CAPTURE-PIN-001`、`CAPTURE-SAVE-001`、`CAPTURE-EXPORT-001` |
| 编辑菜单、搜索/标签/翻译输入、键盘监听或焦点 | `TEXT-EDIT-001`、`PANEL-FOCUS-001`；影响尺寸或表面时增加对应场景 |
| 截图选区、静态采集或截图编辑交接 | `CAPTURE-POPUP-001` 及下文截图录屏检查 |
| 截图文字输入或排版测量 | `CAPTURE-TEXT-IME-001`、`CAPTURE-TEXT-MIXED-SCALE-001` 及下文截图文字、焦点、明暗背景与 PNG 检查 |
| 超级右键事件、捕获、翻译结果或面板关闭 | `RIGHT-CLICK-001`、`RIGHT-CLICK-002` 及下文超级右键检查 |
| 窗口布局模式、几何、预览或快捷键 | `WINDOW-LAYOUT-001`、`WINDOW-LAYOUT-002` 及下文窗口布局检查 |
| 其他 UI 或系统集成 | 下文中直接受影响的功能检查；触及共用窗口或输入链路时增加上述关联场景 |
| 同步协议、同步持久化或后台调度 | 下列同步回归；单机自动化覆盖主要故障，不依赖人工双机配合 |
| 同步范围、同步空间统计或同步设置展示 | `SYNC-FAVORITES-001`、`SYNC-STORAGE-001`，以及关联同步回归 |
| 登录项服务或自动启动设置 | `LOGIN-ITEM-001`，以及通用设置的明暗背景、缩放、焦点和键盘检查 |
| 剪贴板轮询、暂停恢复或来源应用查询 | `CLIPBOARD-IDLE-001`、`CLIPBOARD-QUEUE-001`；同步联动时增加 `SYNC-IDLE-PERF-001` |
| 剪贴板查询、分页、缓存或自动粘贴 | `CLIPBOARD-PAGING-001`、`CLIPBOARD-CACHE-001`、`PASTE-FOCUS-001`，按直接影响选择 |
| 设置异步保存、外观或快捷键注册 | `SETTINGS-SAVE-001`、`APPEARANCE-DRAFT-001`、`SHORTCUT-SAVE-001`，按直接影响选择 |
| 截图导出或录制资源生命周期 | `CAPTURE-EXPORT-001`、`CAPTURE-SESSION-001` 及现有截图回归 |
| 翻译连接设置或请求格式 | `TRANSLATION-CONNECTION-001`、`SETTINGS-SAVE-001`、`PANEL-SURFACE-001`、`PANEL-FOCUS-001` |
| 翻译输入或请求生命周期 | `TRANSLATION-IME-001`、`TRANSLATION-REQUEST-001`、`TEXT-EDIT-001` |
| 权限监听恢复、权限整理或文件动作 | `PERMISSION-RECOVERY-001`、`PERMISSION-RESET-001`、`RIGHT-CLICK-FILE-001`，按直接影响选择 |

每个新修复的用户 Bug 都应关联已有场景 ID；无法覆盖时新增稳定 ID，并保留复现步骤、通过标准与相邻负例。自动化回归测试应能在修复前失败、修复后通过；无法自动化的操作保留可重复实测步骤。

### 窗口布局回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `WINDOW-LAYOUT-001` 居中填高 | 使用已授予辅助功能权限的打包应用，将可自由缩放的测试窗口先设为半屏，再分别通过超级右键的“居中”和已配置的居中快捷键操作。确认宽度保持屏幕可用宽度的 80%，左右等距，高度填满可用区域且避开菜单栏与 Dock；设置预览同样上下填满。负例：满屏仍为可用宽高的 100%，不受居中比例影响。 |
| `WINDOW-LAYOUT-002` 上下比例 | 在设置 > 自动化 > 窗口布局检查上/下 1/3、上/下 2/3 的预览、显示开关及快捷键。分别通过面板和配置快捷键执行四种布局，确认宽度填满、按目标高度贴住上或下边缘。上下半屏保持原有行为；有相邻显示器时重复方向操作须保留比例并贴相邻屏内侧。完整旧版默认配置升级为十四种模式和默认按键，自定义显示项或快捷键保持原样；保存、重启后设置稳定。 |

自动化命令：`swift test --filter 'WindowLayout|SettingsStoreTests|SuperPanel|HotKeyServiceTests'`、`swift test`。记录构建版本、居中修复前失败/修复后通过的测试结果，以及面板、快捷键、明暗背景、尺寸调整、焦点、外部点击关闭和键盘导航的实测结果。显示器原点偏移、不能整除的可用高度由几何测试覆盖；不能执行的实际跨屏场景须单独注明。

### 超级右键回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `RIGHT-CLICK-001` 长短按互斥 | 使用已授予辅助功能和输入监控权限的打包应用，在 Finder 与普通文本应用分别测试 250、300、350 毫秒阈值。短按仅出现一次原系统菜单；长按、按住轻微移动、触发后继续按住再松开，只出现超级右键面板，松开后保持可见。连续交替短按与长按至少 20 次；模拟主线程繁忙时，事件拦截仍须工作。自动化补充重复 down、迟到计时器、零时间戳、中断后孤立 up、2,000 次混合手势。 |
| `RIGHT-CLICK-002` 面板与异步结果归属 | 长按打开文本面板，在翻译完成前点击外部关闭；翻译返回不得重开。连续打开不同内容，旧翻译或 Finder 目录解析不得覆盖新内容；更新设置或关闭功能后旧捕获不得继续弹窗。打开新面板后，迟到的旧点击不得关闭它；新点击按事件发生位置判定，面板内保持、面板外关闭。 |

相邻负例：阈值内明显右键拖动（移动至少 6 pt）应完整交给目标应用，不得退化为普通点击或触发超级右键；长按触发后再移动仍属于已消费的长按。

自动化命令：`swift test --filter 'RightClick|ContextPanelInteraction|SelectionCaptureCancellation'`、`swift test`、`swift build --product MacTools -Xswiftc -strict-concurrency=complete -Xswiftc -warn-concurrency`。进程内 WindowServer 集成测试使用 `MACTOOLS_EVENT_TAP_INTEGRATION=1 swift test --filter RightClickEventTapTests`，要求测试进程获得事件权限，默认全量测试会明确跳过该项。证据应记录构建版本、两项场景的运行结果、短按回放数与长按触发数，以及旧版本重复 down 后错误回放系统菜单的失败测试。原生 NSPanel 测试验证真实可见性，但不替代带权限打包应用的全局输入验证。

实现参考：[Mac Mouse Fix ClickCycle](https://github.com/noah-nuebling/mac-mouse-fix/blob/master/Helper/Core/Buttons/ClickCycle.swift) 的手势状态与计时串行约束、[Hammerspoon eventtap](https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/eventtap/libeventtap.m) 的 tap 下游事件投递与完整失效清理。实现为独立编写，未引入外部代码或依赖。

### 截图回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `CAPTURE-POPUP-001` 临时弹窗保留 | 已授予屏幕录制权限时打开系统电池或 Wi-Fi 弹窗，按 `Option + 3` 后拖动框选弹窗、标注并复制；选区预览与剪贴板 PNG 均保留框选前的弹窗。分别在明暗背景和偏移的 Retina 显示器重复。准备期间及框选期间按 Escape 应取消且无输出；重开必须采集新画面。相邻负例：切换录屏并选择区域后应恢复实时画面，输出视频须包含后续变化；首次权限弹窗不保证保留授权前画面。 |
| `CAPTURE-TEXT-IME-001` 中文组合输入与换行 | 在明暗截图背景上分别选择 `12/16/24 pt`，输入 `3333333` 后通过中文输入法连续输入 `你好你`、`好中文输入`、`继续显示`。候选组合态和确认后均须完整显示，框宽随内容增长。按 Return 后即使尚未输入下一字，空行与光标也须可见；继续输入第二、第三行中文并连续换行，框高须随行数增长。点击框外提交，再次编辑及复制 PNG 后内容应一致；方向键、删除、撤销和 Escape 仍按原约定工作。相邻负例：普通单行文本不应多出空行，标签仍保持单行 Return 提交。分别覆盖 1× 和 Retina 缩放；记录输入法名称与版本。 |
| `CAPTURE-TEXT-MIXED-SCALE-001` 混排提交与导出一致 | 在 1× 和 Retina 的明暗背景上，以 `12/16/24 pt` 输入 `你好你好你好 hello 你好`，同时覆盖去掉英文两侧空格的变体。确认候选词、点击框外提交、双击重新编辑、修改字号后，末尾“好”均完整显示，短句不应折行，文字宽度不跳变。复制 PNG 后与预览比较末字位置；增加内容达到画布边界时，预览与 PNG 的折行位置应一致；手动回车及末尾空行仍保留。 |
| `CAPTURE-PIN-001` 桌面贴图 | 在明暗背景及偏移屏幕上框选合成内容并标注，点击图钉“贴到桌面”。原图应留在选区原位，保留标注。检查白底贴白底和黑底贴黑底，图像外侧应有外深内浅的两道 1 pt 细边，四边连续，不遮挡图像。缩放和恢复原始大小后线宽不变，原图无裁切，无工具栏、选中框或额外背板。剪贴板和文件保持不变。切换应用、点击外部、再次截图后仍可见。拖动移动，滚轮围绕指针等比缩放，右键恢复原始大小或关闭。包含 Dock 的大选区也应恢复原尺寸，换到容不下原图的小屏时菜单改为“适应屏幕”。后续截图及录屏中应排除贴图，仍能看到下方的合成内容。分别双击、聚焦后按 Escape 关闭单张，不影响其他贴图。导出时取消或重复点击不应产生迟到或重复贴图。退出重开无历史贴图。 |
| `CAPTURE-SAVE-001` 保存截图文件 | 在明暗背景上框选合成内容并添加绘图、文本或标签，结束文字编辑后点击“保存”或按 ⌘S。系统对话框默认提供带时间戳的 PNG 文件名，可选择目录、改名并确认替换；保存后的 PNG 可打开，尺寸与标注和预览一致，不含工具栏或选中框，保存成功关闭截图编辑器且不修改剪贴板。点击取消或按 Escape 只关闭保存对话框，原标注仍可继续编辑、再次保存或通过“完成”复制。目标目录不可写时保留编辑器并显示保存失败，换目录后可重试。保存期间再次按截图快捷键不得开启第二个会话；窄屏下保存入口保持可见且不挤压其他按钮。 |

`CAPTURE-TEXT-IME-001` 另须从空框连续输入 `你好啊小明`，在拼音组合、选词确认及紧接着输入下一段时检查：未达到截图宽度上限且未手动换行时，文字和光标始终保持同一行，不得先折到下一行再跳回；输入超过画布宽度的长段落仍须正常折行并完整显示。

文字排版自动化命令：`swift test --filter 'ScreenshotAnnotationTests|ScreenshotEditorInteractionTests|ScreenshotRendererTests'`；完整测试使用下文统一命令。保留修复前 Return 后高度不变、修复后空行高度增长，以及组合输入在异步扩框前提前折行、修复后保持同一行的失败与通过证据。原生文本视图测试须在组合文字更新后、主循环推进前查询光标位置，并覆盖连续选词、手动换行和画布边界自动折行；不替代真实输入法候选窗与打包应用实测。

2026-09-26 本地验证记录：在 macOS 26.5.2 的独立 AppKit/TextKit 2 合成窗口中，先将编辑视图设为 48 pt 宽，再调用 `setMarkedText` 输入拼音和五字中文，立即通过 `firstRect` 比较首字与光标行位置。12/16/24 pt 共六组在容器跟随旧框宽时全部提前折行，改用画布宽度后全部保持同一行。该实验只验证排版时序；本机 SwiftPM 因 `PackageDescription` 链接不匹配无法执行项目测试，正式包缺少受信任签名身份，开发包构建同样受工具链阻断，尚未完成打包应用的真实输入法、明暗背景和 PNG 验证。

同日混排回归补充：原生 TextKit 2 使用上述混排短句及两种空格变体，覆盖三种字号和 1×/2× 共 18 组；旧算法在 Retina 的 12/16 pt 共 6 组产生两行布局，但视图仍只有一行高。改为先按显示点字号测量、再映射到截图像素后，18 组均单行完整显示。CoreText 位图实验同时比较导出末字与显示字号字形的右边界：旧算法的三组 Retina 结果偏差超出抗锯齿容差，新算法六组均通过。该原生实验不替代打包应用真实输入法实测。

### 同步回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `SYNC-CONVERGENCE-001` 收敛与冲突 | 双端独立复制、并发修改后乱序和重复交付文件；内容和元数据最终一致，空闲周期不再增版。等价发布可恢复，同 revision 不同内容仍保留冲突。 |
| `SYNC-RECOVERY-001` 传输与恢复 | 延迟或损坏对象、重放旧清单、在发布前后中断并重开数据库；迟到文件到达后下一周期恢复，未完整导入的本机云端副本不得被覆盖，回收容量与实际文件一致。 |
| `SYNC-DELETE-001` 删除与成员 | 双方同时删除、离线重连、全新数据库读取旧副本；删除证据保持可传播，内容不复活。显式重置允许更新代际，移除设备不得使历史向量回退。 |
| `SYNC-SCHEDULE-001` 后台调度 | 手动推进真实协调器队列及全部定时任务，交错相同/不同配置、主动同步和排队重置；后台周期持续，只有最新定时链有效，普通同步不取消管理动作。 |
| `SYNC-IDLE-PERF-001` 空闲开销 | 临时目录中普通复制及仅置顶后连续三轮 manifest 不变，收藏后才发布；注入外机冲突，后续周期不反复全盘扫描，解除冲突可恢复。准备四十个有台账的本机待回收目录，稳定周期分批清空且不推进 revision，未满足协议及因果覆盖条件的无台账目录保留。容量索引在新增、原子替换、删除、审计到期后与完整盘点一致。打包应用预热后关闭面板，记录至少六十秒 CPU 增量与调用栈；区分启动盘点、定期审计和稳定周期，保留同机前后对照。 |
| `SYNC-FAVORITES-001` 仅收藏与旧数据 | 使用临时 SQLite、载荷目录和共享目录，准备合成普通文本、URL、图片、仅置顶项和收藏项；仅收藏的受支持内容进入新快照及内容对象，普通历史仍留在本机，文件和文件夹仍不进入同步。读取旧 `全部历史`、`仅收藏与置顶` 设置后同样只同步收藏；旧云端普通项不导入新设备。取消收藏后下一轮撤出同步，重放更旧收藏快照不得恢复收藏，再次收藏可重新同步。旧普通数据仅按协议证明和既有安全回收条件清理，不删除无关目录文件。旧客户端不能继续向新协议写入普通历史；记录兼容提示与所有设备升级要求。 |
| `SYNC-STORAGE-001` 占用显示与无限额 | 在合成共享目录中发布收藏内容和设置，确认只显示已用空间，始终以 `MB` 表示，没有容量选择器、容量分母、普通历史 `0 / 500` 或容量满提示；空间统计包含协议元数据和等待安全回收的旧文件，零收藏仍可有元数据占用。自动化使用旧最小上限以上的合成已用量，确认收藏图片仍发布且不被容量淘汰；上传、旧快照回收后与实际目录盘点一致。文件夹尚未选择或统计暂不可用时不伪装为已测得零用量。 |

`SYNC-FAVORITES-001` 另须准备最旧收藏项及五百条较新的普通历史，在同一快照及同一轮两个设备输入中交付取消收藏时钟 2 和再次收藏时钟 3。较新的本机标签与取消置顶时钟 5 必须保留，不能因中途裁剪退为远端旧字段。共享载荷缺失、损坏或同步取消时暂缓裁剪，完整重试成功后再检查普通历史上限及载荷回收。

### 登录项回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `LOGIN-ITEM-001` 注册与重试 | 使用真实打包应用，在 `通用 > 系统 > 登录时自动启动` 检查未发现注册记录的有效 `.app`：开关可点击，说明开启后向 macOS 注册，开启成功后系统登录项与应用开关一致；关闭不会结束当前应用。需要批准时显示 `打开登录项`，打开系统设置后批准或拒绝，回到 MacTools 立即刷新。注册或注销失败保留系统实际状态、显示失败原因和系统设置入口，仍可重试。裸 SwiftPM 可执行文件显示需打开完整 `.app` 的原因；系统状态未知时可打开登录项检查。重启应用后状态一致；下次真实登录自动运行另行记录，不能以 API 注册成功代替。 |

自动化命令：`swift test --filter 'LaunchAtLoginSettingsTests|SystemLaunchAtLoginServiceTests'`。修复前证据须覆盖有效 `.app` 的 `.notFound` 状态被错误禁用且未调用注册；修复后同一状态能够注册。错误、批准、刷新和未打包路径使用注入服务验证，不依赖实时登录项权限。

### 剪贴板与凭据空闲回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `CLIPBOARD-IDLE-001` 采样与暂停 | 合成剪贴板未变化时连续采样不查询前台应用，新复制只查询一次。暂停后定时器停止；暂停期间复制、恢复后内容不补录，恢复后的新复制可正常记录。相同且可用的云端凭据回声跳过本地解密；凭据变化、删除及不可用状态仍加载。旧设置擦除失败后可重试，成功后同进程不再读取旧文件；调用栈不得在 MainActor 上执行该文件 I/O。 |

以上场景的测试入口、故障注入和真实 iCloud 验证边界见 [同步可靠性与自动化验证](sync-reliability.md)。

### 剪贴板查询、预算与粘贴回归

使用独立临时 Store 和合成内容。缓存预算仅约束本机；收藏、置顶及与其共用的载荷继续保留，受保护内容超额时允许超额，iCloud 同步无应用容量上限。

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `CLIPBOARD-SCROLL-001` 拖动滚动条 | 临时 Store 准备至少 60 条合成记录。分别在系统常显和覆盖式滚动条下打开剪贴板，从滑块中间按住左键上下拖动并松手。记录窗口前后 frame，只有列表内容与滑块位置变化，禁止面板跟随或变形。松手后正常选择、键盘导航、滚轮滚动，背景仍可拖窗，外沿仍可缩放。明暗背景、最小与放大尺寸各复核一次。 |
| `CLIPBOARD-PAGING-001` 全库检索 | 准备 501 条旧收藏和 500 条较新普通记录，最旧收藏带唯一文本和标签。分别切换收藏、搜索唯一文本、选择标签，均能找到最旧项；分类数量、标签和清除状态来自全库。加载更多保持顺序和当前选中项，键盘能进入新增记录；更换查询重置分页，清除非收藏后收藏仍可访问。 |
| `CLIPBOARD-CACHE-001` 本机容量 | 临时仓储写入合成 PNG，降低本机缓存预算；后台维护优先回收最旧普通项，收藏和置顶仍保留。重复引用同一 PNG 只计一次；取消保护后可回收。预算仅更新内存，磁盘维护失败保留重试证据；受保护字节超额不能靠删除受保护项消除。 |
| `CLIPBOARD-QUEUE-001` 故障积压 | 注入持续存储失败和慢消费，连续提交合成载荷。数量、字节预算包含处理中队首；拒绝新准入时面板显示暂停原因，已接受内容不丢弃。暂停最后一次失败写入，在其返回前点击“重试”，再让该次写入失败并恢复后续存储；无需再次点击，已接受记录须继续按原顺序落盘。停止能取消重试，恢复录制不能补录暂停期间的复制。正常退出须先等待已接受记录处理，再刷新日志和答复终止；持续失败时保留未写入边界。通过工作器行为测试验证，不修改真实数据库权限制造故障。 |
| `PASTE-FOCUS-001` 延迟粘贴 | 在合成文本窗口打开剪贴板并选择记录。有效目标只粘贴一次；激活失败、目标退出、焦点切到另一应用、取消或重开面板后，旧延迟不能向其他窗口发送 Command+V。覆盖有目标和无目标的等待路径；拒绝自动粘贴权限时不得发送按键。 |

自动化命令：`swift test --filter 'MainPanelControllerTests|ClipboardStorageRegressionTests|ClipboardPanelModelTests|ApplicationWorkerRegressionTests|ApplicationShutdownCoordinatorTests|ClipboardServiceTests|PasteActionServiceTests'`，随后运行完整测试与严格并发构建。面板查询、分页按钮、键盘、提示和实际粘贴使用打包应用核验。

### 菜单栏使用率回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `MENU-USAGE-001` 指标开关 | 在全新开发身份下确认默认只有图标。菜单顶部依次为剪贴板、翻译、截图与录屏，分别点击只打开对应工具一次。底部保留设置和退出。通过“在菜单栏显示”分组勾选 CPU 使用率或内存使用率，单项显示一行，同时启用时，图标与文字之间有留白，双行标签左对齐、百分比右对齐。检查两行之间保留间隙，悬停显示完整读数。重启应保留本机选择。CPU 首次显示“–”，约 3 秒后出现百分比。检查明暗背景、菜单键盘操作、图标与 100% 读数不裁切，数值变化不推移相邻图标。全部隐藏后恢复图标宽度。用注入采样器确认关闭、休眠停止采样，唤醒后重新建立 CPU 基线，单开时不采集另一项。 |

自动化命令为 `swift test --filter 'SystemUsageTests|MenuBarUsageControllerTests'`，随后运行完整测试与严格并发构建。

### 设置、输入与权限回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `SETTINGS-SAVE-001` 保存交错 | 暂停合成凭据保存，期间改变其他类别或合并远端设置，再恢复保存。只提交本次翻译字段，其他类别保留最新值；同类别较旧完成不覆盖较新保存，旧加载错误不清除新凭据状态。较早密钥写入成功、较新写入失败时保留已提交密钥；旧保存取消和偏好失败不能把可用密钥标成不可用，未编辑密钥保存不能掩盖真实不可用状态。窗口布局注册失败不持久化，持久化失败恢复原快捷键。使用临时加密信封与可控 continuation，不调用真实 Keychain。 |
| `APPEARANCE-DRAFT-001` 隐藏外观草稿 | 打开通用设置后切换分类，隐藏期间更新外观，再返回通用。选择器显示最新外观，刷新本身不保存；保存失败恢复当前值，其他类别草稿不被重建清空。原生 SwiftUI 宿主测试补充实际明暗背景检查。 |
| `SHORTCUT-SAVE-001` 快捷键一致性 | 一个布局有 A、B 两个绑定时编辑主绑定为 C，保留 C、B；清除主绑定保留 B。不支持的按键不能被捕获保存，新增或修改的绑定注册失败时给出提示并保留旧快捷键。启动时旧配置包含不支持项或被占用项，其他有效工具仍可启动；未变化的不可用绑定不阻断布局显示/隐藏或其他有效绑定保存。将不可用按键分配到不同动作仍须验证注册成功；修改或移除遗留失败绑定后持久化失败，须恢复原有效绑定与处理器，不留下未保存的快捷键。回滚时原有效绑定再次注册失败，解除占用后重新应用原配置须恢复，不得归入允许忽略的遗留失败。正常重复应用配置不重复注销注册。 |
| `TRANSLATION-CONNECTION-001` 自定义连接 | 设置 > 翻译可选择百炼、DeepSeek 或自定义兼容服务预设，模型和 Endpoint 始终可编辑。DeepSeek 预设使用 https://api.deepseek.com 和 deepseek-flash，填写对应 API Key 并保存；根地址和以 /v1 结尾的 Base URL 自动补全 /chat/completions，已有完整自定义路径不变。使用合成内容及测试服务验证：qwen-mt-* 模型仍发送 translation_options，其余模型自动发送翻译提示词且不携带百炼参数，不再要求额外选择请求格式；保存后“当前生效”显示实际地址主机和模型，主翻译和超级右键的新请求立即使用新配置，关闭重开及重启后保持。额外覆盖旧设置仍有 providerID=bailian 但模型已改为 deepseek-flash 的升级场景，不能再发百炼专用参数。空模型、相对 URL、非 HTTPS 远程地址、含用户名密码或 fragment 的 URL 不允许保存，且不覆盖原配置或凭据；本机 localhost/127.0.0.1/IPv6 回环允许 HTTP。恢复百炼默认配置仅修改草稿。切换协议、主机或端口后未编辑 API Key 就保存，应提示重新填写或明确清空，原配置与凭据不变。使用新合成凭据再保存可生效，同源更换模型或路径可保留原凭据；保存期间禁止重复提交和继续编辑。最小/放大尺寸、明暗背景、长地址、Tab 导航、外部点击和 Escape 均正常。不得使用真实 API Key 或用户文本作为测试证据。 |
| `TRANSLATION-IME-001` 组合态确认 | 中文输入法拼音组合期间按 Return，只确认候选，不提交翻译；非组合态 Return 提交一次，Shift+Return 换行。重复关闭重开、撤销和选区编辑，保持 `TEXT-EDIT-001`；记录实际输入法，原生 `setMarkedText` 测试不替代输入法实测。 |
| `TRANSLATION-REQUEST-001` 请求取消 | 提交合成文本后离开翻译页，再打开并发起新请求。取消不显示网络错误，旧请求迟到不得更新新请求结果；正常成功、网络失败、非 JSON HTTP 错误、空译文和损坏 JSON 都有明确结果。测试使用注入 HTTP，不传真实凭据或用户文本。 |
| `PERMISSION-RECOVERY-001` 监听恢复 | 打包应用初次缺权限安装监听失败，授权后回到应用刷新；仅在监听缺失时重试，有效监听不因普通激活重启。补充撤销期间应用不激活、重新授权后首次激活的路径，核验已有 tap 被系统停用的情况。撤销、失败重试和系统要求重启分别记录；短按仍开系统菜单。自动化使用注入 checker/tap，不依赖当前 TCC。 |
| `PERMISSION-RESET-001` 整理互斥 | 在受控应用身份下确认整理后，执行期间入口不可重复触发；运行时多个调用共用一次操作，完成或失败后允许重试。不得自动发起整理或清理其他应用身份；常规测试只注入 resetter，不清理生产授权。 |
| `RIGHT-CLICK-FILE-001` 文件动作 | 临时文件夹在名称检查后创建同名合成文件，竞争内容保持不变，新文件选择下一个名称；符号链接目标不被覆盖。慢文件操作不阻塞面板，错误可见且不输出用户路径；取消或重开面板后旧结果不影响新面板。 |

自动化命令：`swift test --filter 'SettingsSafetyRegressionTests|TranslationSettingsSaveTests|RuntimeTranslation|WindowLayoutSettingsSaveTests|AppearanceSettingsInteractionTests|HotKeyServiceTests|ShortcutCaptureTests|TranslationInputInteractionTests|TranslationWorkspace|TranslationServiceTests|TranslationHTTPFailureTests|Permission|ContextPanel|FileAction'`，随后运行完整测试与严格并发构建。

2026-10-03 本地验证记录：`SHORTCUT-SAVE-001` 与 `CLIPBOARD-QUEUE-001` 使用临时目录中的实际核心、轮询工作器及设置保存代码执行合成故障诊断。旧实现中，遗留快捷键失败阻断布局保存，失败写入期间的新重试不能排空队列；修复后相关场景通过。独立审查复现了回滚丢失绑定及修改遗留失败绑定后持久化回滚错误，修复后补充场景也通过。本机 SwiftPM 的 `PackageDescription` 链接不匹配，且缺少 XCTest 与 macOS 26 SDK；诊断只在临时副本中覆盖工具链接口并等价拆分未改动的字节求和表达式。该证据不替代完整 XCTest、完整应用严格并发构建或打包应用的全局快捷键与布局实测，上述本机验证仍受工具链阻断。

### 截图导出与录制会话回归

| 场景 ID | 操作与通过标准 |
| --- | --- |
| `CAPTURE-EXPORT-001` 迟到 PNG | 暂停 A 的 PNG 导出，Escape 取消并打开 B，再完成 A。A 不写剪贴板、不关闭 B；重复完成只写一次。正常标注截图写入可解码 PNG，导出取消后持有资源直到实际结束，保持 `CAPTURE-POPUP-001`。 |
| `CAPTURE-SESSION-001` 录制互斥 | 在采集源准备、stream 启动、停止和 writer 收尾分别暂停，取消并重开。任意交错最多一个活跃资源；旧 stream 帧不进入新视频，旧清理不删同名已有文件，取消只删除自己创建的输出。正常区域录制生成仅视频 H.264 MP4，可播放且包含后续变化。 |

自动化命令：`swift test --filter 'ScreenCaptureOverlayLayoutTests|ScreenCaptureCoordinatorTests|MP4ScreenRecorderTests|ScreenshotEditorInteractionTests|ScreenshotRendererTests'`，随后运行完整测试与严格并发构建。可控 stream 与真实 AVAssetWriter 回归不能代替屏幕录制权限、拖动选区、取消重开和可播放 MP4 的打包应用实测。

### 自动化与证据

`.github/workflows/tests.yml` 在 `main` 推送和 Pull Request 上运行完整测试；本地完整自动化使用相同命令：

```sh
swift test --parallel --num-workers 4
```

AppKit 测试采用 SwiftPM 隔离执行，必须运行全部发现的测试并检查最终退出状态；不得通过过滤、跳过用例、吞掉失败或崩溃来取得通过结果。CI 不访问真实 TCC 状态或用户桌面，也不替代上述打包应用实测。仅断言 `.resizable`、调用 `setFrame` 或生成 PNG 不能证明真实拖动、焦点路由或系统玻璃外观正确。

边缘防穿透需要验证 WindowServer 选择的接收窗口：可用合成前后窗口调用 `NSWindow.windowNumber(at:belowWindowWithWindowNumber:)`，在每个目标点断言返回前景面板，在远离窗口的负例点断言返回底层窗口，再用真实鼠标复核。对照结果应包含缩放前后、隐藏重开、重绘以及可见边缘外侧 `2 pt`、`4 pt` 的位置。透明外沿保持完全透明；同时比较显式设置 `ignoresMouseEvents = false` 与只依赖默认值的结果，不能用该属性的 getter 断言替代窗口级命中。该 API 按鼠标按下规则忽略透明像素；仅直接调用 `sendEvent`、`hitTest` 或设置 `contentShape` 不能证明窗口不会穿透。该验证单独在打包应用和受控合成窗口中执行，不让常规单元测试依赖当前桌面。参考 [Apple 窗口级命中规则](https://developer.apple.com/documentation/appkit/nswindow/windownumber(at:belowwindowwithwindownumber:))。

主面板保留 `.borderless`，可见玻璃和背板仅在内层 AppKit 容器按 `40 pt` 连续圆角裁切，外层承载 `6 pt` 透明拖动余量；捕获的透明角落应执行角部缩放，内容区继续保留正常操作。不得通过恢复 `.titled`、增加低透明度背板或绘制边框取得命中。无标题窗口外侧缩放的系统限制可参考 [Chromium 的窗口实现](https://chromium.googlesource.com/chromium/src/+/fb13d81be5125d0f845515455b229da97b4c760b/components/remote_cocoa/app_shim/native_widget_mac_nswindow.mm#632)；其中私有 API 不属于项目实现。

缩放回归须包含预先排队的屏幕坐标事件、一次刷新前的多事件合并、无变化时不更新、松手最终位置及取消/释放场景。仅在每次窗口更新后才构造下一个事件会漏掉积压时的坐标错误。CI 使用确定性的刷新步进与尺寸更新计数；真实耗时对照在同一台机器上单独记录，不以机器相关的时间阈值代替行为断言。显示同步与事件坐标约定参考 [Apple AppKit 显示同步说明](https://developer.apple.com/videos/play/wwdc2023/10054/?time=720) 和 [CGEvent 屏幕坐标说明](https://developer.apple.com/documentation/coregraphics/cgevent/unflippedlocation)。

| 证据项 | 记录要求 |
| --- | --- |
| 验证对象 | Git 提交或基线与待提交差异、应用版本和构建号、macOS 版本、场景 ID；候选代码相关部分变化后重新验证 |
| 自动化 | 执行命令、发现及执行用例数、退出状态和失败用例；完整运行中任一失败、崩溃或未执行均不能记为通过 |
| 实测 | 实际操作、期望结果和实测结果；缩放记录拖动前后 frame，编辑记录合成输入和选区变化，外观记录明暗背景下的脱敏画面 |
| 保存与失败处理 | 本地证据保存在已忽略的 `build/` 下，不提交用户桌面、剪贴板内容或运行日志。失败或无法验证写明场景和原因；修复后重跑该场景及关联场景，保留失败与通过结果，不以旧版本证据替代 |

发布条件与步骤只遵循 [发布指南](release-guide.md)。

## 功能检查

- Launch the packaged app with `scripts/rebuild_and_run_app.sh`.
- Confirm the menu bar item shows only the full-color ribbon mark, with no dark square or edge artifacts, on both light and dark menu bars.
- Confirm Dock icon does not appear.
- Use `Option + Space` to open the main panel.
- Use `Option + 1` to open clipboard history.
- Confirm the sidebar shows the current blue-purple ribbon icon without the slogan.
- Confirm the equal-width category row below search contains exactly `全部`, `文本`, `图像`, and `收藏`; files and folders remain available through `全部`.
- Click each category and use the Left/Right arrow keys to verify adjacent transitions and both wrap-around transitions.
- Rapidly switch between adjacent and non-adjacent categories with the mouse and Left/Right arrow keys; confirm the selected glass surface changes in place without stretching, dragging, morphing across buttons, or leaving a residual highlight.
- Favorite a clipboard item, open its tag control, add multiple tags, save, and confirm the `收藏` category shows an inline `全部收藏` quick filter plus one count chip per tag. Select different chips and confirm only matching favorites remain; combine a tag chip with search and confirm both filters apply. Remove and restore the favorite state and confirm its saved tags return unchanged.
- Click a clipboard item once and confirm it only becomes selected; click the same item again and confirm it performs the Enter action and pastes at the previously focused cursor location.
- After selecting with the keyboard or changing category/search, click the highlighted item once and confirm it only re-arms mouse selection instead of pasting immediately.
- Fill clipboard history beyond one screen, then hold the Up/Down arrow keys; confirm every newly selected row is automatically brought into view, including rows before and after a large image preview.
- Confirm clipboard history uses one integrated Spotlight-style search header, flat compact result rows, and native Liquid Glass only on the selected row and interactive controls.
- Confirm the selected clipboard row uses a visibly deeper adaptive neutral gray while its title, metadata, index, and favorite control remain legible.
- Confirm each clipboard row shows only paste time at bottom-left; the index and character count or image dimensions form a separate right-aligned column, with the favorite button isolated in the outermost column.
- Confirm image clipboard rows omit the image name and use a centered large thumbnail as the primary content while retaining paste time, pixel dimensions, index, and favorite control below it.
- Place Spotlight and the clipboard panel over the same light and dark content; confirm the panel uses the same untinted system glass color and adaptive depth as Spotlight.
- Confirm standard clipboard rows render content at `12 pt`, wrap it to at most three lines, and keep metadata on one line; image rows should retain their large centered preview layout.
- Use `Option + 2` to open the translation tool.
- At the default `720 × 480` panel size, confirm the translation page uses one flat two-column workspace with a quiet divider rather than nested glass cards; the input, translate button, and output area must remain visible without bottom clipping. Resize the panel taller and shorter and confirm both text areas use the available height. Confirm an empty placeholder and short input stay vertically centered and left-aligned; paste enough multiline text to overflow and confirm the content returns to the top inset, scrolls normally, and leaves no extra blank area at the bottom. Over light content, confirm input text and translated text use the dark system label color and placeholders remain clearly legible; repeat over dark content and confirm the colors adapt.
- Use `Option + 3`, or select `截图与录屏` from the MacTools menu bar menu, to start Screenshot and Recording. If the permission is absent, confirm the alert opens the Screen Recording privacy pane.
- Relaunch the packaged app, keep another app active, then use `Option + 3` for the first time and finish a screenshot selection; confirm the screenshot editor appears immediately without pressing `Option + 2` or another MacTools hot key.
- Confirm the dimmed selector shows one top-centered Liquid Glass `截图 / 录屏` mode control, defaults to a blue-selected `截图`, and moves to the display where selection begins.
- Confirm the selector accepts only a manually dragged rectangle within the display where the drag began; press Escape and confirm that it writes no clipboard item and creates no file.
- Run `CAPTURE-POPUP-001` to verify frozen popup preservation, cancellation, a fresh frame on reopening, and live recording.
- Keep `截图` selected and drag a region; confirm the captured image appears in the original region without a separate centered editor or a second confirmation click.
- Release the mouse over a high-contrast static page and confirm the completed selection remains visually unchanged until the editor is already visible: there must be no bare desktop, whole-screen brightness flash, duplicated blue border, or sub-point edge jump, including captures whose system image stage exceeds `200 ms`.
- While a screenshot or recording is still starting, press Escape and immediately start another capture; confirm the cancelled editor or recording control never appears later and no incomplete MP4 remains in Downloads.
- Repeat a large-region screenshot several times while another app is active; confirm the captured image fills the whole selected region, its content stays aligned with the original screen at all four edges, and no top or bottom content disappears. Confirm there is no horizontal split, stale dimming layer, or duplicated blue selection border, and that the editor appears every time even when MacTools is not the active app.
- Take consecutive screenshots both within and beyond five seconds, then inspect `debug.log`; confirm the log separates shareable-content preparation, source configuration, system image capture, editor preparation, handoff, and total time without recording coordinates, window titles, or image content.
- Confirm the in-place editor uses one compact Liquid Glass toolbar row: annotation tools are icon-first, the selected tool is blue with an underline, drawing color and line width open mutually exclusive popovers, text size replaces line width for `文本` and `标签`, `取消` and `保存` are visually secondary, and `完成` is the blue primary action. On a narrow display, confirm the toolbar remains a single unclipped row; at `342 pt` all buttons must fit, and below `560 pt`, the five drawing tools collapse into one menu while `文本`, `标签`, `贴到桌面`, and `保存` remain directly available. Run `CAPTURE-SAVE-001` for PNG file saving, cancellation, overwrite, and failure retry.
- Click near the visible rounded edges rather than directly on the icon or text for the `截图 / 录屏` mode buttons, annotation tools, undo, color and line-width controls, translation `复制译文`, settings categories, clipboard categories, and super-right-click actions; confirm the full visible button surface triggers exactly once.
- In the in-place editor, draw a line, a closed or multi-turn freehand stroke, an arrow, a rectangle, and a mosaic region. Release one freehand stroke just outside the image and confirm the accumulated in-bounds path remains. Confirm the color popover contains only the eight presets and the line-width popover contains the curved thin/standard/thick samples; both must change the live annotation and the PNG copied by `完成`. Select a non-default tool, color, and line width, close and reopen capture, and confirm all three choices remain selected. Confirm mosaic shows a boundary only while dragging, then keeps the pixelation without a colored frame; the copied PNG must retain only the pixelation.
- Select `文本`, choose each `12/16/24 pt` size, click inside a region at least `48 × 32 pt`, and confirm the empty caret and all four characters of the `输入文本` placeholder remain vertically centered and left-aligned. In the same object, enter the exact text `输入文本`, then click outside to commit; confirm the placeholder, actual input, and committed preview keep the same visible glyph size, baseline, and starting position without a first-character or commit-time jump. Confirm all three states use the selected annotation color, with only the placeholder shown at lower opacity, and both editing states keep `8 pt` of space from the blue object frame. Click the blank padding above, below, and to the left of the centered text line and confirm editing and focus remain active. Enter short text such as `333`, then click outside to commit; confirm the selection frame hugs the glyphs instead of retaining a fixed wide box. Add multiple lines and confirm the frame follows the longest line and actual line count, wrapping only at the screenshot edge. With a Chinese IME, enter `不该，不该，` and keep `333` in the active composition; confirm the editing frame grows before composition is confirmed and all characters stay visible on one line. Select `标签` in a region large enough for the current `12/16/24 pt` size (current-system minimum widths approximately `72/74/98 pt`, minimum heights `33/44/66 pt`), enter one line, and press Return to commit. Confirm both tools restore the last selected size, use the eight-color palette, and show a nearby compact object inspector after selection. Confirm text color changes the glyphs, while label color changes only the locator dot; the label bubble uses a warm-white translucent surface with readable dark text on both light and dark screenshots. Type short and long mixed Chinese/English labels, including an active IME composition, and confirm the bubble grows with the complete text without premature ellipsis or default field indentation, while the text remains horizontally and vertically centered; only content reaching the screenshot's available width truncates visually. Confirm either the inspector flip action or a direct click on the locator moves the bubble to the other side without moving the dot when that side has enough room. Place a label against an edge and confirm an impossible explicit flip keeps the locator and bubble unchanged while showing a space warning. In smaller regions, confirm the unavailable text or label tool is disabled and explains the minimum size instead of starting an invalid draft.
- Single-click an existing text or label while either text tool is active, drag it against every screenshot edge, and confirm the complete object stays inside the image and one Cmd+Z restores the whole move. Increase the font size near an edge and confirm the top of text remains anchored while the frame grows downward when space permits; confirm labels flip or shift to remain visible. Double-click an existing object, clear its content, and click outside; confirm the original object remains unchanged. During Chinese input composition, press Escape and confirm the IME candidate or marked text is dismissed first; press Escape again to discard the editor draft, then again to clear selection, and only the next Escape cancels the screenshot session. Confirm Delete removes the selected object, Cmd+Z restores creation/style/move/delete as one transaction each, Cmd+Z edits native typing while a field is focused, and Cmd+Return copies the PNG only after text editing has ended. Paste the copied PNG into Preview and confirm the text/label geometry, wrapping, truncation, colors, and locator direction match the editor without selection outlines or the inspector.
- Switch the top control to `录屏` and drag a region; confirm the frozen selection background disappears and recording captures live changes, the compact floating Liquid Glass control is pinned at the top center of the selected display, shows one red recording dot, `录制`, monospaced elapsed time, and a labeled red `停止` action without unused trailing space, and does not appear in the recorded video.
- Start a recording over a static window, leave the screen unchanged for at least five seconds, then stop and confirm a playable H.264 MP4 named `MacTools Recording …` is created in Downloads and selected in Finder without a delayed save-failure alert.
- While recording, press `Option + 3` again and confirm the existing recording remains active without opening a second selector.
- Place the selection overlay, editor, and recording control over both light and dark content; confirm no titlebar residue, rectangular system shadow, gray outline, or backing layer appears outside the intended rounded surfaces.
- Copy text and confirm it appears in clipboard search.
- Copy `MacTools rapid check A` and then `MacTools rapid check B` in rapid succession; repeat at least 20 times and confirm both values appear in clipboard history in the same order every time.
- Copy a large TIFF-backed image and immediately copy text; confirm the text is captured without waiting for image conversion or storage, and the earlier image preview remains usable after background persistence completes.
- Copy a multi-cell range from Excel and confirm clipboard history records editable text rather than an image; paste it into a spreadsheet and confirm the Tab- and newline-separated row/column structure is preserved.
- Copy a file and confirm filename/path appears.
- Copy a folder and confirm folder actions show Copy Path and Open in Terminal.
- Copy image data and confirm it is stored under `Store/Payloads/objects/` and referenced by the unified database.
- In clipboard history, click the star button at the right edge of a row and confirm the item appears in Favorites; click again and confirm it is removed from Favorites.
- Select a clipboard item and press Enter; confirm it copies and attempts paste.
- Use Cmd+Enter; confirm it copies without sending paste.
- Short right-click in Finder; confirm the system menu appears.
- Keep another app active and long right-click in a normal window, a full-screen window, and a Stage Manager window group; confirm the super-right-click panel appears above the target app every time without moving keyboard focus to MacTools.
- Repeat after opening another app's floating utility window, then open a system context menu or click outside the panel; confirm the super-right-click panel initially appears above the utility window, the later system menu can appear in front, and the panel still dismisses on the outside click.
- Long right-click selected text; confirm the translation panel is `420 pt` wide and its height follows the rendered source and translation lines, starting at about `187 pt` for a short successful translation and stopping at the `620 pt` safety cap. Confirm the actions share one compact `44 pt` horizontal strip with `30 pt` pure-text buttons, `15 pt` labels, approximately `7 pt` above and below each button, no action icons, no unused bottom block, and no window-layout section.
- In a browser, select styled heading text that Accessibility may expose as an object replacement character, then long right-click; confirm MacTools falls back to copying the selection and shows the real original text and translation instead of a `1 个` empty panel.
- In a non-Finder app with no selected text or supported content, long right-click and confirm the `320 pt`-wide panel fits the configured window-layout list to its content with no unused bottom block; the standard fourteen-layout list is fully visible without a scrollbar.
- In Finder with no selected item, long right-click the current window background and confirm the `320 pt`-wide panel shows `新建文件`, `复制当前路径`, `在终端打开`, then the configured window-layout list for the active Finder directory, with only normal inner padding below the final row and no large blank region.
- Build and relaunch with `scripts/rebuild_and_run_app.sh` (or launch the packaged app), then trigger Finder-current-folder fallback for the first time; grant the separate Automation request for Finder, allow the system prompt to remain open for longer than three seconds, and confirm the active Finder directory actions appear after authorization.
- Deny the first Finder Automation request, then revoke an existing Finder Automation grant in System Settings and repeat; confirm both cases safely show only the configured window-layout list without freezing, exposing a path, or reusing stale clipboard content.
- After granting Finder Automation permission, long right-click a Finder window background whose accessibility document is unavailable and confirm the directory actions target that window's current folder; the normal Finder query remains bounded and must degrade to layout-only if Finder does not respond.
- Start a Finder-background resolution, then immediately long right-click selected text or a selected file before the Finder result returns; confirm the older Finder result or fallback never reopens or replaces the newer panel.
- Do not use `swift run MacTools` to verify Apple Events permission behavior because Automation consent is tied to the built app identity; use stable mode through `scripts/rebuild_and_run_app.sh` and `/Applications/MacTools.app`.
- In Finder with a selected folder, file, or image file, long right-click and confirm the 320 pt-wide panel shows only `复制文件路径` followed by the window-layout list; the standard fourteen-layout list is fully visible without a scrollbar.
- Configure an oversized custom window-layout list and confirm the super-right-click panel stops growing at the 620 pt safety cap and allows the overflow content to scroll.
- Place the super-right-click panel over contrasting light and dark windows; confirm it uses one compact rounded Liquid Glass shell, blue system icons, flat default action rows, and neutral-gray hover feedback without decorative per-action colors. Confirm no gray outline, titlebar residue, rectangular system shadow, or backing layer appears outside the surface.
- Long right-click a selected folder; confirm only the MacTools context action window appears and the system menu does not appear.
- Open Settings and confirm the top toolbar shows General, Clipboard, Translation, Automation, and Data Sync; only the selected category's sections are visible. Relaunch and confirm General is selected, then switch tools or hide and reopen the panel during the same run and confirm the last selected category is retained.
- Place Settings over contrasting light and dark windows and resize from narrow to wide; confirm non-General pages keep their sections flat on the shared window surface, the header matches the translation page hierarchy, and only selected categories and primary interactions float with Liquid Glass. The five categories must remain reachable without clipping, and no gray outline, titlebar residue, rectangular system shadow, or backing layer may appear outside the rounded window surface.
- Open Automation > Window Layout and confirm every preview has a visible neutral screen frame and blue inset target region. Verify left/right and top/bottom halves, one-third, two-thirds, centered (80% width and full height), and maximized layouts are distinguishable before reading their labels; narrow the window and confirm controls remain unclipped. Run `WINDOW-LAYOUT-001` and `WINDOW-LAYOUT-002`.
- Hide and show a built-in layout from the context panel, then add at least two shortcuts to one layout row; confirm each shortcut label is horizontally and vertically centered inside its field.
- Open settings and confirm Clipboard shows a fixed unified storage path, `历史上限 500 条`, and `图片对象：按内容去重 · 自动回收`; confirm there is no cache-folder picker or cache-capacity selector.
- Open settings and switch appearance among `跟随系统`, `浅色模式`, and `深色模式`; confirm every open MacTools panel updates immediately, the choice survives relaunch, and `跟随系统` reacts to the macOS appearance.
- Long right-click selected text or a Finder item, click a window layout button, and confirm the frontmost app window moves to the selected visible-screen region.
- Press a configured window layout shortcut while another app is frontmost and confirm its focused window moves to the matching visible-screen region.
- Connect displays on the left, right, top, and bottom when available. Put a window on the matching edge, repeat the same directional shortcut, and confirm it moves to the adjacent display's inner edge: left enters its right side, right enters its left side, top enters its bottom side, and bottom enters its top side. Confirm one-third and two-thirds layouts preserve their fraction while flipping edge, and a direction with no neighboring display stays on the current display without wrapping.
- After a successful directional layout, manually move the window away from the target edge and press the same shortcut; confirm it returns to the current display's requested edge before any cross-display movement.
- Put a Chrome window in `右 1/3`, then trigger `右半屏` and `满屏` at least 20 times each. Confirm every result reaches both the target position and width, with no “position changed but one-third width remained” state. Repeat with a native AppKit app, then rapidly alternate `右 1/3`、`右半屏`、`满屏` and confirm an older delayed request never overwrites the latest layout.
- 打开设置，在超级右键中拖动长按响应滑块到 `250 毫秒`、`300 毫秒` 和 `350 毫秒`；确认按钮可随拖动移动，松手后保存，并改变长按右键触发速度。
- Open settings and confirm the translation section defaults to Bailian and model `qwen-mt-flash`, offers DeepSeek and custom compatible service presets with an editable model and Base URL or complete Endpoint, and masks the API Key after saving.
- Run `swift test --filter 'TranslationConnectionSettingsTests|SuperRightClickServiceTests|TranslationAPIKeyEnabledTests|TranslationServiceTests|TranslationHTTPFailureTests|TranslationSettingsSaveTests|TranslationWorkspaceContentTests|RuntimeTranslationRequestControllerTests|SuperPanelContentTests|SettingsStoreTests'` and `swift test`. Follow `TRANSLATION-CONNECTION-001` for packaged UI and connection validation.
- 2026-10-19 本地验证：16 项实际核心代码隔离诊断、保存协调器诊断、明文/安全原生 API Key 禁用与恢复诊断通过，翻译设置编辑器局部类型检查通过。完整 SwiftPM 测试与严格构建受 PackageDescription 链接不匹配和 macOS 26 SDK 缺失阻断；稳定打包缺少受信任签名，开发身份启动因正式身份正在运行而被脚本拒绝。尚未完成打包应用的明暗背景、尺寸、焦点及真实服务检查；隔离诊断不替代这些实测。
- 2026-10-20 DeepSeek 回归：同一条合成请求在任务基线产生百炼格式，新实现使用 DeepSeek 主机、所填模型、系统翻译提示词且无 translation_options。20 项核心隔离诊断、主翻译控制器与超级右键服务的注入 HTTP 诊断、编辑器局部类型检查通过。完整 SwiftPM 测试和严格构建仍受本机工具链阻断，稳定打包缺少受信任签名；尚未完成新应用安装、明暗/焦点实测或使用真实服务凭据的请求，不能据此宣称本机应用已支持新配置。
- Upgrade an existing default Bailian configuration using `qwen-mt-turbo`; confirm settings load `qwen-mt-flash`, saving and relaunching preserves it, and translation still works. Custom models, providers, and endpoints must remain unchanged.
- Click the API Key eye button; confirm the saved key can be revealed and hidden again.
- Long right-click selected text before Bailian credentials are configured; confirm the translation service reports unconfigured state.
- Start composing Chinese text with IME in the translation tool; confirm the input placeholder disappears before candidate selection is committed.
- Configure a Bailian API Key, enter Chinese in the translation tool, and confirm it translates to English.
- Enter English or another non-Chinese language in the translation tool, and confirm it translates to Chinese.
- Click the translation output copy button and confirm the translated text is copied.
- Confirm the original-text speaker button is disabled while the translation input is empty. Enter Chinese or English, click the original speaker, and confirm the system voice uses the source language, the button changes to a blue stop control, and `正在朗读英语/中文 · 系统音色` appears below the input. Edit the input and confirm stale playback stops immediately.
- After translating, click the translated-text speaker and confirm the system voice uses the translated language, the button changes to a blue stop control, and the matching speech status appears below the output. Switch between original and translated speech and confirm the previous playback stops first.
- Click the translation output text, press Cmd+A then Cmd+C, and confirm the translated text is copied.
- Long right-click selected text and confirm the context panel appears immediately with a translation loading state, then updates in place with the translated result following the same language direction.
- Long right-click selected text and confirm the `原文` preview row has a speaker button before translation completes. After translation succeeds, confirm both `原文` and `译文` speaker buttons remain visible, use the correct language voices, and switch independently between speaker and blue stop states.
- Confirm the translated super-right-click panel fully displays both bottom action buttons, each button is `40 pt` high, and the action section leaves equal `8 pt` spacing above and below the buttons.
- Click `文本悬浮中转` and confirm the resulting `320 pt`-wide panel simultaneously shows the selected text and the complete `复制文本` action for short content; confirm long content scrolls without clipping the action.
- Start speech in one translation surface, then click either original or translated speech in the other surface; confirm the first playback stops before the second begins and only the active request shows the stop state.
- Inspect non-screenshot interfaces and confirm inline icon buttons, toolbar buttons, text actions, navigation rows, context actions, window-layout buttons, and settings action rows follow their documented semantic size without forcing unrelated controls to the same width.
- Open settings and confirm permission status is visible.
- Open `通用` at `980 × 900` and `640 × 520`; confirm `系统`, `软件更新`, and `快捷键` each use one rounded grouped surface, the `登录时自动启动` and update switches use the small macOS control size in compact rows, the `打开 ↗` action is a compact neutral capsule, labels and trailing controls share stable alignment, compact mode remains scrollable, and no divider, hover surface, rectangular backing, or shadow escapes the card corners in light or dark appearance.
- Run `LOGIN-ITEM-001` in the packaged and signed app, including a first registration whose system status is `.notFound`. Confirm macOS lists MacTools under `通用 > 登录项与扩展`, the switch stays enabled after relaunching MacTools, and MacTools starts after the next login. Disable it and confirm the login item is removed without terminating the running app. Record the next-login check separately when it cannot be performed during the current session.
- Open `通用 > 软件更新` and confirm the section shows only the user-facing installed version, without the internal build number, alongside one `检查更新…` button, `自动检查更新`, and `自动下载并安装更新`. Confirm the automatic-download toggle is disabled whenever automatic checks are off and that both choices persist after relaunching the packaged app.
- Click `检查更新…` from the packaged app and confirm the button disables and shows progress while Sparkle is checking. Confirm Sparkle's checking, result, download, installation, and error prompts use Simplified Chinese. On the latest release or a higher semantic local package, confirm Sparkle reports that the app is up to date instead of offering an older stable release. Build and install an intentionally lower stable version through `MACOS_SIGNING_MODE=stable MACOS_APP_VERSION=<lower> scripts/rebuild_and_run_app.sh`, then confirm it discovers the current stable GitHub Release and presents the signed update flow.
- Package with `MACOS_SIGNING_MODE=development scripts/package_app.sh`; confirm `build/MacTools Dev.app` contains `Contents/Frameworks/Sparkle.framework`, all Sparkle nested executables pass code-sign verification, and `Info.plist` contains neither `SUFeedURL` nor `SUPublicEDKey`, with automatic checks and downloads disabled. Launch it and confirm the software-update section stays disabled without showing an updater startup error or installing a production release.
- For a tagged release, download the DMG, SHA-256 file, and `appcast.xml` from GitHub Release. Confirm the checksum passes, the appcast XML and feed signature validate, `releases/latest/download/appcast.xml` is byte-identical to the release asset, and a lower stable packaged build can discover and install the release. Confirm the canonical `/Applications/MacTools.app` version/build and fixed anonymous certificate change to the release while Accessibility, Input Monitoring, and automatic paste remain granted under the same formal MacTools entry.
- On a fresh packaged installation with no grants, click each missing permission row and confirm macOS registers MacTools for that permission before opening the matching Privacy & Security pane.
- Return from each Privacy & Security pane and confirm the permission status refreshes as soon as MacTools becomes active, without closing Settings.
- From an old ad-hoc installation, click `整理旧权限记录`, cancel once and confirm no permission changes. Confirm the action, verify all TCC decisions for `local.mactools.mvp` are cleared while unrelated applications remain unchanged, and re-grant Accessibility, Input Monitoring, automatic paste, Screen Recording, and Finder Automation. Remove any remaining raw-executable legacy entries with the System Settings minus button and confirm only one formal MacTools entry remains per pane.
- Build with `MACOS_SIGNING_MODE=development scripts/package_app.sh`; confirm `build/MacTools Dev.app` requires no CloudKit/iCloud Container/APNs entitlement or Provisioning Profile and can choose a sync folder only while the formal app is not running.
- In clipboard settings, click the folder icon next to `由 MacTools 管理` and confirm Finder opens the displayed unified storage directory. With no sync folder selected, click `打开文件夹` and confirm only the `需要先选择文件夹` prompt appears; the folder picker must not open.
- On first launch, confirm sync is off and the switch cannot be enabled before a folder is selected. Select an empty iCloud Drive parent folder and confirm MacTools creates exactly one `MacTools Sync` directory; selecting an existing protocol root must not create a nested directory.
- While a slow or placeholder-backed iCloud folder is being prepared, confirm the status shows `正在准备同步文件夹`, the settings window remains responsive, and selecting another folder prevents the older result from replacing the newer choice.
- Enable sync and confirm the status progresses from `正在同步` to `已同步`, showing only the measured occupied space in `MB`. There is no application sync storage limit, capacity picker, capacity denominator, or ordinary-history counter; local clipboard history remains independent.
- With sync enabled and a translation credential already loaded, keep the packaged app running through at least two 30-second sync periods. After data converges, confirm unchanged peers stop advancing revisions; applying remote settings must not stop subsequent periodic sync. Confirm `debug.log` does not add another `super right click event tap installed` entry during stable cycles, global shortcuts remain available, and normal clipboard use stays responsive.
- Run `SYNC-FAVORITES-001` and `SYNC-STORAGE-001`. Confirm the UI explains that only favorites and related configuration sync; ordinary entries and items that are pinned without being favorited remain local. Favorite supported text, URL, and original clipboard images to transfer them; confirm file, folder, and image-file path entries never arrive on another Mac. Test legacy scope settings, old cloud snapshots, and removing/restoring favorite state using synthetic fixtures.
- Automated two-device fault coverage and single-machine commands are documented in [sync-reliability.md](sync-reliability.md); the following real-iCloud checks supplement those tests.
- Point two Macs at the same directory, concurrently create and favorite the same text and image, and change different ordinary configuration fields while offline. Reconnect and confirm one logical clipboard item and one shared content object remain and both Macs converge on field-level configuration values.
- Confirm both Macs appear under `同步设备`. Remove the offline Mac, verify its exclusive objects become eligible for GC after the stability window, then relaunch that Mac and confirm it rotates to a new device identity without restoring deleted records.
- Create more than 500 ordinary local entries and confirm local history retention still applies while cloud snapshots contain only favorites. Pinning an ordinary record alone must not upload it.
- Publish favorite images when synthetic directory usage exceeds the former 256 MiB or 512 MiB thresholds. Confirm uploads continue without capacity eviction or a capacity-full status, and the measured `MB` display reflects the directory contents.
- Delete a synchronized item while the other Mac is offline, reconnect it, and confirm the tombstone prevents resurrection. Keep the tombstone within the current generation even after visible devices acknowledge it; temporarily missing directories and replayed old snapshots must not restore the item. Only an explicit sync reset retires older-generation tombstones.
- Make an object unreferenced and keep one device snapshot unavailable; confirm GC does not delete it. Restore all snapshots, wait or test-override the 24-hour stability window, and confirm only then is the hash-verified object removed.
- Read a legacy cloud eviction, favorite its local copy on another device, then reconnect. Confirm newer favorite state can re-enter sync, while replaying an older favorite after cancellation cannot undo the cancellation.
- Disable sync while a transfer is active, then create local clipboard entries and modify settings. Confirm no further directory operations start, local features remain usable, and re-enabling publishes the retained outbox.
- Deliver a manifest before its snapshots, or snapshots before their text/PNG objects, and confirm `等待 iCloud 下载`; the next cycle after arrival imports the content without waiting for the five-minute inventory audit. Local data remains usable.
- Create byte-identical manifest versions or versions differing only in device name/update time; confirm the owner retains one equivalent publication. Create two manifest versions for the same device where the newer revision componentwise dominates the older one. Confirm only that device repairs the conflict and keeps the newer revision; another device reports `同步数据存在版本冲突` without deleting either version. Create incomparable vectors and confirm every device reports the conflict for manual inspection.
- Corrupt one shared content object while another Mac still has the correct local payload. Confirm that Mac repairs the object atomically; if no device has correct content, confirm the affected record stays pending with `同步失败` while text, configuration, and deletion markers continue.
- Remove one local favorite image payload file, then create and favorite a text entry and change an ordinary setting. Confirm the image remains pending with `同步失败`, while the favorite text and setting still reach the other Mac; restore the image payload and confirm a retry uploads it.
- Move or remove the selected directory and confirm the status becomes `同步文件夹不可用`; reselecting the folder restores sync without deleting local history.
- Select a normal local folder and confirm settings show `普通文件夹 · 未确认由 iCloud Drive 管理` instead of claiming cross-device iCloud sync.
- Before the first upgraded packaged launch, keep a Bailian API Key only in the legacy Keychain. Launch build A and confirm the system authorization appears during startup rather than after opening Translation. Complete authorization, then confirm translation works and the local credential envelope and migration marker use `0600` permissions.
- Replace development build A with a separately packaged development build B, then quit and relaunch build B again. Confirm neither launch requests Keychain authorization and both restore the saved credential from the local encrypted cache.
- Save a Bailian API Key and confirm `settings.json`, unified SQLite, ordinary preference snapshots, shared objects, and logs do not contain its plaintext. Confirm the local file and `credentials/replicas/<deviceID>.v1.json` contain only the versioned envelope and ciphertext.
- Disable iCloud access or move the selected sync directory after a successful local save; relaunch and confirm translation continues from the local encrypted cache while sync reports the folder problem.
- Point a second compatible MacTools installation at the same iCloud directory with no local credential, then enable sync. Confirm it downloads and decrypts the winning credential without Keychain authorization or separate entry.
- Clear the API Key on one Mac while another is offline, reconnect the old Mac, and confirm the encrypted deletion marker wins and the old value does not reappear.
- Deny the first legacy Keychain authorization and confirm the menu bar and settings still appear, the credential reports `翻译凭据暂时不可用`, and no migration marker is written so a later packaged launch can retry.
- Place the settings panel over contrasting light and dark windows and check `未选择同步文件夹`, preparing-folder, off, syncing, synced, waiting-download, folder-unavailable, protocol-incompatible, and failed states. Resize to the narrow layout and confirm controls remain visible, keyboard reachable, and free of clipping or unintended backing layers.
- Build the stable app bundle with `MACOS_SIGNING_MODE=stable scripts/package_app.sh`.
- Inspect the stable bundle with `codesign -dv --verbose=4` and `codesign -d -r-`; confirm the only authority is `MacTools Release Signing`, the leaf SHA-1 is `25A3263958804C6D9429EB51B97BA2B16CA1FB67`, the designated requirement combines that certificate with `local.mactools.mvp`, and no name, email, Apple Team, Apple Development, or Developer ID field appears.
- Push the reviewed commit to `codex/anonymous-signing-preflight`; confirm the owner-only workflow derives the P-256 identity from the existing `SPARKLE_PRIVATE_KEY`, builds and verifies a stable bundle, cleans the temporary private key/PKCS#12/Keychain/trust, and neither creates a tag nor publishes a Release.
- For an explicitly requested local repackaging without local development tools, run `Anonymous signing preflight` manually from `main` as repository owner. Confirm invalid versions fail before importing signing secrets, full tests and strict concurrency build pass, both build and fresh-runner verification succeed, and the artifact manifest matches the workflow source SHA, bundle version/build, and executable SHA-256. The manual entry must not create a tag or Release. After downloading, verify the same signature and manifest locally, preserve a recoverable old application, install atomically, and check the running executable and affected UI.
- Install and launch `/Applications/MacTools.app` through `scripts/rebuild_and_run_app.sh`.
- Search for `MacTools.app` in Finder and Spotlight, then confirm both show the custom blue-purple app icon instead of the generic application placeholder, including after rebuilding over an existing bundle.
