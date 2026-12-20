# Laws behind roast/S32-num/expmod.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @b = ints(:n(80));
my @m = positives(:n(80));
my @small-e = (0 .. 150).list;

law 'expmod(b, e, m) == b ** e % m',        triples-of(@b, @small-e, @m), -> $b, $e, $m { expmod($b, $e, $m) == $b ** $e % $m };
law '0 <= expmod(b, e, m) < m',             (|((5, 0, 1),), |triples-of(@b, naturals, @m)).List, -> $b, $e, $m { 0 <= expmod($b, $e, $m) < $m };
law 'b.expmod(e, m) is expmod(b, e, m)',    triples-of(@b, naturals, @m), -> $b, $e, $m { $b.expmod($e, $m) === expmod($b, $e, $m) };
law 'expmod returns an Int',                triples-of(@b, naturals, @m), -> $b, $e, $m { expmod($b, $e, $m) ~~ Int };
law 'expmod(b, e, m) == expmod(b % m, e, m)', triples-of(@b, naturals, @m), -> $b, $e, $m { expmod($b, $e, $m) == expmod($b % $m, $e, $m) };
law 'expmod(b, e+f, m) == expmod(b, e, m) * expmod(b, f, m) % m',
    (|((1, (0, 0), 1),), |triples-of(@b, pairs-of(naturals, naturals), @m)).List, -> $b, ($e, $f), $m {
        expmod($b, $e + $f, $m) == expmod($b, $e, $m) * expmod($b, $f, $m) % $m };
law 'expmod(b, 0, m) == 1 % m',             pairs-of(@b, @m), -> $b, $m { expmod($b, 0, $m) == 1 % $m };
law 'expmod(b, 1, m) == b % m',             pairs-of(@b, @m), -> $b, $m { expmod($b, 1, $m) == $b % $m };

# Fermat's little theorem.
my @primes = 2, 3, 5, 7, 104729, 2147483647, 2305843009213693951, 170141183460469231731687303715884105727;
law 'a ** (p-1) is 1 mod p for prime p not dividing a', pairs-of(positives, @primes), -> $a, $p {
    $a %% $p || expmod($a, $p - 1, $p) == 1 };

table 'expmod-negative-exponent', triples-of((-6 .. 6), (-5 .. -1), (1 .. 12), :n(200)), -> $b, $e, $m { expmod($b, $e, $m) };
table 'expmod-odd-modulus', triples-of((-6 .. 6), (0 .. 6), (-12 .. 0), :n(100)), -> $b, $e, $m { expmod($b, $e, $m) };

# Roast says 42.expmod(-1, 1) is 0, as a TODO for Rakudo, where it throws.
law 'modulo 1 everything is 0, with a negative exponent too', pairs-of((42, 1, 7, -3).list, (-5 .. 5).list), -> $b, $e { expmod($b, $e, 1) === 0 };

# Square and multiply by hand, for exponents too large to raise first.
sub by-hand($b, $e is copy, $m) { my $r = 1 % $m; my $x = $b % $m; while $e { $r = $r * $x % $m if $e % 2; $x = $x * $x % $m; $e = $e div 2 }; $r }
my @roast = (|(2 .. 30).map({ |((7, $_, 10), (9, $_, 10), (11, $_, 8), (13, $_, 12)) }), (10, 3, 11), (10, 0, 11), (2988348162058574136915891421498819466320163312926952423791023078876139, 2351399303373464486466122544523690094744975233415544072992656881240319, 10 ** 40)).List;
law 'expmod is square and multiply, as sub and method', (|@roast, |triples-of(@b, naturals, (|@m.grep(* > 1), 2, 10))).List, -> $b, $e, $m { my $want = by-hand($b, $e, $m); same(expmod($b, $e, $m), $want) && same($b.expmod($e, $m), $want) };

done-laws;
