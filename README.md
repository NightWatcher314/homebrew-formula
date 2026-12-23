# NightWatcher314's Homebrew Formula

用于放一些我自己打包的 Homebrew 配方。

## 使用方式

```bash
brew tap NightWatcher314/formula
```

## 目前包含

当前包含 7 个 formula：

- [sketchybar](#sketchybar) — SketchyBar 后端、CLI 和通用 SwiftUI 宿主
- [SbarLua](https://github.com/FelixKratz/SbarLua) — SketchyBar 的 Lua C 模块
- [sovi](https://github.com/NightWatcher314/sovi) — Go + Bubble Tea 编写的 systemd/launchd 服务管理 TUI
- [sysz](https://github.com/NightWatcher314/sysz) — 统一管理 Linux systemd 与 macOS launchd 服务的 fzf TUI
- [zotero-pdf2zh-next](https://github.com/NightWatcher314/zotero-pdf2zh-next) — 精简版 Zotero pdf2zh_next 本地服务器（Python，提供 bottle）
- [zotero-pdf2zh](https://github.com/guaguastandup/zotero-pdf2zh) — 当前版本 <!-- formula-version:zotero-pdf2zh --> v4.3.5；Zotero PDF → ZH 本地服务器旧版配方（Python，安装期用 uv 创建固定 venv）
- [verible](https://github.com/chipsalliance/verible) — SystemVerilog formatter/linter/language server（二进制包，支持 Linux x86_64/arm64 与 macOS arm64）

`zotero-pdf2zh-next` 的构建目标覆盖 Homebrew 当前 macOS Tier 1：Apple Silicon Sequoia 15、Tahoe 26、Golden Gate 27，以及 Linux x86_64，保留已有历史资产。其他平台回退到源码构建：使用公开 PyPI 锁文件创建固定 venv，运行时直接执行 `libexec/venv` 里的入口脚本，不读取用户的 uv 全局镜像配置。

CI 在启动 Homebrew runner 前按变更选择平台：PR 与合并基点比较，push 比较完整 before/after 范围。仅变更 `zotero-pdf2zh-next` 配方时使用上述四个目标；混合变更同时保留其他配方的旧平台检查；不涉及 PDF2Zh 的变更保留原矩阵。配方删除也计入选择，重命名按删除加新增处理。离线验证：`python3 -m unittest discover -s .github/scripts -p "test_matrix_test.py"`。


PDF2Zh 使用 `macos-15`、`macos-26` 和 `xcode-27` ARM64 runner；`xcode-27` 当前为公开预览，GitHub 已于 2026-09-10 将其系统升级为 macOS 27。CI 同时断言 `uname -m` 和 macOS 主版本，防止工具链标签变化导致覆盖失真。参考 [Homebrew 支持范围](https://docs.brew.sh/Support-Tiers) 与 [GitHub runner 公告](https://github.blog/changelog/2026-09-10-xcode-27-runner-image-now-runs-on-macos-27/)。

可手动验证当前版本，无需修改应用版本或 Formula revision：

```bash
gh workflow run tests.yml --repo NightWatcher314/homebrew-formula --ref main
```

该入口固定在上述四个目标重新构建、安装并测试 PDF2Zh，要求实际生成 bottle tarball 和 JSON 元数据，上传 artifacts；不会自动发布或替换现有 bottle。预览 runner 的失败也会使验证失败，不以跳过代替支持。

## SketchyBar

适用于 macOS 26 及以上的 Apple Silicon Mac。配方包含上游 SketchyBar 数据后端和 CLI（GPL-3.0-only），以及通用 SwiftUI 宿主。自 0.3.0 起，个人业务组件独立安装。宿主负责布局、渲染和事件分发，未安装组件时不会填充示例数据。

**从旧版升级前，请先准备好兼容 v1 的组件包并更新配置。** 旧版内置组件已移出宿主。若装有同名的 `felixkratz/formulae/sketchybar`，请先停止其服务并卸载该配方。

```bash
brew install --formula NightWatcher314/formula/sketchybar
brew services start NightWatcher314/formula/sketchybar
```

服务在登录时启动，并设置 `SKETCHYBAR_NATIVE=1`。上游配置可据此隐藏原生栏，保留数据项更新。宿主退出后，服务会在 5 秒后重新启动它，数据后端继续运行。使用 `brew services restart NightWatcher314/formula/sketchybar` 重启服务，或用 `brew services stop NightWatcher314/formula/sketchybar` 停止两者并取消登录自启。

### 配置

在 `~/.config/sketchybar/bar.json` 中保留原有的 `left`、`center`、`right` 分组和 `style`、`dark`、`light` 样式设置，新增 `providers`。每个包的可执行文件放在 `~/.local/lib/sketchybar/widgets/<id>`。以下示例假设已安装 `hud` 和 `desktop` 两个包。

```json
{
  "providers": ["hud", "desktop"],
  "left": [[{"type": "cpu"}, {"type": "divider"}, {"type": "disk"}]],
  "center": [[{"type": "spaces"}]],
  "right": [[{"type": "clock", "click": "none"}]]
}
```

`type` 是组件包提供的任意字符串键，`divider` 为宿主内置分隔符。`click` 可改绑到任意包声明的动作，设为 `"none"` 禁用点击。

### 组件接口 v1

宿主直接启动每个包的可执行文件，每包一个进程，不经过 shell。双方通过 UTF-8 JSON Lines 通信，每行一个 JSON 对象。包从 stdout 发出完整快照，从 stdin 读取事件，读到 EOF 时自行退出。

```json
{"version":1,"actions":["cpu","disk"],"items":{"cpu":[{"kind":"metric","title":"CPU","text":"38%","color":"0xff9ece6a","trace":[12,38],"action":"cpu"}],"disk":[{"kind":"text","text":"42 GB"}]}}
```

`items` 中每个键都对应一个数组。数组元素只有 `kind` 必填，可附加 `help` 提示。快照中的颜色均为 `0xAARRGGBB` 字符串。

| kind | 显示方式与字段 |
| --- | --- |
| `metric` | 标题 `title`、数值 `text` 和趋势 `trace` |
| `pair` | 上下行分别用 `title`、`text`，箭头用 `prefix`、`suffix`（如 ↑、↓）。对应颜色为 `titleColor`、`color`、`prefixColor`、`suffixColor` |
| `counter` | 图标 `symbol`、`iconColor` 和数值 `text`、`color` |
| `symbol` | 图标 `symbol` |
| `clock` | 宿主通过 `TimelineView` 更新时钟 |
| `tile` | 每个元素独立显示为胶囊。放在中间区域第一组时，该组单独居中 |
| `app` | 显示 `text`，通过 `pid`（Int32）获取应用图标 |
| `text` | 显示 `text` |

例如，桌面组件可以为每个胶囊提供独立的标识和右键菜单。

```json
{"version":1,"actions":["space","spaceSearch"],"items":{"spaces":[{"kind":"tile","id":"1","text":"1","selected":true,"glyphs":[":zen_browser:"],"font":"NightSpaceIcons","action":"space","context":"spaceSearch","contextTitle":"查看桌面 1 的窗口"}]}}
```

左键动作按 `item.click ?? cell.action ?? item.type` 选择，右键菜单用 `contextTitle` 显示标题并触发 `context` 动作。宿主根据各包的 `actions` 找到目标包，向其他包发送 `{"version":1,"event":"hide"}`，向目标包发送点击事件。

```json
{"version":1,"event":"click","action":"cpu","item":"cpu","id":"","x":120.5,"y":44.0,"shift":false,"option":false}
```

`x` 是点击位置的 AppKit 屏幕横坐标，`y` 是弹窗底边的屏幕纵坐标（栏顶加 8 点）。再次点击同一动作时，目标包应关闭已打开的面板。

### 可选主题（组件接口 v1）

从 0.3.1 起，每个快照都可以在顶层提供 `theme` 对象。宿主按 `providers` 的配置顺序选取第一个提供 `theme` 的包，只用该对象中给出的字段覆盖 `bar.json` 的对应主题设置。缺失的字段沿用原有配置。所有包都省略 `theme` 时，样式行为与旧版一致。

```json
{"version":1,"actions":[],"items":{},"theme":{"appearance":"dark","surface":"0xcc24283b","border":"0xff414868","radius":8}}
```

`theme` 中的字段均可省略。

| 字段 | 取值 |
| --- | --- |
| `appearance` | `"dark"` 或 `"light"` |
| `ink`、`surface`、`border`、`selectedSurface`、`selectedBorder`、`selectedInk`、`muted`、`divider`、`accent` | `0xAARRGGBB` 颜色字符串。若沿用 SketchyBar 配色，`surface` 直接使用 `SB_BACKGROUND_1` 自带的透明度，`border` 对应 `SB_BACKGROUND_2` |
| `radius`、`borderWidth` | 数字 |
| `font`、`font2`、`titleStyle`、`valueStyle` | 字符串 |

### 个人组件包的主题文件

个人组件包从 `themes/<id>.json` 读取主题。新增主题只需添加一个配置文件，无需重新编译或发版。文件中的 `theme` 使用上表字段，组件包可根据 `palette` 推导缺省值。主题可直接提供名称 `name`、排序值 `order` 和色板预览 `swatch`，也可交由组件包根据调色板自动生成。

```json
{
  "name": "夜色",
  "order": 1,
  "theme": {"appearance": "dark", "surface": "0xcc24283b", "border": "0xff414868"},
  "palette": {
    "bg": "0xff1a1b26", "surface": "0xff24283b", "overlay": "0xff414868",
    "fg": "0xffc0caf5", "grey": "0xff565f89",
    "red": "0xfff7768e", "orange": "0xffff9e64", "yellow": "0xffe0af68",
    "green": "0xff9ece6a", "blue": "0xff7aa2f7", "magenta": "0xffbb9af7",
    "purple": "0xff9d7cd8", "cyan": "0xff7dcfff"
  },
  "brewMuted": true,
  "popupBorder": "0xff414868"
}
```
