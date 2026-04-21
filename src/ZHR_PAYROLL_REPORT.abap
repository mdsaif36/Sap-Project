*&---------------------------------------------------------------------*
*& Report  : ZHR_PAYROLL_REPORT
*& Title   : H2R Phase 5 — Payroll Processing Report
*& Module  : SAP HCM / Payroll (PY)
*& Author  : [Your Name]
*& Date    : April 2026
*&
*& Description:
*&   Two-mode payroll report toggled by radio buttons:
*&     Mode 1 (Summary)   — Annual salary, monthly gross, pay band
*&     Mode 2 (Wage Type) — Individual wage type breakdown per employee
*&   Grand total aggregation on salary columns via CL_SALV_AGGREGATIONS.
*&   Wage type texts looked up from T512T.
*&
*& Key Tables: PA0008, PA0001, PA0002, T512T, HRP1000
*&---------------------------------------------------------------------*
REPORT zhr_payroll_report.

TYPES: BEGIN OF ty_sum,
         pernr     TYPE pernr_d,
         full_name TYPE c LENGTH 60,
         org_text  TYPE stext_d,
         kostl     TYPE kostl,
         trfst     TYPE trfst,
         payband   TYPE c LENGTH 25,
         waers     TYPE waers,
         ansal     TYPE ansal,
         monthly   TYPE p DECIMALS 2,
         begda     TYPE begda,
         endda     TYPE endda,
       END OF ty_sum.

TYPES: BEGIN OF ty_wt,
         pernr     TYPE pernr_d,
         full_name TYPE c LENGTH 60,
         lgart     TYPE lgart,
         lgtxt     TYPE lgtxt,
         betrg     TYPE betrg,
         waers     TYPE waers,
       END OF ty_wt.

DATA: gt_sum    TYPE TABLE OF ty_sum,  gs_sum    TYPE ty_sum,
      gt_wt     TYPE TABLE OF ty_wt,   gs_wt     TYPE ty_wt,
      gt_pa0008 TYPE TABLE OF pa0008,  gs_pa0008 TYPE pa0008,
      gt_pa0001 TYPE TABLE OF pa0001,  gs_pa0001 TYPE pa0001.

DATA: go_alv     TYPE REF TO cl_salv_table,
      go_columns TYPE REF TO cl_salv_columns_table,
      go_column  TYPE REF TO cl_salv_column_table,
      go_aggrs   TYPE REF TO cl_salv_aggregations,
      go_display TYPE REF TO cl_salv_display_settings,
      go_layout  TYPE REF TO cl_salv_layout,
      gs_lkey    TYPE salv_s_layout_key,
      gx_msg     TYPE REF TO cx_salv_msg.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: so_pernr FOR gs_pa0008-pernr,
                  so_orgeh FOR gs_pa0001-orgeh,
                  so_werks FOR gs_pa0001-werks.
  PARAMETERS: p_sum RADIOBUTTON GROUP rb DEFAULT 'X',
              p_det RADIOBUTTON GROUP rb.
SELECTION-SCREEN END OF BLOCK b1.

INITIALIZATION.
  TEXT-001 = 'Payroll Report Selection'.

START-OF-SELECTION.
  SELECT * FROM pa0001 INTO TABLE gt_pa0001
    WHERE pernr IN so_pernr AND orgeh IN so_orgeh
      AND werks IN so_werks AND endda = '99991231'.
  IF gt_pa0001 IS INITIAL.
    MESSAGE 'No employees found.' TYPE 'I'. LEAVE LIST-PROCESSING.
  ENDIF.

  SELECT * FROM pa0008 INTO TABLE gt_pa0008
    FOR ALL ENTRIES IN gt_pa0001
    WHERE pernr = gt_pa0001-pernr AND endda = '99991231'.

  LOOP AT gt_pa0008 INTO gs_pa0008.
    " Summary record
    CLEAR gs_sum.
    gs_sum-pernr   = gs_pa0008-pernr.
    gs_sum-trfst   = gs_pa0008-trfst.
    gs_sum-waers   = gs_pa0008-waers.
    gs_sum-ansal   = gs_pa0008-ansal.
    gs_sum-monthly = gs_pa0008-ansal / 12.
    gs_sum-begda   = gs_pa0008-begda.
    gs_sum-endda   = gs_pa0008-endda.
    CASE gs_pa0008-trfgr.
      WHEN '01'. gs_sum-payband = 'Band A — Entry Level'.
      WHEN '02'. gs_sum-payband = 'Band B — Junior'.
      WHEN '03'. gs_sum-payband = 'Band C — Mid Level'.
      WHEN '04'. gs_sum-payband = 'Band D — Senior'.
      WHEN '05'. gs_sum-payband = 'Band E — Manager'.
      WHEN OTHERS. gs_sum-payband = gs_pa0008-trfgr.
    ENDCASE.
    DATA: lv_f TYPE vorna, lv_l TYPE nachn.
    SELECT SINGLE vorna nachn FROM pa0002 INTO (lv_f, lv_l)
      WHERE pernr = gs_pa0008-pernr AND endda = '99991231'.
    CONCATENATE lv_f lv_l INTO gs_sum-full_name SEPARATED BY space.
    READ TABLE gt_pa0001 INTO gs_pa0001 WITH KEY pernr = gs_pa0008-pernr.
    IF sy-subrc = 0.
      gs_sum-kostl = gs_pa0001-kostl.
      SELECT SINGLE stext FROM hrp1000 INTO gs_sum-org_text
        WHERE otype = 'O' AND objid = gs_pa0001-orgeh
          AND langu = sy-langu AND endda >= sy-datum.
    ENDIF.
    APPEND gs_sum TO gt_sum.

    " Wage type records
    IF gs_pa0008-lga01 IS NOT INITIAL.
      CLEAR gs_wt. gs_wt-pernr = gs_pa0008-pernr.
      gs_wt-full_name = gs_sum-full_name.
      gs_wt-lgart = gs_pa0008-lga01. gs_wt-betrg = gs_pa0008-bet01.
      gs_wt-waers = gs_pa0008-waers.
      SELECT SINGLE lgtxt FROM t512t INTO gs_wt-lgtxt
        WHERE sprsl = sy-langu AND lgart = gs_pa0008-lga01.
      APPEND gs_wt TO gt_wt.
    ENDIF.
    IF gs_pa0008-lga02 IS NOT INITIAL.
      CLEAR gs_wt. gs_wt-pernr = gs_pa0008-pernr.
      gs_wt-full_name = gs_sum-full_name.
      gs_wt-lgart = gs_pa0008-lga02. gs_wt-betrg = gs_pa0008-bet02.
      gs_wt-waers = gs_pa0008-waers.
      SELECT SINGLE lgtxt FROM t512t INTO gs_wt-lgtxt
        WHERE sprsl = sy-langu AND lgart = gs_pa0008-lga02.
      APPEND gs_wt TO gt_wt.
    ENDIF.
    IF gs_pa0008-lga03 IS NOT INITIAL.
      CLEAR gs_wt. gs_wt-pernr = gs_pa0008-pernr.
      gs_wt-full_name = gs_sum-full_name.
      gs_wt-lgart = gs_pa0008-lga03. gs_wt-betrg = gs_pa0008-bet03.
      gs_wt-waers = gs_pa0008-waers.
      SELECT SINGLE lgtxt FROM t512t INTO gs_wt-lgtxt
        WHERE sprsl = sy-langu AND lgart = gs_pa0008-lga03.
      APPEND gs_wt TO gt_wt.
    ENDIF.
  ENDLOOP.

  SORT gt_sum BY org_text full_name.
  SORT gt_wt  BY pernr lgart.

  TRY.
    IF p_sum = 'X'.
      cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                              CHANGING  t_table      = gt_sum ).
      go_alv->get_display_settings( )->set_list_header(
        'H2R Phase 5 — Payroll Summary Report' ).
      go_alv->get_columns( )->set_optimize( abap_true ).
      go_aggrs = go_alv->get_aggregations( ).
      go_aggrs->add_aggregation( columnname = 'ANSAL' ).
      go_aggrs->add_aggregation( columnname = 'MONTHLY' ).
    ELSE.
      cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                              CHANGING  t_table      = gt_wt ).
      go_alv->get_display_settings( )->set_list_header(
        'H2R Phase 5 — Wage Type Detail Report' ).
      go_alv->get_columns( )->set_optimize( abap_true ).
      go_aggrs = go_alv->get_aggregations( ).
      go_aggrs->add_aggregation( columnname = 'BETRG' ).
    ENDIF.
    go_alv->get_functions( )->set_all( abap_true ).
    go_alv->get_display_settings( )->set_striped_pattern(
      cl_salv_display_settings=>true ).
    go_layout = go_alv->get_layout( ).
    gs_lkey-report = sy-repid.
    go_layout->set_key( gs_lkey ).
    go_layout->set_save_restriction( cl_salv_layout=>restrict_none ).
    go_alv->display( ).
  CATCH cx_salv_msg INTO gx_msg.
    MESSAGE gx_msg->get_text( ) TYPE 'E'.
  ENDTRY.
