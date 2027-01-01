      *> Payroll report with overtime, from a file of employees.
      *>     ./run.sh cobol/payroll.cob cobol/employees.txt
      *> Files with fixed columns like this one are the classic COBOL
      *> job. Each line holds one employee, with no separators:
      *>     columns  1-20  name, filled up with spaces
      *>     columns 21-23  hours, so 040 means 40 hours
      *>     columns 24-28  hourly rate in cents, so 04500 means 45.00
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PAYROLL.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EMPLOYEE-FILE ASSIGN TO EMPLOYEE-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS EMPLOYEE-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  EMPLOYEE-FILE.
       01  EMPLOYEE-RECORD.
           05  EMPLOYEE-NAME   PIC X(20).
           05  HOURS-WORKED    PIC 9(3).
           05  HOURLY-RATE     PIC 9(3)V99.

       WORKING-STORAGE SECTION.
       01  EMPLOYEE-PATH       PIC X(200).
       01  EMPLOYEE-STATUS     PIC XX.
      *> Level 88 names a value: END-OF-FILE is true when the flag is "Y".
       01  END-OF-FILE-FLAG    PIC X VALUE "N".
           88  END-OF-FILE     VALUE "Y".
       01  EMPLOYEE-COUNT      PIC 9(7) VALUE ZERO.
       01  OVERTIME-HOURS      PIC 9(3).
       01  PAY                 PIC 9(7)V99.
       01  TOTAL-PAY           PIC 9(8)V99 VALUE ZERO.

       01  REPORT-LINE.
           05  OUT-NAME        PIC X(20).
           05  OUT-HOURS       PIC ZZ9.
           05  FILLER          PIC X(2) VALUE SPACES.
           05  OUT-PAY         PIC ZZ,ZZZ,ZZ9.99.

       PROCEDURE DIVISION.
       MAIN-PARAGRAPH.
           ACCEPT EMPLOYEE-PATH FROM COMMAND-LINE
           IF EMPLOYEE-PATH = SPACES
               DISPLAY "Give the name of an employee file, such as "
                   "cobol/employees.txt"
               MOVE 2 TO RETURN-CODE
               STOP RUN
           END-IF

           OPEN INPUT EMPLOYEE-FILE
           IF EMPLOYEE-STATUS NOT = "00"
               DISPLAY "Cannot open " FUNCTION TRIM(EMPLOYEE-PATH)
                   " (file status " EMPLOYEE-STATUS ")"
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           DISPLAY "Name                Hrs            Pay"
           PERFORM UNTIL END-OF-FILE
               READ EMPLOYEE-FILE
                   AT END SET END-OF-FILE TO TRUE
                   NOT AT END PERFORM CHECK-ONE-EMPLOYEE
               END-READ
           END-PERFORM
           CLOSE EMPLOYEE-FILE

           IF EMPLOYEE-COUNT = ZERO
               DISPLAY "No employees to pay in "
                   FUNCTION TRIM(EMPLOYEE-PATH)
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF

           MOVE "Total" TO OUT-NAME
           MOVE TOTAL-PAY TO OUT-PAY
           DISPLAY OUT-NAME "     " OUT-PAY
           STOP RUN.

      *> Blank lines are ignored. A line with bad numbers is reported
      *> and left out, and the program then ends with exit code 1.
       CHECK-ONE-EMPLOYEE.
           IF EMPLOYEE-RECORD NOT = SPACES
               IF HOURS-WORKED IS NUMERIC AND HOURLY-RATE IS NUMERIC
                   PERFORM PAY-ONE-EMPLOYEE
               ELSE
                   DISPLAY "Left out, bad hours or rate: " EMPLOYEE-NAME
                   MOVE 1 TO RETURN-CODE
               END-IF
           END-IF.

      *> Hours above 40 are paid at one and a half times the rate.
       PAY-ONE-EMPLOYEE.
           ADD 1 TO EMPLOYEE-COUNT
           MOVE ZERO TO OVERTIME-HOURS
           IF HOURS-WORKED > 40
               SUBTRACT 40 FROM HOURS-WORKED GIVING OVERTIME-HOURS
           END-IF
           COMPUTE PAY ROUNDED =
               (HOURS-WORKED + OVERTIME-HOURS * 0.5) * HOURLY-RATE
           ADD PAY TO TOTAL-PAY
               ON SIZE ERROR
                   DISPLAY "The total is too large for this report"
                   MOVE 1 TO RETURN-CODE
                   STOP RUN
           END-ADD
           MOVE EMPLOYEE-NAME TO OUT-NAME
           MOVE HOURS-WORKED TO OUT-HOURS
           MOVE PAY TO OUT-PAY
           DISPLAY REPORT-LINE.
