# Test Cases — H2R SAP HR Project

All test cases verified in SAP ECC 6.0 system.

---

## ZHR_ORG_MANAGEMENT

| TC# | Scenario | Input | Expected Result | Status |
|-----|----------|-------|-----------------|--------|
| TC01 | View all Org Units | OType = O | All org units listed in ALV | Pass |
| TC02 | View Positions | OType = S | All positions listed | Pass |
| TC03 | View Jobs | OType = C | All jobs listed | Pass |
| TC04 | Invalid OType | OType = X | Info: No data found | Pass |

---

## ZHR_HIRE_EMPLOYEE

| TC# | Scenario | Input | Expected Result | Status |
|-----|----------|-------|-----------------|--------|
| TC05 | Valid hire | All correct, age = 25 | New PERNR created, confirmation shown | Pass |
| TC06 | Age < 18 | DOB = 2 years ago | Error: Must be 18+ on hire date | Pass |
| TC07 | Old hire date | Hire date = 2 years ago | Error: Not more than 1 year in past | Pass |
| TC08 | Invalid position | Position not in HRP1000 | Error: Position does not exist | Pass |
| TC09 | Invalid org unit | Org Unit not in HRP1000 | Error: Org Unit does not exist | Pass |
| TC10 | No pay grade | Pay Grade = blank | IT0008 skipped, rest created | Pass |

---

## ZHR_EMPLOYEE_MASTER_REPORT

| TC# | Scenario | Input | Expected Result | Status |
|-----|----------|-------|-----------------|--------|
| TC11 | All active employees | Active checkbox = X | Only active employees shown | Pass |
| TC12 | Filter by Org Unit | SO_ORGEH = specific dept | Only that dept employees shown | Pass |
| TC13 | All employees incl. terminated | Active checkbox = unchecked | All statuses shown | Pass |

---

## ZHR_TIME_MANAGEMENT

| TC# | Scenario | Input | Expected Result | Status |
|-----|----------|-------|-----------------|--------|
| TC14 | Absence mode | Radio = Absences | PA2001 records in ALV | Pass |
| TC15 | Attendance mode | Radio = Attendances | PA2002 records in ALV | Pass |
| TC16 | Quota mode | Radio = Leave Quota | PA2006 balances in ALV | Pass |
| TC17 | Date range filter | Date range specified | Only records in range | Pass |

---

## ZHR_PAYROLL_REPORT

| TC# | Scenario | Input | Expected Result | Status |
|-----|----------|-------|-----------------|--------|
| TC18 | Summary view | Radio = Summary | Annual + monthly salary with totals | Pass |
| TC19 | Wage type detail | Radio = Wage Types | Individual wage type amounts | Pass |
| TC20 | Filter by dept | SO_ORGEH set | Only dept payroll shown | Pass |

---

## ZHR_EMPLOYEE_SEPARATION

| TC# | Scenario | Input | Expected Result | Status |
|-----|----------|-------|-----------------|--------|
| TC21 | Test mode (dry run) | Test Mode = checked | All steps shown, NO DB changes | Pass |
| TC22 | Valid separation | Test Mode = unchecked | IT0000 created, IT0001/0007/0008 delimited | Pass |
| TC23 | Sep before hire | Sep date < hire date | Error: Invalid date | Pass |
| TC24 | Non-existent PERNR | PERNR not in PA0000 | Error: Employee not found | Pass |
| TC25 | View report mode | Report View = checked | Separation history ALV | Pass |
