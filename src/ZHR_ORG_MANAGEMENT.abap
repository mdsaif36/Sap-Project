*&---------------------------------------------------------------------*
*& Report  : ZHR_ORG_MANAGEMENT
*& Title   : H2R Phase 1 — Organizational Management
*& Module  : SAP HCM / Organizational Management (OM)
*& Author  : [Your Name]
*& Date    : April 2026
*&
*& Description:
*&   Reads organizational objects (Org Units, Positions, Jobs) from
*&   table HRP1000 and displays them in a CL_SALV_TABLE ALV grid.
*&   Calculates current validity status (Active / Inactive / Future).
*&
*& Key Table : HRP1000 — HR Plan Object Infotype (names/descriptions)
*& Key Types : O = Org Unit, S = Position, C = Job, P = Person
*&---------------------------------------------------------------------*
REPORT zhr_org_management.

*----------------------------------------------------------------------*
* TYPE DEFINITIONS
*----------------------------------------------------------------------*
TYPES: BEGIN OF ty_org_raw,
         objid TYPE hrobjid,
         otype TYPE otype,
         stext TYPE stext_d,
         begda TYPE begda,
         endda TYPE endda,
       END OF ty_org_raw.

TYPES: BEGIN OF ty_org_alv,
         objid      TYPE hrobjid,
         otype      TYPE otype,
         otype_text TYPE c LENGTH 25,
         stext      TYPE stext_d,
         begda      TYPE begda,
         endda      TYPE endda,
         status     TYPE c LENGTH 10,
       END OF ty_org_alv.

*----------------------------------------------------------------------*
* DATA DECLARATIONS
*----------------------------------------------------------------------*
DATA: gt_org_raw  TYPE TABLE OF ty_org_raw,
      gs_org_raw  TYPE ty_org_raw,
      gt_org_alv  TYPE TABLE OF ty_org_alv,
      gs_org_alv  TYPE ty_org_alv.

DATA: go_alv      TYPE REF TO cl_salv_table,
      go_columns  TYPE REF TO cl_salv_columns_table,
      go_column   TYPE REF TO cl_salv_column_table,
      go_funcs    TYPE REF TO cl_salv_functions_list,
      go_display  TYPE REF TO cl_salv_display_settings,
      go_sorts    TYPE REF TO cl_salv_sorts,
      go_layout   TYPE REF TO cl_salv_layout,
      gs_lkey     TYPE salv_s_layout_key,
      gx_msg      TYPE REF TO cx_salv_msg.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK blk1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: so_otype FOR gs_org_raw-otype DEFAULT 'O',
                  so_begda FOR gs_org_raw-begda  DEFAULT sy-datum,
                  so_endda FOR gs_org_raw-endda  DEFAULT '99991231'.
SELECTION-SCREEN END OF BLOCK blk1.

INITIALIZATION.
  TEXT-001 = 'Organizational Object Selection Criteria'.

START-OF-SELECTION.
  PERFORM fetch_data.
  PERFORM build_alv_data.
  PERFORM display_alv.

*&---------------------------------------------------------------------*
FORM fetch_data.
  REFRESH gt_org_raw.
  SELECT objid otype stext begda endda
    FROM hrp1000
    INTO TABLE gt_org_raw
    WHERE otype IN so_otype
      AND begda IN so_begda
      AND endda IN so_endda
      AND mandt = sy-mandt
      AND langu = sy-langu.
  IF sy-subrc <> 0.
    MESSAGE 'No organizational data found for selected criteria.' TYPE 'I'.
    LEAVE LIST-PROCESSING.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM build_alv_data.
  REFRESH gt_org_alv.
  LOOP AT gt_org_raw INTO gs_org_raw.
    CLEAR gs_org_alv.
    gs_org_alv-objid = gs_org_raw-objid.
    gs_org_alv-otype = gs_org_raw-otype.
    gs_org_alv-stext = gs_org_raw-stext.
    gs_org_alv-begda = gs_org_raw-begda.
    gs_org_alv-endda = gs_org_raw-endda.
    CASE gs_org_raw-otype.
      WHEN 'O'. gs_org_alv-otype_text = 'Organizational Unit'.
      WHEN 'S'. gs_org_alv-otype_text = 'Position'.
      WHEN 'C'. gs_org_alv-otype_text = 'Job'.
      WHEN 'P'. gs_org_alv-otype_text = 'Person'.
      WHEN OTHERS. gs_org_alv-otype_text = gs_org_raw-otype.
    ENDCASE.
    IF sy-datum BETWEEN gs_org_raw-begda AND gs_org_raw-endda.
      gs_org_alv-status = 'Active'.
    ELSEIF sy-datum > gs_org_raw-endda.
      gs_org_alv-status = 'Inactive'.
    ELSE.
      gs_org_alv-status = 'Future'.
    ENDIF.
    APPEND gs_org_alv TO gt_org_alv.
  ENDLOOP.
  SORT gt_org_alv BY otype stext.
ENDFORM.

*&---------------------------------------------------------------------*
FORM display_alv.
  TRY.
    cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                            CHANGING  t_table      = gt_org_alv ).
    go_funcs = go_alv->get_functions( ).
    go_funcs->set_all( abap_true ).
    go_display = go_alv->get_display_settings( ).
    go_display->set_list_header( 'H2R Phase 1 — Organizational Structure' ).
    go_display->set_striped_pattern( cl_salv_display_settings=>true ).
    go_columns = go_alv->get_columns( ).
    go_columns->set_optimize( abap_true ).
    go_column ?= go_columns->get_column( 'OTYPE' ).
    go_column->set_visible( abap_false ).
    go_column ?= go_columns->get_column( 'OTYPE_TEXT' ).
    go_column->set_long_text( 'Object Type' ).
    go_column ?= go_columns->get_column( 'STEXT' ).
    go_column->set_long_text( 'Object Name / Description' ).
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
ENDFORM.
