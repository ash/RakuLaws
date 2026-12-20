# Laws behind roast/S26-documentation/09-configuration.t: the words, strings, numbers and hashes that configuration.raku leaves out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub config(Str $options, $name = 'table') { (EVAL "\n=begin $name $options\ntext\n=end $name\n\$=pod")[0].config }

my %kind = '1' => IntStr, '42' => IntStr, '-7' => IntStr, '2.5' => RatStr, '1/4' => RatStr, '3e0' => NumStr, '-1.5e3' => NumStr, 'x' => Str, 'a-b' => Str, '1a' => Str;
law 'the words of :key<a b c> are allomorphs where they look like numbers', lists-of(%kind.keys.sort.List, :n(40), :max(6)).grep(*.elems > 1).List, -> $l { my $v = config(":key<{$l.join(' ')}>")<key>; ('types' => so((^$l.elems).map({ $v[$_].WHAT === %kind{$l[$_]} }).all), 'text' => alike($v.map(*.Str).List, $l.list.List), 'numbers' => so($v.grep(Numeric).map({ +$_ == +.Str }).all) || !$v.grep(Numeric)) };
law 'every kind of quotes gives a Str',           (^12).map({ (^(1 + rnd(8))).map({ one-of(['a' .. 'z']) }).join }).List, -> $s { my $c = config(":k1<$s> :k2('$s') :k3(\"$s\") :k4[\"$s\"] :k5(Q[$s]) :k6(q\{$s}) :k7['$s']"); $c.elems == 7 && so($c.values.map({ $_ ~~ Str && $_ eq $s }).all) };

my @ints = flat 0, 1, 2, 2_000_000_000, 99999999999999999, 10 ** 30 - 1, (^20).map({ rnd(10 ** 9) });
law 'an Int may have a leading + or -',            @ints, -> $n { my $c = config(":a(+$n) :b[+$n] :c(-$n) :d($n)"); ('Int' => so($c.values.map(* ~~ Int).all), '+' => equal($c<a>, $n) && equal($c<b>, $n), '-' => equal($c<c>, -$n), 'plain' => equal($c<d>, $n)) };
my @exps = (^30).map({ (rnd(99999), rnd(9), rnd(12) - 6).List }).List;
law 'a number with an exponent is a Num, with any signs and with e or E', @exps, -> $m, $d, $e { my $want = ($m * 10 + $d) * 10 ** ($e - 1); my $n = $m ~ "." ~ $d; my $x = $e < 0 ?? "-{$e.abs}" !! "+$e"; my $c = config(":a({$n}e$e) :b[+{$n}e$x] :c(-{$n}E$x) :d({$m}e0)");
    ('Num' => so($c.values.map(* ~~ Num).all), 'value' => $c<a> == $want.Num && $c<b> == $want.Num || near($c<a>, $want.Num) && near($c<b>, $want.Num), 'negative' => near($c<c>, -$want.Num), 'E0' => $c<d> == $m) };
law 'a number with a point and no exponent is a Rat', @exps, -> $m, $d, $e { my $want = $m + $d / 10; my $c = config(":a($m.$d) :b[-$m.$d] :c(+$m.$d)"); so($c.values.map(* ~~ Rat).all) && $c<a> == $want && $c<b> == -$want && $c<c> == $want };

# Hashes: one program with all of them, run as a file.
my @values = ('1', 1), ("'b'", 'b'), ('True', True), ('False', False), ('2.3', 2.3), ("'b => ?'", 'b => ?'), ('","', ','), ("'b => \"'", 'b => "'), ("'\"'", '"'), ('"\""', '"'), ("'\}'", '}'), ('-5', -5);
my @keys = <a b c d e key long-one 1 2 4 10>.map(*.Str).List;
my @hashes = (^40).map({ my @k = @keys; (^(1 + rnd(5))).map({ (@k.splice(rnd(+@k), 1)[0], one-of(@values)).List }).eager.List.item }).List;
my $dir = $*TMPDIR.add("laws-options-$*PID"); $dir.mkdir; my $file = $dir.add('program.raku');
$file.spurt("my \$first = 1;\n\n" ~ @hashes.map({ "=begin table :k1\{{.map({ "{.[0]} => {.[1][0]}" }).join(', ')}} :last(7)\nfoo\n=end table\n\n" }).join ~ 'for $=pod { my $c = .config; my $h = $c<k1>; say ($h ~~ Map, $c<last> // Nil, $h ~~ Map ?? $h.keys.sort.map(-> $k { ($k, $h{$k}.^name, ~$h{$k}) }).List !! ()).raku }' ~ "\n");
my $proc = run $*EXECUTABLE, $file.Str, :out, :err; my @said = $proc.out.slurp(:close).lines; $proc.err.slurp(:close); $file.unlink; $dir.rmdir;
law 'a hash as an option may have bare words and numbers as keys, and strings with =>, commas and quotes', (^@hashes).List, -> $i { my $got = (@said[$i] // '()').EVAL; my $h = @hashes[$i]; ('Map' => $got[0] === True, 'next option' => $got[1] eqv 7, 'contents' => alike(($got[2] // ()).map(*.List).List, $h.sort(*[0]).map({ (.[0].Str, .[1][1].^name, ~.[1][1]) }).List)) };

# The hashes of roast/S26-documentation/09-configuration.t, the last of them with a comma for its first arrow.
my $own = $*TMPDIR.add("laws-options-own-$*PID.raku");
$own.spurt(Q:to/PROGRAM/);
my $first = 1;

=begin table :k1{a => 1, 2 => 'b', c => True, d => 2.3, e => False}
foo
=end table

=begin table :k1{2 => 'b => ?', c => ",", d => 2.3}
foo
=end table

=begin table :k1{2 , 'b => "', d => '"', 4 => "\""}
foo
=end table

for $=pod { my $h = .config<k1>; say $h ~~ Map ?? $h.keys.sort.map({ "$_ => " ~ $h{$_}.^name ~ ' ' ~ $h{$_} }).join(' | ') !! $h.^name }
PROGRAM
my $own-run = run $*EXECUTABLE, $own.Str, :out, :err; my @own = $own-run.out.slurp(:close).lines; $own-run.err.slurp(:close); $own.unlink;
law 'hashes with values of every type, and with arrows, commas and quotes in their strings', ((0, '2 => Str b | a => Int 1 | c => Bool True | d => Rat 2.3 | e => Bool False'), (1, '2 => Str b => ? | c => Str , | d => Rat 2.3'), (2, '2 => Str b => " | 4 => Str " | d => Str "')), -> $i, $want { same-str(@own[$i] // '', $want) };

done-laws;
