# 同济大学数学教材 · 三册 LaTeX

> **最新修正版 [v1.0.4](https://github.com/ai-npee/tongji-calculus/releases/tag/v1.0.4)**：已更正信息页 QQ 群邀请链接及二维码，其他内容保持原样。旧 Release 保留。

收录同济大学数学系《高等数学》（第7版）上下册及《工程数学·线性代数》（第6版）。每册提供普通版和只含题目的做题本，共六份 PDF。成品在 [Releases](https://github.com/ai-npee/tongji-calculus/releases)，不放入 Git 历史；下载中文文件名合集可保留原文件名。根目录 PDF-SHA256.txt 对应合集内的六份 PDF；Release 的 SHA256SUMS.txt 对应直下附件及合集。

## 一键编译

在项目根目录用 PowerShell 运行：

    .\build.ps1 -Mode book -Book all
    .\build.ps1 -Mode workbook -Book all

两条命令分别编译三册普通版和三册做题本。用 upper、lower 或 linear-algebra 替换 all 可只编译指定一册，例如：

    .\build.ps1 -Mode workbook -Book linear-algebra

需要 TeX Live、XeLaTeX、latexmk、ctex、TikZ，以及 SimSun、SimHei、KaiTi、Microsoft YaHei、Times New Roman 等常用字体。编译不需要原扫描、Python 或已生成的 PDF。构建完成后在「编译输出」下按模式和批次保存新 PDF；已有 dist 成品不会被覆盖。

## 结构和还原范围

- upper/、lower/、linear-algebra/ 分别有普通版 main.tex 和做题本 workbook.tex。三册直接加载 shared/classical.sty；线代专用版式、原页编号和图表语义只在本卷目录内覆盖。
- 线代普通版保留原封面、卷首封底、扉页、版权页、各版前言、自动目录、原印1–159正文及160–169部分习题答案。按高数上册实际开本 453.12 × 623.52 bp 重建；扫码信息页在物理第3页，原印页号不变。101 道确有印刷答案的练习可在原题和答案间来回跳转，不补没有印刷答案的题。原书个体课程访问码未重制。
- 线代做题本共226道原题，包括142道章末习题、83道有编号例题及1道引例。不含答案、证明过程或书中提示。保留同款封面和自动生成的可点目录；卷首信息页同样位于物理第3页。做题本源在 linear-algebra/workbook/，不会载入正文逐页文件或后置答案。
- 线代的图与公式为可编辑矢量和文字，及原书语义正确的分页与连接。局部字号、字距和换行随印刷稿和所用字体重排，非扫描图像摹印。
- 本次补入线代两份 PDF；高等数学上下册普通版及做题本保持 v1.0.2 已核发行的相同字节。

## 许可

本仓的 MIT 许可仅适用于有权以该许可发布的重建代码、LaTeX 样式、工具及配套技术文档。原教材的正文、题目、答案、图形、封面与出版标识等权利仍归原权利方；MIT 不授予对这些材料的额外权利。
