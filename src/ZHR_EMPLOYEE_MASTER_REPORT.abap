*&---------------------------------------------------------------------*
*& Report  : ZHR_EMPLOYEE_MASTER_REPORT
*& Title   : H2R Phase 3 — Employee Master Data Report
*& Module  : SAP HCM / Personnel Administration (PA)
*& Author  : [Your Name]
*& Date    : April 2026
*&
*& Description:
*&   Generates comprehensive employee master data by joining:
*&     PA0000 — Actions (hire date, action type)
*&     PA0001 — Org Assignment (position, org unit, cost center)
*&     PA0002 — Personal Data (name, DOB, gender)
*&     HRP1000 — Position and Org Unit text descriptions
*&   Calculates employee age and tenure. Shows Active/Terminated status.
*&---------------------------------------------------------------------*
REPORT zhr_employee_master_report.

TYPES: BEGIN OF ty_alv,
         pernr     TYPE pernr_d,
         full_name TYPE c LENGTH 60,
         gbdat     TYPE gbdat,
         gender_t  TYPE c LENGTH 10,
         hire_dt   TYPE begda,
         age       TYPE i,
         tenure    TYPE i,
         pos_text  TYPE stext_d,
         org_text  TYPE stext_d,
         werks     TYPE werks_d,
         kostl     TYPE kostl,
         status    TYPE c LENGTH 12,
       END OF ty_alv.

DATA: gt_alv     TYPE TABLE OF ty_alv,  gs_alv    TYPE ty_alv,
      gt_pa0000  TYPE TABLE OF pa0000,  gs_pa0000 TYPE pa0000,
      gt_pa0001  TYPE TABLE OF pa0001,  gs_pa0001 TYPE pa0001,
      gt_pa0002  TYPE TABLE OF pa0002,  gs_pa0002 TYPE pa0002,
      gv_sep     TYPE massn.

DATA: go_alv     TYPE REF TO cl_salv_table,
      go_columns TYPE REF TO cl_salv_columns_table,
      go_column  TYPE REF TO cl_salv_column_table,
      go_funcs   TYPE REF TO cl_salv_functions_list,
      go_display TYPE REF TO cl_salv_display_settings,
      go_layout  TYPE REF TO cl_salv_layout,
      gs_lkey    TYPE salv_s_layout_key,
      gx_msg     TYPE REF TO cx_salv_msg.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: so_pernr FOR gs_pa0000-pernr,
                  so_werks FOR gs_pa0001-werks,
                  so_orgeh FOR gs_pa0001-orgeh.
  PARAMETERS: p_actv TYPE c AS CHECKBOX DEFAULT 'X'.
SELECTION-SCREEN END OF BLOCK b1.

INITIALIZATION.
  TEXT-001 = 'Employee Selection Criteria'.

START-OF-SELECTION.
  " Fetch PA0000 (hiring actions only)
  SELECT * FROM pa0000 INTO TABLE gt_pa0000
    WHERE pernr IN so_pernr AND massn = '01' AND endda = '99991231'.
  IF gt_pa0000 IS INITIAL.
    MESSAGE 'No employees found.' TYPE 'I'. LEAVE LIST-PROCESSING.
  ENDIF.
  " Fetch PA0001 for found employees
  SELECT * FROM pa0001 INTO TABLE gt_pa0001
    FOR ALL ENTRIES IN gt_pa0000
    WHERE pernr = gt_pa0000-pernr AND werks IN so_werks
      AND orgeh IN so_orgeh AND endda = '99991231'.
  " Fetch PA0002 for found employees
  SELECT * FROM pa0002 INTO TABLE gt_pa0002
    FOR ALL ENTRIES IN gt_pa0000
    WHERE pernr = gt_pa0000-pernr AND endda = '99991231'.

  " Build ALV data
  LOOP AT gt_pa0000 INTO gs_pa0000.
    CLEAR gs_alv.
    gs_alv-pernr   = gs_pa0000-pernr.
    gs_alv-hire_dt = gs_pa0000-begda.
    READ TABLE gt_pa0001 INTO gs_pa0001 WITH KEY pernr = gs_pa0000-pernr.
    IF sy-subrc = 0.
      gs_alv-werks = gs_pa0001-werks.
      gs_alv-kostl = gs_pa0001-kostl.
      SELECT SINGLE stext FROM hrp1000 INTO gs_alv-pos_text
        WHERE otype = 'S' AND objid = gs_pa0001-plans
          AND langu = sy-langu AND endda >= sy-datum.
      SELECT SINGLE stext FROM hrp1000 INTO gs_alv-org_text
        WHERE otype = 'O' AND objid = gs_pa0001-orgeh
          AND langu = sy-langu AND endda >= sy-datum.
    ENDIF.
    READ TABLE gt_pa0002 INTO gs_pa0002 WITH KEY pernr = gs_pa0000-pernr.
    IF sy-subrc = 0.
      CONCATENATE gs_pa0002-vorna gs_pa0002-nachn
        INTO gs_alv-full_name SEPARATED BY space.
      gs_alv-gbdat    = gs_pa0002-gbdat.
      gs_alv-age      = ( sy-datum - gs_pa0002-gbdat ) / 365.
      CASE gs_pa0002-gesch.
        WHEN '1'. gs_alv-gender_t = 'Male'.
        WHEN '2'. gs_alv-gender_t = 'Female'.
        WHEN OTHERS. gs_alv-gender_t = 'Other'.
      ENDCASE.
    ENDIF.
    gs_alv-tenure = ( sy-datum - gs_pa0000-begda ) / 365.
    SELECT SINGLE massn FROM pa0000 INTO gv_sep
      WHERE pernr = gs_pa0000-pernr AND massn IN ('10','11','12','17')
        AND begda <= sy-datum.
    IF sy-subrc = 0.
      gs_alv-status = 'Terminated'.
    ELSE.
      gs_alv-status = 'Active'.
    ENDIF.
    IF p_actv = 'X' AND gs_alv-status = 'Terminated'. CONTINUE. ENDIF.
    APPEND gs_alv TO gt_alv.
  ENDLOOP.
  SORT gt_alv BY full_name.

  " Display ALV
  TRY.
    cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                            CHANGING  t_table      = gt_alv ).
    go_alv->get_functions( )->set_all( abap_true ).
    go_display = go_alv->get_display_settings( ).
    go_display->set_list_header( 'H2R Phase 3 — Employee Master Data Report' ).
    go_display->set_striped_pattern( cl_salv_display_settings=>true ).
    go_columns = go_alv->get_columns( ).
    go_columns->set_optimize( abap_true ).
    go_column ?= go_columns->get_column( 'PERNR' ).
    go_column->set_long_text( 'Personnel No' ).
    go_column ?= go_columns->get_column( 'FULL_NAME' ).
    go_column->set_long_text( 'Employee Name' ).
    go_column ?= go_columns->get_column( 'GBDAT' ).
    go_column->set_long_text( 'Date of Birth' ).
    go_column ?= go_columns->get_column( 'GENDER_T' ).
    go_column->set_long_text( 'Gender' ).
    go_column ?= go_columns->get_column( 'HIRE_DT' ).
    go_column->set_long_text( 'Date of Joining' ).
    go_column ?= go_columns->get_column( 'AGE' ).
    go_column->set_long_text( 'Age (Yrs)' ).
    go_column ?= go_columns->get_column( 'TENURE' ).
    go_column->set_long_text( 'Tenure (Yrs)' ).
    go_column ?= go_columns->get_column( 'POS_TEXT' ).
    go_column->set_long_text( 'Designation' ).
    go_column ?= go_columns->get_column( 'ORG_TEXT' ).
    go_column->set_long_text( 'Department' ).
    go_column ?= go_columns->get_column( 'STATUS' ).
    go_column->set_long_text( 'Status' ).
    go_layout = go_alv->get_layout( ).
    gs_lkey-report = sy-repid.
    go_layout->set_key( gs_lkey ).
    go_layout->set_save_restriction( cl_salv_layout=>restrict_none ).
    go_alv->display( ).
  CATCH cx_salv_msg INTO gx_msg.
    MESSAGE gx_msg->get_text( ) TYPE 'E'.
  ENDTRY.
