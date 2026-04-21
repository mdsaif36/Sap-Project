*&---------------------------------------------------------------------*
*& Report  : ZHR_EMPLOYEE_SEPARATION
*& Title   : H2R Phase 6 — Employee Separation / Retirement
*& Module  : SAP HCM / Personnel Administration (PA)
*& Author  : [Your Name]
*& Date    : April 2026
*&
*& Description:
*&   Final phase of the H2R cycle. Two modes:
*&
*&   Mode 1 (Execute Separation):
*&     a) Validates employee is active
*&     b) Creates IT0000 record with separation action type
*&     c) Delimits IT0001 (Org Assignment) to sep_date - 1
*&     d) Delimits IT0007 (Work Schedule) to sep_date - 1
*&     e) Delimits IT0008 (Basic Pay) to sep_date - 1
*&     TEST MODE checkbox — dry run with no DB changes
*&
*&   Mode 2 (View Report):
*&     ALV report of all employees separated, with tenure and reason
*&
*& Key FM    : HR_MAINTAIN_MASTERDATA, HR_INFOTYPE_OPERATION
*& Key Tables: PA0000, PA0001, PA0002, HRP1000
*&---------------------------------------------------------------------*
REPORT zhr_employee_separation.

TYPES: BEGIN OF ty_rep,
         pernr     TYPE pernr_d,
         full_name TYPE c LENGTH 60,
         org_text  TYPE stext_d,
         pos_text  TYPE stext_d,
         hire_dt   TYPE begda,
         sep_dt    TYPE begda,
         tenure_yr TYPE i,
         sep_text  TYPE c LENGTH 20,
         status    TYPE c LENGTH 12,
       END OF ty_rep.

DATA: gt_rep      TYPE TABLE OF ty_rep,  gs_rep      TYPE ty_rep,
      gt_pa0000   TYPE TABLE OF pa0000,  gs_pa0000   TYPE pa0000,
      gs_hire     TYPE pa0000,
      gs_pa0001   TYPE pa0001,
      gs_pa0002   TYPE pa0002,
      gs_it0000   TYPE p0000.

DATA: go_alv     TYPE REF TO cl_salv_table,
      go_columns TYPE REF TO cl_salv_columns_table,
      go_column  TYPE REF TO cl_salv_column_table,
      go_display TYPE REF TO cl_salv_display_settings,
      go_layout  TYPE REF TO cl_salv_layout,
      gs_lkey    TYPE salv_s_layout_key,
      gx_msg     TYPE REF TO cx_salv_msg.

DATA: gv_del_dt  TYPE endda.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_pernr  TYPE pernr_d  OBLIGATORY,
              p_sepdt  TYPE sy-datum DEFAULT sy-datum OBLIGATORY,
              p_stype  TYPE massn    DEFAULT '10',
              p_sreasn TYPE massg    DEFAULT '10',
              p_test   TYPE c        AS CHECKBOX DEFAULT 'X'.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_repvw  TYPE c AS CHECKBOX.
  SELECT-OPTIONS: so_rep FOR gs_pa0000-pernr.
SELECTION-SCREEN END OF BLOCK b2.

INITIALIZATION.
  TEXT-001 = 'Separation Execution Details'.
  TEXT-002 = 'View Separation History Report'.

*----------------------------------------------------------------------*
* VALIDATIONS
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
  IF p_repvw IS INITIAL.
    SELECT SINGLE * FROM pa0000 INTO gs_hire
      WHERE pernr = p_pernr AND massn = '01' AND endda = '99991231'.
    IF sy-subrc <> 0.
      MESSAGE 'Error: Employee not found or already separated.' TYPE 'E'.
    ENDIF.
    IF p_sepdt <= gs_hire-begda.
      MESSAGE 'Error: Separation date must be after hire date.' TYPE 'E'.
    ENDIF.
    CASE p_stype.
      WHEN '10' OR '11' OR '12' OR '17'.
      WHEN OTHERS.
        MESSAGE 'Error: Use 10 (Resign) 11 (Retire) 12 (Term) 17 (Death).' TYPE 'E'.
    ENDCASE.
  ENDIF.

*----------------------------------------------------------------------*
* MAIN
*----------------------------------------------------------------------*
START-OF-SELECTION.
  IF p_repvw = 'X'.
    PERFORM show_sep_report.
  ELSE.
    SELECT SINGLE * FROM pa0001 INTO gs_pa0001
      WHERE pernr = p_pernr AND endda = '99991231'.
    SELECT SINGLE * FROM pa0002 INTO gs_pa0002
      WHERE pernr = p_pernr AND endda = '99991231'.
    SELECT SINGLE * FROM pa0000 INTO gs_hire
      WHERE pernr = p_pernr AND massn = '01'.
    PERFORM print_details.
    IF p_test = 'X'.
      WRITE: / ''.
      WRITE: / '[TEST MODE] — No database changes made.'.
      WRITE: / 'Uncheck Test Mode to execute actual separation.'.
    ELSE.
      PERFORM do_separation.
    ENDIF.
  ENDIF.

*&---------------------------------------------------------------------*
FORM print_details.
  DATA: lv_full TYPE string, lv_sep TYPE string.
  CONCATENATE gs_pa0002-vorna gs_pa0002-nachn INTO lv_full SEPARATED BY space.
  CASE p_stype.
    WHEN '10'. lv_sep = 'Resignation'.
    WHEN '11'. lv_sep = 'Retirement'.
    WHEN '12'. lv_sep = 'Termination'.
    WHEN '17'. lv_sep = 'Death in Service'.
  ENDCASE.
  WRITE: / '======================================================'.
  WRITE: / '        EMPLOYEE SEPARATION — PREVIEW'.
  WRITE: / '======================================================'.
  WRITE: / '  Personnel Number :', p_pernr.
  WRITE: / '  Employee Name    :', lv_full.
  WRITE: / '  Hire Date        :', gs_hire-begda.
  WRITE: / '  Separation Date  :', p_sepdt.
  WRITE: / '  Separation Type  :', lv_sep.
  WRITE: / '  Mode             :', CASE p_test WHEN 'X'
                                    THEN '*** TEST — NO DB CHANGES ***'
                                    ELSE 'LIVE — DB will be updated'
                                  ENDCASE.
  WRITE: / '======================================================'.
ENDFORM.

*&---------------------------------------------------------------------*
FORM do_separation.
  " Step 1: Create separation action IT0000
  CLEAR gs_it0000.
  gs_it0000-pernr = p_pernr.
  gs_it0000-begda = p_sepdt.
  gs_it0000-endda = '99991231'.
  gs_it0000-massn = p_stype.
  gs_it0000-massg = p_sreasn.
  CALL FUNCTION 'HR_MAINTAIN_MASTERDATA'
    EXPORTING pernr = p_pernr infty = '0000'
              begda = p_sepdt endda = '99991231' record = gs_it0000
    EXCEPTIONS OTHERS = 1.
  WRITE: / '  Step 1 — IT0000 (Separation Action) :',
    CASE sy-subrc WHEN 0 THEN '[OK]' ELSE '[FAILED]' ENDCASE.

  " Steps 2-4: Delimit IT0001, IT0007, IT0008
  gv_del_dt = p_sepdt - 1.
  PERFORM delimit_infotype USING '0001'.
  PERFORM delimit_infotype USING '0007'.
  PERFORM delimit_infotype USING '0008'.

  WRITE: / '======================================================'.
  WRITE: / '  SEPARATION COMPLETED — Employee is now inactive.'.
  WRITE: / '======================================================'.
ENDFORM.

*&---------------------------------------------------------------------*
FORM delimit_infotype USING pv_infty TYPE infty.
  CALL FUNCTION 'HR_INFOTYPE_OPERATION'
    EXPORTING infty  = pv_infty pernr = p_pernr
              begda  = gv_del_dt endda = gv_del_dt updmod = 'D'
    EXCEPTIONS OTHERS = 1.
  WRITE: / '  Step X — IT', pv_infty, '— Delimited to', gv_del_dt, ':',
    CASE sy-subrc WHEN 0 THEN '[OK]' ELSE '[FAILED]' ENDCASE.
ENDFORM.

*&---------------------------------------------------------------------*
FORM show_sep_report.
  REFRESH gt_pa0000.
  SELECT * FROM pa0000 INTO TABLE gt_pa0000
    WHERE pernr IN so_rep AND massn IN ('10','11','12','17').
  LOOP AT gt_pa0000 INTO gs_pa0000.
    CLEAR gs_rep.
    gs_rep-pernr   = gs_pa0000-pernr.
    gs_rep-sep_dt  = gs_pa0000-begda.
    gs_rep-status  = 'Separated'.
    CASE gs_pa0000-massn.
      WHEN '10'. gs_rep-sep_text = 'Resignation'.
      WHEN '11'. gs_rep-sep_text = 'Retirement'.
      WHEN '12'. gs_rep-sep_text = 'Termination'.
      WHEN '17'. gs_rep-sep_text = 'Death in Service'.
    ENDCASE.
    SELECT SINGLE begda FROM pa0000 INTO gs_rep-hire_dt
      WHERE pernr = gs_pa0000-pernr AND massn = '01'.
    gs_rep-tenure_yr = ( gs_pa0000-begda - gs_rep-hire_dt ) / 365.
    DATA: lv_f TYPE vorna, lv_l TYPE nachn.
    SELECT SINGLE vorna nachn FROM pa0002 INTO (lv_f, lv_l)
      WHERE pernr = gs_pa0000-pernr.
    CONCATENATE lv_f lv_l INTO gs_rep-full_name SEPARATED BY space.
    DATA: lv_org TYPE orgeh, lv_pos TYPE plans.
    SELECT SINGLE orgeh plans FROM pa0001 INTO (lv_org, lv_pos)
      WHERE pernr = gs_pa0000-pernr.
    SELECT SINGLE stext FROM hrp1000 INTO gs_rep-org_text
      WHERE otype = 'O' AND objid = lv_org AND langu = sy-langu.
    SELECT SINGLE stext FROM hrp1000 INTO gs_rep-pos_text
      WHERE otype = 'S' AND objid = lv_pos AND langu = sy-langu.
    APPEND gs_rep TO gt_rep.
  ENDLOOP.
  SORT gt_rep BY sep_dt DESCENDING.

  TRY.
    cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                            CHANGING  t_table      = gt_rep ).
    go_alv->get_functions( )->set_all( abap_true ).
    go_alv->get_display_settings( )->set_list_header(
      'H2R Phase 6 — Employee Separation Report' ).
    go_alv->get_display_settings( )->set_striped_pattern(
      cl_salv_display_settings=>true ).
    go_alv->get_columns( )->set_optimize( abap_true ).
    go_layout = go_alv->get_layout( ).
    gs_lkey-report = sy-repid.
    go_layout->set_key( gs_lkey ).
    go_alv->display( ).
  CATCH cx_salv_msg INTO gx_msg.
    MESSAGE gx_msg->get_text( ) TYPE 'E'.
  ENDTRY.
ENDFORM.
