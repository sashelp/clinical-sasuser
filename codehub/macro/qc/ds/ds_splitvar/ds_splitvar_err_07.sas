/*==============================================================================
 * ds_splitvar_err_07.sas - Negative test: VAR= variable does not exist
 *==============================================================================
 * Macro under test : %ds_splitvar
 * Expected         : abort cancel with "At least one of VAR= variables does not exist."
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

%qc_begin(prog=ds_splitvar_err_07, macro=ds_splitvar);
%qc_case(desc=1 VAR= not exist must abort);
data sv_e7;
  length id $8 txt $600;
  id='R1'; txt='x';
run;
*EXPECTED_ERROR: At least one of VAR= variables does not exist.;
%qc_abort_marker;
%ds_splitvar(data=sv_e7,var=txt no_such_var);
%qc_unexpected_continue;
%qc_end;
