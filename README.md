# RakuLaws

The laws of Raku: properties that hold for every value, each tried on generated
values, on any Raku implementation.

[Roast](https://github.com/Raku/roast) specifies Raku by example: `sign(-100)`
is `-1`. This repository states what the examples are instances of:
`sign(-x) == -sign(x)` for every real `x`. The files are laid out as Roast's
are, one law file for each test file it covers.

## Running

```sh
raku run.raku                                  # every law, on the raku that runs the runner
raku run.raku --engine=/path/to/rakupp         # on another implementation
raku run.raku --reference=/path/to/rakudo      # and compare result tables with a second one
raku run.raku S32-num                          # one section
raku run.raku S32-num/rounders -v --seed=7     # one file, every law printed, another seed
```

`-v` prints every law, not only the broken ones, and up to 20 differing rows of
each table. Options may come before or after the names.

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

| Section | Law files | Laws | Roast files covered |
|---|---|---|---|
| `S32-num` | 20 | 408 | all 30 |

On 2026-12-19, with `--seed=20261219`: Rakudo 2026.11 breaks 15 of the laws and
Raku++ breaks 8.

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
