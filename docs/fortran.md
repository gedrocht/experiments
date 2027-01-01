# Fortran

Arrays and number crunching.

[Home](../README.md) · [Getting started](getting-started.md) · [COBOL](cobol.md) · **Fortran** · [Ada](ada.md) · [Assembly](assembly.md)

## What it's for today

Fortran, from 1957, is the oldest high-level language still in wide use, and it's still where a lot of heavy calculation happens. The [WRF weather model](https://github.com/wrf-model/WRF) is written mostly in Fortran. So is [LAPACK](https://github.com/Reference-LAPACK/lapack), the linear algebra library that many scientific tools in other languages are built on.

It stays because whole arrays are part of the language, and because its rules let a compiler turn them into very fast code. Modern Fortran has modules and free layout, and looks little like the punched-card version.

## Set up and run

```bash
./install.sh fortran
./run.sh fortran/hello.f90
```

The compiler is GNU Fortran, `gfortran`. The ending `.f90` means the modern, free layout. It doesn't limit you to the 1990 version of the language.

## How to read it

```fortran
! The smallest useful Fortran program.
program hello
    implicit none
    print '(a)', 'Hello from Fortran!'
end program hello
```

- `!` starts a comment.
- **Always write `implicit none`.** Without it, a misspelled name silently becomes a new variable.
- Declarations come first, then statements.
- Upper and lower case mean the same.
- `&` at the end of a line continues it on the next.

### Arrays

Arrays start at 1, and you can use a whole array, or a slice of one, as if it were a single number:

```fortran
real :: rod(60)

rod = 0.0                 ! all 60 points
rod(25:35) = 1.0          ! points 25 to 35, both included
print *, sum(rod)         ! 11.0
```

A matrix is stored column by column, the opposite of C. So `a(1,1)` and `a(2,1)` are neighbours in memory, and in a pair of loops the *first* index belongs in the inner loop.

### Number formats

`print *, x` lets Fortran choose the layout. To choose it yourself, give a format:

| Format | Prints | Example |
| --- | --- | --- |
| `a` | Text | `Celsius` |
| `i7` | An integer, 7 wide | `     20` |
| `f9.2` | A decimal number, 9 wide with 2 decimals | `   293.15` |
| `es9.2` | The same in scientific notation | ` 8.88E-16` |
| `3f8.3` | `f8.3`, three times | |

A number that doesn't fit is printed as a row of asterisks, so make the width larger when you see `*****`.

### Precision

A plain `real` has about 7 reliable digits. [linear_equations.f90](../fortran/linear_equations.f90) uses `real64` instead, which has about 15. Numbers in the code need it as well: write `2.0_real64`, not `2.0`.

## The examples

| Program | Shows |
| --- | --- |
| [hello.f90](../fortran/hello.f90) | The smallest useful program |
| [heat.f90](../fortran/heat.f90) | A physics simulation in one array statement |
| [linear_equations.f90](../fortran/linear_equations.f90) | Solving equations with whole-array arithmetic |
| [temperatures](../fortran/temperatures) | A program in two files, joined by a module |

`heat.f90` is the picture on the front page. Each row is the rod a little later, and the whole simulation is this statement, which moves every point towards the average of its neighbours:

```fortran
rod(2:points-1) = rod(2:points-1) &
    + 0.25 * (rod(1:points-2) - 2.0 * rod(2:points-1) + rod(3:points))
```

## Build one yourself

Save this as `fortran/average.f90`:

```fortran
! Average, smallest and largest of the numbers you type.
!     echo "3 4 8" | ./run.sh fortran/average.f90
program average
    implicit none
    real :: numbers(3)

    read *, numbers
    print '(a, f8.2)', 'average ', sum(numbers) / size(numbers)
    print '(a, f8.2)', 'smallest', minval(numbers)
    print '(a, f8.2)', 'largest ', maxval(numbers)
end program average
```

```bash
echo "3 4 8" | ./run.sh fortran/average.f90
```

```text
average     5.00
smallest    3.00
largest     8.00
```

There is no loop: `sum`, `minval` and `maxval` take the whole array.

Then try one of these:

1. Ask how many numbers there will be, with `real, allocatable :: numbers(:)` and `allocate(numbers(n))`.
2. In `heat.f90`, start with two hot spots, or keep one end hot.
3. In `linear_equations.f90`, solve three equations of your own. The last line it prints shows how far off the answer is.

## Several files

Code to share goes in a module, in its own file. [conversions.f90](../fortran/temperatures/conversions.f90) is one, and [main.f90](../fortran/temperatures/main.f90) uses it:

```fortran
use conversions, only: to_fahrenheit, to_kelvin
```

`only` names what you take, so a reader can see where each function comes from. A module must be compiled before the files that use it. `run.sh` works out that order for you.

## Messages you may meet

| Message | Meaning |
| --- | --- |
| `Symbol 'totl' at (1) has no IMPLICIT type` | The name isn't declared, often because of a typing mistake. `(1)` points to the spot above the message |
| `Integer division truncated to constant '0'` | `1 / 2` is 0, because both are integers. Write `1.0 / 2` |
| `Index '4' of dimension 1 of array 'a' above upper bound of 3` | The program went past the end of an array. The message gives the line |
| `End of file` | `read` wanted more input than it got |

`run.sh` turns on all the common warnings and checks every array index while the program runs. That makes programs slower, but mistakes easy to find.

## Go further

- [Fortran-lang quickstart](https://fortran-lang.org/learn/quickstart/), a short tour by the Fortran community, using the same compiler.
