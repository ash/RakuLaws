# Laws behind roast/S06-operator-overloading/circumfix.t: every way to write the two symbols of a circumfix
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A program that declares an operator and uses it; N and M are numbers, the answer is a function of them.
# Few programs to a file: Rakudo takes a second to compile each new operator.
my @symbols =
    ('sub circumfix:<<` `>>(*@args) { @args.join("-") }; (`N, M, "f"`, ` N, M, "f" `, (EVAL q[` N, M `])).join(" ")', -> $n, $m { "{$n}-{$m}-f {$n}-{$m}-f {$n}-{$m}" }),
    ('my constant $x = "µ @"; sub circumfix:<<$x>>($a) { $a + M }; µ N @', * + *), ('my constant $x = "µµ @@"; sub circumfix:<<$x>>($a) { $a + M }; µµ N @@', * + *), ('my constant sym = "µ @"; sub circumfix:<< {sym} >>($a) { $a + M }; µ N @', * + *),
    ('sub circumfix:<w "> ($a) { $a + M }; w N "', * + *), ('sub circumfix:["@", "@"] ($a) { $a + M }; @ N @', * + *), ('sub circumfix:["⟦", "⟧"] ($a) { $a + M }; ⟦ N ⟧', * + *);
my @uses = @symbols.kv.map(-> $i, ($code, &want) { my ($n, $m) = 1 + rnd(9), 1 + rnd(9); ($code.subst(/ <!after \w> N <!before \w> /, $n, :g).subst(/ <!after \w> M <!before \w> /, $m, :g), want($n, $m)).item }).eager.List;
law 'a circumfix may have any two symbols, in every way to write them', @uses, -> $program, $want { my $got = try { EVAL $program }; $got.defined ?? same-str(~$got, ~$want) !! Mismatch.new(got => $!.^name ~ ': ' ~ $!.message.lines.head, want => ~$want) };

done-laws;
