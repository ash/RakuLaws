# Laws behind roast/S03-operators/arith.t, basic-types.t, overflow.t, u2212-minus.t and misc.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Whether the code fails with an exception of the given type, thrown or returned as a Failure.
sub fails-with($type, &code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; $e ~~ $type }
my @i = ints;
my @q = small-rats;
my @x = flat @i, @q;                       # exact numbers: Int and Rat
my @f = finite-nums.grep(*.abs < 1e150).list;

law 'a + b == b + a',                     pairs-of(@x, @x), -> $a, $b { equal($a + $b, $b + $a) };
law 'a * b == b * a',                     pairs-of(@x, @x), -> $a, $b { equal($a * $b, $b * $a) };
law '(a + b) + c == a + (b + c)',         triples-of(@x, @x, @x), -> $a, $b, $c { equal(($a + $b) + $c, $a + ($b + $c)) };
law '(a * b) * c == a * (b * c)',         triples-of(@i, @q, @i), -> $a, $b, $c { equal(($a * $b) * $c, $a * ($b * $c)) };
law 'a * (b + c) == a * b + a * c',       triples-of(@x, @i, @q), -> $a, $b, $c { equal($a * ($b + $c), $a * $b + $a * $c) };
law '(a - b) * c == a * c - b * c',       triples-of(@i, @q, @x), -> $a, $b, $c { equal(($a - $b) * $c, $a * $c - $b * $c) };
law 'zero and one are the identities',    @x, -> $a {
    ('a + 0' => same($a + 0, $a), '0 + a' => same(0 + $a, $a), 'a * 1' => same($a * 1, $a), '1 * a' => same(1 * $a, $a),
     'a - 0' => same($a - 0, $a)) };
law 'a * 0 == 0 and a - a == 0',          @x, -> $a { ('a * 0' => equal($a * 0, 0), 'a - a' => equal($a - $a, 0), '0 - a' => equal(0 - $a, -$a)) };
law 'a - b == a + -b == -(b - a)',        pairs-of(@x, @x), -> $a, $b { ('plus negative' => equal($a - $b, $a + -$b), 'swapped' => equal($a - $b, -($b - $a))) };
law '(a + b) - b == a, however large',    pairs-of(@x, @x), -> $a, $b { equal(($a + $b) - $b, $a) };
law '-(-a) is a, and -a == 0 - a',        @x, -> $a { ('twice' => same(-(-$a), $a), 'from zero' => equal(-$a, 0 - $a), 'times -1' => equal(-$a, $a * -1)) };
law '+a is a',                            @x, -> $a { same(+$a, $a) };
law 'the product of big Ints divides back', pairs-of(@i, @i.grep(* != 0)), -> $a, $b { equal(($a * $b) div $b, $a) && ($a * $b) %% $b };
law 'a sum of Ints has the decimal digits of the sum', pairs-of(@i, @i), -> $a, $b {
    same-str(~($a + $b), ~($a.FatRat + $b.FatRat)) && same((~($a * $b)).Int, $a * $b) };

# Division.
my @small = (-200 .. 200).list;
my @nz    = @small.grep(* != 0).list;
law 'Int / Int is a Rat with a / b * b == a',  pairs-of(@small, @nz), -> $a, $b { ($a / $b) ~~ Rat && equal($a / $b * $b, $a) };
law 'a / b == a * (1 / b)',                    pairs-of(@q, @nz), -> $a, $b { equal($a / $b, $a * (1 / $b)) };
law '(a / b) / c == a / (b * c)',              triples-of(@q, @nz, @nz), -> $a, $b, $c { equal(($a / $b) / $c, $a / ($b * $c)) };
law 'a / b + c / d == (a*d + c*b) / (b*d)',    pairs-of(pairs-of(@small, @nz), pairs-of(@small, @nz)), -> ($a, $b), ($c, $d) {
    equal($a / $b + $c / $d, ($a * $d + $c * $b) / ($b * $d)) };
law 'a / a == 1 and a / 1 == a',               @x.grep(* != 0).grep(*.abs < 2 ** 60).list, -> $a { equal($a / $a, 1) && equal($a / 1, $a) };
law 'a Rat is kept in lowest terms',           pairs-of(@small, @nz), -> $a, $b { my $r = $a / $b;
    ('gcd' => equal($r.numerator gcd $r.denominator, 1), 'positive denominator' => $r.denominator > 0,
     'value' => equal($r.numerator * $b, $a * $r.denominator)) };

# Types of results.
law 'Int op Int is an Int',               pairs-of(@i, @i), -> $a, $b { ($a + $b) ~~ Int && ($a - $b) ~~ Int && ($a * $b) ~~ Int };
law 'Int op Rat is a Rat',                pairs-of(@i.grep(*.abs < 2 ** 40), @q), -> $a, $b { ($a + $b) ~~ Rat && ($a - $b) ~~ Rat && ($a * $b) ~~ Rat };
law 'anything op Num is a Num',           pairs-of(@x.grep(*.abs < 2 ** 60), @f), -> $a, $b {
    ($a + $b) ~~ Num && ($b - $a) ~~ Num && ($a * $b) ~~ Num && ($a / ($b || 1e0)) ~~ Num };

# Nums: no associativity, but the rest holds exactly.
law 'Num + and * commute',                pairs-of(@f, @f), -> $a, $b { equal($a + $b, $b + $a) && equal($a * $b, $b * $a) };
law 'Num identities',                     @f, -> $a { ('+0' => equal($a + 0e0, $a), '*1' => equal($a * 1e0, $a), '-' => equal($a - $a, 0), '/1' => equal($a / 1e0, $a),
    'negate' => equal(-(-$a), $a), 'a - b' => equal($a - 1e0, $a + -1e0)) };
my @w = (^200).map({ (rnd(2 ** 40) - 2 ** 39).Num }).list;       # Nums with whole values: exact
law 'Num arithmetic on whole values is the Int arithmetic', pairs-of(@w, @w), -> $a, $b {
    ('+' => equal($a + $b, $a.Int + $b.Int), '-' => equal($a - $b, $a.Int - $b.Int), '*' => equal(($a / 1048576e0) * 2e0, $a.Int / 524288)) };
law 'NaN spreads through arithmetic',     @f, -> $a { is-nan($a + NaN) && is-nan(NaN * $a) && is-nan(NaN - $a) && is-nan($a / NaN) };
law 'Inf absorbs finite values',          @f, -> $a { $a + Inf == Inf && $a - Inf == -Inf && Inf - $a == Inf };

# The minus sign U+2212 is the hyphen-minus.
law 'U+2212 is minus, infix and prefix',  pairs-of(@x, @x), -> $a, $b { same($a − $b, $a - $b) && same(−$a, -$a) && same($a − −$b, $a + $b) };
law 'the Unicode forms × and ÷',           pairs-of(@q, @nz), -> $a, $b { same($a × $b, $a * $b) && same($a ÷ $b, $a / $b) };

# Division by zero.
law 'div and mod by zero fail',           @i, -> $a {
    ('div' => fails-with(X::Numeric::DivideByZero, { $a div 0 }), 'mod' => fails-with(X::Numeric::DivideByZero, { $a mod 0 })) };
law 'a / 0 is a Rat that throws when used', @small, -> $a { my $r = $a / 0; $r ~~ Rat && $r.denominator == 0 && !defined(try { ~$r }) };
law 'Num / 0 throws',                     @f, -> $a { fails-with(X::Numeric::DivideByZero, { $a / 0e0 }) };

# Strings in arithmetic are their numbers.
law 'numeric strings add and multiply as numbers', pairs-of(@small, @small), -> $a, $b {
    equal("$a" + "$b", $a + $b) && equal("$a" * "$b", $a * $b) && equal("$a" - "$b", $a - $b) };

table 'mixed arithmetic', pairs-of((1, -1, 1.5, 2e0, <1/3>, 10**30, 1e300, Inf, NaN, '7', True), (2, 0.5, -3e0, 10**30, <2/3>, Inf, '2', False), :n(60)),
    -> $a, $b { ($a + $b, $a - $b, $a * $b).map({ show($_) }).join(' | ') }, :format({ $_ });

done-laws;
