% cornellnotes.cls
% Cornell Notes document class (由 cornellnotes.sty 转换，两版并存)。
% 用法：\documentclass[11pt,a4paper,UTF8,leftmargin=50mm,...]{cornellnotes}
% 其余说明、选项与命令均与 cornellnotes.sty 一致。
% Compile with XeLaTeX (recommended for Chinese) or LuaLaTeX.
% ============================================================
% 使用说明 / 限制
% - 需编译两次（tikz remember picture + snotez 交叉引用）。
% - 依赖 geometry / eso-pic / tikz(arrows.meta) / snotez / environ / expl3 / datetime2 / pdfcomment。
% - 每条 cue / summary 首次编译时取系统时间，延迟到 \AtEndDocument 统一写入
%   \jobname.timestamps（key=value 账本）；之后重编译从账本读取、时间冻结不变。
%   延迟保存的代价：编译中途异常退出时本次新增时间不落盘，下一遍会重新记录。
%   墓碑机制：另有 \jobname.tskeys 记录所有曾出现的 key。若从 timestamps 删掉某行，
%   该 key 被视为墓碑——不再重新记录时间、日期也不显示；要完全重置请同时删除两个文件。
%   日期 (YYYYmmdd) 由 TikZ 画成小号灰字，统一放在 cue 提示与 summary 条目的末尾；
%   两处徽章都不带日期，正文锚点亦不带日期、不占版面位置。
%   鼠标悬停徽章显示"记录于 YYYY.MM.DD HH:MM"（依赖阅读器对 PDF 注释的支持）；
%   墓碑条目没有时间，不挂 tooltip、不显示日期，也不残留空格——但徽章编号仍绘制：
%   墓碑语义是"时间被抹除、条目结构保留"，若连徽章一起吞掉会断掉 cue/正文锚点的对应关系。
%   账本 key 用内容哈希（MD5 前 8 位 + c/s 前缀），与每页显示编号、条目位置均无关：
%   插入/删除/重排条目不影响既有时间；修改某条内容则视为新条目、记录当天时间。
% - \setsidenotes 键名依赖 snotez 版本；当前版本已验证可用。
% - 正文区高度已扣除 summaryheight，正文不会写进底部 Summary 预留区。
% - summary 环境按"写入时所在页"收集：同页多个合并到该页底部总结区，换页自动清空；
%   每页前景层都会画总结外壳，未写 summary 的页显示空白框。
% - 显示公式/表格/图片会撑开行高，固定间距的背景横线不会随之调整，可能局部错位。
% - 公式提示对齐：把 \cue 与公式写在同一段落行（行内 $...$ 或 \cueformula），提示才与
%   公式对齐；\[...\] 会把公式推到下一行并引入弹性间距，导致提示停在上一行。
%   \sidenote 底层为 \marginpar，不能放进 \mbox/\text 等盒子锚定显示公式。
%   边注内容依赖 snotez 的 \sidenote 立即排版（当前版本为立即 \marginpar）：\cn@thistime /
%   \cn@thisdate / \cn@thiscue 在 \cue 内已 \edef 冻结，若未来 snotez 改为延迟到 shipout
%   才展开，这些局部宏可能取到最后一个 cue 的值，需重新核对。
% - 正文区已扣除 summaryheight；Summary 由前景层固定绘制在页底，不再依赖 \vfill。
%   页内 summary 片段用 summary 环境，页末用 \pagesummary{...} 收尾；未显式收尾
%   而自然分页且本页有 summary 时，FG 会发出 PackageWarning。
% - 每页合并后的 summary 总量不要超过 summaryheight-8mm（FG 内 parbox 的可用高度），
%   超出会向下溢出；内容多时调大 summaryheight 或拆到下一页用新的 \pagesummary。
% - summary 的 right 用 \cn@rightmargin，与正文右边界一致；改边距时三个选项同步生效。
% - 上边距变小时 CUE 标题需相应上移（当前 yshift=-1mm），避免与第一条提示重叠。
% - 边注左缘 = leftmargin - cuesep - cuewidth；需保证 leftmargin >= cuesep+cuewidth，
%   否则提示栏会越出纸张左缘（当前 50 >= 5+35，安全）。
% - 正文横线画到纸右缘（\the\paperwidth），不受 rightmargin 约束，为满幅通栏风格。
% - 默认 plain 页样式会显示页码；如需无页码，导言区加 \pagestyle{empty}。
% ============================================================

\NeedsTeXFormat{LaTeX2e}[2020/10/01]
\ProvidesClass{cornellnotes}[2026/12/22 v1.0 Cornell Notes document class]

% ============================================================
% 1. Options
% ============================================================
\RequirePackage{kvoptions}
\SetupKeyvalOptions{family=cn,prefix=cn@}

\DeclareStringOption[35mm]{cuewidth}        % 左侧提示栏宽度
\DeclareStringOption[5mm]{cuesep}           % 提示栏与正文间距
\DeclareStringOption[50mm]{leftmargin}      % 正文左边界到纸张左边缘距离
\DeclareStringOption[5mm]{topmargin}        % 上边距
\DeclareStringOption[5mm]{bottommargin}     % 下边距
\DeclareStringOption[5mm]{rightmargin}      % 右边距
\DeclareStringOption[40mm]{summaryheight}   % Summary 框最小高度
\DeclareStringOption[CUE]{cuetitle}         % 左上角标签文字
\DeclareStringOption[Summary]{summarytitle} % Summary 标签文字
\DeclareStringOption[0.6pt]{linewidth}      % 竖线和边框线宽
\DeclareStringOption[22pt]{rulegap}         % 正文横线间距
\DeclareStringOption[0.4pt]{rulelinewidth}  % 正文横线线宽
\DeclareStringOption[3pt]{ruleoffset}       % 文字与下方横线的间距
\DeclareStringOption[6mm]{summarycontentoffset} % Summary 标题基线到内容顶部的下移量
\DeclareStringOption[1.95ex]{cuenoteoffset} % 正文 cue 锚点徽章相对基线的垂直偏移
\DeclareBoolOption[true]{showcueline}       % 是否画左侧竖线
\DeclareBoolOption[true]{showrules}         % 是否画正文横线

\DeclareOption*{\PassOptionsToClass{\CurrentOption}{ctexart}}
\ProcessOptions\relax
\LoadClass{ctexart}
\ProcessKeyvalOptions*

% \ccwd 由 ctex 提供；换用 article+xeCJK 时提供 fallback，避免未定义报错
\providecommand{\ccwd}{1em}

% ============================================================
% 2. Dependencies
% ============================================================
\RequirePackage{geometry}

\geometry{
  a4paper,
  top=\cn@topmargin,
  bottom=\cn@bottommargin,
  right=\cn@rightmargin,
  left=\cn@leftmargin,
  marginparsep=\cn@cuesep,
  marginparwidth=\cn@cuewidth,
  includehead=false,
  includefoot=false,
  % 正文区扣除底部总结区高度，正文不会写进 Summary 预留区
  textheight=\dimexpr\paperheight-\cn@topmargin-\cn@bottommargin-\cn@summaryheight\relax
}

\RequirePackage{eso-pic}
\RequirePackage{tikz}
\usetikzlibrary{arrows.meta}  % Stealth 箭头尖
\RequirePackage{snotez}
% 康奈尔笔记的提示栏不需要编号：全局关闭边注标记，保留 snotez 的自动错位机制
\setsidenotes{
  note-mark-format={},
  text-mark-format={},
  note-mark-sep={}
}
\RequirePackage{environ}   % 按页收集 summary 环境内容
% 时间戳账本：expl3 提供 prop/文件读写，datetime2 提供系统时间，pdfcomment 提供 PDF 悬停注释
\RequirePackage{expl3}
\RequirePackage{datetime2}
\RequirePackage{pdfcomment}

% ============================================================
% 3. Internal lengths / helpers
% ============================================================
\makeatletter

% 长度寄存器 -> 纯数字(pt)，避免 pgfmath 隐式解析长度寄存器
\newcommand{\cn@ptof}[1]{\strip@pt#1}

\newlength{\cn@bodyleft}
\newlength{\cn@ruleskip}
\newlength{\cn@topdist}
\newlength{\cn@botdist}
\newlength{\cn@sumht}
\newlength{\cn@ruleoff}
\newlength{\cn@sumoff}       % Summary 标题基线到内容顶部的下移量（选项 summarycontentoffset）
\newlength{\cn@cueoff}       % 正文 cue 锚点徽章垂直偏移（选项 cuenoteoffset）
\setlength{\cn@ruleskip}{\cn@rulegap}
\setlength{\cn@ruleoff}{\cn@ruleoffset}
\setlength{\cn@topdist}{\cn@topmargin}
\setlength{\cn@botdist}{\cn@bottommargin}
\AtBeginDocument{%
  \setlength{\cn@sumht}{\cn@summaryheight}%
  \setlength{\cn@sumoff}{\cn@summarycontentoffset}%
  \setlength{\cn@cueoff}{\cn@cuenoteoffset}%
}
\AtBeginDocument{%
  \setlength{\cn@bodyleft}{\dimexpr 1in+\oddsidemargin\relax}%
  % 正文行距与横线间距一致，使文字恰好压在横线上
  \setlength{\baselineskip}{\cn@ruleskip}%
  \setlength{\topskip}{\cn@ruleskip}%
}

% 让边注出现在左侧
\reversemarginpar

% ============================================================
% 3b. 时间戳账本：每条 cue / summary 首次写入时记录系统时间并冻结
%     所有条目集中存于单一文件 \jobname.timestamps（每行 key=value）：
%       \AtBeginDocument 全量读入内存 prop；\cnRecordTime{id} 内存查询，
%       新 key 才取当前时间、存 prop 并全量重写文件。
%     时间经 \cnTimeText（纯文本宏）传给 pdfcomment 的悬停注释，不占页面空间。
%     账本 key 采用内容寻址：key = 前缀 + \mdfivesum{\detokenize{内容}} 的前 8 位十六进制。
%     内容不变则 key 不变——在文档中插入/删除/重排条目不会让时间张冠李戴；
%     修改某条内容（哪怕一字）会生成新 key、视为新条目并记录当天时间。
%     前缀 c= cue，s= summary；显示编号（每页重置）与账本 key 完全解耦。
% ============================================================
% cueuid/sumuid 保留但不再用于账本 key（仅兼容旧文档若引用）；新 key 由内容哈希生成。
\newcounter{cueuid}
\newcounter{sumuid}

\ExplSyntaxOn
\prop_new:N  \g_cn_ts_prop         % 有效时间戳：key -> YYYY.MM.DD HH:MM
\prop_new:N  \g_cn_ts_known_prop   % 所有曾出现的 key（墓碑判定：已知但已删除则不再记录）
\bool_new:N  \g_cn_ts_dirty_bool   % timestamps 是否有新增（延迟保存）
\bool_new:N  \g_cn_ts_known_dirty_bool % tskeys 是否有新增
\tl_new:N    \l_cn_ts_value_tl
\tl_new:N    \l_cn_ts_empty_tl     % 空值，供 known prop 写入
\tl_new:N    \g_cn_ts_result_tl
\tl_new:N    \cnTimeText          % 纯文本名：供 \pdftooltip 在正文中安全展开
\tl_new:N    \cnDateText          % 可见短日期 YYYYMMDD，供提示/总结末尾直接显示
\tl_new:N    \l_cn_ts_date_tl     % 派生短日期时的中间变量
\ior_new:N   \g_cn_ts_ior
\iow_new:N   \g_cn_ts_iow
\ior_new:N   \g_cn_ts_keys_ior
\iow_new:N   \g_cn_ts_keys_iow

% 把账本文件读入 prop 的通用读入器（#1=接收 prop，#2=文件名，#3=分隔符）。
% 行形如 key<sep>value 则写入 value；单列文件（无分隔符，如 tskeys）则写入空 value。
% 注意 ##1=当前行，##2/#3 在嵌套定义中需用 ## 前缀（expl3 映射内联参数）。
\cs_new_protected:Npn \cn_ts_read_file:Nnn #1 #2 #3
  {
    \file_if_exist:nT { #2 }
      {
        \ior_open:Nn \g_cn_ts_ior { #2 }
        \ior_str_map_inline:Nn \g_cn_ts_ior
          {
            \seq_set_split:Nnn \l_tmpa_seq { #3 } { ##1 }
            \seq_if_empty:NF \l_tmpa_seq
              {
                \seq_pop_left:NN \l_tmpa_seq \l_tmpa_tl
                \seq_if_empty:NTF \l_tmpa_seq
                  { \prop_gput:NVV #1 \l_tmpa_tl \l_cn_ts_empty_tl }
                  {
                    \seq_pop_left:NN \l_tmpa_seq \l_tmpb_tl
                    \prop_gput:NVV #1 \l_tmpa_tl \l_tmpb_tl
                  }
              }
          }
        \ior_close:N \g_cn_ts_ior
      }
  }
% 读取两个账本（文件不存在则静默跳过，首次编译走此路）：
%   timestamps: key=value（有效时间戳）；tskeys: 每行一个 key（曾出现全集，墓碑判定用）。
% 单列文件用树形分隔符 |（key 中不会出现）走"无分隔符"分支写入空 value。
% 读完后把 timestamps 里已有的 key 合并进 known（兼容从旧版账本升级），并标记 tskeys 待写回。
\cs_new_protected:Npn \cn_ts_load:
  {
    \cn_ts_read_file:Nnn \g_cn_ts_prop { \jobname.timestamps } { = }
    \cn_ts_read_file:Nnn \g_cn_ts_known_prop { \jobname.tskeys } { | }
    \prop_map_inline:Nn \g_cn_ts_prop
      {
        \prop_if_in:NnF \g_cn_ts_known_prop { ##1 }
          {
            \prop_gput:Nnn \g_cn_ts_known_prop { ##1 } { }
            \bool_gset_true:N \g_cn_ts_known_dirty_bool
          }
      }
  }

% 条件写回（延迟到 \AtEndDocument 统一执行）：只在有新增时才全量重写对应文件。
% 对 tskeys 写入所有曾出现的 key（每行一个），保证墓碑状态跨编译持久。
\cs_new_protected:Npn \cn_ts_save:
  {
    \bool_if:NT \g_cn_ts_dirty_bool
      {
        \iow_open:Nn \g_cn_ts_iow { \jobname.timestamps }
        \prop_map_inline:Nn \g_cn_ts_prop
          { \iow_now:Nn \g_cn_ts_iow { ##1=##2 } }
        \iow_close:N \g_cn_ts_iow
        \bool_gset_false:N \g_cn_ts_dirty_bool
      }
    \bool_if:NT \g_cn_ts_known_dirty_bool
      {
        \iow_open:Nn \g_cn_ts_keys_iow { \jobname.tskeys }
        \prop_map_inline:Nn \g_cn_ts_known_prop
          { \iow_now:Nn \g_cn_ts_keys_iow { ##1 } }
        \iow_close:N \g_cn_ts_keys_iow
        \bool_gset_false:N \g_cn_ts_known_dirty_bool
      }
  }

% 取当前系统时间并格式化为 YYYY.MM.DD HH:MM（x 展开拍平成纯字符串）
\cs_new_protected:Npn \cn_ts_now:
  {
    \DTMsavenow{cnfcrt}
    \tl_set:Nx \l_cn_ts_value_tl
      {
        \DTMfetchyear{cnfcrt} .
        \DTMtwodigits{ \DTMfetchmonth{cnfcrt} } .
        \DTMtwodigits{ \DTMfetchday{cnfcrt} }
        \c_space_tl
        \DTMtwodigits{ \DTMfetchhour{cnfcrt} } :
        \DTMtwodigits{ \DTMfetchminute{cnfcrt} }
      }
  }

% 从账本值 YYYY.MM.DD HH:MM 派生可见短日期 YYYYMMDD。
% 用固定字符位置截取，不依赖 \DTM 语言设置，也不改动账本内容。
% 必须用变量版 \tl_range:Nnn：\tl_range:nnn 不展开 token list 参数，
% 传 \l_tmpa_tl 进去只会截到宏名本身（单 token），结果仍是完整时间串。
\cs_new_protected:Npn \cn_date_compact:n #1
  {
    \tl_set:Nx \l_cn_ts_date_tl { #1 }
    \tl_set:Nx \cnDateText
      {
        \tl_range:Nnn \l_cn_ts_date_tl { 1 } { 4 }
        \tl_range:Nnn \l_cn_ts_date_tl { 6 } { 7 }
        \tl_range:Nnn \l_cn_ts_date_tl { 9 } { 10 }
      }
  }

% \cnRecordTime{id} 的三态判定：
%   1) key 在 timestamps        -> 有效缓存，直接返回（冻结）
%   2) key 不在 timestamps，但在 tskeys（曾出现、被用户删行）-> 墓碑：返回空时间，不再记录、不写回
%   3) key 两者都不在            -> 全新条目：取当前时间，加入两个 prop，打 dirty 标记（延迟写回）
% 结果同时放入 \g_cn_ts_result_tl 与 \cnTimeText（后者供 pdftooltip 按值取用），
% 并派生 \cnDateText（供提示/总结末尾的可见日期）；墓碑时两者均为空，日期节点不绘制。
\cs_new_protected:Npn \cn_record_time:n #1
  {
    \tl_set:Nx \l_tmpa_tl { #1 }   % 先把 id（含 \cnContentKey 等）展开成纯文本 key
    \prop_if_in:NVTF \g_cn_ts_prop \l_tmpa_tl
      { \tl_set:Nx \g_cn_ts_result_tl { \prop_item:NV \g_cn_ts_prop \l_tmpa_tl } }
      {
        \prop_if_in:NVTF \g_cn_ts_known_prop \l_tmpa_tl
          { \tl_set:Nn \g_cn_ts_result_tl { } }   % 墓碑：空时间，不重新记录
          {
            \cn_ts_now:
            \prop_gput:NVV \g_cn_ts_prop \l_tmpa_tl \l_cn_ts_value_tl
            \prop_gput:NVV \g_cn_ts_known_prop \l_tmpa_tl \l_cn_ts_empty_tl
            \bool_gset_true:N \g_cn_ts_dirty_bool
            \bool_gset_true:N \g_cn_ts_known_dirty_bool
            \tl_set_eq:NN \g_cn_ts_result_tl \l_cn_ts_value_tl
          }
      }
    \tl_set_eq:NN \cnTimeText \g_cn_ts_result_tl
    \cn_date_compact:n { \g_cn_ts_result_tl }
  }
% 内容寻址 key：key = <前缀><MD5 前 8 位>，MD5 输入为 \detokenize{内容}。
% \detokenize 锁定原始 token：内容里的宏（如 \textbf）不会被展开，保证 key 只随字面内容变化。
% \mdfivesum 是 XeTeX 原生原语，跨编译稳定（已验证）；取前 8 位（32bit）碰撞概率对笔记场景可忽略。
% 结果放入 \cnContentKey（无 @ 名），供 \cue / \cn@beginsummary 直接传给 \cnRecordTime。
\tl_new:N \cnContentKey
\cs_new_protected:Npn \cn_content_key:nn #1 #2
  {
    \tl_set:Nx \l_tmpa_tl { \mdfivesum { \detokenize { #2 } } }
    \tl_set:Nx \cnContentKey { #1 \tl_range:Nnn \l_tmpa_tl { 1 } { 8 } }
  }
% 导出为无 @ / 无下划线的普通命令名，供 \makeatother 后的正文与徽章宏调用
\cs_set_eq:NN \cnTsLoad \cn_ts_load:
\cs_set_eq:NN \cnRecordTime \cn_record_time:n
\cs_set_eq:NN \cnTsSave \cn_ts_save:
\cs_set_eq:NN \cnContentHash \cn_content_key:nn
\ExplSyntaxOff

\AtBeginDocument{\cnTsLoad}
% 问题 9：延迟保存——文档末尾统一写回（有新增才写），避免每条 cue 重写整个账本。
\AtEndDocument{\cnTsSave}

% 判空用的临时宏预先声明（问题 14）：避免组外调用时 \edef 定义泄漏，意图更清晰。
% 依赖锁定（问题 2）：\edef 与 \@empty 都是 \long 定义，下面 \ifx 判空才成立；
% 若把 \edef 改成 \def，long 状态不一致会导致墓碑（空值）判空失效、画出空括号。
\newcommand{\cn@datearg}{}
\newcommand{\cn@tiparg}{}
% 统一 tooltip 包装（问题 3）：#1=有实际尺寸的排版内容，#2=已冻结的时间文本（可为空）。
% 时间为空（墓碑条目）时不挂 tooltip，避免悬停显示"记录于 "（末尾空白）。
% 契约：#2 必须是纯文本（字面时间或空），不可含字体/排版命令——内部 \edef 会展开 #2
% 中所有可展开宏，若含 \fontsize 等会重演 \@nomath 递归（同 \cn@datefmt 的保护理由）；
% 若需传宏，先 \edef 拍平再传入。
% 判空依赖（同 \cn@datefmt）：\edef 与 \@empty 都是 \long 定义，\ifx 才成立；改 \def 会破坏。
\newcommand{\cn@tip}[2]{%
\edef\cn@tiparg{#2}%
\ifx\cn@tiparg\@empty #1\else\pdftooltip{#1}{记录于 #2}\fi
}
% summary 条目末尾的日期节点：小号灰字（7pt）。
% 用于 \pagesummary 收尾条目与页内 summary 片段的末尾。
% 参数为空（墓碑条目被抹除时间）时不绘制任何内容，避免出现空括号。
% 前置 ~ 也纳入判空分支（问题 4）：墓碑时不再残留一个不换行空格再接 \par。
% 字体命令只在该宏执行时（FG shipout）展开；进入 \edef 链的是宏名 + 已冻结的字面日期，
% 故不会重演字体命令在 edef 中递归触发 \@nomath 的问题。
\newcommand{\cn@datefmt}[1]{%
% 先把 #1 拍平成字面值再判空：\detokenize{#1} 只看到宏名（非空），无法识别空值宏。
% #1 是纯日期文本（或空），\edef 展开安全，不含字体命令。
\edef\cn@datearg{#1}%
\ifx\cn@datearg\@empty\else
~\begin{tikzpicture}[baseline=-0.9pt, x=11pt, y=11pt]
\node[anchor=base west, inner sep=0pt,
font=\sffamily\fontsize{7}{7}\selectfont, color=black!55]
at (0,0) {(\cn@datearg)};
\end{tikzpicture}%
\fi
}

% ============================================================
% 提示标记：数字 + Stealth 箭头尖，合成一个紧凑的 TikZ 徽章
% 数字紧贴箭杆上端、箭头尖向下指示正文起点；整体高约 1em
% 编号每页独立：page 步进（换页输出）时把提示计数器归零
% ============================================================
\newcounter{cuenote}
\@addtoreset{cuenote}{page}
% #1 = 已冻结的编号字面值（\cn@thiscue）。与 \summarkside 对齐：编号由调用方 \edef 拍平后传入，
% 不依赖 \thecuenote 的展开时机——避免延迟上下文里取到最后一个编号。
% 徽章只保留数字 + Stealth 箭头尖，日期已移到提示文字末尾（见 \cn@datefmt）。
% 字体命令只在本宏执行时展开，不进 \edef 链，避免 \@nomath 递归。
\newcommand{\cuemarkside}[1]{%
\begin{tikzpicture}[
baseline=-0.25ex,
% 固定绝对单位：边注在 \small 下、正文在正常字号下调用，若用 em 徽章大小会不一致。
% 取 11pt = 当前正文 11pt 文档的 1em，正文视觉不变，边注统一到同尺寸。
x=11pt, y=11pt,
line width=0.55pt,
line cap=round,
line join=round
]
% 数字：紧贴箭杆上端，字号放大以保证可读
\node[anchor=base, inner sep=0pt,
font=\sffamily\bfseries\fontsize{8}{8}\selectfont]
at (0,0.22) {#1};
% Stealth 箭头尖：开口加宽、缩短箭杆，尖端向下
\draw[red, -{Stealth[length=4pt,width=6pt,inset=1.8pt]}]
  (0,0.10) -- (0,-0.18);
\end{tikzpicture}%
}
% 正文锚点：零宽、零高度，叠在锚点处，不占正文位置、不撑行距。
% #1 = 已冻结的编号字面值；tooltip 挂在有实际尺寸的 \cuemarkside 上（零宽 \rlap 热区会退化为 0），
% 悬停时间用 \cn@thistime（\cue 内已 \edef 冻结），与边注同一时间来源，不依赖 pdftooltip 展开时机。
% 走 \cn@tip：墓碑条目时间为空时不挂 tooltip，避免悬停显示"记录于 "。
\newcommand{\cuemark}[1]{%
\raisebox{\cn@cueoff}[0pt][0pt]{\rlap{\cn@tip{\cuemarkside{#1}}{\cn@thistime}}}%
}

% ============================================================
% 4. Public command: \cue{...}
%    用法：在正文中需要提示的位置写 \cue{提示内容}
% ============================================================
\newcommand{\cue}[1]{%
  \stepcounter{cuenote}%
  % 内容寻址 key：由提示内容算 MD5 前 8 位（c 前缀）。插入/删除其他条目不影响本条 key。
  % 先记录时间，把值写入 \cnTimeText / \cnDateText。
  % 立即 \edef 冻结两份文本：sidenote 在 shipout 才展开，不冻结会让所有提示显示最后一条的时间/日期。
  \cnContentHash{c}{#1}%
  \cnRecordTime{\cnContentKey}%
  \edef\cn@thistime{\cnTimeText}%
  \edef\cn@thisdate{\cnDateText}%
  % 冻结当前编号：与 \cn@beginsummary 冻结 \thesumnote 同理，避免徽章在延迟展开时取到最后编号。
  \edef\cn@thiscue{\thecuenote}%
  % 边注布局：编号箭头徽章 + 提示内容 + 末尾日期（与 summary 一致，统一用 \cn@datefmt）；
  % 正文锚点：同编号徽章，对应关系不依赖垂直位置。
  % 日期用 \cn@datefmt 画在提示末尾（低调灰字）；徽章不再内嵌日期，避免与箭头拥挤。
  % 日期宏体含字体命令，\cn@thisdate 已 \edef 冻结成字面值，进入 sidenote 后不进 edef 链。
  % tooltip 走 \cn@tip（墓碑不挂）；日期前置空格移到 \cn@datefmt 内部判空分支，墓碑不留空空格。
  \sidenote{\raggedright\sffamily\small\cn@tip{\cuemarkside{\cn@thiscue}}{\cn@thistime}\,\ignorespaces #1\cn@datefmt{\cn@thisdate}}%
  \cuemark{\cn@thiscue}\unskip\ignorespaces
}

% 单行公式提示：把 \cue 与行内公式放在同一段落行，提示与公式对齐
% 用法：\cueformula{公式提示}{E = mc^2}
\newcommand{\cueformula}[2]{%
  \par\noindent\cue{#1}$\displaystyle #2$\par
}

% ============================================================
% 5. summary 标记：语义为"总结到此结束"
%    徽章 = 蓝色左指箭头 + 蓝色数字（水平排列，箭头在数字左边），
%    与 cue 的"数字在上 + 红色向下箭头"（从这里开始）构成开始/结束对照。
%    编号独立于 cue（sumnote），同样每页重置；正文零宽锚点 + 汇总区同号徽章。
% ============================================================
\newcounter{sumnote}
\@addtoreset{sumnote}{page}
% 徽章只保留蓝色左箭头 + 数字，日期已移到总结条目末尾（见 \cn@datefmt）。
\newcommand{\summarkside}[1]{%
\begin{tikzpicture}[
baseline=-0.30ex,
% 固定绝对单位，避免徽章在正文锚点与汇总区因字号不同而大小不一致（同 \cuemarkside）
x=11pt, y=11pt,
line width=0.55pt,
line cap=round,
line join=round
]
% 左指实心箭头：尖端朝左，指向已写完的正文，表示"总结到此结束"
\draw[blue!70!black, -{Triangle[length=4pt,width=5.5pt]}]
  (0.55,0) -- (0.15,0);
% 数字：蓝色，紧贴箭头右侧
\node[anchor=base west, inner sep=0pt,
font=\sffamily\bfseries\fontsize{8}{8}\selectfont,
color=blue!70!black]
at (0.55,-0.30) {#1};
\end{tikzpicture}%
}
% 正文锚点：零宽、零高度，就地叠在 summary 结束处，不占正文位置、不撑行距。
% 不放 \leavevmode——在段落间（vertical mode）时只插入零高盒，绝不新开段落/新行。
% 接受已冻结的编号参数——若直接写 \thesumnote，TikZ node 会延迟到 shipout 才展开，
% 导致所有锚点都显示最后一个编号。
% 接受 {编号}{已冻结的时间文本}：tooltip 挂在有尺寸的 \summarkside 徽章上（徽章已不含日期），
% 外层 \rlap+\raisebox[0pt][0pt] 保持零占位、不撑行距；走 \cn@tip，墓碑不挂 tooltip。
\newcommand{\summark}[2]{%
  \raisebox{1.2ex}[0pt][0pt]{\rlap{\cn@tip{\summarkside{#1}}{#2}}}%
}

% ============================================================
% 5b. Public environment: summary
%     正文中可写任意多个 summary，按"写入时所在页"收集，
%     在该页 shipout 时输出到该页底部的 Summary 区；换页自动清空重新收集。
%     \begin{summary} 总结内容 \end{summary}
% ============================================================
% 页级收集器：\cn@hassummary 标记本页是否有内容；\cn@pagesummary 累积本页 summary 正文
\newif\ifcn@hassummary
\cn@hassummaryfalse
\newcommand{\cn@pagesummary}{}
% 是否在当前位置放正文锚点：页内 summary 片段为 true；\pagesummary 收尾为 false
\newif\ifcn@markbody
\cn@markbodyfalse
% 开始一条总结：#1 = 该条总结的原始内容（用于内容寻址 key），冻结编号徽章并按需放正文锚点。
% 编号若不冻结，所有条目在末尾统一展开会取到最后一个编号。
\newcommand{\cn@beginsummary}[1]{%
  \global\cn@hassummarytrue
  \stepcounter{sumnote}%
  % 内容寻址 key：由总结内容算 MD5 前 8 位（s 前缀），插入/重排不影响本条时间。
  % 记录时间写入 \cnTimeText / \cnDateText；再 \edef 按值冻结——汇总区在 shipout 才展开，
  % 不冻结会取到最后一条的时间/日期。
  \cnContentHash{s}{#1}%
  \cnRecordTime{\cnContentKey}%
  \edef\cn@thistime{\cnTimeText}%
  \edef\cn@thisdate{\cnDateText}%
  % 仅页内 summary 片段：汇总区加编号徽章 + 正文放锚点；日期在条末追加（见 collectsummarybody）。
  % \pagesummary 收尾既不放正文锚点，也不在汇总区显示编号与符号。
  \ifcn@markbody
    % 冻结编号/时间：两者在 \edef 时展开成字面值，安全（纯数字串，无字体命令）；
    % 日期 \cn@thisdate 已冻结，留给 \cn@collectsummarybody 追加到正文末尾。
    % \summarkside 用 \noexpand 保护，其 TikZ 字体命令留到 shipout 才执行，不进 edef 链。
    \edef\cn@do{%
      \noexpand\g@addto@macro\noexpand\cn@pagesummary{%
        \noexpand\cn@tip{\noexpand\summarkside{\thesumnote}}{\cn@thistime}\noexpand\quad}}%
    \cn@do
    \edef\cn@mark{\noexpand\summark{\thesumnote}{\cn@thistime}}%
    \cn@mark
  \fi
}
% 用于 \NewEnviron：#1 是 \BODY，必须展开一层（\unexpanded 会把 \BODY 字面存入收集器，
% FG 展开时因已离开 environ 组而报 Undefined control sequence）。
% 正文后追加日期节点：\cn@datefmt 用 \noexpand 保护（含字体命令，留到 FG shipout 执行），
% 日期 \cn@thisdate 已冻结为字面值，在 \edef 时展开安全（同 \cn@collectsummaryraw 的已验证写法）。
\newcommand{\cn@collectsummarybody}[1]{%
  \cn@beginsummary{#1}%
  \expandafter\g@addto@macro\expandafter\cn@pagesummary\expandafter{#1}%
  \edef\cn@do{%
    \noexpand\g@addto@macro\noexpand\cn@pagesummary{%
      \noexpand\cn@datefmt{\cn@thisdate}\noexpand\par}}%
  \cn@do
}
% 用于 \pagesummary：#1 可能是 \textbf 等宏，不展开直接追加，避免首宏被提前展开。
% 收尾条目无编号徽章：整条内容包一层悬停时间，末尾用 \cn@datefmt 画迷你日期节点。
% \cn@datefmt 用 \noexpand 保护（其 TikZ 字体命令留到 FG shipout 执行，不进 edef 链），
% 日期 \cn@thisdate 已冻结为字面值，在 \edef 时展开安全。
% tooltip 走 \cn@tip：墓碑时整条不挂 tooltip（否则悬停显示"记录于 "）；日期前置空格已移入 \cn@datefmt。
\newcommand{\cn@collectsummaryraw}[1]{%
  \cn@beginsummary{#1}%
  \edef\cn@do{%
    \noexpand\g@addto@macro\noexpand\cn@pagesummary{%
      \noexpand\cn@tip{\unexpanded{#1}\noexpand\cn@datefmt{\cn@thisdate}}{\cn@thistime}\noexpand\par}}%
  \cn@do
}

\NewEnviron{summary}{%
  \global\cn@markbodytrue
  \cn@collectsummarybody{\BODY}%
  % summary 锚点之后换行：后续正文从新的一行开始，不接在标记行尾
  \par
}

% ============================================================
% 5b. 显式收页：\pagesummary[可选总结]
%     \pagesummary{本页总结}  追加总结并收页
%     \pagesummary            本页不追加，直接收页
%     作用：把可选总结并入本页收集器，标记显式分页，然后 \newpage
% ============================================================
\newif\ifcn@explicitbreak
\cn@explicitbreakfalse
% 支持两种写法：\pagesummary{总结} 与 \pagesummary（无总结直接收页）。
% 方案原文的 [1][] 只接受方括号可选参数，与花括号用法不符，故用 \@ifnextchar 分派。
\newcommand{\pagesummary}{%
  \@ifnextchar\bgroup{\cn@pagesummary@with}{\cn@pagesummary@go{}}%
}
\newcommand{\cn@pagesummary@with}[1]{\cn@pagesummary@go{#1}}
\newcommand{\cn@pagesummary@go}[1]{%
  \par
  % 归零须在收集之前：确保页末收尾不带正文锚点、也不带汇总区编号徽章。
  % 若放到收集之后，则沿用上一页内 summary 片段的 true，收尾会误带徽章。
  \global\cn@markbodyfalse
  \if\relax\detokenize{#1}\relax
  \else
    % 页末收尾：只把内容并入汇总区，不放锚点、不放编号符号
    \cn@collectsummaryraw{#1}%
  \fi
  \global\cn@explicitbreaktrue
  \newpage
}
% 文档末尾避免最后一页自然结束时误报"未显式收尾"
\AtEndDocument{\global\cn@explicitbreaktrue}

% ============================================================
% 6. Page background: CUE label + vertical line
% ============================================================
\AddToShipoutPictureBG{%
  \begin{tikzpicture}[remember picture, overlay]
    % 长度统一转纯数字，避免依赖 pgfmath 对长度寄存器的隐式解析
    \pgfmathsetmacro{\cn@rulegappt}{\cn@ptof{\cn@ruleskip}}%
    \pgfmathsetmacro{\cn@ruleoffpt}{\cn@ptof{\cn@ruleoff}}%
    \pgfmathsetmacro{\cn@sumhtpt}{\cn@ptof{\cn@sumht}}%
    \pgfmathsetmacro{\cn@toppt}{\cn@ptof{\cn@topdist}}%
    \pgfmathsetmacro{\cn@botpt}{\cn@ptof{\cn@botdist}}%
    \pgfmathsetmacro{\cn@paperhtpt}{\cn@ptof{\paperheight}}%
    % 横线数取整，避免 \foreach 对小数边界行为不确定
    \pgfmathtruncatemacro{\cn@rulecount}{max(0, floor((\cn@paperhtpt - \cn@botpt - \cn@sumhtpt - \cn@toppt - \cn@rulegappt)/\cn@rulegappt))}%
    % 竖线截止位置 = 页高 - 下边距 - Summary 高度（Summary 顶部横线处）
    \pgfmathsetmacro{\cn@sumpty}{-(\cn@paperhtpt - \cn@botpt - \cn@sumhtpt)}%
    \ifcn@showcueline
      \draw[line width=\cn@linewidth]
        ([xshift=\the\cn@bodyleft]current page.north west)
        -- ([xshift=\the\cn@bodyleft, yshift=\cn@sumpty pt]current page.north west);
    \fi

    \node[anchor=north west, font=\sffamily\small] at
      ([xshift=5mm, yshift=-1mm]current page.north west)
      {\cn@cuetitle};

    % 正文书写横线：从正文首行基线开始，按 rulegap 等距排列至纸右边缘
    \ifcn@showrules
      \foreach \cn@i in {0,1,...,\cn@rulecount}{%
        % 起点 = 页顶下移 top + 一行距 + ruleoffset，使文字与横线之间留出间距
        \pgfmathsetmacro{\cn@ystart}{-\cn@toppt - \cn@rulegappt - \cn@ruleoffpt - \cn@i*\cn@rulegappt}%
        \draw[color=black!35, line width=\cn@rulelinewidth]
          ([xshift=\the\cn@bodyleft, yshift=\cn@ystart pt]current page.north west)
          -- ([xshift=\the\paperwidth, yshift=\cn@ystart pt]current page.north west);%
      }%
    \fi
  \end{tikzpicture}%
}

% ============================================================
% 7. Page foreground: Summary 外壳 + 当前页收集到的 summary 内容
%    前景层（FG）绘制，白底盖住背景横线/竖线；shipout 后清空收集器
% ============================================================
\AddToShipoutPictureFG{%
  \begin{tikzpicture}[remember picture, overlay]
    \pgfmathsetmacro{\cn@sumhtpt}{\cn@ptof{\cn@sumht}}%
    \pgfmathsetmacro{\cn@botpt}{\cn@ptof{\cn@botdist}}%
    \pgfmathsetmacro{\cn@paperhtpt}{\cn@ptof{\paperheight}}%
    % 总结区顶部 y（页顶往下的负值）
    \pgfmathsetmacro{\cn@sumtop}{-(\cn@paperhtpt - \cn@botpt - \cn@sumhtpt)}%
    % 标题基线：顶部线下约 1.5mm（4.25pt）
    \pgfmathsetmacro{\cn@sumtitley}{\cn@sumtop - 4.25}%

    % 白底覆盖总结区内的背景横线/竖线
    \fill[white] ([yshift=\cn@sumtop pt]current page.north west)
      rectangle (current page.south east);
    % 顶部通栏分隔线：从纸张左缘到右缘
    \draw[line width=\cn@linewidth]
      ([yshift=\cn@sumtop pt]current page.north west)
      -- ([yshift=\cn@sumtop pt]current page.north east);
    % 总结标题
    \node[anchor=north west, font=\sffamily\small] at
      ([xshift=3mm, yshift=\cn@sumtitley pt]current page.north west)
      {\cn@summarytitle};

    % 当前页收集到的 summary 内容
    % 内容顶部下移量由选项 summarycontentoffset 控制（默认 6mm，原硬编码）；
    % parbox 可用高度相应扣掉该下移量 + 2mm 余量（原 -8mm = -6mm - 2mm）。
    \ifcn@hassummary
      \node[anchor=north west, inner sep=0pt] at
        ([xshift=3mm, yshift=\cn@sumtitley pt-\the\cn@sumoff]current page.north west)
        {%
          \parbox[t][\dimexpr\cn@summaryheight-\cn@sumoff-2mm\relax][t]
            {\dimexpr\paperwidth-\cn@rightmargin-6mm\relax}{%
              \setlength{\parindent}{0pt}%
              \cn@pagesummary
            }%
        };
    \fi
  \end{tikzpicture}%
  % 若本页写了 summary 但不是由 \pagesummary 显式收尾（正文自然溢出分页），给出警告；
  % 本页没有 summary 时不告警，避免刷屏。注意判断须在清空 \cn@hassummary 之前。
  \ifcn@explicitbreak
    \global\cn@explicitbreakfalse
  \else
    \ifcn@hassummary
      \PackageWarningNoLine{cornellnotes}{%
        Page \thepage\space auto-paginated before \string\pagesummary.\MessageBreak
        Summary written after overflow will go to the next page.}%
    \fi
  \fi
  % 输出后清空，保证下一页重新收集
  \global\let\cn@pagesummary\empty
  \global\cn@hassummaryfalse
}

\makeatother

\endinput