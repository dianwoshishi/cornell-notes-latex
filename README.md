# cornell-notes-latex

一个基于 LaTeX 的**康奈尔笔记模板**，支持行内提示（cue）、每页底部总结（Summary）、时间戳账本与 PDF 悬停注释。提供两种加载方式：宏包（`.sty`）与文档类（`.cls`），功能完全一致。

用 **XeLaTeX 编译两遍**（第一遍生成交叉引用，第二遍稳定布局）。

---

## 特性

- **行内提示 `\cue{...}`**：在正文任意位置插入提示，左侧提示栏自动生成对应编号徽章（红色下箭头），编号与正文锚点一一对应；多条提示自动错位避免重叠。
- **每页总结**：用 `summary` 环境写页内片段，用 `\pagesummary{...}` 显式收尾并分页；每页底部固定绘制 Summary 框，未写内容的页显示空框。
- **时间戳账本**：每条 cue / summary 首次编译时记录系统时间，之后重编译时间冻结不变；日期以小号灰字显示在条目末尾，鼠标悬停徽章可看完整时间。
- **内容寻址 key**：账本 key 由内容哈希生成，**插入 / 删除 / 重排条目不影响既有时间**；修改某条内容则视为新条目、记录当天时间。
- **墓碑机制**：从账本中删除某行，该条目不再重新记录时间、日期不显示，但条目结构保留。
- **正文零占位**：正文锚点徽章零宽零高，不占用正文空间、不撑行距。

---

## 文件结构

```
cornell-notes-latex/
├── cornellnotes.sty                  # 宏包版本（\usepackage 加载）
├── cornellnotes.cls                  # 文档类版本（\documentclass 加载）
├── examples/
│   ├── package-demo/                 # .sty 用法示例
│   │   ├── cornellnotes.tex
│   │   └── cornellnotes.pdf          # 编译好的示例 PDF
│   └── class-demo/                   # .cls 用法示例
│       ├── cornellnotes-cls.tex
│       └── cornellnotes-cls.pdf
├── LICENSE                           # MIT 许可证
└── README.md
```

---

## 快速开始

### 方式一：宏包 `.sty`

```latex
\documentclass[11pt,a4paper,UTF8]{ctexart}
\usepackage[
  leftmargin=50mm,
  cuewidth=45mm,
  summaryheight=55mm,
  cuetitle=提示,
  summarytitle=总结
]{cornellnotes}

\setlength{\parindent}{2\ccwd}

\begin{document}
\cue{核心问题一}
这里写正文。
\begin{summary}
页内总结片段。
\end{summary}
\pagesummary{本页收尾总结}
\end{document}
```

### 方式二：文档类 `.cls`

所有选项直接写在 `\documentclass` 中，无需 `\usepackage`：

```latex
\documentclass[
  11pt, a4paper, UTF8,
  leftmargin=50mm,
  cuewidth=45mm,
  summaryheight=55mm,
  cuetitle=提示,
  summarytitle=总结
]{cornellnotes}

\setlength{\parindent}{2\ccwd}

\begin{document}
\cue{核心问题一}
这里写正文。
\begin{summary}
页内总结片段。
\end{summary}
\pagesummary{本页收尾总结}
\end{document}
```

### 编译命令

```bash
xelatex main.tex
xelatex main.tex    # 第二遍稳定交叉引用
```

或从任意示例目录直接编译：

```bash
cd examples/package-demo && xelatex cornellnotes.tex && xelatex cornellnotes.tex
cd examples/class-demo   && xelatex cornellnotes-cls.tex && xelatex cornellnotes-cls.tex
```

---

## 依赖

XeLaTeX（推荐，支持中文）或 LuaLaTeX。宏包依赖：`geometry`、`eso-pic`、`tikz`（`arrows.meta`）、`snotez`、`environ`、`expl3`、`datetime2`、`pdfcomment`、`kvoptions`；文档类另需 `ctex` 提供 `\ccwd`（缺失时有 fallback）。这些宏包均包含在主流 TeX 发行版（TeX Live / MiKTeX）中。

---

## 命令与选项

### 命令

| 命令 | 作用 |
|------|------|
| `\cue{提示文字}` | 在正文当前位置插入行内提示，左侧生成对应编号徽章 |
| `\begin{summary} ... \end{summary}` | 页内总结片段，多个片段合并到本页底部 Summary 框 |
| `\pagesummary{收尾总结}` | 显式收尾本页总结并分页；无总结时也可调用以开新页 |

### 主要选项

| 选项 | 默认值 | 说明 |
|------|--------|------|
| `leftmargin` | `50mm` | 正文左边界到纸张左边缘距离 |
| `cuewidth` | `35mm` | 左侧提示栏宽度 |
| `cuesep` | `5mm` | 提示栏与正文间距 |
| `topmargin` / `bottommargin` / `rightmargin` | `5mm` | 页边距 |
| `summaryheight` | `40mm` | 底部 Summary 框高度 |
| `cuetitle` / `summarytitle` | `CUE` / `Summary` | 栏目标题文字 |
| `rulegap` | `22pt` | 正文横线间距 |
| `showcueline` / `showrules` | `true` | 是否画左侧竖线 / 正文横线 |
| `summarycontentoffset` | `6mm` | Summary 标题基线到内容顶部的下移量 |
| `cuenoteoffset` | `1.95ex` | 正文 cue 锚点徽章的垂直偏移 |

选项在 `.sty` 中写进 `\usepackage[...]{cornellnotes}`，在 `.cls` 中写进 `\documentclass[...]{cornellnotes}`。

---

## 时间戳账本机制

每次编译会在**文档所在目录**生成两个账本文件（以 `\jobname` 命名）：

- `<jobname>.timestamps`：`key=value` 格式，保存每条目的首次写入时间。
- `<jobname>.tskeys`：曾出现过的 key 全集，用于墓碑判定。

关键行为：

1. **时间冻结**：key 已存在时读取缓存值，重编译不改变时间。
2. **内容寻址**：key = 前缀（`c`=cue，`s`=summary）+ 内容 MD5 前 8 位。插入 / 删除 / 重排条目不影响既有时间；改一个字则视为新条目、记录当天时间。
3. **墓碑**：只删 `.timestamps` 中某行、保留 `.tskeys` 中该 key → 该条目时间被抹除、日期不显示，且不会重新记录。完全重置需同时删除两个文件。
4. **延迟保存**：新增时间在 `\AtEndDocument` 统一写回；编译中途异常退出时本次新增不落盘。

**这两个账本文件是运行时状态，已在 `.gitignore` 中排除、不随项目分发。** 因此你 clone 后首次编译，各条目会记录你当天的日期——这是预期行为。示例 PDF 中的日期（20/22 号）是作者首次编译时的历史记录。

---

## 已知限制

- 显示公式 / 表格 / 图片会撑开行高，固定间距的背景横线不会随之调整，可能局部错位。
- 公式提示需与 `\cue` 写在同一段落行（行内 `$...$`）；`\[...\]` 会把公式推到下一行导致提示错位。
- 边注内容依赖 `snotez` 的 `\sidenote` 立即排版行为；若未来版本改为延迟到 shipout，需复核冻结宏的取值。
- 每页 Summary 内容总量不要超过 `summaryheight - 8mm`，超出会向下溢出。
- PDF 悬停注释依赖阅读器对 PDF Widget 的支持，浏览器 / 微信预览可能不渲染；日期已同时以可见灰字显示，不依赖悬停。

---

## 许可证

MIT License，详见 [LICENSE](LICENSE)。版权持有者可自行修改许可证中的署名。
