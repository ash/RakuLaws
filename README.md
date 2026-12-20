# RakuLaws

The laws of Raku: properties that hold for every value, each tried on generated
values, on any Raku implementation.

[Roast](https://github.com/Raku/roast) specifies Raku by example: `sign(-100)`
is `-1`. This repository states what the examples are instances of:
`sign(-x) == -sign(x)` for every real `x`. The directories are
Roast's, and each law file covers a group of related test files, which its first
lines name.

## Running

```sh
raku run.raku                                  # every law, on the raku that runs the runner
raku run.raku --engine=/path/to/rakupp         # on another implementation
raku run.raku --reference=/path/to/rakudo      # and compare result tables with a second one
raku run.raku S32-num                          # one section
raku run.raku S32-num/rounders -v --seed=7     # one file, every law printed, another seed
```

`-v` prints every law, not only the broken ones; for a broken one, where it is
stated, which of its parts failed, and what they got and expected; and up to 20
differing rows of each table. Options may come before or after the names.

One file also runs by itself, and prints TAP:

```sh
raku S32-num/sign.raku
raku S32-num/sign.raku --seed=42
```

Nothing has to be installed. The checker, [Test::Laws](lib/Test/Laws.rakumod),
is one file kept in `lib/`; the same file is the
[Test::Laws module](https://github.com/ash/raku-modules/tree/main/Test-Laws),
for writing laws about code of your own.

## What a law file holds

```raku
law 'sign(x) is -1, 0 or 1 by comparison with zero', @reals, -> $x { $x.sign == ($x < 0 ?? -1 !! $x == 0 ?? 0 !! 1) };
law 'sign(-x) == -sign(x)',                          @reals, -> $x { (-$x).sign == -$x.sign };

table 'sign', (flat @reals, NaN, -0e0), -> $x { $x.sign };
```

- **A law** is a name, a domain and a predicate. A law that breaks prints the
  values that broke it. One that could never break is refused: the predicate has
  to answer `True` or `False`, and the domain must not be empty.
- **A table** is not a law. It prints a function's value at every point of a
  domain, and `--reference` compares two implementations' tables row by row.
  That finds differences nobody wrote a law for, and it is the check on laws
  that compute their expected answer with the code under test. A table says
  that two implementations differ, not which one is right.

The values come from a generator written in plain integer arithmetic, so one
seed gives the same values on every implementation.

The seed is new on every run, so each run tries values no run has tried. The
runner prints it first and last; `--seed=N` replays a run, and a gate should
always pass one. A file run by itself takes `--seed=N` too, or `LAWS_SEED`.

## What is covered

| | | Directories | Law files | Laws | Tests of Roast behind laws | Not for laws |
|---|---|---|---|---|---|---|
| `S02` | Literals, names, types | 9 | 75 | 1,899 | 6,719 | 612 |
| `S03` | Operators | 8 | 63 | 1,364 | 5,901 | 540 |
| `S04` | Blocks, statements, phasers, exceptions | 8 | 30 | 564 | 1,509 | 389 |
| `S05` | Regexes and grammars | 12 | 43 | 609 | 5,287 | 362 |
| `S06` | Routines and signatures | 9 | 50 | 562 | 2,192 | 202 |
| `S07` | Iterators, slips, hyper and race | 4 | 5 | 89 | 228 | 4 |
| `S09` | Typed and shaped arrays, hashes, subscripts | 5 | 11 | 237 | 1,663 | 49 |
| `S10` | Packages | 1 | 1 | 26 | 78 | 101 |
| `S11` | Modules | 3 | 4 | 34 | 112 | 207 |
| `S12` | Classes, methods, enums, subsets | 10 | 22 | 430 | 1,931 | 382 |
| `S13` | Overloading | 3 | 4 | 42 | 78 | 9 |
| `S14` | Roles | 2 | 6 | 122 | 396 | 65 |
| `S15` | Unicode | 5 | 13 | 195 | 666 | 69 |
| `S16` | Files and standard handles | 3 | 11 | 142 | 583 | 32 |
| `S17` | Concurrency | 6 | 34 | 445 | 1,015 | 124 |
| `S19` | The command line | 2 | 3 | 34 | 27 | 1 |
| `S22` | Module repositories | 1 | 1 | 9 | 18 | 4 |
| `S24` | The Test module | 1 | 2 | 42 | 199 | 22 |
| `S26` | Pod | 1 | 11 | 161 | 720 | 22 |
| `S28` | Special variables | 1 | 1 | 14 | 7 | 1 |
| `S29` | Built-in functions, EVAL, processes | 4 | 6 | 120 | 199 | 13 |
| `S32` | The built-in types | 13 | 118 | 2,860 | 9,998 | 739 |
| | **Total** | **111** | **514** | **10,000** | **39,526** | **3,949** |

Every hand-written test of Roast, 43,475 of them, was read and is counted once.
A test is "behind a law" when a law would break if an implementation got that
test wrong. The other 3,949 have no law, for one of these reasons:

| Why there is no law | Tests |
|---|---|
| No implementation has the feature yet, or Roast itself skips the test | 986 |
| One fact with nothing to vary: a name exists, a constant has its value | 936 |
| It needs the world outside: sockets, module files on disk, other programs | 645 |
| It asks only that some syntax compiles | 457 |
| It asks for the exact words of an error message | 377 |
| It looks inside one implementation | 275 |
| It is about 6.e | 167 |
| It is about one platform | 67 |
| It is about how long something takes | 39 |

Roast also has 93,225 test lines generated from the Unicode tables. They are not
counted here, though the laws in `S15` state the same rules. `S01` has no laws:
it is about calling Perl 5.

On 2026-12-20, with `--seed=20261219`: Rakudo 2026.11 breaks 252 of the laws and
Raku++ breaks 728. A broken law is not always a bug in the implementation: some
follow Roast where Roast itself marks the test as not yet passing, and a few are
a matter of judgement. The numbers may differ by a few between runs of the same
seed, because some laws meet hash order or thread timing.

The whole suite takes about 3 minutes on Raku++ and half an hour on Rakudo. Run
it on a machine with nothing else to do: the laws in `S17` are about threads.

## What is not here

A list of the laws an implementation is known to break belongs to that
implementation, not to this repository.

## Background

- Inspired by [the message by SmokeMachine](https://irclogs.raku.org/raku/2026-12-18.html#17:18)
  on `#raku`, asking whether laws make sense for Raku.
- [Rattle](https://github.com/anthropics/rattle), the language whose contracts
  and proofs set off the question of what a test leaves unsaid.
- [Raku beyond Roast: what is enough?](https://raku-advent.blog/2026/12/06/day-6-raku-beyond-roast-what-is-enough/),
  the Raku Advent Calendar post of 6 December 2026.

## License

Artistic-2.0
