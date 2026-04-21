*&---------------------------------------------------------------------*
*& Report  : ZHR_TIME_MANAGEMENT
*& Title   : H2R Phase 4 — Time Management & Attendance
*& Module  : SAP HCM / Time Management (TM)
*& Author  : [Your Name]
*& Date    : April 2026
*&
*& Description:
*&   Three-mode time report selected via radio buttons:
*&     Mode 1 — Absences    : Reads PA2001 (leave taken records)
*&     Mode 2 — Attendances : Reads PA2002 (overtime, on-call)
*&     Mode 3 — Quota       : Reads PA2006 (leave entitlement balance)
*&   Absence/Attendance type texts looked up from T554T.
*&
*& Key Tables: PA2001, PA2002, PA2006, PA0001, PA0002, T554T
*&---------------------------------------------------------------------*
REPORT zhr_time_management.

TYPES: BEGIN OF ty_time,
         pernr     TYPE pernr_d,
         full_name TYPE c LENGTH 60,
         org_text  TYPE stext_d,
         rec_type  TYPE c LENGTH 12,
         awart     TYPE awart,
         type_text TYPE c LENGTH 35,
         begda     TYPE begda,
         endda     TYPE endda,
         abwtg     TYPE abwtg,
         anzhl     TYPE anzhl,
       END OF ty_time.

TYPES: BEGIN OF ty_quota,
         pernr      TYPE pernr_d,
         full_name  TYPE c LENGTH 60,
         quota_code TYPE abwkz,
         quota_text TYPE c LENGTH 35,
         begda      TYPE begda,
         endda      TYPE endda,
         entitled   TYPE quonr,
         consumed   TYPE quodp,
         remaining  TYPE i,
       END OF ty_quota.

DATA: gt_time    TYPE TABLE OF ty_time,  gs_time   TYPE ty_time,
      gt_quota   TYPE TABLE OF ty_quota, gs_quota  TYPE ty_quota,
      gt_pa2001  TYPE TABLE OF pa2001,   gs_pa2001 TYPE pa2001,
      gt_pa2002  TYPE TABLE OF pa2002,   gs_pa2002 TYPE pa2002,
      gt_pa2006  TYPE TABLE OF pa2006,   gs_pa2006 TYPE pa2006,
      gt_pa0001  TYPE TABLE OF pa0001,   gs_pa0001 TYPE pa0001.

DATA: go_alv     TYPE REF TO cl_salv_table,
      go_columns TYPE REF TO cl_salv_columns_table,
      go_column  TYPE REF TO cl_salv_column_table,
      go_display TYPE REF TO cl_salv_display_settings,
      go_layout  TYPE REF TO cl_salv_layout,
      gs_lkey    TYPE salv_s_layout_key,
      gx_msg     TYPE REF TO cx_salv_msg.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: so_pernr FOR gs_pa0001-pernr,
                  so_orgeh FOR gs_pa0001-orgeh,
                  so_begda FOR gs_pa2001-begda DEFAULT sy-datum,
                  so_endda FOR gs_pa2001-endda DEFAULT sy-datum.
SELECTION-SCREEN END OF BLOCK b1.
SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_abs RADIOBUTTON GROUP rb DEFAULT 'X',
              p_att RADIOBUTTON GROUP rb,
              p_qta RADIOBUTTON GROUP rb.
SELECTION-SCREEN END OF BLOCK b2.

INITIALIZATION.
  TEXT-001 = 'Selection Criteria'.
  TEXT-002 = 'Report Mode: Absences / Attendances / Leave Quota'.

START-OF-SELECTION.
  " Fetch employee list
  SELECT * FROM pa0001 INTO TABLE gt_pa0001
    WHERE pernr IN so_pernr AND orgeh IN so_orgeh AND endda = '99991231'.
  IF gt_pa0001 IS INITIAL.
    MESSAGE 'No employees found.' TYPE 'I'. LEAVE LIST-PROCESSING.
  ENDIF.

  IF p_abs = 'X'.
    SELECT * FROM pa2001 INTO TABLE gt_pa2001
      FOR ALL ENTRIES IN gt_pa0001
      WHERE pernr = gt_pa0001-pernr
        AND begda >= so_begda-low AND endda <= so_endda-high.
    LOOP AT gt_pa2001 INTO gs_pa2001.
      CLEAR gs_time.
      gs_time-pernr = gs_pa2001-pernr. gs_time-rec_type = 'Absence'.
      gs_time-begda = gs_pa2001-begda. gs_time-endda = gs_pa2001-endda.
      gs_time-awart = gs_pa2001-awart. gs_time-anzhl = gs_pa2001-anzhl.
      gs_time-abwtg = gs_pa2001-abwtg.
      SELECT SINGLE atext FROM t554t INTO gs_time-type_text
        WHERE sprsl = sy-langu AND moabw = gs_pa2001-awart.
      DATA: lv_f TYPE vorna, lv_l TYPE nachn.
      SELECT SINGLE vorna nachn FROM pa0002 INTO (lv_f, lv_l)
        WHERE pernr = gs_pa2001-pernr AND endda = '99991231'.
      CONCATENATE lv_f lv_l INTO gs_time-full_name SEPARATED BY space.
      READ TABLE gt_pa0001 INTO gs_pa0001 WITH KEY pernr = gs_pa2001-pernr.
      IF sy-subrc = 0.
        SELECT SINGLE stext FROM hrp1000 INTO gs_time-org_text
          WHERE otype = 'O' AND objid = gs_pa0001-orgeh
            AND langu = sy-langu AND endda >= sy-datum.
      ENDIF.
      APPEND gs_time TO gt_time.
    ENDLOOP.

  ELSEIF p_att = 'X'.
    SELECT * FROM pa2002 INTO TABLE gt_pa2002
      FOR ALL ENTRIES IN gt_pa0001
      WHERE pernr = gt_pa0001-pernr
        AND begda >= so_begda-low AND endda <= so_endda-high.
    LOOP AT gt_pa2002 INTO gs_pa2002.
      CLEAR gs_time.
      gs_time-pernr = gs_pa2002-pernr. gs_time-rec_type = 'Attendance'.
      gs_time-begda = gs_pa2002-begda. gs_time-endda = gs_pa2002-endda.
      gs_time-awart = gs_pa2002-awart. gs_time-anzhl = gs_pa2002-anzhl.
      SELECT SINGLE atext FROM t554t INTO gs_time-type_text
        WHERE sprsl = sy-langu AND moabw = gs_pa2002-awart.
      DATA: lv_f2 TYPE vorna, lv_l2 TYPE nachn.
      SELECT SINGLE vorna nachn FROM pa0002 INTO (lv_f2, lv_l2)
        WHERE pernr = gs_pa2002-pernr AND endda = '99991231'.
      CONCATENATE lv_f2 lv_l2 INTO gs_time-full_name SEPARATED BY space.
      APPEND gs_time TO gt_time.
    ENDLOOP.

  ELSE.
    SELECT * FROM pa2006 INTO TABLE gt_pa2006
      FOR ALL ENTRIES IN gt_pa0001
      WHERE pernr = gt_pa0001-pernr AND begda >= so_begda-low.
    LOOP AT gt_pa2006 INTO gs_pa2006.
      CLEAR gs_quota.
      gs_quota-pernr      = gs_pa2006-pernr.
      gs_quota-quota_code = gs_pa2006-abwkz.
      gs_quota-begda      = gs_pa2006-begda.
      gs_quota-endda      = gs_pa2006-endda.
      gs_quota-entitled   = gs_pa2006-quonr.
      gs_quota-consumed   = gs_pa2006-quodp.
      gs_quota-remaining  = gs_pa2006-quonr - gs_pa2006-quodp.
      SELECT SINGLE atext FROM t554t INTO gs_quota-quota_text
        WHERE sprsl = sy-langu AND moabw = gs_pa2006-abwkz.
      DATA: lv_f3 TYPE vorna, lv_l3 TYPE nachn.
      SELECT SINGLE vorna nachn FROM pa0002 INTO (lv_f3, lv_l3)
        WHERE pernr = gs_pa2006-pernr AND endda = '99991231'.
      CONCATENATE lv_f3 lv_l3 INTO gs_quota-full_name SEPARATED BY space.
      APPEND gs_quota TO gt_quota.
    ENDLOOP.
  ENDIF.

  " Display ALV
  DATA: lv_title TYPE lvc_title.
  IF p_abs = 'X'. lv_title = 'H2R Phase 4a — Absence Report'.
  ELSEIF p_att = 'X'. lv_title = 'H2R Phase 4b — Attendance Report'.
  ELSE. lv_title = 'H2R Phase 4c — Leave Quota Report'.
  ENDIF.

  TRY.
    IF p_qta = 'X'.
      cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                              CHANGING  t_table      = gt_quota ).
    ELSE.
      cl_salv_table=>factory( IMPORTING r_salv_table = go_alv
                              CHANGING  t_table      = gt_time ).
    ENDIF.
    go_alv->get_functions( )->set_all( abap_true ).
    go_alv->get_display_settings( )->set_list_header( lv_title ).
    go_alv->get_display_settings( )->set_striped_pattern( cl_salv_display_settings=>true ).
    go_alv->get_columns( )->set_optimize( abap_true ).
    go_layout = go_alv->get_layout( ).
    gs_lkey-report = sy-repid.
    go_layout->set_key( gs_lkey ).
    go_alv->display( ).
  CATCH cx_salv_msg INTO gx_msg.
    MESSAGE gx_msg->get_text( ) TYPE 'E'.
  ENDTRY.
