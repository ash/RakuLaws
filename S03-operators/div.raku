# Laws behind roast/S03-operators/div.t and is-divisible-by.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Whether the code fails with an exception of the given type, thrown or returned as a Failure.
sub fails-with($type, &code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; $e ~~ $type }
my @i  = ints;
my @nz = @i.grep(* != 0).list;
my @q  = small-rats;
my @qz = @q.grep(* != 0).list;

law 'a == (a div b) * b + a mod b',       pairs-of(@i, @nz), -> $a, $b { equal(($a div $b) * $b + $a mod $b, $a) };
law 'a mod b lies between 0 and b',       pairs-of(@i, @nz), -> $a, $b { my $m = $a mod $b; $b > 0 ?? 0 <= $m < $b !! $b < $m <= 0 };
law 'a div b is the floor of a / b',      pairs-of(@i, @nz), -> $a, $b { equal($a div $b, FatRat.new($a, $b).floor) };
law 'div and mod give Ints',              pairs-of(@i, @nz), -> $a, $b { ($a div $b) ~~ Int && ($a mod $b) ~~ Int && ($a % $b) ~~ Int };
law '% on Ints is mod',                   pairs-of(@i, @nz), -> $a, $b { same($a % $b, $a mod $b) };
law 'a % b has the sign of b, or is zero', pairs-of(@i, @nz), -> $a, $b { my $m = $a % $b; $m == 0 || $m.sign == $b.sign };
law '(a + k*b) % b == a % b',             triples-of(@i, @nz, small-ints), -> $a, $b, $k { equal(($a + $k * $b) % $b, $a % $b) };
law '(a + k*b) div b == a div b + k',     triples-of(@i, @nz, small-ints), -> $a, $b, $k { equal(($a + $k * $b) div $b, $a div $b + $k) };
law 'a div 1 == a and a mod 1 == 0',      @i, -> $a { same($a div 1, $a) && same($a mod 1, 0) && same($a div -1, -$a) };
law 'a div a == 1 and a mod a == 0',      @nz, -> $a { same($a div $a, 1) && same($a mod $a, 0) };
law '-a div b == -(a div b) - (1 unless b divides a)', pairs-of(@i, @nz), -> $a, $b { equal(-$a div $b, -($a div $b) - ($a %% $b ?? 0 !! 1)) };
law '(-a) % (-b) == -(a % b)',            pairs-of(@i, @nz), -> $a, $b { equal((-$a) % (-$b), -($a % $b)) };
law '(a * b) mod b == 0 and (a * b) div b == a', pairs-of(@i, @nz), -> $a, $b { equal(($a * $b) mod $b, 0) && equal(($a * $b) div $b, $a) };
law 'mod distributes: (a + c) % b == (a % b + c % b) % b', triples-of(@i, @nz, @i), -> $a, $b, $c {
    ('+' => equal(($a + $c) % $b, ($a % $b + $c % $b) % $b), '*' => equal(($a * $c) % $b, (($a % $b) * ($c % $b)) % $b)) };

# % on Rats and Nums.
law 'Rat % is a - b * floor(a / b)',      pairs-of(@q, @qz), -> $a, $b { equal($a % $b, $a - $b * ($a / $b).floor) };
law 'Rat % has the sign of b, and is smaller', pairs-of(@q, @qz), -> $a, $b { my $m = $a % $b; ($m == 0 || $m.sign == $b.sign) && $m.abs < $b.abs };
law 'Rat % Int and Int % Rat are Rats',   pairs-of(@q, (1 .. 50).list), -> $a, $b { ($a % $b) ~~ Rat && ($b % ($a || 1.5)) ~~ Rat };
my @dy = (1 .. 200).map({ (1 + rnd(4000)) / 16e0 }).list;         # Nums with exact quotients
law 'Num % on exact binary fractions is the Rat %', pairs-of(@dy, @dy), -> $a, $b {
    ('+ +' => same($a % $b, ($a.Rat % $b.Rat).Num), '- +' => same((-$a) % $b, ((-$a).Rat % $b.Rat).Num), '+ -' => same($a % -$b, ($a.Rat % (-$b).Rat).Num)) };
my @tame = tame-nums;
# $a / $b is rounded, so 3.7e0 % 0.1e0 is a hair below 0: the bounds are kept up to the last digits of $a.
law 'Num % lies between 0 and b',         (|((3.7e0, 0.1e0), (1e0, 0.1e0)), |pairs-of(@tame, @tame)).List, -> $a, $b { my $m = $a % $b; my $hair = 1e-15 * $a; my $times = ($a - $m) / $b;
    $m ~~ Num && -$hair <= $m < $b + $hair && abs($times - $times.round) < 1e-6 };

# Divisibility.
law 'a %% b iff a % b == 0',              pairs-of(@i, @nz), -> $a, $b { same($a %% $b, $a % $b == 0) };
law 'a !%% b is the negation',            pairs-of(@i, @nz), -> $a, $b { same($a !%% $b, !($a %% $b)) };
law 'a * b %% b, and a * b + 1 !%% b',    pairs-of(@i, @nz.grep(*.abs > 1)), -> $a, $b { $a * $b %% $b && ($a * $b + 1) !%% $b };
law 'everything is divisible by 1 and -1, and 0 by everything', @nz, -> $a { $a %% 1 && $a %% -1 && 0 %% $a && $a %% $a && $a %% -$a };
law '%% is transitive',                   triples-of((1 .. 12).list, (1 .. 12).list, (1 .. 12).list), -> $a, $b, $c { my ($x, $y) = $a * $b, $a * $b * $c;
    $y %% $x && $x %% $a && $y %% $a };
law 'a %% 0 fails',                      @i, -> $a { fails-with(X::Numeric::DivideByZero, { $a %% 0 }) };
law 'a % 0 fails',                       @i, -> $a { fails-with(X::Numeric::DivideByZero, { $a % 0 }) };

table 'div mod %', pairs-of((7, -7, 13, -13, 0, 2**64 + 3, -(2**64) - 3, 7.5, -7.5, 7.5e0, -7.5e0, '9'), (2, -2, 5, -5, 2**33, 2.5, -2.5, 2.5e0), :n(80)),
    -> $a, $b { ($a % $b, ($a ~~ Int && $b ~~ Int ?? $a div $b !! 'n/a')).map({ show($_) }).join(' | ') }, :format({ $_ });

done-laws;
