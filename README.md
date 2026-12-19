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
  values that broke it.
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

| | | Directories | Law files | Laws | Roast files with laws |
|---|---|---|---|---|---|
| `S02` | Literals, names, types | 9 | 47 | 1074 | 136 of 147 |
| `S03` | Operators | 8 | 43 | 861 | 121 of 125 |
| `S04` | Blocks, statements, phasers, exceptions | 8 | 23 | 415 | 71 of 77 |
| `S05` | Regexes and grammars | 12 | 31 | 400 | 86 of 87 |
| `S06` | Routines and signatures | 9 | 35 | 409 | 90 of 94 |
| `S07` | Iterators, slips, hyper and race | 4 | 5 | 80 | all 6 |
| `S09` | Typed and shaped arrays, hashes, subscripts | 5 | 11 | 186 | all 22 |
| `S10` | Packages | 1 | 1 | 17 | 3 of 9 |
| `S11` | Modules | 3 | 4 | 30 | 12 of 22 |
| `S12` | Classes, methods, enums, subsets | 10 | 17 | 302 | 97 of 101 |
| `S13` | Overloading | 3 | 4 | 39 | all 7 |
| `S14` | Roles | 2 | 4 | 79 | 22 of 25 |
| `S15` | Unicode | 5 | 12 | 185 | all 82 |
| `S16` | Files and standard handles | 3 | 9 | 127 | 35 of 37 |
| `S17` | Concurrency | 6 | 28 | 383 | 94 of 99 |
| `S19` | The command line | 2 | 3 | 33 | 7 of 8 |
| `S22` | Module repositories | 1 | 1 | 8 | all 1 |
| `S24` | The Test module | 1 | 2 | 34 | 16 of 17 |
| `S26` | Pod | 1 | 8 | 129 | 26 of 27 |
| `S28` | Special variables | 1 | 1 | 14 | all 3 |
| `S29` | Built-in functions, EVAL, processes | 4 | 6 | 98 | all 14 |
| `S32` | The built-in types | 13 | 83 | 2107 | 227 of 264 |
| | **Total** | **111** | **378** | **7,010** | **1,178 of 1,274** |

A Roast file "has laws" when some law states what it tests, which is not the
same as every one of its tests being covered. The files without laws are mostly
about things that are not values over a domain: sockets, module files on disk,
the text of one error message, features no implementation has yet, or 6.e.
`S01` has no laws: it is about calling Perl 5.

On 2026-12-19, with `--seed=20261219`: Rakudo 2026.11 breaks 161 of the laws and
Raku++ breaks 466. A broken law is not always a bug in the implementation: some
follow Roast where Roast itself marks the test as not yet passing, and a few are
a matter of judgement. The numbers may differ by a few between runs of the same
seed, because some laws meet hash order or thread timing.

The whole suite takes one to two minutes on Raku++ and about 17 on Rakudo. Run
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
