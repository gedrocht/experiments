      *> Yearly interest and balance of a savings account.
      *> Shows exact decimal numbers, one reason banks still use COBOL:
      *> money is stored as decimal digits, so an amount such as 0.10
      *> is exact, and rounding happens only where the program asks.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. INTEREST.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *> 9(7)V99 means seven digits, a decimal point, two digits.
       01  BALANCE             PIC 9(7)V99 VALUE 1000.00.
       01  RATE-PERCENT        PIC 9(2)V99 VALUE 4.25.
       01  YEARLY-INTEREST     PIC 9(7)V99.
       01  YEAR-NUMBER         PIC 99.

      *> These fields are for printing: Z hides leading zeros. The 05
      *> lines are the parts of the 01, and FILLER is a part with no name.
       01  REPORT-LINE.
           05  FILLER          PIC X(5) VALUE "Year ".
           05  OUT-YEAR        PIC Z9.
           05  FILLER          PIC X(12) VALUE "  interest ".
           05  OUT-INTEREST    PIC ZZZ,ZZ9.99.
           05  FILLER          PIC X(11) VALUE "  balance ".
           05  OUT-BALANCE     PIC Z,ZZZ,ZZ9.99.

       PROCEDURE DIVISION.
           PERFORM VARYING YEAR-NUMBER FROM 1 BY 1
                   UNTIL YEAR-NUMBER > 10
               COMPUTE YEARLY-INTEREST ROUNDED =
                   BALANCE * RATE-PERCENT / 100
               ADD YEARLY-INTEREST TO BALANCE
                   ON SIZE ERROR
                       DISPLAY "The balance is too large to store"
                       MOVE 1 TO RETURN-CODE
                       STOP RUN
               END-ADD
               MOVE YEAR-NUMBER TO OUT-YEAR
               MOVE YEARLY-INTEREST TO OUT-INTEREST
               MOVE BALANCE TO OUT-BALANCE
               DISPLAY REPORT-LINE
           END-PERFORM
           STOP RUN.
