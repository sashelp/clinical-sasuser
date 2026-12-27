/*
*Name       : 条形图 - 镜像条形图
*Brief      : 又名蝴蝶图、分歧条形图、对称条形图, 若有意按照条形长度排序, 还可称为龙卷风图, 其特点是Y轴两侧分开绘制不同
              组别，其核心特征是"镜像"或"背对背", 通常用于研究相对基准偏向哪边、两组是否对称、哪些因素影响最大等问题
*Param      : X1=<var>,必需参数,左侧条形的 X 轴变量
*Param      : Y1=<var>,必需参数,左侧条形的 Y 轴变量
*Param      : DLAB1=<var>,可选参数,左侧条形的数据标签文本变量, 未指定时, 不输出数据标签
*Param      : CLASS1=<var>,可选参数,左侧条形的分组变量, 未指定时, 全部数据被视为属于同一组别
*Param      : X2=<var>,必需参数,右侧条形的 X 轴变量
*Param      : Y2=<var>,必需参数,右侧条形的 Y 轴变量
*Param      : DLAB2=<var>,可选参数,右侧条形的数据标签文本变量, 未指定时, 不输出数据标签
*Param      : CLASS2=<var>,可选参数,右侧条形的分组变量, 未指定时, 全部数据被视为属于同一组别
*Param      : XMIN=<num>,可选参数,X 轴最小刻度值, 刻度值相关参数未指定时, 程序使用内部算法计算
*Param      : XMAX=<num>,可选参数,X 轴最大刻度值
*Param      : XINC=<num>,可选参数,X 轴分度值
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
  value cls_9mask
  1='水平 1'
  2='水平 2'
  3='水平 3'
  4='水平 4'
  5='水平 5'
  6='水平 6'
  7='水平 7'
  8='水平 8'
  9='水平 9'
  ;
  value abs
  low-high=[abs()]
  ;
run;

data fake_ae_rate;
  call streaminit(4399);
  do trt01an=1 to 2;
    do aedecodn=1 to 9;
      aedecod=catx('','AE Type',aedecodn);
      rate=rand('uniform',aedecodn*10-7.5,aedecodn*10+7.5);
      output;
    end;
  end;
run;

data tab1;
  merge fake_ae_rate(where=(trt01an=1) rename=(rate=rate1))
        fake_ae_rate(where=(trt01an=2) rename=(rate=rate2));
  by aedecodn;

  rate1=0-rate1;
  rate1c=put(-rate1,val_2mask.);
  rate2c=put(rate2,val_2mask.);
  trtn1=1;
  trtn2=2;
  zero=0;
  format rate1 abs.;
run;

/*2. 定义绘图模板*/
proc template;
  define statgraph bar10;
  begingraph;
  dynamic x1 y1 class1 x2 y2 class2 xmin xmax xinc dlab1 dlab2;
  layout lattice/rows=1 columns=3 columnweights=(0.45 0.1 0.45);

    *左侧条形;
    layout overlay/walldisplay=none
      x2axisopts=(display=(label) labelposition=datacenter offsetmin=0.08 offsetmax=0 linearopts=(thresholdmin=1 thresholdmax=1
        minorticks=1 minortickcount=4 tickvaluesequence=(start=xmin end=xmax increment=xinc)))
      y2axisopts=(display=none type=discrete offsetmin=0.06 offsetmax=0.06 linearopts=(thresholdmin=1 thresholdmax=1));

      barchartparm x=x1 y=y1/orient=horizontal xaxis=x2 yaxis=y2 group=class1 index=class1 grouporder=ascending groupdisplay=cluster
        display=(fill) datalabel=dlab1 datalabelattrs=(size=9pt) name="bar1"; *组别数少时,可设置较小的clusterwidth值;
    endlayout;

    *居中刻度值;
    layout overlay/walldisplay=none
      xaxisopts=(display=none type=discrete offsetmin=0.25 offsetmax=0)
      yaxisopts=(display=none offsetmin=0 offsetmax=0);

      textplot x=zero y=x1 text=x1/format=cls_9mask. textattrs=(size=9pt);
    endlayout;

    *右侧条形;
    layout overlay/walldisplay=none
      x2axisopts=(display=(label) labelposition=datacenter offsetmin=0 offsetmax=0.08 linearopts=(thresholdmin=1 thresholdmax=1
        minorticks=1 minortickcount=4 tickvaluesequence=(start=xmin end=xmax increment=xinc)))
      yaxisopts=(display=none type=discrete offsetmin=0.06 offsetmax=0.06 linearopts=(thresholdmin=1 thresholdmax=1));

      barchartparm x=x2 y=y2/orient=horizontal xaxis=x2 yaxis=y group=class2 index=class2 grouporder=ascending groupdisplay=cluster
        display=(fill) datalabel=dlab2 datalabelattrs=(size=9pt) name="bar2"; *组别数少时,可设置较小的clusterwidth值;
    endlayout;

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
ods rtf file="&_pgm_path_\bar10.rtf" image_dpi=300 style=htmlblue startpage=no;
proc sgrender data=tab1 template=bar10;
  dynamic x1="aedecodn" y1="rate1" class1="trtn1" x2="aedecodn" y2="rate2" class2="trtn2" dlab1="rate1c" dlab2="rate2c";
  format aedecodn cls_9mask. trtn1 trtn2 cls_2mask. rate1 rate2 val_2mask.;
  label rate1='组别1' rate2='组别2';
run;

proc report data=sashelp.class style(report)={pretext="Title: bar10" just=center font_size=10.5pt};
  column name;
  define name/noprint;
run;
ods rtf close;
ods graphics off;
