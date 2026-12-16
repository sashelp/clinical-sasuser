/*
*Brief      : Split character variables into sub-variables no longer than 200 bytes
*Param(Req) : (DATA=)                 Input dataset name
*Param(Opt) : (OUT=&DATA.)            Output dataset name
*Param(Req) : (VAR=)                  Character variables to split, separated by blanks
*Param(Req) : (NAMEMAXLEN=8)          Maximum length of sub-variables' names
*Param(Req) : (LABELMAXLEN=40)        Maximum length of sub-variables' labels
*Param(Opt) : (LEADINGSPACE=DROP)     Remove leading space or not, following values are vaild:
              DROP       : Remove sub-variables' leading space.
              KEEP       : Keep sub-variables' leading space.
*Detail     : Each variable in VAR= is split at spaces into sub-variables no longer than 200 bytes. 
              The first sub-variable keeps the original variable name; subsequent sub-variables append
              1, 2, ... to the source name and label. The source variable is dropped from the output; 
              variables not listed in VAR= are kept unchanged.
*Detail     : Splitting works on bytes. KSUBSTRB is used so that a multi-byte character is never cut 
              into two pieces.
*Detail     : A value is split at spaces only. A value without spaces is treated as one word.
*Note       : Specified names(_eof_, _maxlen_, _rownum_, _varidx_, _varnam_, _varlabm_, _subnam_, _sublab_,
              _substr_, _leftstr_ and _seq_) and variable names of input dataset are used together, 
              avoid name clashes or the macro will fail
*Usage      : See inner website
*Dependency : %var_coexist, %ds_varlist
*Version    : SAS 9.4M7
*History    : 2026-11-26, Luo Hao, Original version
*History    : 2026-12-17, Luo Hao, According to SDTMIG V3.4 P55, for storing long text strings using 
              multiple variables, the value for QLABEL should be the original domain variable label.
              But Pinnacle 21 would report "Inconsistent value for QNAM within QLABEL" if use the same
              QLABEL. Refer to https://forum.certara.com/t/inconsistent-value-of-qnam-within-qlabel/
              for details. Change the sub-variables' label model to the same with name model 
*/
%macro ds_splitvar(data=,out=&data.,var=,namemaxlen=8,labelmaxlen=40,leadingspace=drop)/minoperator;
%local errtext nvar nvarlist _n_ maxlen thisvar subvarlist;

/*1. Exception capture and handling*/
%if %quote(&data.)=%str() %then %let errtext=ERROR: Parameter DATA= not specified.;
%else %if %sysfunc(exist(%qscan(&data.,1,())))=0 %then %let errtext=ERROR: Dataset %quote(&data.) not exist.;
%else %if %quote(&out.)=%str() %then %let errtext=ERROR: Parameter OUT= not specified.;
%else %if (%qupcase(&leadingspace.) in DROP KEEP)=0 %then %let errtext=ERROR: Parameter LEADINGSPACE= has invalid value, expecting one of: DROP, KEEP.;
%else %if %sysfunc(prxmatch(/^(8|9|[12][0-9]|3[0-2])$/,%quote(&namemaxlen.)))=0 %then %let errtext=ERROR: Invalid value of NAMEMAXLEN=, expecting value between 8 and 32.;
%else %if not(%eval(40<=&labelmaxlen.) and %eval(&labelmaxlen.<=256)) %then %let errtext=ERROR: Invalid value of LABELMAXLEN=, expecting value between 40 and 256.;
%else %if %quote(&var.)= %then %let errtext=ERROR: Parameter VAR= not specified.;
%else %if %var_coexist(data=&data.,var=&var.)=0 %then %let errtext=ERROR: At least one of VAR= variables does not exist.;
%else %do;
  %let nvar=%sysfunc(countw(&var.,,s));
  %let nvarlist=%ds_varlist(data=&data.,type=C);
  %do _n_=1 %to &nvar.;
    %if %sysfunc(findw(&nvarlist.,%scan(&var.,&_n_,,s),,is))=0 %then %let errtext=ERROR: Variable %scan(&var.,&_n_,,s) is not character.;
  %end;
%end;

%exception:
%if %bquote(&errtext.)^=%str() %then %do;
  %put &errtext.;
  %abort cancel;
%end;

/*2. Core processing*/
%let var=%upcase(&var.);
data _null_;
  do until(_eof_);
    set &data. end=_eof_;
    array _dummy_ &var.;
    do over _dummy_;
      _maxlen_=max(_maxlen_,length(_dummy_));
    end;
  end;
  call symputx('maxlen',_maxlen_);
run;

%if &maxlen.>200 %then %do;
  data ds_splitvar1;
    set &data.;

    _rownum_=_n_;
    length _varnam_ _subnam_ $32 _sublab_ _substr_ $200 _leftstr_ $&maxlen.;
    do _varidx_=1 to &nvar.;
      _varnam_=scan("&var.",_varidx_,,'s');
      _leftstr_=vvaluex(_varnam_);
      %if %upcase(&leadingspace.)=DROP %then _leftstr_=prxchange('s/^\s+//',1,_leftstr_);;
      _varlab_=vlabelx(_varnam_);
      do _seq_=0 by 1 until(_leftstr_='');
        if _seq_=0 then _subnam_=_varnam_;
        else _subnam_=cats(substrn(_varnam_,1,&namemaxlen.-(_seq_>=0)-(_seq_>=10)-(_seq_>=100)),_seq_);
        if _seq_=0 then _sublab_=_varlab_;
        else _sublab_=catx('',ksubstrb(_varlab_,1,&labelmaxlen.-(_seq_>=0)-(_seq_>=10)-(_seq_>=100)-1),_seq_);
        if length(_leftstr_)>200 then do;
          _substr_=ksubstrb(_leftstr_,1,200);
          if prxmatch('/^\S?\s/',substrn(_leftstr_,lengthn(_substr_)))=0 and anyspace(_substr_) and findc(_substr_,,'sb')>1
            then _substr_=ksubstrb(_substr_,1,findc(_substr_,,'sb')-1);
          _leftstr_=ksubstrb(_leftstr_,lengthn(_substr_)+1);
          %if %upcase(&leadingspace.)=DROP %then _leftstr_=prxchange('s/^\s+//',1,_leftstr_);;
        end;
        else do;
          _substr_=_leftstr_;
          _leftstr_='';
        end;
        output;
      end;
    end;
    keep _rownum_ _varidx_ _subnam_ _sublab_ _seq_ _substr_;
  run;

  proc sort data=ds_splitvar1;
    by _rownum_ _varidx_ _seq_;
  run;

  proc sql noprint nowarn;
    select distinct _subnam_ into :subvarlist separated by ' ' from ds_splitvar1 order by _varidx_, _seq_;
  quit;

  proc transpose data=ds_splitvar1 out=ds_splitvar2;
    by _rownum_;
    var _substr_;
    id _subnam_;
    idlabel _sublab_;
  run;

  data &out.;
    set &data.(drop=&var.);
    /*Ensure sub-variables ordered right*/
    retain &subvarlist.;
    set ds_splitvar2(drop=_name_ _rownum_);
  run;
  %put NOTE: Splitted variable(s) are: &subvarlist..;

  /*3. Cleanup and exit*/
  proc delete data=ds_splitvar1 ds_splitvar2;
  run;
%end;
%else %do;
  data &out.;
    set &data.;
  run;
%end;
%mend;
