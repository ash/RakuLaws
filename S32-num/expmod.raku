# Laws behind roast/S32-num/expmod.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @b = ints(:n(80));
my @m = positives(:n(80));
my @small-e = (0 .. 150).list;

law 'expmod(b, e, m) == b ** e % m',        triples-of(@b, @small-e, @m), -> $b, $e, $m { expmod($b, $e, $m) == $b ** $e % $m };
law '0 <= expmod(b, e, m) < m',             triples-of(@b, naturals, @m), -> $b, $e, $m { 0 <= expmod($b, $e, $m) < $m };
law 'b.expmod(e, m) is expmod(b, e, m)',    triples-of(@b, naturals, @m), -> $b, $e, $m { $b.expmod($e, $m) === expmod($b, $e, $m) };
law 'expmod returns an Int',                triples-of(@b, naturals, @m), -> $b, $e, $m { expmod($b, $e, $m) ~~ Int };
law 'expmod(b, e, m) == expmod(b % m, e, m)', triples-of(@b, naturals, @m), -> $b, $e, $m { expmod($b, $e, $m) == expmod($b % $m, $e, $m) };
law 'expmod(b, e+f, m) == expmod(b, e, m) * expmod(b, f, m) % m',
    triples-of(@b, pairs-of(naturals, naturals), @m), -> $b, ($e, $f), $m {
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

done-laws;
