# Laws behind roast/S03-operators/gcd.t and lcm.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i  = ints;
my @nz = @i.grep(* != 0).list;

law 'gcd commutes',                       pairs-of(@i, @i), -> $a, $b { same($a gcd $b, $b gcd $a) };
law 'gcd is associative',                 triples-of(@i, @i, @i), -> $a, $b, $c { same(($a gcd $b) gcd $c, $a gcd ($b gcd $c)) };
law 'a gcd 0 == |a|, a gcd a == |a|, a gcd 1 == 1', @i, -> $a { ('0' => same($a gcd 0, $a.abs), 'a' => same($a gcd $a, $a.abs), '1' => same($a gcd 1, 1)) };
law 'gcd is never negative, and ignores signs', pairs-of(@i, @i), -> $a, $b { my $g = $a gcd $b;
    $g >= 0 && $g == (-$a gcd $b) && $g == ($a gcd -$b) && $g == ($a.abs gcd $b.abs) };
law 'gcd divides both, and nothing larger does', pairs-of(@nz, @nz), -> $a, $b { my $g = $a gcd $b;
    ('divides' => $a %% $g && $b %% $g, 'coprime cofactors' => equal(($a div $g) gcd ($b div $g), 1)) };
law 'gcd(a, b) == gcd(b, a mod b)',       pairs-of(@i, @nz), -> $a, $b { equal($a gcd $b, $b gcd ($a mod $b)) };
law 'gcd(k*a, k*b) == |k| * gcd(a, b)',   triples-of(@i, @i, @i), -> $a, $b, $k { equal(($k * $a) gcd ($k * $b), $k.abs * ($a gcd $b)) };
law 'gcd(a + k*b, b) == gcd(a, b)',       triples-of(@i, @i, small-ints), -> $a, $b, $k { equal(($a + $k * $b) gcd $b, $a gcd $b) };

law 'lcm commutes',                       pairs-of(@i, @nz), -> $a, $b { same($a lcm $b, $b lcm $a) };
law 'lcm is associative',                 triples-of(@nz, @i, @nz), -> $a, $b, $c { same(($a lcm $b) lcm $c, $a lcm ($b lcm $c)) };
law 'a lcm 0 == 0, a lcm 1 == |a|, a lcm a == |a|', @nz, -> $a { ('0' => same($a lcm 0, 0), '1' => same($a lcm 1, $a.abs), 'a' => same($a lcm $a, $a.abs)) };
law 'lcm is a multiple of both, and never negative', pairs-of(@nz, @nz), -> $a, $b { my $l = $a lcm $b; $l > 0 && $l %% $a && $l %% $b };
law '0 lcm 0 == 0',                        [0], -> $a { same($a lcm $a, 0) };
law '(a gcd b) * (a lcm b) == |a * b|',   pairs-of(@nz, @i), -> $a, $b { equal(($a gcd $b) * ($a lcm $b), ($a * $b).abs) };
law 'gcd and lcm absorb each other',      pairs-of(@nz, @nz), -> $a, $b { equal($a gcd ($a lcm $b), $a.abs) && equal($a lcm ($a gcd $b), $a.abs) };
law 'gcd distributes over lcm',           triples-of(@nz, @nz, @nz), -> $a, $b, $c { equal($a gcd ($b lcm $c), ($a gcd $b) lcm ($a gcd $c)) };

law '[gcd] and [lcm] fold a list',        lists-of((-60 .. 60).list, :max(5)).grep(*.elems).list, -> @l {
    my ($g, $m) = @l[0], @l[0]; for @l.skip { $g = $g gcd $_; $m = $m lcm $_ }
    ('gcd' => equal(([gcd] @l), @l == 1 ?? @l[0] !! $g), 'lcm' => equal(([lcm] @l), @l == 1 ?? @l[0] !! $m)) };
law 'gcd and lcm of Rats and Nums with whole values work on the Ints', pairs-of((-50 .. 50).list, (-50 .. 50).list), -> $a, $b {
    ('Rat' => equal($a.Rat gcd $b.Rat, $a gcd $b), 'Num' => equal($a.Num gcd $b.Num, $a gcd $b), 'Str' => equal("$a" gcd "$b", $a gcd $b),
     'lcm' => equal($a.Rat lcm $b.Num, $a lcm $b)) };

done-laws;
