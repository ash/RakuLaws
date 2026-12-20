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

| | | Directories | Law files | Laws | Tests with a law | Without |
|---|---|---|---|---|---|---|
| `S02` | Literals, names, types | 9 | 101 | 2,400 | 7,300 | 31 |
| `S03` | Operators | 8 | 90 | 1,673 | 6,405 | 36 |
| `S04` | Blocks, statements, phasers, exceptions | 8 | 43 | 735 | 1,897 | 1 |
| `S05` | Regexes and grammars | 12 | 65 | 942 | 5,598 | 51 |
| `S06` | Routines and signatures | 9 | 71 | 796 | 2,364 | 30 |
| `S07` | Iterators, slips, hyper and race | 4 | 5 | 105 | 232 | 0 |
| `S09` | Typed and shaped arrays, hashes, subscripts | 5 | 16 | 355 | 1,709 | 3 |
| `S10` | Packages | 1 | 4 | 64 | 174 | 5 |
| `S11` | Modules | 3 | 8 | 89 | 306 | 13 |
| `S12` | Classes, methods, enums, subsets | 10 | 46 | 709 | 2,303 | 10 |
| `S13` | Overloading | 3 | 6 | 59 | 87 | 0 |
| `S14` | Roles | 2 | 10 | 165 | 461 | 0 |
| `S15` | Unicode | 5 | 21 | 242 | 734 | 1 |
| `S16` | Files and standard handles | 3 | 17 | 182 | 607 | 8 |
| `S17` | Concurrency | 6 | 48 | 578 | 1,100 | 39 |
| `S19` | The command line | 2 | 3 | 36 | 26 | 2 |
| `S22` | Module repositories | 1 | 1 | 10 | 18 | 4 |
| `S24` | The Test module | 1 | 3 | 49 | 221 | 0 |
| `S26` | Pod | 1 | 15 | 214 | 742 | 0 |
| `S28` | Special variables | 1 | 1 | 15 | 7 | 1 |
| `S29` | Built-in functions, EVAL, processes | 4 | 6 | 143 | 209 | 3 |
| `S32` | The built-in types | 13 | 145 | 3,432 | 10,675 | 62 |
| | **Total** | **111** | **725** | **12,993** | **43,175** | **300** |

Every hand-written test of Roast, 43,475 of them, was read and is counted once:
with the laws that state it, or with the reason why none does. The lists are in
[coverage/](coverage/README.md), test by test, and `raku check-coverage.raku` checks
them.

A test has a law when an implementation that got this very test wrong would break
the law. That was judged by reading, not proved. It was also tried on a
sample: 84 deliberate faults in Rakudo that made tests of Roast fail. Where the
laws of such a test had not noticed, they were repaired.

The 300 tests without a law:

| Why there is no law | Tests |
|---|---|
| The test goes against another test, the documentation, or itself | 121 |
| It needs another system, or a thing this one may not have | 61 |
| It asks for something the language replaced, reserved or never had | 58 |
| Roast itself calls it unspecced, unclear or in flux | 31 |
| It looks at nothing in the language: `ok 1`, a guard, a placeholder | 26 |
| It sets an upper limit on how long something takes | 3 |

Roast also has 93,225 test lines generated from the Unicode tables. They are not
counted here, though the laws in `S15` state the same rules. `S01` has no laws:
it is about calling Perl 5.

**Not every law is a general rule.** By an estimate, one in seven is a list of worked examples:
programs written out, each with its answer, as in Roast. Some facts of a language are
like that, such as which programs are refused. The others hold for every value of their
domain. About half of the laws, 6,667, stand behind some test of Roast; the rest say
more than it asks.

**Laws nobody passes yet.** On 2026-12-20, with `--seed=20261219`, Rakudo 2026.11 breaks
580 of the 12,993 laws and Raku++ breaks 1,141. Many are about a feature that is not there:
Roast asks for it, or asks for it as todo. About 290 laws break on both, and then no
implementation has shown that the law itself is right. A few others are a matter of
judgement. The numbers may differ by a few between runs of the same seed, because
some laws meet hash order or thread timing.

The whole suite takes about 3 minutes on Raku++ and 21 minutes on Rakudo. Run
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
- [Laws](https://github.com/FCO/Laws) by FCO, the same idea taken to proofs: laws
  about Raku code, proved by a solver for every value instead of tried on many.

## License

Artistic-2.0
