# Laws behind roast/S06-operator-overloading/sub.t and prefix.t: every way to write the symbol of a prefix or a postfix.
# Not covered: sub.t line 56 (prefix:<if>, which Rakudo does not parse).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A program that declares an operator and uses it; N and M are numbers, the answer is a function of them.
# Few programs to a file: Rakudo takes a second to compile each new operator.
my @symbols =
    ('sub prefix:["\x[2213]"]($a) { $a + M }; ∓ N', * + *), ('sub prefix:["\c[MINUS-OR-PLUS SIGN]"]($a) { $a + M }; ∓N', * + *),
    ('sub postfix:<W>($a) { "AND$a" }; "M"W', -> $n, $m { "AND$m" }), ('sub postfix:<&&&&&>($a) { "AND$a" }; "M"&&&&&', -> $n, $m { "AND$m" }), ('sub postfix:<\\\\>($a) { $a + M }; &postfix:<\\\\>(N)', * + *), ('sub prefix:<\o/>($a) { $a + M }; \o/N', * + *);
my @uses = @symbols.kv.map(-> $i, ($code, &want) { my ($n, $m) = 1 + rnd(9), 1 + rnd(9); ($code.subst(/ <!after \w> N <!before \w> /, $n, :g).subst(/ <!after \w> M <!before \w> /, $m, :g), want($n, $m)).item }).eager.List;
law 'a prefix or a postfix may have any symbol, in every way to write it', @uses, -> $program, $want { my $got = try { EVAL $program }; $got.defined ?? same-str(~$got, ~$want) !! Mismatch.new(got => $!.^name ~ ': ' ~ $!.message.lines.head, want => ~$want) };

done-laws;
