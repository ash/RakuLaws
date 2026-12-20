# Which laws stand behind which test

One file for each directory of Roast, for every hand-written test in it. Under the
name of the test file, each line gives the lines of tests and the laws behind them:

```
S32-num/sign.t
  12,13,14,15,16,17,18: S32-num/sign.raku#1
  28,29,30,31,32,33,34: S32-num/sign.raku#1,#3
```

The tests in lines 28 to 34 of `S32-num/sign.t` rest on the first and the third
law of `S32-num/sign.raku`. A file's laws are numbered as it prints them, and a
number never changes: new laws go at the end.

A law is behind a test when an implementation that got this very test wrong
would break it. That was judged by reading each test and its laws, and tried with
deliberate faults on a part of them. It is not proved for every one.

Where no law is behind a test, the line says why:

```
  40: no law: [platform] a terminal as the input is needed
```

| Label | Why there is no law |
|---|---|
| `contradiction` | The test goes against another test, the documentation, or itself |
| `platform` | It needs another system, or a thing this one may not have |
| `old-form` | It asks for something the language replaced, reserved or never had |
| `unsettled` | Roast itself calls it unspecced, unclear or in flux |
| `nothing-asked` | It looks at nothing in the language: `ok 1`, a guard, a placeholder |
| `timing` | It sets an upper limit on how long something takes |

The line numbers are those of Roast at commit
[f0516eb8a](https://github.com/Raku/roast/tree/f0516eb8ab2039574c6338219fdc098e66f1ef04)
of 27 November 2026. The 93,225 lines that were generated from the Unicode tables
are not listed.

`raku check-coverage.raku` checks the lists: every law file named is there, no
test is listed twice, every reason says something. With `--run` it also checks that each
law number exists, and with `--roast=DIR` that each test line is there.
