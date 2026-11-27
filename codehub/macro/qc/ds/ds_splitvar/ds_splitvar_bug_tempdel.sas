/*==============================================================================
 * ds_splitvar_bug_tempdel.sas - Bug regression: user WORK datasets deleted
 *==============================================================================
 * Macro under test : %ds_splitvar
 * Expected         : the macro only removes the temporary datasets it created
 *                    itself; a user dataset named WORK.DS_SPLITVAR1 or
 *                    WORK.DS_SPLITVAR2 must not be touched when the macro
 *                    ends
 * Status           : FIXED 2026-11-26 - cleanup moved inside the "split needed"
 *                    branch, the no-split path no longer deletes anything
 * Original defect  : the cleanup step
 *                      proc datasets lib=work memtype=data nolist nowarn;
 *                        delete ds_splitvar1 ds_splitvar2;
 *                    runs unconditionally, so pre-existing user datasets with
 *                    the hard-coded temporary names are deleted even when the
 *                    macro takes the "no split" branch and never creates them
 * Fix              : use a unique temporary name per invocation or delete only
 *                    the members that the macro actually created.
 * Test passes when  the defect is fixed (run_all then reports FIXED).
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

%qc_begin(prog=ds_splitvar_bug_tempdel, macro=ds_splitvar);

%qc_case(desc=B1 user datasets with the temporary names must survive);
data ds_splitvar1 ds_splitvar2;
  sentinel=1;
run;
data svb3;
  length id $8 txt $600;
  id='R1';
  txt='short value';
run;
%ds_splitvar(data=svb3,out=svb3o,var=txt);
%qc_expect_nobs(ds=svb3o, expect=1, desc=B1 split result produced);
%qc_check_eq(actual=%sysfunc(exist(ds_splitvar1)), expect=1,
  desc=B1 user dataset ds_splitvar1 still exists);
%qc_check_eq(actual=%sysfunc(exist(ds_splitvar2)), expect=1,
  desc=B1 user dataset ds_splitvar2 still exists);

%qc_end;
