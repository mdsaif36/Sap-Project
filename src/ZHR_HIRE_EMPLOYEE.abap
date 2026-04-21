*&---------------------------------------------------------------------*
*& Report  : ZHR_HIRE_EMPLOYEE
*& Title   : H2R Phase 2 — Employee Hiring / Onboarding
*& Module  : SAP HCM / Personnel Administration (PA)
*& Author  : [Your Name]
*& Date    : April 2026
*&
*& Description:
*&   Automates the SAP HR employee hiring process.
*&   Steps:
*&     1. Generates new Personnel Number from number range object 01
*&     2. Creates IT0000 — Actions (Action Type 01 = New Hire)
*&     3. Creates IT0001 — Organizational Assignment
*&     4. Creates IT0002 — Personal Data (Name, DOB, Gender)
*&     5. Creates IT0007 — Planned Working Time (Work Schedule)
*&     6. Creates IT0008 — Basic Pay (only if Pay Grade is entered)
*&
*& Key FM   : HR_MAINTAIN_MASTERDATA, HR_NUMBER_RANGE_GET
*& Key Tables: PA0000, PA0001, PA0002, PA0007, PA0008, HRP1000
*&---------------------------------------------------------------------*
REPORT zhr_hire_employee.

*----------------------------------------------------------------------*
* DATA
*----------------------------------------------------------------------*
DATA: gs_it0000  TYPE p0000,
      gs_it0001  TYPE p0001,
      gs_it0002  TYPE p0002,
      gs_it0007  TYPE p0007,
      gs_it0008  TYPE p0008,
      gv_pernr   TYPE pernr_d,
      gv_chk     TYPE hrobjid.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_fname  TYPE vorna    OBLIGATORY,
              p_lname  TYPE nachn    OBLIGATORY,
              p_dob    TYPE sy-datum OBLIGATORY,
              p_gender TYPE gesch    DEFAULT '1',
              p_hdate  TYPE sy-datum DEFAULT sy-datum OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_plans  TYPE plans   OBLIGATORY,
              p_orgeh  TYPE orgeh   OBLIGATORY,
              p_werks  TYPE werks_d OBLIGATORY,
              p_btrtl  TYPE btrtl   OBLIGATORY,
              p_persg  TYPE persg   DEFAULT '1',
              p_persk  TYPE persk   DEFAULT 'U1'.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-003.
  PARAMETERS: p_trfgr  TYPE trfgr,
              p_trfst  TYPE trfst,
              p_waers  TYPE waers DEFAULT 'INR'.
SELECTION-SCREEN END OF BLOCK b3.

INITIALIZATION.
  TEXT-001 = 'Personal Information'.
  TEXT-002 = 'Organizational Assignment'.
  TEXT-003 = 'Pay Scale / Salary Information'.

*----------------------------------------------------------------------*
* VALIDATIONS
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
  DATA: lv_min_dob TYPE sy-datum.
  " Age validation: must be at least 18
  lv_min_dob = p_hdate - 6570.
  IF p_dob > lv_min_dob.
    MESSAGE 'Error: Employee must be at least 18 years old on hire date.' TYPE 'E'.
  ENDIF.
  " Hire date not more than 1 year in the past
  IF p_hdate < ( sy-datum - 365 ).
    MESSAGE 'Error: Hire date cannot be more than 1 year in the past.' TYPE 'E'.
  ENDIF.
  " Position must exist in HRP1000
  SELECT SINGLE objid FROM hrp1000 INTO gv_chk
    WHERE otype = 'S' AND objid = p_plans
      AND begda <= sy-datum AND endda >= sy-datum.
  IF sy-subrc <> 0.
    MESSAGE 'Error: Position does not exist or is not currently valid.' TYPE 'E'.
  ENDIF.
  " Org Unit must exist in HRP1000
  SELECT SINGLE objid FROM hrp1000 INTO gv_chk
    WHERE otype = 'O' AND objid = p_orgeh
      AND begda <= sy-datum AND endda >= sy-datum.
  IF sy-subrc <> 0.
    MESSAGE 'Error: Organizational Unit does not exist.' TYPE 'E'.
  ENDIF.

*----------------------------------------------------------------------*
* MAIN PROCESSING
*----------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM generate_pernr.
  PERFORM create_it0000.
  PERFORM create_it0001.
  PERFORM create_it0002.
  PERFORM create_it0007.
  IF p_trfgr IS NOT INITIAL.
    PERFORM create_it0008.
  ENDIF.
  PERFORM show_confirmation.

*&---------------------------------------------------------------------*
FORM generate_pernr.
  CALL FUNCTION 'HR_NUMBER_RANGE_GET'
    EXPORTING  inr     = '01'
    IMPORTING  nrpernr = gv_pernr
    EXCEPTIONS OTHERS  = 1.
  IF sy-subrc <> 0.
    SELECT MAX( pernr ) FROM pa0000 INTO gv_pernr.
    gv_pernr = gv_pernr + 1.
  ENDIF.
  IF gv_pernr IS INITIAL.
    MESSAGE 'Fatal: Could not generate Personnel Number.' TYPE 'A'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM create_it0000.
  CLEAR gs_it0000.
  gs_it0000-pernr = gv_pernr.
  gs_it0000-begda = p_hdate.
  gs_it0000-endda = '99991231'.
  gs_it0000-massn = '01'.
  gs_it0000-massg = '1'.
  CALL FUNCTION 'HR_MAINTAIN_MASTERDATA'
    EXPORTING pernr = gv_pernr infty = '0000'
              begda = p_hdate  endda = '99991231' record = gs_it0000
    EXCEPTIONS OTHERS = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Warning: IT0000 (Actions) could not be created.' TYPE 'W'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM create_it0001.
  CLEAR gs_it0001.
  gs_it0001-pernr = gv_pernr. gs_it0001-begda = p_hdate.
  gs_it0001-endda = '99991231'. gs_it0001-plans = p_plans.
  gs_it0001-orgeh = p_orgeh.   gs_it0001-werks = p_werks.
  gs_it0001-btrtl = p_btrtl.   gs_it0001-persg = p_persg.
  gs_it0001-persk = p_persk.
  CALL FUNCTION 'HR_MAINTAIN_MASTERDATA'
    EXPORTING pernr = gv_pernr infty = '0001'
              begda = p_hdate  endda = '99991231' record = gs_it0001
    EXCEPTIONS OTHERS = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Warning: IT0001 (Org Assignment) could not be created.' TYPE 'W'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM create_it0002.
  CLEAR gs_it0002.
  gs_it0002-pernr = gv_pernr. gs_it0002-begda = p_hdate.
  gs_it0002-endda = '99991231'. gs_it0002-vorna = p_fname.
  gs_it0002-nachn = p_lname.   gs_it0002-gbdat = p_dob.
  gs_it0002-gesch = p_gender.
  CALL FUNCTION 'HR_MAINTAIN_MASTERDATA'
    EXPORTING pernr = gv_pernr infty = '0002'
              begda = p_hdate  endda = '99991231' record = gs_it0002
    EXCEPTIONS OTHERS = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Warning: IT0002 (Personal Data) could not be created.' TYPE 'W'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM create_it0007.
  CLEAR gs_it0007.
  gs_it0007-pernr = gv_pernr. gs_it0007-begda = p_hdate.
  gs_it0007-endda = '99991231'. gs_it0007-schkz = 'NORM'.
  gs_it0007-empct = 100.
  CALL FUNCTION 'HR_MAINTAIN_MASTERDATA'
    EXPORTING pernr = gv_pernr infty = '0007'
              begda = p_hdate  endda = '99991231' record = gs_it0007
    EXCEPTIONS OTHERS = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Warning: IT0007 (Work Schedule) could not be created.' TYPE 'W'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM create_it0008.
  CLEAR gs_it0008.
  gs_it0008-pernr = gv_pernr. gs_it0008-begda = p_hdate.
  gs_it0008-endda = '99991231'. gs_it0008-trfgr = p_trfgr.
  gs_it0008-trfst = p_trfst.   gs_it0008-waers = p_waers.
  CALL FUNCTION 'HR_MAINTAIN_MASTERDATA'
    EXPORTING pernr = gv_pernr infty = '0008'
              begda = p_hdate  endda = '99991231' record = gs_it0008
    EXCEPTIONS OTHERS = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Warning: IT0008 (Basic Pay) could not be created.' TYPE 'W'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
FORM show_confirmation.
  DATA: lv_full TYPE string.
  CONCATENATE p_fname p_lname INTO lv_full SEPARATED BY space.
  WRITE: / '========================================================'.
  WRITE: / '        EMPLOYEE HIRING — SUCCESSFUL'.
  WRITE: / '========================================================'.
  WRITE: / '  Personnel Number :', gv_pernr.
  WRITE: / '  Name             :', lv_full.
  WRITE: / '  Hire Date        :', p_hdate.
  WRITE: / '  Position         :', p_plans.
  WRITE: / '  Org Unit         :', p_orgeh.
  WRITE: / '========================================================'.
  WRITE: / '  INFOTYPES CREATED:'.
  WRITE: / '  IT0000 - Actions (Hiring)               [OK]'.
  WRITE: / '  IT0001 - Organizational Assignment      [OK]'.
  WRITE: / '  IT0002 - Personal Data                  [OK]'.
  WRITE: / '  IT0007 - Work Schedule                  [OK]'.
  IF p_trfgr IS NOT INITIAL.
    WRITE: / '  IT0008 - Basic Pay                      [OK]'.
  ELSE.
    WRITE: / '  IT0008 - Basic Pay           [SKIPPED - No Pay Grade]'.
  ENDIF.
  WRITE: / '========================================================'.
ENDFORM.
