      *> The smallest useful COBOL program.
      *> This is the traditional layout: code starts in column 8 or 12
      *> and ends by column 72. For free layout, make the first line
      *>     >>SOURCE FORMAT IS FREE      (starting in column 8)
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HELLO.
       PROCEDURE DIVISION.
           DISPLAY "Hello from COBOL!"
           STOP RUN.
