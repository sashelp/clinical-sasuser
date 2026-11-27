/*==============================================================================
 * ds_splitvar_err_06.sas - Negative test: NAMEMAXLEN= above 32
 *==============================================================================
 * Macro under test : %ds_splitvar
 * Expected         : abort cancel with "Invalid value of NAMEMAXLEN="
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

%qc_begin(prog=ds_splitvar_err_06, macro=ds_splitvar);
%qc_case(desc=1 NAMEMAXLEN=33 must abort);
data sv_e6;
  length id $8 txt $600;
  id='R1'; txt='x';
run;
*EXPECTED_ERROR: Invalid value of NAMEMAXLEN=, expecting value between 8 and 32.;
%qc_abort_marker;
%ds_splitvar(data=sv_e6,var=txt,namemaxlen=33);
%qc_unexpected_continue;
%qc_end;
