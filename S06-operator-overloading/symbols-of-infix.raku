# Laws behind roast/S06-operator-overloading/infix.t and sub.t: every way to write the symbol of an infix
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A program that declares an operator and uses it; N and M are numbers, the answer is a function of them.
# Few programs to a file: Rakudo takes a second to compile each new operator.
my @symbols =
    ('sub infix:«_<_ »($a, $b) { $a * 100 + $b }; N _<_ M', * * 100 + *), ('sub infix:<<_<_>>($a, $b) { $a * 100 + $b }; N _<_ M', * * 100 + *), ('sub infix:["@"] ($a, $b) { $a * 100 + $b }; N@M', * * 100 + *),
    ('constant sym = "µ"; sub infix:[sym] { "$^a$^b" }; N µ M', * ~ *), ('constant $sym = "°"; sub infix:[$sym] { "$^a$^b" }; N ° M', * ~ *), ('my constant $s = "plus"; sub infix:<<$s>>($a, $b) { $a + $b }; N plus M', * + *),
    ('sub infix:["\x[2213]"]($a, $b) { $a * 100 + $b }; N ∓ M', * * 100 + *),
    ('sub infix:<\\\\o/>($a, $b) { $a * $b }; N \o/ M', * * *);
my @uses = @symbols.kv.map(-> $i, ($code, &want) { my ($n, $m) = 1 + rnd(9), 1 + rnd(9); ($code.subst(/ <!after \w> N <!before \w> /, $n, :g).subst(/ <!after \w> M <!before \w> /, $m, :g), want($n, $m)).item }).eager.List;
law 'an infix may have any symbol, in every way to write it', @uses, -> $program, $want { my $got = try { EVAL $program }; $got.defined ?? same-str(~$got, ~$want) !! Mismatch.new(got => $!.^name ~ ': ' ~ $!.message.lines.head, want => ~$want) };

done-laws;
