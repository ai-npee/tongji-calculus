# 同济《高等数学》第七版

本项目把普通合订版和纯题干做题本放在同一个可独立编译的目录。dist/ 的四份 PDF 是已验过的成品；PDF-SHA256.txt 列出哈希。不需要访问此前的候选、暂存或其他项目。

~~~text
upper/    上册：main.tex、workbook.tex、front/、pages/、figures/、back/、questions/
lower/    下册：与上册相同结构
shared/  共同样式及两册共用的矢量资源
dist/    两份普通合订 PDF、两份做题本 PDF
~~~

普通书保留原印正文、上册附录和上下册答案。上册原印正文 1–362 页，附录 363–384 页，答案 385–427 页；下册原印正文 1–329 页，答案 330–358 页。正文自然重排，书后保持原印叶边界和原页号，数字复排的字重及少量断行和原扫描略异。

做题本共 1,445 道题：上册 850 道（285 例题、565 习题），下册 595 道（190 例题、405 习题）；仅题干和必要插图，没有答案、题目索引或分隔线。通常一页 2–3 道题；长题保留单页或续页。章、封面和目录沿用普通书样式，题目通过 PDF 书签导航。

## 一键编译

在项目根目录打开 PowerShell：

~~~powershell
.\build.ps1 -Mode book -Book all
.\build.ps1 -Mode workbook -Book all
~~~

将 all 改为 upper 或 lower 可仅编一册。新 PDF 写入 编译输出/模式/本次批次/；本次两册都成功才一起发布，不会覆盖 dist。辅助文件、日志留在系统临时目录，不掺入 LaTeX 源。编译需本机 TeX Live（XeLaTeX、latexmk、ctex、TikZ）及常见中文字体，不依赖 Python 或 general-book。异机字体替换可能影响实际断行。
## 下载 PDF

[GitHub Releases](https://github.com/ai-npee/tongji-calculus/releases) 提供上下册正书及做题本，共四份 PDF。仓库不跟踪 `dist/`；`PDF-SHA256.txt` 列有发行文件的 SHA-256。


## 开源信息与交流

普通版和做题本的书末各有一页「开源信息与交流」，列出本仓库源码、QQ 群号与入群入口。二维码是随附的离线矢量资源；正常一键编译自动排入，不需要原版 PDF、Python 或联网生成二维码。本页不纳入正文页码和原目录。书内原有的开源声明保留。

## 许可与来源

本项目自行编写且有权授权的构建脚本、排版样式及工具，按 [MIT License](LICENSE) 许可。

教材内容源自同济大学数学系编《高等数学》（第七版）。MIT 不适用于原教材的文字、题目、答案、原有图形、封面和出版社标识，也不会将含这些材料的重排 TeX 或 Release PDF 整体置于 MIT 许可下。原材料权利归相应权利人。
