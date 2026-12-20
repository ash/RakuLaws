# Laws behind roast/S32-num/real-bridge.t: a class that does Real by saying only how to become a Num.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A number of hundredths, so that every expected answer is worked out with Ints.
class Fixed2 does Real { has Int $.k; method Bridge { $!k.Bridge / 100.Bridge } }
sub fixed($k) { Fixed2.new(:$k) }
my @k = (0, 100, 101, 199, 300, 1000, -314, -100, -300, 1, |(^40).map({ rnd(4001) - 2000 })).List;
my @nz = @k.grep(* != 0).List;
# The same number in other types: what a Fixed2 may meet on the other side of an operator.
sub others($k) { (fixed($k), $k / 100, ($k / 100).Num, ($k / 100).FatRat, |($k %% 100 ?? $k div 100 !! Empty)) }
my @meet = (|pairs-of(@k, @k, :n(60)), |@k.map({ ($_, $_) }), (101, 110), (-314, -300), (100, 0), (0, -100), (100, -100), (101, 100), (100, 101), (101, 200), (-314, -100), (-100, 101)).map(-> ($j, $k) { |others($k).map({ ($j, $k, $_) }) }).List;

law 'it is compared by its value, with any Real, on either side', (|@meet, (101, 100.1, 1.001), (101, 100.1, 1.001e0)).List, -> $j, $k, $y { my $x = fixed($j); my $o = $j <=> $k; my $back = $k <=> $j;
    ('<=>' => ($x <=> $y) === $o && ($y <=> $x) === $back, 'cmp' => ($x cmp $y) === $o && ($y cmp $x) === $back, '<' => ($x < $y) === ($j < $k) && ($y < $x) === ($k < $j), '<=' => ($x <= $y) === ($j <= $k) && ($y <= $x) === ($k <= $j),
     '>' => ($x > $y) === ($j > $k) && ($y > $x) === ($k > $j), '>=' => ($x >= $y) === ($j >= $k) && ($y >= $x) === ($k >= $j), '==' => ($x == $y) === ($j == $k) && ($y == $x) === ($j == $k), '!=' => ($x != $y) === ($j != $k) && ($y != $x) === ($j != $k),
     'before' => ($x before $y) === ($j < $k) && ($y before $x) === ($k < $j), 'after' => ($x after $y) === ($j > $k) && ($y after $x) === ($k > $j)) };
law 'it equals a Complex with its value and nothing else', pairs-of(@k, @k), -> $j, $k { my $x = fixed($j); my ($same, $z, $own) = ($j / 100).Complex, ($k / 100).Complex, $x.Complex;
    ('Complex' => $own ~~ Complex && near($own, $j / 100 + 0i), '==' => ($x == $same) === True && ($x == $own) === True && ($j / 100 == $own) === True && ($x == $z) === ($j == $k), '!=' => ($x != $same) === False && ($x != $own) === False && ($x != $z) === ($j != $k)) };
law 'it converts as its value, to the type asked for', @k, -> $k { my $x = fixed($k); my $r = $k / 100;
    ('Int' => same($x.Int, $k.sign * ($k.abs div 100)), 'Rat' => $x.Rat ~~ Rat && near($x.Rat, $r), 'Num' => $x.Num ~~ Num && near($x.Num, $r), 'Str' => $x.Str ~~ Str && same-str($x.Str, $r.Str), 'Complex' => $x.Complex ~~ Complex && near($x.Complex, $r + 0i),
     'Bool' => $x.Bool === ($k != 0) && ?$x === ($k != 0), 'class' => $x ~~ Fixed2 && $x ~~ Real) };
law 'succ and pred are one more and one less, abs and negation stay Real', @k, -> $k { my $x = fixed($k); my $r = $k / 100; ('succ' => near($x.succ, $r + 1), 'pred' => near($x.pred, $r - 1), 'abs' => $x.abs ~~ Real && near($x.abs, $r.abs), 'negate' => near(-$x, -$r), 'sign' => equal($x.sign, $k.sign)) };
law 'it adds, subtracts, multiplies and divides as its value, with any Real, on either side', @meet, -> $j, $k, $y { my $x = fixed($j); my ($a, $b) = $j / 100, $k / 100;
    ('+' => near($x + $y, $a + $b) && near($y + $x, $a + $b), '-' => near($x - $y, $a - $b) && near($y - $x, $b - $a), '*' => near($x * $y, $a * $b) && near($y * $x, $a * $b), '/' => ($k == 0 || near($x / $y, $a / $b)) && ($j == 0 || near($y / $x, $b / $a))) };
law '% gives the remainder of the value, up to a rounded turn', @meet.grep({ .[1] != 0 }).List, -> $j, $k, $y { my $r = fixed($j) % $y; my $want = ($j mod $k) / 100; near($r, $want, :tol(1e-9)) || near(($r - $want).abs, $k.abs / 100, :tol(1e-9)) };
law 'the functions of one number take it as they take its Num, as sub and method', @nz.map(*.abs).List, -> $k { my $x = fixed($k); my $n = $k / 100e0;
    ('log' => near($x.log, $n.log) && near(log($x), $n.log), 'cis' => near($x.cis, $n.cis) && near(cis($x), $n.cis), 'exp' => near($x.exp, $n.exp) && near(exp($x), $n.exp) && near(fixed(-$k).exp, (-$n).exp), 'sqrt' => near($x.sqrt, $n.sqrt),
     'rounders' => $x.floor == $k div 100 == floor($x) && $x.ceiling == -(-$k div 100) && $x.round == ($k + 50) div 100 && $x.truncate == $k div 100 == truncate($x) && ceiling($x) == -(-$k div 100) && round($x) == ($k + 50) div 100 && truncate(fixed(-$k)) == -($k div 100) == fixed(-$k).truncate, 'rand' => so((^5).map({ 0 <= $x.rand < $n }).all)) };
law 'the functions of two numbers take it in either place', pairs-of(@nz.map(*.abs).List, @nz.grep({ .abs < 500 }).List), -> $j, $k { my ($x, $y) = fixed($j), fixed($k); my ($a, $b) = $j / 100e0, $k / 100e0;
    ('log' => $k < 0 || $k == 100 || near($x.log($y), $a.log / $b.log) && near(log($x, $y), $a.log / $b.log), 'log to a Complex' => near($x.log($y * 1i), $a.log / log($b * 1i)) && ($k < 0 || $k == 100 || near(($x * 1i).log($y), log($a * 1i) / log($b))),
     'unpolar' => near($x.unpolar($y), $a.unpolar($b)) && near(unpolar($x, $y), $a.unpolar($b)), '**' => near($x ** $y / exp($b * $a.log), 1, :tol(1e-7)) && near($x ** $b, $a ** $y, :tol(1e-7)), 'negative ** 1' => near(fixed(-$j) ** fixed(100), -$a),
     'exp with a base' => near(2.exp($y), $b * $b, :tol(1e-8)) && near($y.exp(10.Rat), exp($b * 10.log), :tol(1e-8)), 'exp to a Complex' => ($x.exp(10i) / exp($a * log(10i)) - 1).abs < 1e-8 && near((2i).exp($x), exp(2i * $a.log), :tol(1e-8))) };
law 'round to a scale is the multiple of it nearest to the value', pairs-of(@k, ((1/100, 1), (1/10, 10), (1/4, 25), (1, 100), (5, 500)).list), -> $k, $scale { my ($s, $h) = $scale; my $want = (2 * $k + $h) div (2 * $h) * $h / 100; $k * 2 %% $h && !($k %% $h) || near(fixed($k).round($s), $want) && near(round(fixed($k), $s), $want) };
law 'its roots are the roots of its value', pairs-of((|@nz, -314), (1 .. 5).list), -> $k, $n { my @r = fixed($k).roots($n); my $z = ($k / 100).Complex; my $first = exp(log($z) / $n); equal(+@r, $n) && so((^$n).map(-> $t { my $want = $first * exp(2i * pi * $t / $n); @r.grep({ ($_ - $want).abs < 1e-6 }) == 1 }).all) };
class OnlyNum does Real { has $.v; method Num { $!v.Num } }
law 'the Bridge of every Real is its Num',        (42, 0, -3, 7, 1000).list, -> $n { my @all = $n, $n.Rat, $n.Num, $n.FatRat, Duration.new($n), OnlyNum.new(v => $n); ('each' => so(@all.map({ same(.Bridge, $n.Num) }).all), 'Instant' => same(Instant.from-posix(32).Bridge, 42e0)) };

done-laws;
