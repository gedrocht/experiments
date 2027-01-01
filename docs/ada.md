# Ada

Programs that refuse to do the wrong thing.

[Home](../README.md) · [Getting started](getting-started.md) · [COBOL](cobol.md) · [Fortran](fortran.md) · **Ada** · [Assembly](assembly.md)

## What it's for today

Ada was created around 1980 for the US Department of Defense, for software where a mistake can cost lives. That is still its home: aircraft, air traffic control, [railways](https://www.adacore.com/industries/rail), space and defense. A newer use is security: NVIDIA moved some of its [security-critical firmware](https://www.adacore.com/case-studies/nvidia-adoption-of-spark-new-era-in-security-critical-software-development) from C to SPARK, a part of Ada whose programs can be checked by mathematical proof.

It stays because you can write down what must always be true, and the compiler and the running program hold you to it.

## Set up and run

```bash
./install.sh ada
./run.sh ada/hello.adb
```

The compiler is GNAT, the GNU Ada compiler.

## How to read it

```ada
--  The smallest useful Ada program.
with Ada.Text_IO;

procedure Hello is
begin
   Ada.Text_IO.Put_Line ("Hello from Ada!");
end Hello;
```

- `--` starts a comment.
- `with` makes a library available. Adding `use Ada.Text_IO;` lets you write `Put_Line` without the library's name in front.
- Declarations go between `is` and `begin`, statements between `begin` and `end`.
- `:=` stores a value, and `=` compares.
- Upper and lower case mean the same.

**Name the file after its procedure, in lower case**: `procedure Dice` goes in `dice.adb`. For a single file the compiler only warns about a wrong name, but in a program of several files it can't find the others without it.

### Types carry meaning

This is the main idea. In most languages a height is just an integer. In [altitude.adb](../ada/altitude.adb), it is its own type with its own limits:

```ada
type Feet   is range 0 .. 40_000;
type Metres is range 0 .. 12_192;
```

- Adding `Feet` to `Metres` does not compile.
- Going above 40,000 stops the program with an exception, instead of carrying on with a wrong number.

To convert, say so: `Metres (Float (Height) * 0.3048)`.

### Promises

`Pre` states what must be true before a procedure may be called:

```ada
procedure Climb (Height : in out Feet; By : Feet)
  with Pre => By <= 15_000
```

`run.sh` has these checked while the program runs. `in out` means that the procedure can change the caller's variable; `in`, the default, means it can't.

### The tick

`'` asks for a property of a type or a variable. `Feet'Last` is 40000, and `Feet'Image (Height)` is the height as text. The text of a number that isn't negative starts with a space, which is why the examples write `"Climbed to" & Feet'Image (Height)` with no space of their own.

## The examples

| Program | Shows |
| --- | --- |
| [hello.adb](../ada/hello.adb) | The smallest useful program |
| [altitude.adb](../ada/altitude.adb) | Types with limits, promises, catching exceptions |
| [workers.adb](../ada/workers.adb) | Several tasks at once, sharing data safely |

```bash
./run.sh ada/altitude.adb
```

```text
Climbed to 22000 ft = 6706 m
Climbed to 37000 ft = 11278 m
Refused: 5000 ft more would pass 40000 ft
Refused: 20000 ft is too much for one climb
Still safe at 37000 ft
```

In `workers.adb`, a `task` runs at the same time as the rest of the program, and a `protected` object lets only one task change its data at a time. Both are part of the language, with no thread library. Run it a few times: the order of the workers can change, but the total can't.

## Build one yourself

Save this as `ada/dice.adb`:

```ada
--  Roll two dice and add them up.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Numerics.Discrete_Random;

procedure Dice is
   type Face is range 1 .. 6;
   package Random_Face is new Ada.Numerics.Discrete_Random (Face);

   Generator     : Random_Face.Generator;
   First, Second : Face;
begin
   Random_Face.Reset (Generator);
   First  := Random_Face.Random (Generator);
   Second := Random_Face.Random (Generator);
   Put_Line ("Rolled" & Face'Image (First) & " and" & Face'Image (Second));
   Put_Line ("Total:" & Integer'Image (Integer (First) + Integer (Second)));
end Dice;
```

```bash
./run.sh ada/dice.adb
```

```text
Rolled 6 and 3
Total: 9
```

The random generator is made for the type `Face`, so it can't roll a 7. The total needs `Integer`, because 9 isn't a valid `Face`.

Then try one of these:

1. Replace the last line with `Put_Line (Face'Image (First + Second));` and run it a few times. When does Ada object?
2. In `altitude.adb`, add a `Descend` procedure with a promise of its own.
3. In `workers.adb`, move the counting out of the protected object into a plain variable. Is the total still always 6000?

## Several files

Shared code goes in a package, which has two files: `circles.ads` says what it offers, and `circles.adb` holds the code.

```ada
--  circles.ads
package Circles is
   function Area (Radius : Float) return Float;
end Circles;
```

```ada
--  circles.adb
package body Circles is
   function Area (Radius : Float) return Float is
   begin
      return 3.14159 * Radius ** 2;
   end Area;
end Circles;
```

Put both in a folder such as `ada/shapes`, next to a `main.adb` that contains `procedure Main` and starts with `with Circles;`. Then run `./run.sh ada/shapes`. The compiler finds the files by their names.

## Messages you may meet

| Message | Meaning |
| --- | --- |
| `file name does not match unit name, should be "hello.adb"` | The procedure and the file have different names. Common after copying a file: change the name in the `procedure` line and in the last line |
| `invalid operand types for operator "+"` | You mixed two types. Convert one of them |
| `raised CONSTRAINT_ERROR : toobig.adb:7 range check failed` | A value went outside its type's limits, here on line 7 |
| `raised SYSTEM.ASSERTIONS.ASSERT_FAILURE` | A promise, such as `Pre`, wasn't kept |

## Go further

- [learn.adacore.com](https://learn.adacore.com/), free courses that start from zero. Begin with [Introduction to Ada](https://learn.adacore.com/courses/intro-to-ada/index.html).
