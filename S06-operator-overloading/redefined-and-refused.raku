# Laws behind roast/S06-operator-overloading/sub.t, infix.t, circumfix.t and term.t: operators that Raku has already, and
# operators that cannot be. Not covered: methods.t line 16 (a method named postcircumfix).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A program that declares an operator and uses it; N and M are numbers, the answer is a function of them.
# Few programs to a file: Rakudo takes a second to compile each new operator.
my @symbols =
    ('sub infix:<,>($a, $b) { $a * 100 + $b }; N, M', * * 100 + *), ('sub infix:<,>(Int $x where 1, Int $y where 1) { 42 }; 1, 1', -> $, $ { 42 }), ('sub infix:<+>($a, $b) { $a * $b }; N + M', * * *), ('multi sub infix:<+>() { 42 }; N + M', * + *),
    ('multi sub infix:<+=>(Int $a is rw, Int $b) { $a -= $b }; my $v = N; $v += M; $v', * - *), ('multi sub infix:<foo>($a, $b) { $a * $b }; my $v = N; $v foo=M; $v', * * *);
my @uses = @symbols.kv.map(-> $i, ($code, &want) { my ($n, $m) = 1 + rnd(9), 1 + rnd(9); ($code.subst(/ <!after \w> N <!before \w> /, $n, :g).subst(/ <!after \w> M <!before \w> /, $m, :g), want($n, $m)).item }).eager.List;
law 'an operator that Raku has already may be declared anew, for all arguments or for some', @uses, -> $program, $want { my $got = try { EVAL $program }; $got.defined ?? same-str(~$got, ~$want) !! Mismatch.new(got => $!.^name ~ ': ' ~ $!.message.lines.head, want => ~$want) };
law 'an operator that cannot be is refused: three delimiters, a chain of one that has no associativity, a name too complex', (('my constant $x = "@ µ ."; sub circumfix:<<$x>>($) { 42 }', 'X::Syntax::AddCategorical::TooManyParts'), ('sub infix:<non>($a, $b) is assoc("non") { $a ** $b }; 2 non 3 non 4', 'X::Syntax::NonAssociative'), ('sub infix:<non>($a, $b) is assoc<non> { $a }; my $x = 1 non 2 non 1', 'X::Syntax::NonAssociative'), ('sub infix:[/./] { 42 }', 'X::Syntax::Extension::TooComplex')), -> $program, $type { my $e = exception-of({ EVAL $program }); same-str($e.^name, $type) };
law 'a term is of its package or its block, and a term in a & variable is worked out each time', (1 + rnd(9), 10 + rnd(90)), -> $n { my @got = EVAL 'my @r; package Foo { constant \term:<ℵ₀> = N; @r.push: ℵ₀ }; @r.push: Foo::term:<ℵ₀>; @r.push: (try { EVAL "ℵ₀" }) // "gone"; { my \term:<ℶ> = N * 2; @r.push: ℶ + 1; @r.push: EVAL("ℶ") }; @r.push: (try { EVAL "ℶ" }) // "gone"; my $a = 0; my &term:<•> = { $a++ }; @r.push: •; @r.push: •; @r.push: • + •; @r.List'.subst('N', $n, :g);
    alike(@got.List, ($n, $n, 'gone', 2 * $n + 1, 2 * $n, 'gone', 0, 1, 5)) };

done-laws;
