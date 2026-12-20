# Laws behind roast/S06-traits/as.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @rats  = rats(:n(100));
my @ints  = ints(:n(60));
my @mixed = (|@ints.head(20), |@rats.head(20), 2.5, '42', ' 7 ', '3.9', 1e2).map(*.item).eager.List;

law 'Int() gives the parameter what .Int gives', (4/3, |@mixed), -> $v {
    my sub f(Int() $x)   { $x }
    my sub g(Int(Any) $x) { $x }
    same(f($v), $v.Int) && same(g($v), $v.Int) };
law 'what is of the target type already is passed as it is', [True, False, 5, <42>], -> $v {
    my sub f(Int() $x) { $x }
    same(f($v), $v) };
law 'Str(), Num(), Rat() and Numeric() too', @rats, -> $v {
    my sub s(Str() $x) { $x }
    my sub n(Num() $x) { $x }
    my sub r(Rat() $x) { $x }
    ('Str' => same(s($v), $v.Str), 'Num' => same(n($v), $v.Num), 'Rat' => same(r(~$v.Int), $v.Int.Rat)) };
law 'Int(Rat) takes a Rat and an Int, nothing else', @rats, -> $v {
    my sub f(Int(Rat) $x) { $x }
    ('Rat' => same(f($v), $v.Int), 'Int' => same(f($v.Int), $v.Int), 'Str' => throws-a({ f(~$v) }), 'Num' => throws-a({ f($v.Num) })) };
law 'a coerced argument is not changed itself', @rats, -> $v {
    my $x = $v;
    my sub f(Int() $y) { $y }
    f($x);
    same($x, $v) };
law 'coercion in a return type, a variable and a named parameter', @rats, -> $v {
    my sub f($x --> Int())  { $x }
    my sub g(Int() :$x)     { $x }
    my Int() $y = $v;
    same(f($v), $v.Int) && same(g(x => $v), $v.Int) && same($y, $v.Int) };
law 'a smiley in the target: Int:D() refuses what gives no defined Int', @mixed, -> $v {
    my sub f(Int:D() $x) { $x }
    same(f($v), $v.Int) && throws-a({ f(Int) }) };
law 'what cannot become a number is refused', words-domain(:n(40)).grep({ !.Numeric.defined }).list, -> $w {
    my sub f(Int() $x) { $x }
    throws-a({ f($w).sink }) };

# A class of one's own, by its method and by COERCE.
my class Metres { has $.v; method Int { $!v.Int }; method Feet { "feet {$!v}" } }
my class Celsius { has $.t; multi method COERCE(Real $t) { self.new(:$t) }; multi method COERCE(Str $s) { self.new(t => +$s) } }
law 'an object coerces by the method named as the type', @rats, -> $v {
    my sub f(Int() $x) { $x }
    same(f(Metres.new(:$v)), $v.Int) };
law 'COERCE makes an object of the argument', @rats, -> $v {
    my sub f(Celsius() $c) { $c }
    my $c = Celsius.new(t => $v);
    ('Real' => f($v) ~~ Celsius && f($v).t === $v, 'Str' => f(~$v.Int).t == $v.Int, 'its own kind' => f($c) === $c) };
law 'a where clause sees the coerced value', small-rats(:n(80)), -> $v {
    my sub f(Int() $x where * > 0) { $x }
    $v.Int > 0 ?? same(f($v), $v.Int) !! throws-a({ f($v) }) };
law 'multi dispatch between coercing candidates', @mixed, -> $v {
    my multi f(Int $x)     { 'Int' }
    my multi f(Str() $x)   { "Str $x" }
    same-str(f($v), $v ~~ Int ?? 'Int' !! "Str $v") };

done-laws;
