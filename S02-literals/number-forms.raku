# Laws behind roast/S02-literals/numeric.t, radix.t, underscores.t, version.t and adverbs.t: number literals in their rarer forms -
# hexadecimal floating point, very long ones, digits of other scripts, radix forms with expressions - and what they do.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
sub all-of(@programs) { EVAL('(' ~ @programs.map({ "($_)" }).join(",\n") ~ ',)').List }

# ---- what a literal is ----
law 'every number literal does Numeric, and Real unless it is complex', (1, 0, -1, 2.5, <1/2>, 1e3, 0e0, Inf, NaN, 0x1F, 1.Num, 1+1i, <1+1i>, <2-3i>, 5i).List, -> $x { ('Numeric' => $x.does(Numeric) && $x ~~ Numeric, 'Real' => $x.does(Real) === ($x !~~ Complex)) };
law 'n.Num is the Num with that value',       (|(-20 .. 20), |ints(:n(40)).grep(*.abs < 2 ** 53)).List, -> $n { my $x = EVAL("($n).Num"); ('type' => $x.WHAT === Num, 'value' => equal($x, $n), 'back' => same($x.Int, $n)) };
law 'zeros after the point, any number of them', (1, 19, 20, 63, 64, 66, 300, 1024).List, -> $k { ('zero' => equal(EVAL('0.' ~ '0' x $k), 0), 'ending in one' => equal(EVAL('0.' ~ '0' x $k ~ '1') * 10 ** ($k + 1), 1) || $k > 18, 'in front' => equal(EVAL('0.' ~ '0' x $k ~ 'e0'), 0)) };
law 'zero with any exponent is zero',         (0, 1, 400, 9999, 999999999999999).List, -> $e { same(EVAL("0e$e"), 0e0) && same(EVAL("0e-$e"), 0e0) };
law 'leading zeros in a string change nothing', (|((123, 2),), |pairs-of(naturals(:n(40)), (1 .. 6).list, :n(60))).List, -> $n, $k { my $z = '0' x $k; same(+"$z$n", $n) && same(+"-$z$n", -$n) && same(+"$z$n.5", $n + 0.5) };
law 'a prefix operator as a method on a literal', (0 .. 40).list, -> $n { my @got = all-of(('.:<->', '.:<~>', '.:«~»', '.:<<~>>', '.:["~"]', ".:<<'~'>>", '.:<+>', '.5.:<->', '.:<?>').map({ $n ~ $_ }).List); my @want = -$n, "$n", "$n", "$n", "$n", "$n", $n, -($n + 0.5), ?$n; alike(@got.List, @want.List) };
law 'a method with a name that starts with an underscore is a method call on the Int', <_foo _123 _e23 _0 _>, -> $m { my $e = exception-of({ EVAL "2.$m" }); $e ~~ ($m ~~ /<:L>/ ?? X::Method::NotFound !! Exception) && (!$e.?method || $e.method eq $m) };
law 'a name may start with an underscore and digits: _10 is not a number', (0, 1, 10, 42, 1000).List, -> $n { throws-a({ EVAL "_$n" }, X::Undeclared::Symbols) && equal(EVAL("sub _$n \{ 7 \}; _$n"), 7) };

# ---- hexadecimal floating point: 0x1.8p+1 ----
# A mantissa of up to 52 bits in hexadecimal, its binary point $f digits from the right, and a power of two.
my @hex = (^150).map({ my $digits = 1 + rnd(12); (rnd-bits(4 * $digits) max 1, rnd($digits + 1), rnd(2) ?? rnd(40) - 20 !! rnd(1200) - 600) }).List;
sub hexfloat($m, $f, $e, :$p = 'p', :$plus = '') { my $s = $m.base(16).lc; $s = '0' x ($f + 1 - $s.chars max 0) ~ $s; '0x' ~ ($f ?? $s.substr(0, * - $f) ~ '.' ~ $s.substr(* - $f) !! $s) ~ $p ~ ($e < 0 ?? '-' ~ $e.abs !! $plus ~ $e) }
sub exactly($m, $f, $e) { my $x = $e - 4 * $f; $x >= 0 ?? ($m * 2 ** $x).Num !! FatRat.new($m, 2 ** -$x).Num }
law '0xH.HpE is the Num H.H times two to the E', @hex.rotor(15, :partial).map(*.List.item).List, -> $row { my @src = $row.map(-> ($m, $f, $e) { |(hexfloat($m, $f, $e), hexfloat($m, $f, $e, :p('P'), :plus('+')), '-' ~ hexfloat($m, $f, $e)) });
    my @want = $row.map(-> ($m, $f, $e) { my $x = exactly($m, $f, $e); |($x, $x, -$x) }); my @got = all-of(@src); my $i = (^@want).first({ !(same(@got[$_], @want[$_])) }); $i.defined ?? Mismatch.new(got => @got[$i], want => @want[$i], how => @src[$i]) !! True };
law 'the same without an integer part, and with underscores', (1 .. 15).list, -> $d { my $h = $d.base(16).lc; my @got = all-of(("0x.{$h}p+1", "0x0.{$h}p+1", "0xd{$h}_ad.b{$h}_efp+0", "0xd{$h}ad.b{$h}efp0", "0x{$h}p+1_0", "0x{$h}p10"));
    same(@got[0], $d / 8e0) && same(@got[1], $d / 8e0) && same(@got[2], @got[3]) && same(@got[4], $d * 1024e0) && same(@got[5], $d * 1024e0) };
my @edges = ('0x1.fffffffffffffp+1023', 1.7976931348623157e308), ('0x1p-1022', 2.2250738585072014e-308), ('0x1p-1074', 5e-324), ('0x1.8p-1074', 1e-323), ('0x1p+9999', Inf), ('0x1p-9999', 0e0), ('-0x0p+0', -0e0), ('0x0p0', 0e0), ('0x1.999999999999ap-4', 0.1e0), ('-0x1p+9999', -Inf);
law 'at the ends: the largest, the smallest, a tie to even, overflow, underflow and minus zero', @edges, -> $src, $want { my $got = EVAL("($src)"); ('type' => $got.WHAT === Num, 'value' => $got === $want || Mismatch.new(:$got, :$want)) };
law 'without the p it is no such number: 0x1.8 is an error and 0x1.abs a method call', (1 .. 15).list, -> $d { my $h = $d.base(16); throws-a({ EVAL "0x$h.8" }) && same(EVAL("0x$h.abs"), $d) && same(EVAL("0x{$h}e1"), $d * 256 + 0xE1) };

# ---- digits of any script ----
my @zeros = 0x660, 0x6F0, 0x7C0, 0x966, 0x9E6, 0xBE6, 0xE50, 0xED0, 0xFF10, 0x1D7CE;
sub in-script($n, $z) { $n.Str.comb.map({ $_ ~~ /\d/ ?? chr($z + $_) !! $_ }).join }
law 'a number in the digits of another script: a literal, a radix, its digits, an adverb', (|((0xE50, 3), (0x7C0, 3), (0x6F0, 3)), |pairs-of(@zeros, (2 .. 36).list, :n(60))).List, -> $z, $n { my $o = in-script($n, $z); my $t = in-script(12, $z);
    ('literal' => same(EVAL($o), $n), 'decimal' => same(EVAL(in-script("$n.25", $z)), $n + 0.25), 'radix' => $n < 3 || same(EVAL(":$o\<12>"), $n + 2), 'digits' => $n < 3 || same(EVAL(":$n\<$t>"), $n + 2), 'adverb' => alike(EVAL("(:{$o}nd)"), (nd => $n))) };
law 'an adverb with a number in front takes no value', (0, 5, 69).List, -> $n { throws-a({ EVAL ":{$n}th(1)" }, X::Comp) && throws-a({ EVAL ":{$n}th<a>" }, X::Comp) };
law 'a character that is a number is a literal with its value', (0xBC, 0xBD, 0xBE, 0x2153, 0x215A, 0x2160, 0x216B, 0x2187, 0x3007, 0x12460, 0x12452, 0x1374).List, -> $c { my $s = chr($c); ('value' => equal(EVAL($s), $c.unival), 'in an expression' => equal(EVAL("$s * 6 + $s"), $c.unival * 7)) };
law 'the mathematical italic e and the constants pi and tau', (1, 2, 3).List, -> $k { ('e' => same(𝑒, e), 'pi' => same(π, pi), 'tau' => same(τ, 2 * pi), 'Euler' => near(-𝑒 ** (−π\i * (2 * $k - 1)), 1+0i), 'infinity' => same(∞, Inf)) };
law 'Str with :superscript or :subscript is the same digits in that script', (-1234567890, |ints(:n(60))).List, -> $n { my $sup = $n.Str.trans('-0123456789'.comb => '⁻⁰¹²³⁴⁵⁶⁷⁸⁹'.comb); my $sub = $n.Str.trans('-0123456789'.comb => '₋₀₁₂₃₄₅₆₇₈₉'.comb); str-is($n.Str(:superscript), $sup) && str-is($n.Str(:subscript), $sub) && str-is($n.Str, ~$n) };

# ---- :N<> and :N[] ----
my @bases = (2, 3, 8, 12, 16, 36);
law 'letters as digits in capitals, small or mixed', (|((255, 16),), |pairs-of(naturals(:n(40)), (12, 16, 20, 36).List, :n(80))).List, -> $n, $b { my $s = $n.base($b); my $mixed = $s.comb.kv.map(-> $i, $c { $i % 2 ?? $c.lc !! $c.uc }).join; my $other = $s.comb.kv.map(-> $i, $c { $i % 2 ?? $c.uc !! $c.lc }).join;
    all-of((":$b\<$mixed>", ":$b\<$other>", ":$b\<{$s.lc}>")).map({ same($_, $n) }).all.so };
law ':N<int.frac*N**e> is the value times N to the e', (^60).map({ (one-of((2, 8, 10, 16)), 1 + rnd(200), 1 + rnd(6), rnd(13)) }).List, -> @t { my ($b, $n, $f, $e) = @t; my $s = $n.base($b).fmt("%{$f + 1}s").subst(' ', '0', :g); my $lit = $s.substr(0, * - $f) ~ '.' ~ $s.substr(* - $f);
    equal(EVAL(":$b\<$lit*$b**$e>"), $n / $b ** $f * $b ** $e) };
law ':N«» may hold radix forms itself', (2, 8, 16).List, -> $b { equal(EVAL(":$b\«1.1*:$b\<10>**:$b\<10>»"), (1 + 1 / $b) * $b ** $b) };
law ':N[...] takes expressions as digits, and a base of any size', (|(2, 10, 60, 1000), 2 ** 32, 2 ** 64, 2 ** 64 + 1, 10 ** 30).List, -> $b { my $a = '1'; my $x = 1; my @got = EVAL(":{$b}[1, 1], :{$b}[1, +\$a, \$x], :{$b}[1, +\$a, '.', \$x, 0], :{$b}[++\$x - 1, 0]");
    equal(@got[0], $b + 1) && equal(@got[1], $b * $b + $b + 1) && equal(@got[2], $b + 1 + 1 / $b) && equal(@got[3], $b) };
law ':N(x) refuses anything but a string, whatever the type', pairs-of((2, 10, 12, 16).List, ('42', '42.2', '6.02e23', '[1, 2, 3]', '1i', '1/2').List, :n(40)), -> $b, $x { throws-a({ EVAL ":{$b}($x)" }, X::Numeric::Confused) };

# ---- versions ----
law 'a Version of nothing, of a star, and of a string', ((('""'), '', 'v'), ('*', '*', 'v*'), ('"1.2"', '1.2', 'v1.2'), ('"1.*"', '1.*', 'v1.*'), ('"0"', '0', 'v0')).List, -> $arg, $str, $gist { my $v = EVAL("Version.new($arg)"); ('Str' => str-is($v.Str, $str), 'gist' => str-is($v.gist, $gist), 'type' => $v.WHAT === Version) };
# Roast writes 42 with a Thai 4 and an NKo 2.
law 'the digits of one number may come from different scripts: a literal and an adverb', (|((42, (0xE50, 0x7C0)), (42, (0x7C0, 0xE50))), |(^60).map({ (10 + rnd(9990), (one-of(@zeros), one-of(@zeros), one-of(@zeros))) }).eager).List, -> $n, @from {
    my $o = $n.comb.kv.map(-> $i, $d { chr(@from[$i % @from] + $d) }).join; ('literal' => same(EVAL($o), $n), 'adverb' => alike(EVAL("(:{$o}nd)"), (nd => $n)), 'string' => same($o.Int, $n)) };

done-laws;
