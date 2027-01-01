# COBOL

Records, reports and exact money.

[Home](../README.md) · [Getting started](getting-started.md) · **COBOL** · [Fortran](fortran.md) · [Ada](ada.md) · [Assembly](assembly.md)

## What it's for today

COBOL was designed around 1960 for business records, and much of that work never moved elsewhere. It still runs core systems at banks, insurers and governments. A [2019 US government review](https://www.gao.gov/products/gao-19-471) of ageing critical systems found COBOL in several of them.

It stays because it is very good at one kind of job: read a large file of records, do exact decimal arithmetic, write a report. People are paid to maintain, connect and replace these systems, and all three start with reading the code.

## Set up and run

```bash
./install.sh cobol
./run.sh cobol/hello.cob
```

The compiler is GnuCOBOL. Work at a bank would more likely use IBM's compiler on a mainframe, but the language is largely the same.

## How to read it

This is all of [hello.cob](../cobol/hello.cob), without its comments:

```cobol
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HELLO.
       PROCEDURE DIVISION.
           DISPLAY "Hello from COBOL!"
           STOP RUN.
```

A program is split into divisions, always in this order. Only the first is required:

| Division | Holds | In assembly terms |
| --- | --- | --- |
| `IDENTIFICATION` | The program's name | A label |
| `ENVIRONMENT` | Which files it uses | |
| `DATA` | Every variable, with its exact size | `.data` and `.bss` |
| `PROCEDURE` | The statements to carry out | `.text` |

There are no local variables in the usual sense: everything is declared up front in the `DATA` division.

### Columns matter

The layout comes from punched cards, which had 80 columns:

```text
         1         2         3
123456789012345678901234567890
      *> a comment
       PROCEDURE DIVISION.
           DISPLAY "Hello"
```

| Columns | For |
| --- | --- |
| 1 to 6 | Once a card number. Leave them empty |
| 7 | `*` marks a comment |
| 8 to 11 | Headings: divisions, sections, paragraph names, `01` levels |
| 12 to 72 | Statements |
| 73 and up | **Ignored by the compiler.** `run.sh` warns you about it |

To write without columns, make the first line `>>SOURCE FORMAT IS FREE`, starting in column 8.

### Pictures describe data

`PIC` is short for "picture": it draws the shape of a value, one character for each position.

| Picture | Holds | Example |
| --- | --- | --- |
| `PIC X(20)` | 20 characters of any kind | `Ada Lovelace` and 8 spaces |
| `PIC 9(3)` | 3 digits | `040` |
| `PIC 9(7)V99` | 7 digits, then 2 decimals. `V` is where the point belongs; it isn't stored | `1000.00` |
| `PIC ZZZ,ZZ9.99` | A number made ready for printing. `Z` hides leading zeros | `1,800.00` |

You calculate with the `9` kind, then `MOVE` the result to the `Z` kind to print it. `MOVE` copies, and converts on the way.

### Levels group data

The numbers in front of the names show what belongs to what. A record is an `01`, and its parts have a higher number, such as `05`:

```cobol
       01  EMPLOYEE-RECORD.
           05  EMPLOYEE-NAME   PIC X(20).
           05  HOURS-WORKED    PIC 9(3).
           05  HOURLY-RATE     PIC 9(3)V99.
```

These fields sit next to each other in memory, 28 bytes in total, like a struct you lay out by hand. Reading a line into `EMPLOYEE-RECORD` fills all three at once. `FILLER` is a part that needs no name.

### Where the periods go

A period ends a heading, a declaration or a paragraph. Inside a paragraph, the examples end each block with its own word instead, such as `END-IF` or `END-PERFORM`, and put a single period after the last statement. Do the same: a stray period in the middle of an `IF` quietly ends it.

## The examples

| Program | Shows |
| --- | --- |
| [hello.cob](../cobol/hello.cob) | The smallest useful program |
| [interest.cob](../cobol/interest.cob) | Exact decimal money, rounding, a loop |
| [payroll.cob](../cobol/payroll.cob) | Reading a file of records and printing a report, the classic COBOL job |

```bash
./run.sh cobol/payroll.cob cobol/employees.txt
```

```text
Name                Hrs            Pay
Ada Lovelace         40       1,800.00
Grace Hopper         45       2,493.75
John Backus          38       1,567.50
Kathleen Booth       50       2,199.45
Total                         8,060.70
```

Hours above 40 are paid at one and a half times the rate.

### The payroll file

[employees.txt](../cobol/employees.txt) has one employee on each line and nothing between the fields. Only the position says what is what:

```text
Ada Lovelace        04004500
|                   |  |
1                   21 24
```

| Columns | Holds | Example |
| --- | --- | --- |
| 1 to 20 | Name, filled up with spaces | `Ada Lovelace` |
| 21 to 23 | Hours | `040` is 40 hours |
| 24 to 28 | Hourly rate in cents | `04500` is 45.00 |

Use plain letters in names. An accented letter takes up two positions and shifts the rest of the line.

## Build one yourself

Save this as `cobol/splitbill.cob`. Mind the columns: the spaces at the start of each line are part of it.

```cobol
      *> Split a restaurant bill, with a 20% tip.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SPLITBILL.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  BILL                PIC 9(5)V99.
       01  PEOPLE              PIC 99.
       01  SHARE               PIC 9(5)V99.
       01  OUT-SHARE           PIC ZZ,ZZ9.99.

       PROCEDURE DIVISION.
           DISPLAY "Bill: " WITH NO ADVANCING
           ACCEPT BILL
           DISPLAY "People: " WITH NO ADVANCING
           ACCEPT PEOPLE
           COMPUTE SHARE ROUNDED = BILL * 1.20 / PEOPLE
               ON SIZE ERROR
                   DISPLAY "That can't be divided"
                   MOVE 1 TO RETURN-CODE
                   STOP RUN
           END-COMPUTE
           MOVE SHARE TO OUT-SHARE
           DISPLAY "Each pays " FUNCTION TRIM(OUT-SHARE)
           STOP RUN.
```

```bash
./run.sh cobol/splitbill.cob
```

```text
Bill: 86.40
People: 3
Each pays 34.56
```

`ACCEPT` reads what you type. `ON SIZE ERROR` runs when the result doesn't fit, which includes dividing by zero people.

Then try one of these:

1. Ask for the tip percentage instead of fixing it at 20.
2. Print the total with the tip, next to the share.
3. In `payroll.cob`, take 10% tax off each person's pay and add a column for it.

## Several files

Put the program in a folder, such as `cobol/greet`, with `main.cob` as the start. One program calls another by its `PROGRAM-ID`:

```cobol
           CALL "GREETER" USING PERSON
```

The called program goes in its own file. It describes what it receives in a `LINKAGE SECTION`, and returns with `GOBACK`:

```cobol
       IDENTIFICATION DIVISION.
       PROGRAM-ID. GREETER.
       DATA DIVISION.
       LINKAGE SECTION.
       01  PERSON              PIC X(20).
       PROCEDURE DIVISION USING PERSON.
           DISPLAY "Hello, " FUNCTION TRIM(PERSON) "!"
           GOBACK.
```

`PERSON` is passed by reference, so both programs see the same 20 bytes. Nothing checks that both describe them the same way.

## Messages you may meet

| Message | Meaning |
| --- | --- |
| `invalid indicator 'F' at column 7` | The code starts too far to the left. Move it to column 8 or 12 |
| `goes past column 72, and COBOL ignores the rest` | Split the line in two |
| `syntax error, unexpected DISPLAY, expecting .` | A period is missing just before this point |
| `'WS-NAME' is not defined` | The name isn't in the `DATA` division, or is spelled differently there |
| `name duplicates a 'C' keyword` | Rename the file. The compiler goes through C, so `double.cob` and `long.cob` can't be used |
| `file status 35` | The data file doesn't exist. Check its path |

## Go further

- [GnuCOBOL Programmer's Guide](https://gnucobol.sourceforge.io/HTML/gnucobpg.html), the full reference. It describes version 3; Ubuntu 20.04 has 2.2, so a few things in it are newer than your compiler.
- [GnuCOBOL](https://gnucobol.sourceforge.io/), the project's own site, with its FAQ.
