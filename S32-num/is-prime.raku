# Laws behind roast/S32-num/is-prime.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The definition, by trial division.
sub trial(Int $n) { $n > 1 && !(2 .. $n.sqrt.floor).first({ $n %% $_ }).defined }

law 'is-prime agrees with trial division',        (-100 .. 4000).list, -> $n { $n.is-prime === trial($n) && is-prime($n) === trial($n) };
law 'is-prime returns a Bool',                    ints, -> $n { $n.is-prime ~~ Bool };
law 'n.is-prime is is-prime(n)',                  ints, -> $n { $n.is-prime === is-prime($n) };
law 'nothing below 2 is prime',                   ints.grep(* < 2).list, -> $n { !$n.is-prime };
law 'a product of two integers above 1 is not prime',
    pairs-of(naturals.map(* + 2), naturals.map(* + 2)), -> $a, $b { !($a * $b).is-prime };
law 'a prime above 3 is 1 or 5 mod 6',            naturals(:n(600)), -> $n { !$n.is-prime || $n < 4 || $n % 6 == 1 || $n % 6 == 5 };
law 'a prime p passes the Fermat test: 2 ** (p-1) is 1 mod p',
    naturals(:n(600)).map(* * 2 + 3).list, -> $n { !$n.is-prime || expmod(2, $n - 1, $n) == 1 };
law 'there are 1229 primes below 10000',          [10000], -> $n { (^$n).grep(*.is-prime).elems == 1229 };

# Mersenne numbers: 2**p - 1 for prime p up to 127 is prime exactly for these p.
my @mersenne = 2, 3, 5, 7, 13, 17, 19, 31, 61, 89, 107, 127;
law '2**p - 1 is prime exactly for the Mersenne exponents', (2 .. 127).grep(&trial).list, -> $p {
    (2 ** $p - 1).is-prime === ($p == any(@mersenne)).so };

# Carmichael numbers fool the Fermat test; is-prime must not be fooled.
law 'Carmichael numbers are not prime', (561, 1105, 1729, 2465, 2821, 6601, 8911, 41041, 825265, 321197185,
    5394826801, 232250619601, 9746347772161, 1436697831295441, 60977817398996785), -> $n { !$n.is-prime };

table 'is-prime-coercion', ('2.0', '4.0', 3e0, 4e0, 5.0, 2.5, 2.5e0, -7, -7e0, <3+0i>, <5.3+0i>, 2 ** 61 - 1 + 0e0, Inf, NaN, '7', 'x'),
    -> $x { $x.is-prime };

done-laws;
