# Laws behind roast/S02-literals/allomorphic.t and numeric.t: what an allomorph does in use - val and the
# word quotes that make one, native parameters, ACCEPTS, succ and ++, the type objects, text methods - and
# which texts between < > are numbers at all.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
sub allo-type($v) { $v ~~ Int ?? IntStr !! $v ~~ Rat ?? RatStr !! $v ~~ Num ?? NumStr !! ComplexStr }
# Lists cut into rows, so that one EVAL tries many texts.
sub rows(@a, Int $n = 12) { @a.rotor($n, :partial).map(*.List.item).List }

# The text of a number, and the number.
my @int-texts = (|((-42, 0, 3, 255).map({ (~$_, $_) })), |ints(:n(30)).map({ (~$_, $_) }));
my @rat-texts = (('-0.7', -0.7), ('0.0', 0.0), ('+2.50', 2.5), |(^40).map({ my $n = rnd(2000001) - 1000000; my $k = 1 + rnd(5); my $r = $n / 10 ** $k; ($r.fmt("%.{$k}f"), $r) }));
my @num-texts = (('+1.200e-10', 1.2e-10), ('0e0', 0e0), |(^40).map({ my $m = rnd(100000); my $e = rnd(41) - 20; ("{$m}e{$e}", +"{$m}e{$e}") }));
my @cpx-texts = (('+1.0-Inf\\i', Complex.new(1e0, -Inf)), ('1+2i', 1+2i), |(^30).map({ my ($a, $b) = rnd(201) - 100, rnd(100); ("{$a}+{$b}i", Complex.new($a, $b)) }));
my @texts = (|@int-texts, |@rat-texts, |@num-texts, |@cpx-texts).List;
my @allos = @texts.map(-> ($s, $v) { allo-type($v).new($v, $s) }).List;

# ---- what makes an allomorph ----
law 'val ignores white space around a number but keeps it in the text', (|((('-42', -42), ('    ', '')), (('-0.7', -0.7), (' ', "\t")), (('+1.200e-10', 1.2e-10), ('', '  ')), (('+1.0-Inf\\i', Complex.new(1e0, -Inf)), (' ', ' '))), |pairs-of(@texts, (('    ', ''), (' ', "\t"), ('', '  '), (' ', ' '), ("\n", "\t ")).List)).List, -> $t, $pad { my ($s, $v) = $t.list; my $text = $pad[0] ~ $s ~ $pad[1]; my $a = val($text);
    ('type' => $a.WHAT === allo-type($v), 'both' => $a ~~ Str && $a ~~ $v.WHAT, 'number' => same(+$a, $v), 'text' => str-is(~$a, $text)) };
law 'qw[] and qqww[] give every number-like word as a plain Str', rows(@texts), -> $row { my @s = $row.map(*[0]); my $t = @s.join(' ').subst('\\', '\\\\', :g);
    ('qw' => alike(EVAL("qw[$t]"), @s.List), 'qqww' => alike(EVAL("qqww[$t]"), @s.List), 'only a Str' => EVAL("(|qw[$t], |qqww[$t])").map({ .WHAT === Str }).all.so) };
law 'qw:v[] and qqww:v[] make each of them the allomorph of its type', rows(@texts), -> $row { my $t = $row.map(*[0]).join(' ').subst('\\', '\\\\', :g); my $want = $row.map(-> ($s, $v) { allo-type($v).new($v, $s) }).List;
    ('qw:v' => alike(EVAL("qw:v[$t]"), $want), 'qqww:v' => alike(EVAL("qqww:v[$t]"), $want), 'types' => EVAL("qw:v[$t]").map(*.^name).List eqv $want.map(*.^name).List) };
law 'val of a list is the List of the vals; a Slip stays a Slip', rows(@texts, 5), -> $row { my $words = $row.map(*[0]).List; my $want = $row.map({ val($_[0]) }).List;
    my $l := val($words); my $s := val($words.Slip);
    ('List' => $l ~~ List && $l !~~ Slip, 'values' => alike($l.List, $want), 'Slip' => $s ~~ Slip, 'its values' => alike($s.List, $want)) };
law '<words> given to val again are what they were', rows(@texts.grep({ !.[0].contains('\\') }), 5), -> $row { my $l = EVAL("<$row.map(*[0]).join(' ')>"); alike(val($l).List, $l.List) };

# ---- which texts between < > are numbers ----
my @reals = '3', '0', '42', '2.5', '3.1e10', '3.1e+11', '3.1e-23', '2.9e-99', 'Inf', 'NaN';
my @signs = '+', '-', '−', '';
sub value-of(Str $sign, Str $digits) { my $v = $digits eq 'Inf' ?? Inf !! $digits eq 'NaN' ?? NaN !! EVAL($digits).Num; $sign eq '-' | '−' ?? -$v !! $v }
my @complexes = (|(('+', '3.1e10', '+', '2.9e10'), ('-', '3.1e+12', '-', '2.9e+12'), ('', 'NaN', '+', 'Inf'), ('', 'NaN', '-', 'Inf'), ('−', '5', '−', '1'), ('', '5', '−', '1'), ('−', '5', '+', '1')),
    # NaN has no sign, so it stands only in front and alone.
    |(^100).map({ my $re = one-of(@reals); ($re eq 'NaN' ?? '' !! one-of(@signs), $re, one-of(@signs.head(3)), one-of(@reals.grep(* ne 'NaN').List)) })).List;
sub part($d) { $d ~ ($d eq 'Inf' | 'NaN' ?? '\\' !! '') }
law '<re+imi>: any signs, the U+2212 one too, with exponents, Inf and NaN', @complexes, -> $s, $re, $t, $im { my $z = EVAL("<$s$re$t" ~ part($im) ~ 'i>'); my $want = Complex.new(value-of($s, $re), value-of($t, $im));
    ('type' => $z.WHAT === Complex, 're' => same($z.re, $want.re), 'im' => same($z.im, $want.im)) };
law '<n/d>: any sign before n, the U+2212 one too', pairs-of(@signs, (1 .. 60).list, :n(60)), -> $s, $n { my $d = $n % 7 + 1; same(EVAL("<$s$n/$d>"), ($s eq '-' | '−' ?? -$n !! $n) / $d) };
my @radices = (2, 8, 12, 13, 16);
sub in-radix($n, $b, $form) { $form eq ':' ?? ":$b\<{$n.base($b).lc}>" !! %(2 => '0b', 8 => '0o', 16 => '0x'){$b} ~ $n.base($b) }
sub is-rat($got, $want) { $got ~~ Rat && $got == $want || Mismatch.new(:$got, :$want) }
law '<n/d> with both written 0x, 0b or 0o', (|((1, 2, 16), (1, 3, 16), (1, 2, 2)), |triples-of((0 .. 99).list, (1 .. 99).list, (2, 8, 16).list, :n(60))).List, -> $n, $d, $b { is-rat(EVAL('<' ~ in-radix($n, $b, '0') ~ '/' ~ in-radix($d, $b, '0') ~ '>'), $n / $d) };
law '<n/d> with both written :N<>', (|((1, 7, 13), (22, 95, 12)), |triples-of((0 .. 99).list, (1 .. 99).list, @radices, :n(30))).List, -> $n, $d, $b { is-rat(EVAL('<' ~ in-radix($n, $b, ':') ~ '/' ~ in-radix($d, $b, ':') ~ '>'), $n / $d) };
law '<n/-d> is a Str: only the numerator takes a sign', (|((1, 3),), |pairs-of((1 .. 9).list, (1 .. 9).list, :n(20))).List, -> $n, $d { str-is(EVAL("<$n/-$d>"), "$n/-$d") && str-is(EVAL("<-$n/-$d>"), "-$n/-$d") };
my @twice = ((<-- ++ +- -+>) X ('3', '0', '2.5', 'Inf')).map(*.List).List;
law 'two signs together make a <...> a plain Str', @twice, -> $ss, $d { my $re = "0$ss" ~ part($d) ~ 'i'; my $lead = "{$ss}{$d}-1i";
    ('before i' => str-is(EVAL("<$re>"), $re), 'in front' => str-is(EVAL("<$lead>"), $lead)) };
law 'another operator than + or - makes a <...i> a plain Str', pairs-of(('*', 'x', ',', ':', '**', '=').list, (1 .. 9).list, :n(30)), -> $op, $n { str-is(EVAL('<' ~ $n ~ $op ~ $n ~ 'i>'), $n ~ $op ~ $n ~ 'i') };

# ---- parameters ----
law 'an allomorph goes to the native parameter of its type, and any goes to str', @texts.grep({ .[1].abs < 2 ** 60 }).List, -> $s, $v { my $a = val($s);
    sub want-int(int $x) { $x }; sub want-num(num $x) { $x }; sub want-str(str $x) { $x };
    ('int' => $v ~~ Int ?? equal(want-int($a), $v) !! throws-a({ want-int($a) }), 'num' => $v ~~ Num ?? equal(want-num($a), $v) !! throws-a({ want-num($a) }), 'str' => same-str(want-str($a), $s)) };

# ---- comparing ----
my @twins = pairs-of((42, 42.0, 42e0, 42+0i).List, (72, 0, -42).List, :n(40)).map(-> ($v, $w) { ($v, $v.WHAT.new(|($v ~~ Rat ?? ($w, 1) !! $v ~~ Complex ?? ($w, 0) !! ($w,)))) }).List;
law 'allomorphs are eqv only when number and text both are', (|(|@twins.grep(*[1] == 72).map({ |(($_, ('x', 'b')), ($_, ('a', 'x'))) })), |pairs-of(@twins, pairs-of(<x a 42>.map(~*).List, <x b 72>.map(~*).List, :n(9)), :n(150))).List, -> $n, $t { my ($v, $w) = $n.list; my ($s, $u) = $t.list; my $T = allo-type($v);
    ('number differs' => !($T.new($v, $s) eqv $T.new($w, $s)), 'text differs' => ($T.new($v, $s) eqv $T.new($v, $u)) === ($s eq $u), 'the same' => $T.new($v, $s) eqv $T.new($v, $s)) };
# Something with a number and a text of its own.
my class Both { has $.Numeric; has $.Str }
my @plain-things = |('0', '00', '000', '0.0', '000.0', '0e0', '0+0i', '00+0i', '3', '03', '3.0', '03.0', '3e0', '3+0i', '3+5i', '03+5i', '', 'meows').map(~*), 0, 0.0, 0e0, 0+0i, 3, 3.0, 3e0, 3+0i, 3+5i, 3.0+5i;
my @patterns = <0 000 3 0.0 000.0 3.0 0e0 000e0 3e0 0+0i 0.0+0i 3+5i 003 003.0 3+0i>.map({ val($_) }).List;
law 'ACCEPTS of an allomorph: a text by its text, a number by its number', (@patterns X @plain-things).map(*.List).List, -> $a, $x {
    my $got = $a.ACCEPTS($x); ('Bool' => $got.WHAT === Bool, 'answer' => $got === ($x ~~ Str ?? $a.Str eq $x !! $a.Numeric == $x) || Mismatch.new(:$got, want => !$got)) };
law 'ACCEPTS of an allomorph given another allomorph goes by the number', pairs-of(@patterns, (|@patterns, |(0, 3).map({ (IntStr.new($_, 'meow'), RatStr.new($_ + 0.0, 'meow'), NumStr.new($_ + 0e0, 'meow'), ComplexStr.new($_ + 0i, 'meow')) }).flat).List), -> $a, $b { $a.ACCEPTS($b) === ($a.Numeric == $b.Numeric) };
law 'ACCEPTS of an allomorph given an object with a number and a text takes neither for the other', ((3, '3'), (3.0, '3.0'), (3e0, '3e0'), (3+5i, '3+5i')).List, -> $v, $s { my $a = val($s);
    ('both right' => $a.ACCEPTS(Both.new(Numeric => $v, Str => $s)) === True, 'number wrong' => $a.ACCEPTS(Both.new(Numeric => $v + 39, Str => $s)) === False) };

# ---- arithmetic in place ----
law 'succ and pred of an allomorph are the plain number one up and one down', @allos.grep({ .Numeric.abs < 2 ** 50 }).List, -> $a { my $v = $a.Numeric; same($a.succ, $v + 1) && same($a.pred, $v - 1) };
law '++ and -- on an allomorph: the old value or the new one, and a plain number left', @allos.grep({ .Numeric.abs < 2 ** 50 }).List, -> $a { my $v = $a.Numeric;
    my $p = $a; my $r1 = $p++; my $q = $a; my $r2 = ++$q; my $m = $a; my $r3 = $m--; my $n = $a; my $r4 = --$n;
    ('x++' => alike($r1, $a), 'after x++' => same($p, $v + 1), '++x' => same($r2, $v + 1), 'after ++x' => same($q, $v + 1),
     'x--' => alike($r3, $a), 'after x--' => same($m, $v - 1), '--x' => same($r4, $v - 1), 'after --x' => same($n, $v - 1)) };

# ---- the type objects ----
my @zeros = (Int, 0), (Num, 0e0), (Rat, 0.0), (FatRat, FatRat.new(0, 1)), (Complex, 0+0i), (IntStr, 0), (NumStr, 0e0), (RatStr, 0.0), (ComplexStr, 0+0i);
sub warned(&code) { my $said = ''; my $v; { $v = code(); CONTROL { when CX::Warn { $said ~= .message; .resume } } }; ($v, $said) }
law 'Numeric of a number or allomorph type is a zero of that type, with a warning', @zeros, -> $T, $zero { my ($v, $said) = warned({ $T.Numeric });
    ('value' => $v == 0, 'type' => $v.WHAT === $zero.WHAT, 'warning' => $said.lc.contains('uninitialized') && $said.lc.contains('numeric')) };
law 'Real of a number or allomorph type is a zero of that type, and a Num for the complex ones', @zeros, -> $T, $zero { my ($v, $said) = warned({ $T.Real });
    ('value' => $v == 0, 'type' => $v.WHAT === ($zero ~~ Complex ?? Num !! $zero.WHAT), 'warning' => $said.lc.contains('uninitialized')) };
law 'Real of an allomorph is its plain number; a complex one without an imaginary part is a Num, with one it fails', @allos, -> $a { my $v = $a.Numeric;
    $v !~~ Complex ?? same($a.Real, $v) !! ($v.im == 0 ?? same($a.Real, $v.re) !! throws-a({ $a.Real }, X::Numeric::Real)) };
law 'Real of 42+0i as an allomorph', (-42, 0, 1, 42).list, -> $n { same(ComplexStr.new($n + 0i, "$n+0i").Real, $n.Num) };

# ---- the text ----
law 'comb of an allomorph is the characters of its text', (|@allos, <0000>, <0000e0>, <0001.0>, val('01.0+42i')).List, -> $a { my $s = $a.Str; alike($a.comb.List, (^$s.chars).map({ $s.substr($_, 1) }).List) };
law 'substr-rw of an allomorph changes the text and leaves a plain Str', (|(@allos X 0), |(@allos.grep({ .Str.chars > 1 }) X 1)).map(*.List).List, -> $a, $from { my $s = $a.Str;
    my $x = $a; $x.substr-rw($from, 1) = '3'; str-is($x, $s.substr(0, $from) ~ '3' ~ $s.substr($from + 1)) };

done-laws;
