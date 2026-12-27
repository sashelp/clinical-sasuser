# 项目进展

> 状态快照（更新于 2026-12-27）+ 变更记录。每次有实质进展时追加到「变更记录」，
> 并同步修订上面的状态数字。

## 状态快照（2026-12-27）

### 仓库结构

- 仓库根目录为 `OneDrive\project\clinical-statistical-programmer\clinical-sasuser`
  （2026-11-30 迁移，此前为 `OneDrive\project\clinical-sasuser`）；
  目录名统一为小写：`codehub\Macro` → `codehub\macro`，`SASHELP` → `sashelp`。
- 新增 `codehub\gallery`（图形模板库）、`codehub\script`（通用脚本）与 `LICENSE`（MIT）。
- 原根目录下的 `business\`、`Project_CodeHubSpec.7z` 已不在本仓库内。

### 宏库 `codehub\macro\dev`

- 自研宏 **22** 个 + `opensource` 导入宏 **12** 个，另有 `compile_all.sas` 与编译目录
  `sasmacr.sas7bcat`。`ds_splitvar` 已恢复并重新纳入验收（2026-12-17 完成标签模型更新）。
- 主题目录 `var`(4) `ds`(5) `dir`(3) `lib`(2) `file`(1) `stat`(4) `cdisc`(3) 有内容；
  `be` `log` `report` 为空占位。
- 新增 `.github\skills\sas-macro-development\SKILL.md`（本库宏开发约定）。

### 验收测试 `codehub\macro\qc`

- 覆盖 **22** 个宏、**244** 个测试程序（正测试 22 / 负测试 203 / 缺陷回归 19）。
- 框架 `_framework\` 4 个文件（`qc_env.sas`、`qc_framework.sas`、`qc_sandbox.sas`、
  `qc_testdata.sas`）；汇总器 `run_all.ps1`；报告在 `_results\`
  （当前 18 个文件：9 组 txt + html 报告）。

| 主题 | dev 宏数 | qc 已测宏数 | 测试程序数 |
| --- | --- | --- | --- |
| var | 4 | 4 | 30 |
| ds | 5 | 5 | 39 |
| dir | 3 | 3 | 19 |
| lib | 2 | 2 | 13 |
| file | 1 | 1 | 4 |
| stat | 4 | 4 | 92 |
| cdisc | 3 | 3 | 47 |
| opensource | 12 | 0 | 0（外部代码，默认不验收） |

### 图形模板库 `codehub\gallery`

- **47** 个模板程序，每个都生成同名 RTF（`.sas` + `.rtf` 成对，共 47 对）：
  bar 10、box 7、scatter 8、series 16、survival 6。
- `forest` `histogram` `other` `panel` `reg` `tumor` 为空占位目录。
- 新增 `.github\skills\sas-graph-template\SKILL.md`（图形模板三段式约定）。

### 通用脚本 `codehub\script`

- 4 个带说明的工具目录：`convert_to_gb2312`、`convert_to_utf8_bom`、`docx2pdf`
  （含随附的 node / qpdf）、`sas-utf8bom`。
- 9 个单文件脚本：`check_excel_formulas.vbs`、`copy_filenames.vbs`、`doc2txt.vbs`、
  `filename2lowcase.bat`、`find_sas_multibyte.vbs`、`kill_old_sas.ps1`、`lowername.vbs`、
  `rtf2docx.vbs`、`xml2html.py`。

### 站点 `sashelp`

- `site.json` 为唯一配置源，驱动 macrohub / knowledgebase / gallery 三个板块；
  `macroSource` 已更新为 `../codehub/macro/dev`。
- macrohub：**34** 个宏页面 + `conventions.html`；knowledgebase：**31** 条知识条目 +
  `conventions.html`；gallery：`index.html` + **47** 个详情页（bar 10、box 7、scatter 8、
  series 16、survival 6）。
- 新增根级 `about.html`：站点用途、GitHub Issues 意见入口、作者简介；
  「关于」入口仅保留在首页，各板块页头不再显示该链接。
- `assets\macropackages\`：18 个 ZIP + `manifest.json`（含 `ds_splitvar.zip`，
  随宏源码更新由 `build.ps1` 重建）。
- `design\gen_gallery_html.sas` 从 Gallery 源程序生成站点页面；`build\build.ps1`
  刷新页头、导航、索引与依赖包，支持 `-Check` 漂移校验。

### 最近一次验收结果

- 最近一次定向：`qc_summary_20261227_161700_stat_countocc`
  （2026-12-27 16:17:00），20 个测试程序全部 PASS（0 FAIL / 0 ERROR / 0 DEFECT / 0 FIXED）：
  - `stat_countocc` 整体 **PASS**：正测试 22 个用例 / 133 条断言全部通过（新增
    `STRATA=` / `STRATA_NS_STAT=` 用例 C17–C22），负测试 19/19 PASS（新增
    `err_18` / `err_19`）
- 上一次定向：`qc_summary_20261217_035422_stat_countocc-stat_rateci`
  （2026-12-17 03:54:22），43 个测试程序，39 PASS、0 FAIL、0 ERROR、0 DEFECT、4 FIXED：
  - `stat_countocc` 整体 **PASS**：正测试 16 个用例 / 75 条断言全部通过，负测试 17/17 PASS
  - `stat_rateci` 整体 **PASS**：正测试 17 个用例 / 80 条断言全部通过，负测试 20/20 PASS，
    缺陷回归 4 FIXED
- 定向：`qc_summary_20261217_031233_ds_splitvar`
  （2026-12-17 03:12:33），13 个测试程序，12 PASS、0 FAIL、0 ERROR、0 DEFECT、1 FIXED：
  - `ds_splitvar` 整体 **PASS**：正测试 17 个用例 / 59 条断言全部通过；
    负测试 11/11 PASS；缺陷回归 `bug_tempdel` 为 FIXED。
- 最近一次全量：`qc_summary_20261127_120706`（2026-11-27 12:07:06），22 个宏、
  当时 240 个测试，221 PASS、0 FAIL、0 ERROR、1 DEFECT、18 FIXED；
  除 `stat_summaryc` 外全部 PASS。当前测试程序已增至 244 个，待全量重跑。

## 待办

1. **修复 `stat_summaryc` 全缺失列缺陷**：`VAR=` 全缺失时 `PROC FREQ` 不生成 crosstabfreqs，
   需在 2.3 前判空并直接构造总计行（报告 REVISION 列已给出指引）。
2. **全量重跑 `run_all.ps1`**：当前有 244 个测试程序，全量结论仍停留在 240 个测试时
   （2026-11-27）；`ds_splitvar` 已于 2026-12-17 完成定向验收。
3. **`gen_gallery_html.sas` 路径仍为绝对路径**：顶部 `prog_path` / `html_path` / `tmpl_*`
   绑定本机目录，跨机或搬移后需手改；可参照 `qc_env.sas` 改为从 SYSIN 推导。
4. `gallery` 6 个空类型目录（forest / histogram / other / panel / reg / tumor）
   确认是补齐还是删除。
5. `opensource` 12 个导入宏是否需要抽检，待定（当前定位为外部维护代码）。
6. `be` / `log` / `report` 三个主题目录为空，确认是预留还是可删除。
7. **GitHub 后续配置**：仓库已上传并启用 Issues；GitHub Pages 已启用，
   根地址通过 `index.html` 跳转到 `sashelp/index.html`。
   `codehub\script\docx2pdf\node.exe`（88.2 MB）已随初始提交上传，如需瘦身需重写历史或迁移 LFS。

## 变更记录

### 2026-12-27

- `stat_countocc` 更新（新增 `STRATA=` / `STRATA_NS_STAT=` 选项）后的验收测试补充与定向复测：
  - 正测试 `stat_countocc_test.sas` 新增 C17–C22：EACH 分层计数/占比/零单元格/排序与中间数据集清理、
    FIRST 与 LAST（含默认值）跨层受试者计数、自定义格式层级补全与格式顺序、多 CODE 层级交叉 +
    自定义 `TOTCODELAB=`、分层下 `TEST=CHISQ`；断言由 75 条增至 133 条。
  - 新增负测试 `stat_countocc_err_18.sas`（`STRATA=` 变量不在 `DATA=`）与
    `stat_countocc_err_19.sas`（`STRATA_NS_STAT=` 非法值）。
  - 定向运行 `run_all.ps1 -Macro stat_countocc`：20 个测试程序全部 PASS（0 FAIL / 0 ERROR /
    0 DEFECT / 0 FIXED），报告 `qc_summary_20261227_161700_stat_countocc`；同步测试总数
    242 → 244（负测试 201 → 203）、stat 主题 90 → 92。
- 站点修订与本地既有改动整理（`build.ps1` 重建 + `-Check` 通过，34 macros / 31 knowledge entries）：
  - `sashelp\macrohub\stat_countocc.html` 同步 `STRATA=` / `STRATA_NS_STAT=` 新选项：简介与语法、
    参数表新增两项、新增示例 4（分层交叉汇总）、注意事项与已知风险、修订记录 2026-12-27；
    `build.ps1` 重建 14 个文件（12 个依赖包 + `macrohub.zip` + `manifest.json`）。
  - 纳入本地图形库/脚本/站点既有修订：新增 bar5–bar10 模板及同名 RTF、站点详情页与索引更新
    （模板/详情页 41 → 47，bar 4 → 10）；新增 `codehub\script\sas-utf8bom` 工具（工具目录
    3 → 4）；为 6 个宏源文件及 gallery 页面补 UTF-8 BOM；修正 `site.json` 与设计文档中的路径
    大小写；删除 `sashelp\gallery\scatter\Thumbs.db`。

### 2026-12-17

- `stat_countocc` / `stat_rateci` 局部宏变量 `i` 声明修复验收（定向运行
  `run_all.ps1 -Macro stat_countocc,stat_rateci`）：
  - 两个宏在 `%local` 中补充 `i`，避免循环宏变量写入全局符号表；同步在
    `sashelp\macrohub\stat_countocc.html`、`stat_rateci.html` 修订记录追加 2026-12-17。
  - 结果：43 个测试程序，39 PASS + 4 FIXED，0 FAIL / 0 ERROR / 0 DEFECT；两个宏整体
    **PASS**（`qc_summary_20261217_035422_stat_countocc-stat_rateci`），并重建
    `stat_countocc.zip`、`stat_rateci.zip`、`macrohub.zip` 与 `manifest.json`。
- `ds_splitvar` 验收测试与缺陷修复闭环（定向运行 `run_all.ps1 -Macro ds_splitvar`）：
  - 按 2026-12-17 标签模型变更调整正测试：更新 C12 标签断言，新增 C16（长标签截断）、
    C17（两位数后缀标签）；新增负测试 `ds_splitvar_err_10.sas`（`LABELMAXLEN=39`）与
    `ds_splitvar_err_11.sas`（`LABELMAXLEN=257`）。
  - 首轮验收发现阻断性缺陷：`seq>0` 时误将 `_varlab_` 赋给 `_subnam_`，后续子变量重名，
    `PROC TRANSPOSE` 报 ID 值重复并触发 `OBS=0` 级联；手工修复后复测发现标签逻辑反转，
    再次修正；最终确认数字后缀前空格为有意设计（`空格+序号`，总长不超过 `LABELMAXLEN`）
    并同步测试预期。
  - 最终结果：13 个测试程序，12 PASS + 1 FIXED，0 FAIL / 0 ERROR / 0 DEFECT；
    正测试 17 用例 59 条断言全部通过，负测试 11/11，宏整体 **PASS**
    （报告 `qc_summary_20261217_031233_ds_splitvar`）。
- 更新 `sashelp\macrohub\ds_splitvar.html`：语法补 `LABELMAXLEN=40`，参数表新增
  `LABELMAXLEN=` 说明，简介/注意事项同步新标签模型，新增标签模型示例，修订记录追加
  2026-12-17 变更；同步 `PROGRESS.md` 状态快照数量（22 个自研宏、242 个测试程序、
  34 个宏页面等）。

### 2026-11-19（下午）

- 删除 `ds_splitvar`：移除 `dev\ds\ds_splitvar.sas`、`sashelp\macrohub\ds_splitvar.html`、
  `assets\macropackages\ds_splitvar.zip` 及 `site.json` 配置项；`qc\ds` 原本没有该宏的测试目录。
  删除后站点宏数为 33，依赖包为 17 个 ZIP + manifest。
- `stat_summaryc` / `stat_summaryn` 验收：按新契约（`TOTCLASSID=` 默认 99、
  `N_NMISS` 标签 `n(nmiss)`）更新测试预期（默认合计列 `trt0` → `trt99`、
  `n(miss)` → `n(nmiss)`）；重跑 47 个测试，43 PASS、0 FAIL、0 ERROR、1 DEFECT、3 FIXED。
  - `stat_summaryn` PASS；`stat_summaryc` 仅既有 `bug_allmissvar` 判 DEFECT。
- 同步两个详情页：`TOTCLASSID=` 默认值改为 99，示例列改为 `trt99`，
  `N_NMISS` 标签改为 `n(nmiss)`；修订记录按宏头原样同步为
  `Change behavior: TOTCLASSLAB= ...`（2026-11-19）。
- 执行 `build.ps1` 重建站点：42 个文件更新，`-Check` 通过（33 macros、31 knowledge entries）；
  原 8 项漂移全部清除。
- 修复 `build.ps1` 宏头扫描：取消前 60 行限制，改为从首行扫描到首个 `%macro` 行或文件尾；
  6 条 `UNDECLARED-DEP` 误报消除，`-Check` 无警告（33 macros、31 knowledge entries）。
- 新增站点「关于」页 `sashelp\about.html`：沿用 `base.css` 与固定页头，含站点用途、
  GitHub Issues 意见入口（仓库地址未配置时自动回退为邮件）与作者简介；
  「关于」入口仅保留在首页，宏程序库、图形库、知识库页头不再显示；浏览器验证通过。
- 仓库已上传 GitHub：`https://github.com/sashelp/clinical-sasuser`（Public，Issues 已启用），
  初始提交 `af77e0d`；关于页反馈入口已指向实际仓库（`b8328e2`）。
- 新增根目录 `index.html`（跳转到 `sashelp/index.html`）与 `.nojekyll`，
  修正 GitHub Pages 根地址被 Jekyll 渲染成 README 的问题；
  站点地址 `https://sashelp.github.io/clinical-sasuser/`。

### 2026-11-19

- 仓库结构变更后同步更新 `README.md` 与 `PROGRESS.md`：
  - 根目录改为 `OneDrive\project\clinical-sasuser`；`codehub\Macro` → `codehub\macro`、
    `SASHELP` → `sashelp`，`site.json` 的相对路径已同步为 `../codehub/macro/dev`。
  - 新增区域：`codehub\gallery`（41 个 GTL 模板 + 同名 RTF）、`codehub\script`
    （3 个工具目录 + 9 个脚本）、`LICENSE`（MIT）。
- 盘点当前测试规模：21 个宏 / 229 个测试程序（正 21、负 190、缺陷回归 18）；
  `_results` 当时保留 12 组报告与 3 个持久数据集。
- 执行 `sashelp\build\build.ps1 -Check`，记录 8 项漂移与 6 条 `UNDECLARED-DEP`
  警告（根因：扫描仅限宏头前 60 行，已于当日下午修复）。

### 2026-11-09（下午）

- 修复 QC 框架的机器绑定路径：
  - `qc\_framework\qc_env.sas`：`_QCROOT_` 改为从 SYSIN 上溯 4 层推导，并新增
    `_framework\qc_env.sas` 存在性校验，推导失败立即 `%abort cancel`；
  - `qc\run_all.ps1`：`$QcRoot` 改为 `$PSScriptRoot`。
  两处均不再硬编码 `C:\Users\hao\...`，项目可整体搬移或跨机同步。
- 本机验证：`-List` 正常列出 21 个宏；`-Macro file_attr` 4/4 PASS。
- 同步更正 `qc\README.md`「修改配置」一节：说明根路径由 `$PSScriptRoot` + SYSIN
  自动推导、无需配置，并明确测试文件须保持 `qc\<主题>\<宏>\` 三层深度。

### 2026-11-09

- 建立项目根文档：新增 `README.md`（项目定位、三个子区域边界、依赖关系、命令、
  硬性约定、跨会话接续流程）与 `PROGRESS.md`（本文件）。
- 确认三个子区域已在同一根目录下，`SASHELP\site.json` 的 `macroSource` 相对路径
  `../codehub/Macro/dev` 依赖此布局，不可单独搬移。
- 盘点宏库与测试覆盖：22 个自研宏 / 21 个已验收宏 / 222 个测试程序。
- 发现 QC 框架绝对路径与本机用户目录不一致（已于当日下午修复）。
