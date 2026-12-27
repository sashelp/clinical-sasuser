/*
*Name       : 条形图 - 误差棒
*Brief      : 条形图可以叠加外延的误差棒, 用于展示数据的变异性
*Param      : X=<var>,必需参数,X 轴变量
*Param      : Y=<var>,必需参数,Y 轴变量
*Param      : CLASS=<var>,可选参数,分组变量, 未指定时, 全部数据被视为属于同一组别
*Param      : YMIN=<num>,可选参数,Y 轴最小刻度值, 刻度值相关参数未指定时, 程序使用内部算法计算
*Param      : YMAX=<num>,可选参数,Y 轴最大刻度值
*Param      : YINC=<num>,可选参数,Y 轴分度值
*Param      : YLOW=<var>,可选参数,Y 轴误差棒下限
*Param      : YUPP=<var>,可选参数,Y 轴误差棒上限
*Note       : 如果仅指定 YUPP= 参数而不指定 YLOW= 参数, 你将获得只有误差棒上限的条形图.
*Note       : 误差棒可在一定程度上反映数据的变异性, 如果仅仅是这个目的, 带误差棒的条形图既不如
              均值-误差图简洁, 也不如箱线图全面.
*Dependency : NULL
*Version    : SAS 9.4M7
*History    : 2026-11-19, 罗浩, 初稿
*History    : 2026-12-17, 罗浩, 补充 scatterplot 语句以支持误差棒颜色分组配置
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
run;

data tab1;
  set sashelp.class;
  sexn=whichc(sex,'M','F');
run;

proc summary data=tab1 nway;
  class sexn;
  var height;
  output out=tab2 n=n mean=mean stddev=stddev;
run;

data tab3;
  set tab2;
  lower=mean-stddev;
  upper=mean+stddev;
run;

/*2. 定义绘图模板*/
proc template;
  define statgraph bar3;
  begingraph;
  dynamic x y class ymin ymax yinc ylow yupp;
  layout overlay/walldisplay=none
    xaxisopts=(label=eval(collab(x)) type=discrete offsetmin=0.25 offsetmax=0.25 linearopts=(thresholdmin=1 thresholdmax=1))
    yaxisopts=(label=eval(collab(y)) offsetmin=0 offsetmax=0.08 linearopts=(thresholdmin=1 thresholdmax=1
      viewmin=ymin viewmax=ymax minorticks=1 minortickcount=4 tickvaluesequence=(start=ymin end=ymax increment=yinc)));

    barchartparm x=x y=y/orient=vertical group=class index=class barwidth=0.4 grouporder=ascending groupdisplay=cluster
      display=(fill) errorlower=ylow errorupper=yupp errorbarattrs=(color=gray25) name="bar"; *组别数少时,可设置较小的barwidth值;

    /*如果希望误差棒颜色与柱形一致, 可使用 scatterplot 重绘, 此时不宜绘制朝向条形内部的误差棒*/
/*    scatterplot x=x y=y group=class index=class groupdisplay=cluster yerrorlower=ylow yerrorupper=yupp markerattrs=(size=0);*/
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
ods rtf file="&_pgm_path_\bar3.rtf" image_dpi=300 style=htmlblue startpage=no;
proc sgrender data=tab3 template=bar3;
  dynamic x="sexn" y="mean" class="sexn" ylow="lower" yupp="upper";
  format mean val_2mask. sexn cls_2mask.;
  label sexn='X 轴标签' mean='Y 轴标签';
run;

proc report data=sashelp.class style(report)={pretext="Title: bar3" just=center font_size=10.5pt};
  column name;
  define name/noprint;
run;
ods rtf close;
ods graphics off;
