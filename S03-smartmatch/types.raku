# Laws behind roast/S03-smartmatch/any-type.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @values = 0, 1, -7, 2**70, 2.5, <1/3>, 1e0, NaN, Inf, 'a', '', '12', True, False, 3+4i, (1, 2), [1, 2], { a => 1 }, (a => 1), set(1), bag(1), 1 .. 3, { $_ }, &abs, -> $x { $x }, /a/,
             Int, Str, Any, Rat, Order::Less, 'a'.encode, Date.new(2026, 12, 19), Duration.new(1), Version.new('1.2'), \(1), :(Int), FatRat.new(1, 3), 5.Rat, <5>, <5.0>, <a>;
my @classes = Int, Str, Num, Rat, Cool, Any, Bool, Complex, List, Array, Hash, Map, Pair, Set, Bag, Range, Block, Code, Sub, Regex, Duration, Version, Capture, Signature, FatRat, Order,
              IntStr, RatStr, Allomorph, Method, Routine, Seq;
my @roles   = Blob, Real, Numeric, Callable, Positional, Associative, Iterable, Stringy, Dateish, Rational, Enumeration, Setty, Baggy, QuantHash;
my @types   = flat @classes, @roles;

law 'x ~~ T iff x is of the class T or does the role T', (|((/a/, Block),), |pairs-of(@values, @types)).List, -> $x, \T { same($x ~~ T, ?($x.^isa(T) || $x.^does(T))) };
law 'x ~~ T is T.ACCEPTS(x), and x.isa(T) for a class', (|((/a/, Block),), |pairs-of(@values, @classes)).List, -> $x, \T { same($x ~~ T, T.ACCEPTS($x)) && same($x ~~ T, $x.isa(T)) };
law 'every value matches its own type, and each type above it', @values, -> $x { $x ~~ $x.WHAT && so all($x.^mro.grep({ $_ ~~ Any }).map({ $x ~~ $_ })) && $x ~~ Any && $x ~~ Mu };
law 'x !~~ T is the negation',               pairs-of(@values, @types), -> $x, \T { same($x !~~ T, !($x ~~ T)) };
law 'a class matches a type iff it is that type or below it', (|((Order, Enumeration), (Order, Int)), |pairs-of(@classes, @types)).List, -> \T, \U { same(T ~~ U, ?(T.^isa(U) || T.^does(U))) && T ~~ T };
law 'matching goes up the hierarchy: x ~~ T and T ~~ U give x ~~ U', triples-of(@values, @classes, @types), -> $x, \T, \U { !($x ~~ T && T ~~ U) || $x ~~ U };
my @smileys = (Int, { $_ ~~ Int:D }, { $_ ~~ Int:U }), (Str, { $_ ~~ Str:D }, { $_ ~~ Str:U }), (Any, { $_ ~~ Any:D }, { $_ ~~ Any:U }), (Numeric, { $_ ~~ Numeric:D }, { $_ ~~ Numeric:U }),
              (Cool, { $_ ~~ Cool:D }, { $_ ~~ Cool:U }), (List, { $_ ~~ List:D }, { $_ ~~ List:U }), (Callable, { $_ ~~ Callable:D }, { $_ ~~ Callable:U });
law 'T:D takes the defined values of T, T:U the undefined ones', pairs-of(@values, @smileys), -> $x, (\T, &d, &u) { my $in = $x ~~ T; same(d($x), $in && $x.defined) && same(u($x), $in && !$x.defined) };
my subset Even of Int where * %% 2;
my subset Small of Int:D where *.abs < 10;
my subset Wordy of Str where *.chars > 2;
law 'a subset type takes the values of its base that pass its test', (flat (-20 .. 20), 2.5, 'a', 'abc', 4e0, 2**70, '12'), -> $x {
    same($x ~~ Even, $x ~~ Int && $x %% 2) && same($x ~~ Small, $x ~~ Int && $x.abs < 10) && same($x ~~ Wordy, $x ~~ Str && $x.chars > 2) && same($x !~~ Even, !($x ~~ Even)) };
law 'UInt takes the Ints that are not negative', (flat (-20 .. 20), 2.5, 'a', 4e0, 2**80, -(2**80)), -> $x { same($x ~~ UInt, $x ~~ Int && $x >= 0) };
my role Flying { }; my class Animal { }; my class Bird is Animal does Flying { }; my class Rock { };
my @things = Animal.new, Bird.new, Rock.new, Bird, Animal, Rock, 5, 'bird';
law 'classes and roles of one\'s own',       pairs-of(@things, (Animal, Bird, Rock, Flying)), -> $x, \T { same($x ~~ T, ?($x.^isa(T) || $x.^does(T))) && Bird.new ~~ Animal && Bird.new ~~ Flying && !(Animal.new ~~ Bird) && Bird ~~ Animal };
law 'a junction of types',                   @values, -> $x { same(so($x ~~ Int | Str), ($x ~~ Int) || ($x ~~ Str)) && same(so($x ~~ Numeric & Real), ($x ~~ Numeric) && ($x ~~ Real)) && same(so($x ~~ none(Int, Str)), !($x ~~ Int) && !($x ~~ Str)) };
law 'when uses the same test',               pairs-of(@values, @types), -> $x, \T { my $r = do given $x { when T { True }; default { False } }; same($r, $x ~~ T) };
my @typed = (Int, -> Int $v { True }), (Str, -> Str $v { True }), (Numeric, -> Numeric $v { True }), (Cool, -> Cool $v { True }), (Real, -> Real $v { True }), (List, -> List $v { True }),
            (Positional, -> Positional $v { True }), (Callable, -> Callable $v { True }), (Rat, -> Rat $v { True });
law 'a parameter type uses the same test',   pairs-of(@values, @typed), -> $x, (\T, &f) { same(?(try f($x)), $x ~~ T) };
law 'an Int is a Real, a Numeric and a Cool, and so on down each line', [1], -> $ {
    Int ~~ Real && Int ~~ Numeric && Int ~~ Cool && Rat ~~ Real && Num ~~ Real && !(Complex ~~ Real) && Complex ~~ Numeric && Str ~~ Stringy && Str ~~ Cool && Array ~~ List && List ~~ Positional
    && Hash ~~ Map && Map ~~ Associative && Bool ~~ Int && !(Int ~~ Bool) && Sub ~~ Routine && Routine ~~ Block && Block ~~ Code && Code ~~ Callable && IntStr ~~ Int && IntStr ~~ Str && !(Str ~~ Int) };

done-laws;
