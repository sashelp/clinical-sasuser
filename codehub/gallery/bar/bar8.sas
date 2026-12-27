/*
*Name       : 条形图 - 百分比堆积条形图
*Brief      : <简介>
*Param      : X=<var>,必需参数,X 轴变量
*Param      : Y=<var>,必需参数,Y 轴变量
*Param      : CLASS=<var>,可选参数,分组变量, 未指定时, 全部数据被视为属于同一组别
*Param      : YMIN=<num>,可选参数,Y 轴最小刻度值, 刻度值相关参数未指定时, 程序使用内部算法计算
*Param      : YMAX=<num>,可选参数,Y 轴最大刻度值
*Param      : YINC=<num>,可选参数,Y 轴分度值
*Note       : NULL
*Dependency : NULL
*Version    : SAS 9.4M7
*History    : 2026-12-17, 罗浩, 初稿
*/

/*1. 获取绘图数据*/
proc format;
  value val_2mask
  low-high='XX'
  ;
  value cls_2mask
  1='组别 1'
  2='组别 2'
  ;
  value cls_3mask
  1='水平 1'
  2='水平 2'
  3='水平 3'
  ;
  picture pctfmt (round)
  0   -< 10   = '9.9%'      /* 0.0%  ~ 9.9%   */
  10  -< 100  = '99.9%'     /* 10.0% ~ 99.9%  */
  100         = '100.0%'    /* 100.0%         */
  ;
run;

data tab1;
  set sashelp.class;
  sexn=whichc(sex,'M','F');
  if age>=15 then agegr1n=3;
  else if age>=13 then agegr1n=2;
  else if age>=11 then agegr1n=1;
  format agegr1n cls_3mask. sexn cls_2mask.;
run;

proc freq data=tab1 noprint;
  tables agegr1n*sexn/out=tab2 outpct;
run;

/*2. 定义绘图模板*/
proc template;
  define statgraph bar8;
  begingraph;
  dynamic x y class ymin ymax yinc dlab;
  layout overlay/walldisplay=none
    xaxisopts=(label=eval(collab(x)) type=discrete offsetmin=0.25 offsetmax=0.25 linearopts=(thresholdmin=1 thresholdmax=1))
    yaxisopts=(label=eval(collab(y)) offsetmin=0 offsetmax=0.08 linearopts=(thresholdmin=1 thresholdmax=1
      viewmin=ymin viewmax=ymax minorticks=1 minortickcount=4 tickvaluesequence=(start=ymin end=ymax increment=yinc)));

    barchartparm x=x y=y/orient=vertical group=class index=class barwidth=0.4 grouporder=ascending groupdisplay=stack
      display=(fill) segmentlabeltype=auto segmentlabelformat=pctfmt. segmentlabelattrs=(size=9pt color=white) name="bar"; *组别数少时,可设置较小的barwidth值;
    discretelegend "bar"/location=inside autoalign=(topright) down=1 border=0 fillitemoutline=auto;

  endlayout;
  endgraph;
  end;
run;

/*3. 绘制图形*/
/*获取当前路径 - 开始*/
data _null_;
  length file $4096;
  if "%superq(sysincludefiledir)"^='' then file=catx('\',"%superq(sysincludefiledir)","%superq(sysincludefilename)"); /*静态包含模式*/
  else if getoption('sysin')^='' then file=getoption('sysin');  /*批处理模式*/
  else if find("&sysprocessmode",'DMS') then file=sysget('sas_execfilepath');  /*交互模式: DMS*/
  else if find("&sysprocessmode",'Server') then file=dequote(symget('_sasprogramfile'));  /*交互模式: EG/Studio*/
  if file^='' then call symputx('_pgm_path_',substr(file,1,findc(file,'/\','b')-1));
run;
%put 当前路径为: %superq(_pgm_path_);
/*获取当前路径 - 结束*/

ods _all_ close;
ods graphics on/reset=all outputfmt=png width=12cm height=9cm noborder;
ods rtf file="&_pgm_path_\bar8.rtf" image_dpi=300 style=htmlblue startpage=no;
proc sgrender data=tab2 template=bar8;
  dynamic x="sexn" y="pct_col" class="agegr1n" dlab="pct_col";
  format agegr1n cls_3mask. sexn cls_2mask.;
  label sexn='X 轴标签' pct_col='Y 轴标签';
run;

proc report data=sashelp.class style(report)={pretext="Title: bar8" just=center font_size=10.5pt};
  column name;
  define name/noprint;
run;
ods rtf close;
ods graphics off;
