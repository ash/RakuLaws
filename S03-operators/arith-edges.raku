# Laws behind roast/S03-operators/arith.t, div.t, u2212-minus.t, overflow.t, gcd.t, lcm.t, spaceship.t and bit.t:
# what the arithmetic operators do at the edges (Inf, NaN, a zero denominator), across the numeric types,
# with numbers given as text, and with the other minus, U+2212.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @i  = ints(:n(60));
my @q  = small-rats(:n(80));
my @nz = @q.grep(* != 0).List;
my @s  = (-40 .. 40).List;

# U+2212. One small program for every pair of kinds of number, native ones too.
my @kinds = <Int int Rat Num num Complex>;
my %rank  = Int => 0, int => 0, Rat => 1, Num => 2, num => 2, Complex => 3;
my %make  = Int => 'my $N = $V;', int => 'my int $N = $V;', Rat => 'my $N = $V.Rat;', Num => 'my $N = $V.Num;', num => 'my num $N = $V.Num;', Complex => 'my $N = Complex.new($V, 2 * $V);';
sub making($kind, $name, $value) { %make{$kind}.subst('$N', '$' ~ $name, :g).subst('$V', '$' ~ $value, :g) }
my %minus := EVAL '%(' ~ (@kinds X @kinds).map(-> ($k, $l) { "'$k-$l' => -> \$a, \$b \{ {making($k, 'x', 'a')} {making($l, 'y', 'b')} (\$x − \$y, \$x - \$y) \}," }).join("\n") ~ ')';
my %negate := EVAL '%(' ~ @kinds.map(-> $k { "'$k' => -> \$a \{ {making($k, 'x', 'a')} (−\$x, -\$x) \}," }).join("\n") ~ ')';
sub of-rank($v, $im, $rank) { $rank == 0 ?? $v !! $rank == 1 ?? $v.Rat !! $rank == 2 ?? $v.Num !! Complex.new($v, $im) }
# -23 - 0i is -23-0i: whether an imaginary part of nought has a minus is left open.
sub no-sign($v) { $v ~~ Complex ?? Complex.new($v.re, $v.im + 0e0) !! $v }
my @kind-cases = (('Int', 'Complex', -23, 0), |(@kinds X @kinds).map(-> ($k, $l) { ($k, $l, 42, 40) }), |(^120).map({ (one-of(@kinds), one-of(@kinds), one-of(@s), one-of(@s)) })).List;
law 'minus, in either spelling, gives the wider of the two types', @kind-cases, -> ($k, $l, $a, $b) { my ($u, $m) = %minus{"$k-$l"}($a, $b); my $rank = max(%rank{$k}, %rank{$l});
    my $want = of-rank($a - $b, ($k eq 'Complex' ?? 2 * $a !! 0) - ($l eq 'Complex' ?? 2 * $b !! 0), $rank); ('U+2212' => alike(no-sign($u), no-sign($want)), 'ASCII' => alike(no-sign($m), no-sign($want))) };
law 'negation, in either spelling, keeps the type', (@kinds X (42, 1, -7, 13)).List, -> $k, $a { my ($u, $m) = %negate{$k}($a); my $want = of-rank(0 - $a, 0 - 2 * $a, %rank{$k}); ('U+2212' => alike($u, $want), 'ASCII' => alike($m, $want)) };
law 'U+2212 as a function: nothing is zero, one argument is itself', flat(@i.head(40), @q.head(40)), -> $a { same(infix:<−>(), 0) && same(infix:<−>($a), $a) };
law 'a range minus a number moves both ends and keeps what is left out', (|((42, 2, True), (42, 2e0, True), (42, 2.0, True)), |triples-of((1 .. 60).List, (0, 1, 2, 2.0, 2e0, 2.5, -7, -0.5).List, (False, True).List, :n(150))).List, -> $n, $by, $out { my $r = Range.new(0, $n, :excludes-max($out)) − $by;
    ('min' => alike($r.min, 0 - $by), 'max' => alike($r.max, $n - $by), 'ends' => $r.excludes-max === $out && $r.excludes-min === False, 'ASCII' => alike(Range.new(0, $n, :excludes-max($out)) - $by, $r)) };
law 'the difference of two moments is a Duration, of two days an Int', pairs-of((0, 1, 86400, 1234567890, 1483228800, 1700000000.25).List, (0, 1, 40, 365, 2.5, 31536001, -12).List, :n(60)), -> $t, $n { my $i = Instant.from-posix($t); my $j = $i + $n; my $d = Duration.new($t); my $day = Date.new(2015, 1, 1) + $n.Int;
    ('Instant − Instant' => alike($j − $i, Duration.new($n)), 'Instant − Real' => alike($j − $n, $i), 'Duration − Duration' => alike(Duration.new($t + $n) − $d, Duration.new($n)), 'Duration − Real' => alike(Duration.new($t + $n) − $n, $d),
     '−Duration' => equal((−$d).Rat, 0 - $t.Rat) && alike(−$d, -$d), 'Date − Date' => same($day − Date.new(2015, 1, 1), $n.Int), 'Date − Int' => alike($day − $n.Int, Date.new(2015, 1, 1))) };
law 'a year of seconds, with the leap second where there was one', ((2015 => 31536001), (2014 => 31536000), (2016 => 31622401), (2012 => 31622401), (2013 => 31536000)).List, -> $p { my ($i, $j) = (0, 1).map({ Date.new(year => $p.key + $_).DateTime.Instant });
    ('difference' => alike($j − $i, Duration.new($p.value)), 'back' => alike($j − $p.value, $i)) };

# Inf and NaN.
my @others = 100, 1, -3, 2.5, -0.5, 1e0, -1e100, Inf, -Inf, NaN;
my %plain = '+' => { $^a + $^b }, '-' => { $^a - $^b }, '−' => { $^a − $^b }, '*' => { $^a * $^b }, '/' => { $^a / $^b }, '%' => { $^a % $^b };
law 'NaN on either side of an arithmetic operator gives NaN', (%plain.keys.sort X @others).List, -> $op, $x { is-nan(%plain{$op}(NaN, $x)) && is-nan(%plain{$op}($x, NaN)) };
law 'NaN to a power and as a power, and minus NaN, are NaN', @others.grep({ $_ !== 1 }).List, -> $x { is-nan(NaN ** $x) && is-nan($x ** NaN) && is-nan(-NaN) && is-nan(NaN ** 1) };
law 'x ** Inf goes by the size of x', (100 => Inf, 1.1 => Inf, 2 => Inf, 7.5e0 => Inf, Inf => Inf, 0 => 0, 0.9 => 0, 0.5 => 0, 0.25e0 => 0, 1 => 1, 1.0 => 1, 1e0 => 1).List, -> $p { equal($p.key ** Inf, $p.value) };
law 'Inf ** n is Inf for a power above zero and 1 for zero', (0, 0.0, 0e0, 0.5, 1, 2, 100, 2.5e0, Inf).List, -> $n { equal(Inf ** $n, $n == 0 ?? 1 !! Inf) && equal($n ** 0, 1) };
law 'Inf times, divided by, plus and minus a finite number', @nz, -> $x { my $signed = $x > 0 ?? Inf !! -Inf;
    ('Inf / x' => same(Inf / $x, $signed), '-Inf / x' => same(-Inf / $x, -$signed), 'Inf * x' => same(Inf * $x, $signed), 'Inf + x' => same(Inf + $x, Inf), 'Inf - x' => same(Inf - $x, Inf), 'x / Inf' => equal($x / Inf, 0), 'Int' => same(Inf / ($x > 0 ?? 100 !! -100), $signed)) };
law 'Inf against Inf: what has no answer is NaN', [1], -> $ { is-nan(Inf - Inf) && is-nan(Inf / Inf) && is-nan(Inf * 0) && is-nan(Inf * Inf / Inf) && Inf * Inf === Inf && Inf + Inf === Inf && (-Inf).abs === Inf && !(Inf == -Inf) };

# A zero under the line.
my @tops = 10, 3, 1, -8, 1/1, 5/2, -1/3, 3.5;
law 'divided by a zero of type Int or Rat: a Rat with denominator zero', pairs-of(@tops, (0, 0.0, 0/1, 0/7).List), -> $x, $zero { my $r = $x / $zero; ('type' => $r.WHAT === Rat, 'numerator' => equal($r.numerator, $x.sign), 'denominator' => equal($r.denominator, 0)) };
law 'divided by zero with a Num on either side, and div, % and mod: a Failure that waits', pairs-of(@tops, (0, 0.0, 0/1).List), -> $x, $zero { my sub soft(&c) { my $r = c(); my $f = $r ~~ Failure; $r.so if $f; $f && $r.exception ~~ X::Numeric::DivideByZero }
    ('x / 0e0' => soft({ $x / $zero.Num }), 'Num / zero' => soft({ $x.Num / $zero }), 'Num / 0e0' => soft({ $x.Num / $zero.Num }), 'div' => soft({ $x.Int div 0 }), '%' => soft({ $x.Int % 0 })) && throws-a({ $x.Int mod 0 }, X::Numeric::DivideByZero) };
law 'a Rat with denominator zero cannot be written out', @tops, -> $x { my $r = $x / 0; throws-a({ $r.gist }, X::Numeric::DivideByZero) && throws-a({ $r.Str }, X::Numeric::DivideByZero) };
my @at-ends = |(Rat, FatRat).map(-> $T { |(1 .. 4).map(-> $n { |(($T.new(-$n, 0), -Inf), ($T.new($n, 0), Inf)) }) }), |(|@q.head(40), |@s.head(10), Inf, -Inf, 1e300).map(-> $x { ($x, $x) });
law 'a Rat with denominator zero has its place at the end of the line', pairs-of(@at-ends, @at-ends, :n(500)), -> $p, $q { my ($a, $x) = $p.list; my ($b, $y) = $q.list;
    ('<' => ($a < $b) === ($x < $y), '<=' => ($a <= $b) === ($x <= $y), '>' => ($a > $b) === ($x > $y), '>=' => ($a >= $b) === ($x >= $y), '<=>' => same($a <=> $b, $x < $y ?? Less !! $x > $y ?? More !! Same)) };
law 'minus one over zero and one over zero, both ways round', [1], -> $ { <-1/0> < <1/0> && <-1/0> <= <1/0> && <1/0> > <-1/0> && <1/0> >= <-1/0> && !(<1/0> < <-1/0>) && (<-1/0> <=> <1/0>) === Less && (<1/0> <=> <-1/0>) === More };

# Rat arithmetic.
law 'a Rat divided is the exact Rat, and multiplies back', (|((2.5, 2), (3.5, -2), (-4.5, 2), (-5.5, -2)), |pairs-of(@q, flat(@nz, (2, -2, 3, 7)))).List, -> $a, $b { my $r = $a / $b; ('type' => $r.WHAT === Rat, 'back' => equal($r * $b, $a), 'crossed' => equal($r.numerator * $a.denominator * $b.Rat.numerator, $r.denominator * $a.numerator * $b.Rat.denominator)) };
law '/ and % with a Rat on either side give a Rat', (|((4.8, 1.1), (1, 4.8)), |pairs-of(flat(@q, @s), @nz)).List, -> $a, $b { ('/' => ($a / $b).WHAT === Rat, '%' => ($a % $b).WHAT === Rat, 'Rat / Int' => ($b / 1).WHAT === Rat, 'Rat % Int' => ($b % 1).WHAT === Rat, 'what is left' => equal($a - ($a / $b).floor * $b, $a % $b)) };
law '/ and div and % group from the left', triples-of(@s, (1 .. 20).List, (1 .. 20).List), -> $a, $b, $c { my $d = $b + 1; ('a / b / c' => equal($a / $b / $c, $a / ($b * $c)), 'a/b / c/d' => equal($a/$b / $c/$d, $a / ($b * $c * $d)), 'div' => equal($a div $b div $c, (($a / $b).floor / $c).floor), '%' => equal($a % $b % $c, ($a - ($a / $b).floor * $b) - (($a - ($a / $b).floor * $b) / $c).floor * $c)) };
law 'a Rat with a large denominator keeps its size', (3 .. 60).List, -> $n { my $tiny = 1 / 10 ** $n; ('< 1/1000' => ($tiny < 1 / 1000) === ($n > 3), '> 0' => $tiny > 0, 'order' => 1 / 10 ** ($n + 1) < $tiny, 'negative' => -$tiny < 0) };
law 'a power that is not whole, by way of exp and log', pairs-of((2, 2.2, 0.5, 3, 10, 7.25, 1.5e0).List, (2.2, 0.5, -1.5, 0.1, 3.75, 2.2e0).List), -> $a, $b { near($a ** $b, exp($b * log($a))) };
my @z = complexes(:n(80)).grep(*.abs < 100).List;
law 'a Complex to a whole power is the repeated product', pairs-of((|@z, i, 0.7071067811865476 - 0.7071067811865475i).List, (1 .. 5).List), -> $z, $n { my $w = 1 + 0i; $w = $w * $z for ^$n; near($z ** $n, $w, :tol(1e-8)) };
law 'z ** 0.5 is the root on the right-hand side', (|@z, -1+0i, i, -4+0i).List, -> $z { my $r = $z ** 0.5; near($r * $r, $z) && $r.re > -1e-9 && ($z.im < 0 || $r.im > -1e-9) };
law 'i squared, the eighth root of one, and the root of -1', [1], -> $ { near(i ** 2, -1) && near((0.7071067811865476 - 0.7071067811865475i) ** 4, -1) && near((-1+0i) ** 0.5, i) };
law 'the negative of a type object is zero', (Int, Rat, Num).List, -> $T { my $r; { CONTROL { when CX::Warn { .resume } }; $r = -$T }; equal($r, 0) };
law 'gcd and lcm take the whole part of what is not whole, and give an Int', (|((10, 5),), |pairs-of((0 .. 60).List, (1 .. 60).List)).List, -> $a, $b { my $g = (1 .. 60).reverse.first({ $a %% $_ && $b %% $_ }); my $m = $a * $b div $g; my @by = (0, 0), (0.1, 0.3), (0.1e0, 0.3e0), (0.9, 0);
    ('gcd' => so(@by.map(-> ($x, $y) { (($a + $x) gcd ($b + $y)) === $g }).all) || Mismatch.new(got => @by.map(-> ($x, $y) { ($a + $x) gcd ($b + $y) }), want => $g), 'lcm' => so(@by.map(-> ($x, $y) { (($a + $x) lcm ($b + $y)) === $m }).all) || Mismatch.new(got => @by.map(-> ($x, $y) { ($a + $x) lcm ($b + $y) }), want => $m)) };

# Numbers given as text.
my @pads = ('', ''), (' ', ''), ('', ' '), ("\t", ''), (" \t", ''), ('', "\t\n"), ("\t \n", "\t\n  "), ("\n", "\r");
law 'space around a number in a string is not part of it', (|((1, (' ', ''), 1), (-1, (' ', ''), 3), (1.2, (' ', ''), 0), (-1.2, (' ', ''), 0), (42, (" \t", ''), 0), (42, ('', "\t\n"), 0), (42, ("\t \n", "\t\n  "), 0)), |triples-of(flat(@i.grep(*.abs < 10 ** 20), @q.grep({ .Str.Rat == $_ })), @pads, @s, :n(300))).List, -> $n, $pad, $m { my $t = $pad[0] ~ $n.Str ~ $pad[1];
    ('+' => equal(+$t, $n), 'prefix -' => equal(-$t, 0 - $n), 'm + t' => equal($m + $t, $m + $n), 't * m' => equal($t * $m, $n * $m), '==' => $n == $t && $t == $n, '<' => ($t < $m) === ($n < $m), 'type' => (+$t).WHAT === ($t.contains('.') ?? Rat !! Int)) };
law 'a number comes back from its own text', flat(@i, @q.grep({ .raku.contains('.') }), (2.0, 1.2, -1.2, 3e0, 1e10, -2.5e0), complexes(:n(40))), -> $x { my $t = $x ~~ Complex ?? $x.Str !! $x.raku; ('+' => near(+$t, $x) && (+$t).WHAT === $x.WHAT, '-' => near(-$t, -$x) && (-$t).WHAT === $x.WHAT) };
law 'text that is no number is refused by + and by -', ('foo', '2 foo', 'foo 2', '1 2', '--1', 'x7', '1_', '.', '0x', '1/0x').List, -> $t { my $r = +$t; my $plus = $r ~~ Failure; $r.so if $plus; ('+' => $plus, '-' => throws-a({ -$t }, X::Str::Numeric), 'm + t' => throws-a({ 1 + $t }, X::Str::Numeric)) };

# Digits in a base.
my @digit = flat '0' .. '9', 'A' .. 'Z';
sub written(Int $n, Int $base) { my $m = $n; my $t = ''; repeat { $t = @digit[$m % $base] ~ $t; $m = $m div $base } while $m; $t }
law 'hexadecimal, octal and binary literals have the value of their digits', [(|@i.map(*.abs), 81985529216486895, 0xDEADBEEF).unique.List.item,], -> @n {
    my @got = EVAL '[' ~ @n.map(-> $n { '0x' ~ written($n, 16) ~ ',0x' ~ written($n, 16).lc ~ ',0o' ~ written($n, 8) ~ ',0b' ~ written($n, 2) ~ ',:16<' ~ written($n, 16) ~ '>,:8<' ~ written($n, 8) ~ '>,:36<' ~ written($n, 36) ~ '>' }).join(",\n") ~ ']'; alike(@got.List, @n.map({ |($_ xx 7) }).List) };
law 'digits in any base, in either case, with underscores, as text or through a call', pairs-of(@i.map(*.abs).List, (2 .. 36).List), -> $n, $b { my $t = written($n, $b); my $u = $t.comb(2).join('_');
    my &radix = { $b == 16 ?? :16($_) !! $b == 2 ?? :2($_) !! $b == 8 ?? :8($_) !! .parse-base($b) }; ('call' => same(radix($t), $n), 'text' => same(+":{$b}<$t>", $n), 'lower case' => same(+":{$b}<{$t.lc}>", $n), 'underscores' => same(+":{$b}<$u>", $n)) };
law 'digits after the point in a base', triples-of((0, 1, 5, 255, 48879, 3735928559).List, (2, 3, 8, 16, 36).List, (1, 7, 100, 64206).List), -> $n, $b, $f { my $p = written($f, $b); equal(+":{$b}<{written($n, $b)}.$p>", $n + $f / $b ** $p.chars) && equal(+":{$b}<{written($n, $b).lc.comb(2).join('_')}.{$p.lc}>", $n + $f / $b ** $p.chars) };
law 'a literal in a base with a power after it', [(((2, '1.1', 10, 10), (2, '101', 2, 3), (16, 'FF', 10, 2), (8, '7.4', 8, 4), (3, '2', 10, 0)).List.item)], -> @c { my @got = EVAL '[' ~ @c.map(-> ($b, $t, $r, $e) { ":{$b}<$t> * $r ** $e, :{$b}<$t*$r**$e>" }).join(', ') ~ ']';
    my @want = @c.map(-> ($b, $t, $r, $e) { my ($w, $p) = $t.split('.'); my $v = 0; $v = $v * $b + @digit.first(* eq $_, :k) for ($w ~ ($p // '')).comb; |($v / $b ** ($p // '').chars * $r ** $e xx 2) }); alike((@got »==» @want).List, (True xx @want).List) };
law 'the same from a table', ((:16("FFACD5FE"), 4289517054), (:16("AAA4872D"), 2862909229), (:16<DEAD_BEEF>, 3735928559), (:8<37777777777>, 4294967295), (+":16<DeAdBeEf>", 3735928559), (+":16<dead_beef.face>", 3735928559 + 64206 / 65536), (:2<1.1> * 10 ** 10, 15000000000), (:2<1.1*10**10>, 15000000000)).List, -> $got, $want { equal($got, $want) };
law 'a Rat with denominator zero can be handed on without being written', (-3, -1, 0, 1, 5).List, -> $n { my $r = Rat.new($n, 0); my $p = $r => 'v'; my @l = $r, $r; my %h{Any} = $p; ('key of a pair' => $p.key =:= $r || $p.key === $r, 'value' => $p.value eq 'v', 'array' => @l == 2, 'numerator' => equal($p.key.numerator, $n.sign)) };

done-laws;
