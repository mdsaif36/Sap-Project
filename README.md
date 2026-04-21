# Hire-to-Retire (H2R) — SAP HR Capstone Project

> **KIIT SAP Capstone Project**  
> Topic: Hire-to-Retire (H2R) — Employee Lifecycle in SAP HR  
> Language: ABAP | Framework: CL_SALV_TABLE | System: SAP ECC 6.0 / S/4HANA

---

## What This Project Does

This project implements the **complete end-to-end Hire-to-Retire (H2R) process** in SAP HCM using custom ABAP programs. Every phase of an employee's lifecycle — from organizational setup, hiring, daily attendance tracking, payroll, all the way to retirement or exit — is covered by a dedicated ABAP report.

---

## Project Structure

```
H2R-SAP-HR-Project/
│
├── README.md                        ← This file
│
├── src/                             ← All ABAP source programs
│   ├── ZHR_ORG_MANAGEMENT.abap      ← Phase 1: Organizational Management
│   ├── ZHR_HIRE_EMPLOYEE.abap       ← Phase 2: Employee Hiring
│   ├── ZHR_EMPLOYEE_MASTER_REPORT.abap  ← Phase 3: Master Data Report
│   ├── ZHR_TIME_MANAGEMENT.abap     ← Phase 4: Time & Attendance
│   ├── ZHR_PAYROLL_REPORT.abap      ← Phase 5: Payroll Report
│   └── ZHR_EMPLOYEE_SEPARATION.abap ← Phase 6: Separation & Retirement
│
├── docs/
│   └── H2R_Project_Documentation.pdf  ← Full project documentation (5 pages)
│
└── test/
    └── TEST_CASES.md                ← All test cases with expected results
```

---

## Programs Summary

| # | Program | Phase | Tables Used | Output |
|---|---------|-------|-------------|--------|
| 1 | `ZHR_ORG_MANAGEMENT` | Org Management | HRP1000 | ALV — all org objects |
| 2 | `ZHR_HIRE_EMPLOYEE` | Hiring (PA) | PA0000–PA0008, HRP1000 | Confirmation + new PERNR |
| 3 | `ZHR_EMPLOYEE_MASTER_REPORT` | Master Data | PA0000, PA0001, PA0002, HRP1000 | ALV — employee list |
| 4 | `ZHR_TIME_MANAGEMENT` | Time Mgmt | PA2001, PA2002, PA2006, T554T | ALV — 3 modes |
| 5 | `ZHR_PAYROLL_REPORT` | Payroll | PA0008, PA0001, T512T | ALV — 2 views |
| 6 | `ZHR_EMPLOYEE_SEPARATION` | Separation | PA0000, PA0001, PA0002 | Action + ALV report |

---

## H2R Process Flow

```
[1] ORGANIZATIONAL SETUP
    Create Org Unit (O) → Position (S) → Job (C) in HRP1000
    T-Code: OM01 / PPOCE
         |
         ▼
[2] EMPLOYEE HIRING
    Generate PERNR → IT0000 (Action) → IT0001 (Org) → IT0002 (Personal)
                  → IT0007 (Work Schedule) → IT0008 (Basic Pay)
    T-Code: PA40
         |
         ▼
[3] EMPLOYEE MASTER DATA
    Joined report: PA0000 + PA0001 + PA0002 + HRP1000
    Shows: Name, Department, Position, Age, Tenure, Status
    T-Code: PA20
         |
         ▼
[4] TIME MANAGEMENT
    Absences (PA2001) | Attendances (PA2002) | Leave Quota (PA2006)
    T-Code: PT50 / PA61
         |
         ▼
[5] PAYROLL PROCESSING
    Basic Pay IT0008 → Wage Types → Monthly / Annual Salary
    T-Code: PC00_M40_CALC
         |
         ▼
[6] EMPLOYEE SEPARATION
    Action 10/11/12/17 → Delimit IT0001 + IT0007 + IT0008
    T-Code: PA40
```

---

## Key SAP Infotypes

| Infotype | Name | Table | Used In |
|----------|------|-------|---------|
| IT 0000 | Actions | PA0000 | Hiring + Separation |
| IT 0001 | Org Assignment | PA0001 | Hiring + Report + Separation |
| IT 0002 | Personal Data | PA0002 | Hiring + Report |
| IT 0007 | Work Schedule | PA0007 | Hiring + Separation |
| IT 0008 | Basic Pay | PA0008 | Hiring + Payroll + Separation |
| IT 2001 | Absences | PA2001 | Time Management |
| IT 2002 | Attendances | PA2002 | Time Management |
| IT 2006 | Absence Quotas | PA2006 | Time Management |

---

## Prerequisites

- SAP GUI 7.x or higher (for SE38 / SE80)
- SAP ECC 6.0 or SAP S/4HANA system access
- SAP HR / HCM module activated
- HR master data (Org structure, Personnel Areas) configured
- Developer access (S_DEVELOP authorization)

---

## How to Run (in SAP)

### Step 1 — Upload each ABAP program

1. Open SAP GUI → Transaction **SE38**
2. Enter the program name (e.g., `ZHR_ORG_MANAGEMENT`)
3. Click **Create** → Select type: `Executable Program`
4. Paste the code from the corresponding `.abap` file in `src/`
5. Press **Ctrl+S** to save → Assign to a package (or `$TMP` for local)
6. Press **Ctrl+F3** to **Activate** the program

### Step 2 — Run the program

- Press **F8** from SE38 to execute, OR
- Go to transaction **SA38** → enter program name → Execute

### Step 3 — Run in correct order

```
1. ZHR_ORG_MANAGEMENT          (verify org structure exists)
2. ZHR_HIRE_EMPLOYEE           (hire a new employee)
3. ZHR_EMPLOYEE_MASTER_REPORT  (verify employee master data)
4. ZHR_TIME_MANAGEMENT         (check attendance/leave data)
5. ZHR_PAYROLL_REPORT          (view pay details)
6. ZHR_EMPLOYEE_SEPARATION     (run in TEST mode first, then live)
```

> **Note:** Run `ZHR_EMPLOYEE_SEPARATION` in **Test Mode** (checkbox = checked) first to verify the output before making actual database changes.

---

## Tech Stack

| Component | Technology |
|-----------|-----------|
| ERP Platform | SAP ECC 6.0 / SAP S/4HANA |
| Programming Language | ABAP |
| UI Framework | CL_SALV_TABLE (Object-Oriented ALV) |
| SAP Module | SAP HCM (Human Capital Management) |
| Development Tools | SE38, SE80, SE11, PA20, PA30, PA40 |
| Key Function Modules | HR_MAINTAIN_MASTERDATA, HR_INFOTYPE_OPERATION, HR_NUMBER_RANGE_GET |

---

## Unique Features

1. **Test Mode** in Separation — dry-run without DB changes
2. **Auto-calculated Age & Tenure** in Master Data Report
3. **Three-mode Time Report** — Absences / Attendances / Quota via radio buttons
4. **Dual-view Payroll** — Summary and Wage Type Detail toggle
5. **Input Validation Layer** — AT SELECTION-SCREEN validations in Hire program
6. **Grand Total Aggregation** — CL_SALV_AGGREGATIONS on salary columns

---

## Author

**Name:** [Your Full Name]  
**Roll No:** [Your Roll Number]  
**Batch:** [Your Batch / Program]  
**Institution:** KIIT  
**Submission Date:** April 21, 2026
