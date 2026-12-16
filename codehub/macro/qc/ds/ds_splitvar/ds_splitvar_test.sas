/*==============================================================================
 * ds_splitvar_test.sas - Positive (functional) acceptance tests
 *==============================================================================
 * Macro under test : %ds_splitvar
 * File under test   : dev/ds/ds_splitvar.sas
 * Dependencies      : %var_coexist, %ds_varlist
 * Coverage          : split values longer than 200 bytes, NAMEMAXLEN truncation,
 *                     LEADINGSPACE DROP / KEEP, word-boundary split, no-space
 *                     hard split, 200/201 boundary, in-place OUT=DATA=, multiple
 *                     VAR= variables, passthrough, multi-observation alignment,
 *                     label model (source label kept on first chunk; later labels
 *                     truncated and suffixed as "<space><seq>" within LABELMAXLEN),
 *                     UTF-8 multi-byte safety, 0-observation input, numeric vars kept.
 * Run               : qc/run_all.ps1 (or standalone batch, see README)
 *============================================================================*/
/*--- bootstrap: derive repo root from SYSIN, no absolute paths (qc_env.sas) ---*/
%let _qcboot_=%sysfunc(getoption(sysin));
%let _qcboot_=%substr(&_qcboot_.,1,%eval(%length(&_qcboot_.)-%length(%scan(&_qcboot_.,-1,%str(\)))-1));
%let _qcboot_=%substr(&_qcboot_.,1,%eval(%length(&_qcboot_.)-%length(%scan(&_qcboot_.,-1,%str(\)))-1));
%let _qcboot_=%substr(&_qcboot_.,1,%eval(%length(&_qcboot_.)-%length(%scan(&_qcboot_.,-1,%str(\)))-1));
%include "&_qcboot_.\_framework\qc_env.sas";
%let _qcboot_=;
/*----------------------------------------------------------------------------*/

%include "&_QCFW_.";
%include "&_QCDEV_VAR_.\var_coexist.sas";
%include "&_QCDEV_DS_.\ds_varlist.sas";
%include "&_QCDEV_DS_.\ds_splitvar.sas";

%qc_begin(prog=ds_splitvar_test, macro=ds_splitvar);

/*----------------------------------------------------------------------------
 * CASE 1 : basic split - one variable, three 150-byte words
 *          first sub-variable keeps the name, following ones get 1 2 ...
 *--------------------------------------------------------------------------*/
%qc_case(desc=1 basic split of 3 words);
data sv1;
  length id $8 txt $600;
  id='R1';
  txt=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
run;
%ds_splitvar(data=sv1,out=sv1o,var=txt);
%qc_expect_ds(ds=sv1o, desc=C1 output dataset exists);
%qc_expect_nobs(ds=sv1o, expect=1, desc=C1 one observation kept);
%qc_check_eq(actual=%ds_varlist(data=sv1o,type=c), expect=id TXT TXT1 TXT2,
  desc=C1 sub-variable names);
%qc_expect_len(ds=sv1o, var=TXT, expect=200, desc=C1 TXT rebuilt as 200);
%qc_expect_len(ds=sv1o, var=TXT1, expect=200, desc=C1 TXT1 length 200);
%qc_expect_len(ds=sv1o, var=TXT2, expect=200, desc=C1 TXT2 length 200);
data _null_;
  set sv1o;
  l=catx('/',lengthn(txt),lengthn(txt1),lengthn(txt2));
  c=catx('/',countc(txt,'A'),countc(txt1,'B'),countc(txt2,'C'));
  call symputx('c1l',l);
  call symputx('c1c',c);
run;
%qc_check_eq(actual=&c1l., expect=150/150/150, desc=C1 chunk byte lengths);
%qc_check_eq(actual=&c1c., expect=150/150/150, desc=C1 chunk contents A/B/C);
/* source dataset must stay untouched when OUT= differs */
%qc_expect_nobs(ds=sv1, expect=1, desc=C1 input dataset not modified);
%qc_check_eq(actual=%ds_varlist(data=sv1,type=c), expect=id txt,
  desc=C1 input variable list unchanged);

/*----------------------------------------------------------------------------
 * CASE 2 : default OUT=&DATA. - in-place split
 *--------------------------------------------------------------------------*/
%qc_case(desc=2 in-place split with default OUT);
data sv2;
  length id $8 txt $600;
  id='R1';
  txt=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
run;
%ds_splitvar(data=sv2,var=txt);
%qc_check_eq(actual=%ds_varlist(data=sv2,type=c), expect=id TXT TXT1 TXT2,
  desc=C2 in-place names);
%qc_expect_nobs(ds=sv2, expect=1, desc=C2 one observation kept);

/*----------------------------------------------------------------------------
 * CASE 3 : multiple VAR= variables with distinct names
 *--------------------------------------------------------------------------*/
%qc_case(desc=3 two variables split independently);
data sv3;
  length id $8 ta $600 tb $600;
  id='R1';
  ta=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
  tb=repeat('X',149)||' '||repeat('Y',149)||' '||repeat('Z',149);
run;
%ds_splitvar(data=sv3,out=sv3o,var=ta tb);
%qc_check_eq(actual=%ds_varlist(data=sv3o,type=c), expect=id TA TA1 TA2 TB TB1 TB2,
  desc=C3 both variables split);
%qc_expect_len(ds=sv3o, var=TA2, expect=200, desc=C3 TA2 length 200);
%qc_expect_len(ds=sv3o, var=TB2, expect=200, desc=C3 TB2 length 200);
data _null_;
  set sv3o;
  l=catx('/',lengthn(ta),lengthn(ta1),lengthn(ta2),
             lengthn(tb),lengthn(tb1),lengthn(tb2));
  c=catx('/',countc(ta,'A'),countc(ta1,'B'),countc(ta2,'C'),
             countc(tb,'X'),countc(tb1,'Y'),countc(tb2,'Z'));
  call symputx('c3l',l);
  call symputx('c3c',c);
run;
%qc_check_eq(actual=&c3l., expect=150/150/150/150/150/150, desc=C3 chunk lengths);
%qc_check_eq(actual=&c3c., expect=150/150/150/150/150/150, desc=C3 chunk contents);

/*----------------------------------------------------------------------------
 * CASE 4 : all values <= 200 bytes -> dataset passed through, no sub-variables
 *--------------------------------------------------------------------------*/
%qc_case(desc=4 values within 200 bytes are not split);
data sv4;
  length id $8 txt $600;
  id='R1';
  txt='short value';
run;
%ds_splitvar(data=sv4,out=sv4o,var=txt);
%qc_check_eq(actual=%ds_varlist(data=sv4o,type=c), expect=id txt,
  desc=C4 no sub-variables created);
%qc_expect_colval(ds=sv4o, var=txt, expect=short value, desc=C4 value unchanged);
%qc_expect_nobs(ds=sv4o, expect=1, desc=C4 one observation kept);

/*----------------------------------------------------------------------------
 * CASE 5 : boundary - 200 bytes are not split, 201 bytes are split
 *--------------------------------------------------------------------------*/
%qc_case(desc=5 boundary values 200 and 201 bytes);
data sv5;
  length id $8 a $300 b $300;
  id='R1';
  a=repeat('M',199);
  b=repeat('N',200);
run;
%ds_splitvar(data=sv5,out=sv5o,var=a b);
%qc_check_eq(actual=%ds_varlist(data=sv5o,type=c), expect=id A B B1,
  desc=C5 only 201-byte variable split);
data _null_;
  set sv5o;
  l=catx('/',lengthn(a),lengthn(b),lengthn(b1));
  call symputx('c5l',l);
run;
%qc_check_eq(actual=&c5l., expect=200/200/1, desc=C5 chunk byte lengths);

/*----------------------------------------------------------------------------
 * CASE 6 : long value without spaces is hard-split every 200 bytes
 *--------------------------------------------------------------------------*/
%qc_case(desc=6 no-space value splits at 200 bytes);
data sv6;
  length id $8 txt $600;
  id='R1';
  num=42;
  txt=repeat('Q',499);
run;
%ds_splitvar(data=sv6,out=sv6o,var=txt);
%qc_check_eq(actual=%ds_varlist(data=sv6o), expect=id num TXT TXT1 TXT2,
  desc=C6 numeric var kept and sub-vars appended);
%qc_expect_var(ds=sv6o, var=num, type=N, desc=C6 num stays numeric);
data _null_;
  set sv6o;
  l=catx('/',lengthn(txt),lengthn(txt1),lengthn(txt2));
  call symputx('c6l',l);
  call symputx('c6n',num);
run;
%qc_check_eq(actual=&c6l., expect=200/200/100, desc=C6 hard split sizes);
%qc_check_eq(actual=&c6n., expect=42, desc=C6 numeric value kept);

/*----------------------------------------------------------------------------
 * CASE 7 : word-boundary split - back off to the last space in the chunk
 *          value = 100 A + space + 300 B + space + 50 C
 *--------------------------------------------------------------------------*/
%qc_case(desc=7 chunk cut backs off to the last space);
data sv7;
  length id $8 txt $600;
  id='R1';
  txt=repeat('A',99)||' '||repeat('B',299)||' '||repeat('C',49);
run;
%ds_splitvar(data=sv7,out=sv7o,var=txt);
%qc_check_eq(actual=%ds_varlist(data=sv7o,type=c), expect=id TXT TXT1 TXT2,
  desc=C7 three chunks produced);
data _null_;
  set sv7o;
  l=catx('/',lengthn(txt),lengthn(txt1),lengthn(txt2));
  call symputx('c7l',l);
  if compress(catx('',txt,txt1,txt2))=compress(repeat('A',99)||repeat('B',299)||repeat('C',49))
    then call symputx('c7ok',1);
  else call symputx('c7ok',0);
run;
%qc_check_eq(actual=&c7l., expect=100/200/151, desc=C7 word boundary chunk sizes);
%qc_check_eq(actual=&c7ok., expect=1, desc=C7 no character lost);

/*----------------------------------------------------------------------------
 * CASE 8 : NAMEMAXLEN=8 (default) - first chunk keeps the source name,
 *          suffix names are truncated to 7 characters plus the sequence number
 *--------------------------------------------------------------------------*/
%qc_case(desc=8 default NAMEMAXLEN truncates suffix names);
data sv8;
  length id $8 LONGVARIABLE $600;
  id='R1';
  LONGVARIABLE=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
run;
%ds_splitvar(data=sv8,out=sv8o,var=LONGVARIABLE);
%qc_check_eq(actual=%ds_varlist(data=sv8o,type=c),
  expect=id LONGVARIABLE LONGVAR1 LONGVAR2,
  desc=C8 suffix names fit 8 bytes);
data _null_;
  set sv8o;
  l=catx('/',lengthn(LONGVARIABLE),lengthn(LONGVAR1),lengthn(LONGVAR2));
  call symputx('c8l',l);
run;
%qc_check_eq(actual=&c8l., expect=150/150/150, desc=C8 all chunks kept);

/*----------------------------------------------------------------------------
 * CASE 9 : NAMEMAXLEN=16 - suffix names keep more of the source name
 *--------------------------------------------------------------------------*/
%qc_case(desc=9 NAMEMAXLEN=16 keeps more of the source name);
data sv9;
  length id $8 LONGVARIABLE $600;
  id='R1';
  LONGVARIABLE=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
run;
%ds_splitvar(data=sv9,out=sv9o,var=LONGVARIABLE,namemaxlen=16);
%qc_check_eq(actual=%ds_varlist(data=sv9o,type=c),
  expect=id LONGVARIABLE LONGVARIABLE1 LONGVARIABLE2,
  desc=C9 suffix names fit 16 bytes);

/*----------------------------------------------------------------------------
 * CASE 10 : 11 chunks -> two-digit suffixes TXT1..TXT10
 *--------------------------------------------------------------------------*/
%qc_case(desc=10 eleven chunks use two-digit suffixes);
data sv10;
  length id $8 txt $3000;
  id='R1';
  txt='';
  do i=1 to 11;
    txt=catx(' ',txt,repeat(byte(64+i),189));
  end;
  drop i;
run;
%ds_splitvar(data=sv10,out=sv10o,var=txt);
%qc_check_eq(actual=%ds_varlist(data=sv10o,type=c),
  expect=id TXT TXT1 TXT2 TXT3 TXT4 TXT5 TXT6 TXT7 TXT8 TXT9 TXT10,
  desc=C10 eleven sub-variables);
data _null_;
  set sv10o;
  l=catx('/',lengthn(txt),lengthn(txt10));
  call symputx('c10l',l);
run;
%qc_check_eq(actual=&c10l., expect=190/190, desc=C10 chunk sizes 190);

/*----------------------------------------------------------------------------
 * CASE 11 : several observations - values and rows stay aligned
 *--------------------------------------------------------------------------*/
%qc_case(desc=11 rows with different chunk counts stay aligned);
data sv11;
  length id $8 txt $600;
  id='R1'; txt=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149); output;
  id='R2'; txt=repeat('D',149)||' '||repeat('E',149); output;
run;
%ds_splitvar(data=sv11,out=sv11o,var=txt);
%qc_expect_nobs(ds=sv11o, expect=2, desc=C11 two observations kept);
proc sql noprint;
  select count(*) into :c11a from sv11o where id='R1' and lengthn(txt2)=150;
  select count(*) into :c11b from sv11o where id='R2' and txt2='';
  select count(*) into :c11c from sv11o where id='R2' and lengthn(txt1)=150;
quit;
%qc_check_eq(actual=&c11a., expect=1, desc=C11 row1 third chunk present);
%qc_check_eq(actual=&c11b., expect=1, desc=C11 row2 third chunk blank);
%qc_check_eq(actual=&c11c., expect=1, desc=C11 row2 second chunk present);

/*----------------------------------------------------------------------------
 * CASE 12 : label model - source label kept on the first sub-variable,
 *          later labels append a space and the sequence number
 *--------------------------------------------------------------------------*/
%qc_case(desc=12 label propagated with space-prefixed suffix);
data sv12;
  length id $8 txt $600;
  id='R1';
  txt=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
  label txt='Source Label';
run;
%ds_splitvar(data=sv12,out=sv12o,var=txt);
proc sql noprint;
  select label into :c12a trimmed from dictionary.columns
    where libname='WORK' and memname='SV12O' and name='TXT';
  select label into :c12b trimmed from dictionary.columns
    where libname='WORK' and memname='SV12O' and name='TXT1';
  select label into :c12c trimmed from dictionary.columns
    where libname='WORK' and memname='SV12O' and name='TXT2';
quit;
%qc_check_eq(actual=&c12a., expect=Source Label, desc=C12 label on first chunk);
%qc_check_eq(actual=&c12b., expect=Source Label 1, desc=C12 label on second chunk);
%qc_check_eq(actual=&c12c., expect=Source Label 2, desc=C12 label on third chunk);

/*----------------------------------------------------------------------------
 * CASE 13 : UTF-8 multi-byte value - never cut inside a character
 *--------------------------------------------------------------------------*/
%qc_case(desc=13 UTF-8 multi-byte value split safely);
data sv13;
  length id $8 txt $600;
  id='R1';
  txt=repeat('中',99);
run;
%ds_splitvar(data=sv13,out=sv13o,var=txt);
%qc_check_eq(actual=%ds_varlist(data=sv13o,type=c), expect=id TXT TXT1,
  desc=C13 two chunks for 300-byte value);
data _null_;
  set sv13o;
  set sv13(keep=txt rename=(txt=__orig));
  b1=lengthn(txt); b2=lengthn(txt1);
  ok=0;
  if b1<=200 and b2<=200 then ok=1;
  if compress(catx('',txt,txt1))=compress(__orig) then ok=ok;
  else ok=0;
  call symputx('c13b',catx('/',b1,b2));
  call symputx('c13ok',ok);
run;
%qc_check_eq(actual=&c13ok., expect=1, desc=C13 chunks within 200 bytes and lossless);
%qc_check_eq(actual=&c13b., expect=198/102, desc=C13 byte sizes 198 and 102);

/*----------------------------------------------------------------------------
 * CASE 14 : 0-observation input - no split is triggered by empty data
 *--------------------------------------------------------------------------*/
%qc_case(desc=14 zero observation input is passed through);
data sv14;
  length id $8 txt $500;
  if 0;
run;
%ds_splitvar(data=sv14,out=sv14o,var=txt);
%qc_expect_ds(ds=sv14o, desc=C14 output dataset exists);
%qc_expect_nobs(ds=sv14o, expect=0, desc=C14 still zero observations);
%qc_check_eq(actual=%ds_varlist(data=sv14o,type=c), expect=id txt,
  desc=C14 structure unchanged for empty input);

/*----------------------------------------------------------------------------
 * CASE 15 : LEADINGSPACE=DROP removes the value's leading spaces,
 *           LEADINGSPACE=KEEP keeps them in the first sub-variable
 *--------------------------------------------------------------------------*/
%qc_case(desc=15 LEADINGSPACE DROP and KEEP);
data sv15;
  length id $8 txt $600;
  id='R1';
  txt='   '||repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
run;
%ds_splitvar(data=sv15,out=sv15d,var=txt);
%ds_splitvar(data=sv15,out=sv15k,var=txt,leadingspace=keep);
%qc_check_eq(actual=%ds_varlist(data=sv15k,type=c), expect=id TXT TXT1 TXT2,
  desc=C15 KEEP produces three chunks);
data _null_;
  set sv15d;
  l=catx('/',lengthn(txt),lengthn(txt1),lengthn(txt2));
  s=countc(substr(txt,1,3),' ');
  call symputx('c15dl',l);
  call symputx('c15ds',s);
run;
data _null_;
  set sv15k;
  l=catx('/',lengthn(txt),lengthn(txt1),lengthn(txt2));
  s=countc(substr(txt,1,3),' ');
  call symputx('c15kl',l);
  call symputx('c15ks',s);
run;
%qc_check_eq(actual=&c15dl., expect=150/150/150, desc=C15 DROP chunk sizes);
%qc_check_eq(actual=&c15ds., expect=0, desc=C15 DROP removes leading spaces);
%qc_check_eq(actual=&c15kl., expect=153/151/151, desc=C15 KEEP chunk sizes);
%qc_check_eq(actual=&c15ks., expect=3, desc=C15 KEEP keeps leading spaces);

/*----------------------------------------------------------------------------
 * CASE 16 : long label (> LABELMAXLEN) - later sub-variable labels are
 *          truncated so that truncated text + space + sequence <= LABELMAXLEN
 *--------------------------------------------------------------------------*/
%qc_case(desc=16 long label truncated to LABELMAXLEN with space suffix);
data sv16;
  length id $8 txt $600;
  id='R1';
  txt=repeat('A',149)||' '||repeat('B',149)||' '||repeat('C',149);
  label txt='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghij';
run;
%ds_splitvar(data=sv16,out=sv16o,var=txt);
proc sql noprint;
  select label into :c16a trimmed from dictionary.columns
    where libname='WORK' and memname='SV16O' and name='TXT';
  select label into :c16b trimmed from dictionary.columns
    where libname='WORK' and memname='SV16O' and name='TXT1';
  select label into :c16c trimmed from dictionary.columns
    where libname='WORK' and memname='SV16O' and name='TXT2';
quit;
%qc_check_eq(actual=&c16a.,
  expect=ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghij,
  desc=C16 first chunk keeps full source label);
%qc_check_eq(actual=&c16b.,
  expect=ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ab 1,
  desc=C16 second chunk label truncated then suffixed);
%qc_check_eq(actual=&c16c.,
  expect=ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ab 2,
  desc=C16 third chunk label truncated then suffixed);
data _null_;
  if length("&c16b.")=40 then call symputx('c16len',1);
  else call symputx('c16len',0);
run;
%qc_check_eq(actual=&c16len., expect=1, desc=C16 suffixed label length is 40);

/*----------------------------------------------------------------------------
 * CASE 17 : two-digit sequence - label truncation leaves room for 2 digits
 *--------------------------------------------------------------------------*/
%qc_case(desc=17 two-digit suffix keeps label within LABELMAXLEN);
data sv17;
  length id $8 txt $3000;
  id='R1';
  txt='';
  do i=1 to 11;
    txt=catx(' ',txt,repeat(byte(64+i),189));
  end;
  drop i;
  label txt='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghij';
run;
%ds_splitvar(data=sv17,out=sv17o,var=txt);
%qc_expect_var(ds=sv17o, var=TXT10, desc=C17 TXT10 created);
proc sql noprint;
  select label into :c17a trimmed from dictionary.columns
    where libname='WORK' and memname='SV17O' and name='TXT10';
  select label into :c17b trimmed from dictionary.columns
    where libname='WORK' and memname='SV17O' and name='TXT1';
quit;
%qc_check_eq(actual=&c17a.,
  expect=ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789a 10,
  desc=C17 two-digit suffix label);
%qc_check_eq(actual=&c17b.,
  expect=ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ab 1,
  desc=C17 one-digit suffix label);

%qc_end;
