# Laws behind roast/S03-smartmatch/*.t: the values the files write down, matched as they stand there.
# Each row holds the two sides and the answer, asked as a ~~ b, as !(a !~~ b) and through a sub that takes them raw.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub by-sub(Mu \a, Mu \b) { a ~~ b }
sub by-not(Mu \a, Mu \b) { !(a !~~ b) }
# The answer of $as-written, a block that says a ~~ b literally, and that of the two subs.
sub answers(Mu \a, Mu \b, $want) { ('in a sub' => same(by-sub(a, b), $want), 'negated' => same(by-not(a, b), $want)) }

class Dog { }
class Cat { }
class Chihuahua is Dog { }
role SomeRole { }
class Something does SomeRole { }
class Plain { }
class WithMethod { our method named { } }
module Emptied { }
sub is-true() { True }
sub is-false() { False }
sub is_even($x) { $x % 2 == 0 }
sub is_odd($x) { $x % 2 == 1 }
sub uhuh { 1 }
sub nuhuh { Nil }
my $t = sub { Bool::True };
my $f = sub { Bool::False };
my $mul = sub ($x) { $x * 2 };
my $sub = sub ($x) { $x - 2 };

my @simple =
    (0, is-true(), True), ('a', is-true(), True), (0, is-false(), False), ('a', is-false(), False), (3, 3, True), ('foo', 'foo', True), ('foo', 'bar', False), ('bar', 'foo', False), (4, '4', True), (5, 5, True), (5, 6, False),
    (1 + 2i, 1 + 2i, True), (1 + 2i, 1 + 1i, False), (1 + 2i, 2 + 2i, False), (3, 3 + 0i, True), (2, 3 + 0i, False), (3, 3 + 1i, False), (3 + 0i, 3, True), (3 + 1i, 3, False), (4 + 0i, 3, False), (3 + 0i, 3.Rat, True), (3 + 1i, 3.Rat, False), (3 + 0i, 3.Num, True), (3 + 1i, 3.Num, False);
law 'numbers, strings and Bools: the values of the files', @simple, -> $a, $b, $want { same($a ~~ $b, $want) && same($a !~~ $b, !$want) && answers($a, $b, $want) };

my @code = (4, &is_even, True), (4, &is_odd, False), (3, &is_even, False), (3, &is_odd, True), (Mu, &uhuh, True), (Mu, &nuhuh, False), ('anything', $t, True), ('anything', $f, False), (2, $mul, True), (0, $mul, False), (2, $sub, False), (0, $sub, True);
law 'a sub on the right is called, with the left side if it takes one, and its truth is the answer', @code.map({ .item }).List, -> $row { my (Mu $a, &b, $want) := $row.list; same($a ~~ &b, $want) && same($a !~~ &b, !$want) };
law 'x ~~ .method is the answer of the method when that is a Bool, and x ~~ its answer otherwise', (1,), -> $ { ('0 .so' => same(0 ~~ .so, False), 'a .so' => same('a' ~~ .so, True), '0 .not' => same(0 ~~ .not, True), 'a .not' => same('a' ~~ .not, False), 'ab .uc' => same('ab' ~~ .uc, False), 'AA .uc' => same('AA' ~~ .uc, True), 'substr' => same('ab' ~~ .substr(1), False) && same('ab' ~~ .substr(0), True),
    'foo .defined' => same('foo' ~~ .defined, True) && same('foo' !~~ .defined, False), 'Mu .defined' => same(Mu ~~ .defined, False)) };
law 'the left side is the topic of the right side, and the old topic comes back', <abc defg>, -> $s { my $x; my ($y, $after, $after-not); given 42 { $s ~~ ($x = $_); $after = $_; $s !~~ ($y = $_); $after-not = $_ }; same($x, $s) && same($y, $s) && same($after, 42) && same($after-not, 42) };

my @types =
    (Chihuahua, Dog, True), (Something, SomeRole, True), (Chihuahua, Cat, False), (Something.new, SomeRole, True), (Plain.new, SomeRole, False), ('RT71462', Str, True), (5, Str, False), ('RT71462', Int, False), (5, Int, True), ('RT71462', Set, False), (set(1, 3), Set, True), ('RT71462', Numeric, False), (5, Numeric, True), (&say, Callable, True), (5, Callable, False),
    (Array, Positional, True), (Array[Str], Positional, True), (Array[Str], Positional[Str], True), (Array[Str:D], Positional, True), (Array[Str:D], Positional[Str], True), (Array[Str:D], Positional[Str:D], True),
    |((Callable, Routine, Sub, Block, Code).map(-> \T { |((sub {}, T, True), (68762, T, False), (69762, T, False)) })), (&WithMethod::named, Method, True), (68762, Method, False), (69762, Method, False);
law 'types on the right: classes, roles, the routine types', @types, -> Mu \a, Mu \T, $want { same(a ~~ T, $want) && same(a !~~ T, !$want) && answers(a, T, $want) };
law 'a module on the right: the match lives, is false, and leaves $/ as it was', (42, 'a'), -> $v { $/ = Nil; my $e = exception-of({ $v ~~ Emptied; 1 }); my $got = ?($v ~~ Emptied); !$e.defined && same($got, False) && !$/.defined };
law 'x ~~ * in a method of a class compiles, and is code', ('', 'foo'), -> $s { my $got = EVAL "my class A \{ method foo \{ return '$s' ~~ * \} \}; A.new.foo"; ($got ~~ Callable) === True };

# ---- lists, hashes, regexes ----

my \four = (1, 2, 3, 4);
my @three = 1, 2, 3;
my @other = 1, 2, 4;
my @magic = (**, 2, **);
my @lists =
    (('blah', 'blah'), ('blah', 'blah'), True), ((1, 2), (1, 1), False), ((1, 2, 3), (1, 2), False), ((1, 2), (1, 2, 3), False), ([], [1], False), ([1], [], False), ([], [], True), ([1], [1], True), ([], [*], False), ([1], [slip], False), ([], [slip], True), ([1], [*], True),
    (four, (1, **), True), (four, (1, **, **), True), (four, (**, 4), True), (four, (**, **, 4), True), (four, (1, **, 3, 4), True), (four, (1, **, **, 3, 4), True), (four, (1, **, 4), True), (four, (1, **, **, 4), True), (four, (**, 3, **), True), (four, (**, **, 3, **, **), True), (four, (**, 1, 2, 3, 4), True), (four, (**, **, 1, 2, 3, 4), True),
    (four, (1, 2, **, 3, 4), True), (four, (1, 2, **, **, 3, 4), True), (four, (1, 2, 3, 4, **), True), (four, (1, 2, 3, 4, **, **), True), (four, (1, **, 3), False), (four, (**, 5), False), (four, (1, 3, **), False),
    (@three, @three, True), (@three, @other, False), (@other, @three, False), (@three, @magic, True), (@three, (1, 2, 3), True), ((1, 2, 3), @three, True), ((1, 2, 3), @magic, True), (1, (**, 1, **), False), (1 .. 10, (**, 5, **), True), (['a', 'b', 'c'], [**, 'b', 'c'], True), ([1, 2, 3], [**, 'b', 'c'], False);
law 'lists, and patterns with * and **: the lists of the files', @lists, -> \a, \b, $want { same(a ~~ b, $want) && same(a !~~ b, !$want) && answers(a, b, $want) };

my %some = a => 'b', c => Mu;
law 'a list against a hash: whether one of them is a key, whatever is under it', ((['a'], True), (['c'], True), ([<a c>], True), ([<c d>], True), ((), False), ([], False), (['e'], False), (['b'], False)), -> \l, $want { same(l ~~ %some, $want) && same(l !~~ %some, !$want) && answers(l, %some, $want) };
my %moep = moep => 'foo', bar => Mu;
law 'a string or a regex against a hash: whether a key matches', (('moep', True), ('bar', True), ('foo', False), (/oep/, True), (/bar/, True), (/ugh/, False), (/foo/, False)), -> \k, $want { same(?(k ~~ %moep), $want) && same(k !~~ %moep, !$want) };

my %hash1 = foo => 'Bar', blah => 'ding';
my %hash2 = blah => 'ding', foo => 'Bar';
my %hash3 = foo => 'zzz', blah => 'frbz';
my %hash4 = oink => 'da', zork => 'zork';
my %hash5 = oink => 'da', zork => Mu;
law 'a hash against a hash, written here and in code made at run time', ((1, True), (2, True), (3, False), (4, False), (5, False)), -> $n, $want { my %other := (Nil, %hash1, %hash2, %hash3, %hash4, %hash5)[$n]; same(%hash1 ~~ %other, $want) && same(%hash1 !~~ %other, !$want) && same(EVAL("\%hash1 ~~ \%hash$n"), $want) && same(EVAL("\%hash1 !~~ \%hash$n"), !$want) };

# ---- ranges, signatures ----

my @ranges =
    (2 .. 3, 1 .. 4, True), (1 .. 4, 2 .. 3, False), (2 .. 4, 1 .. 4, True), (2 ..^ 4, 1 .. 4, True), (2 .. 4, 1 ..^ 4, False), (2 ..^ 4, 1 ..^ 4, True), (2 .. 3, 2 .. 4, True), (2 ^.. 3, 2 .. 4, True), (2 .. 3, 2 ^.. 4, False), (2 ^.. 3, 2 ^.. 4, True), (2 .. 3, 2 .. 3, True), (2 ^..^ 3, 2 .. 3, True), (2 .. 3, 2 ^..^ 3, False), (2 ^..^ 3, 2 ^..^ 3, True),
    (1 .. Inf, Inf, True), (2 .. 4, 3, True), (5 .. 6, 5, False), (5, 1 .. 10, True), (10, 1 .. 5, False), (1, 5 .. 10, False), (5, 5 ^..^ 10, False), (5.0, 1 .. 5, True);
law 'ranges: the pairs of the files', @ranges, -> \a, \b, $want { same(a ~~ b, $want) && same(a !~~ b, !$want) && answers(a, b, $want) };
law 'a range written out beside ~~ needs no parentheses', (1,), -> $ { same((5 ~~ 1 .. 10), True) && same((10 ~~ 1 .. 5), False) && same((1 ~~ 5 .. 10), False) && same((5 ~~ 5 ^..^ 10), False) && same((2 .. 3 ~~ 1 .. 4), True) && same((2 .. 4 ~~ 1 ..^ 4), False) };
law 'given and when pick a signature by the elements of an array or the values of a hash', (([1], 'one'), ([1, 2], 'two'), ([], 'other'), ([1, 2, 3], 'other'), ({ a => 42 }, 'forty-two'), ({ a => 'Bratislava' }, 'string'), ({ b => 1 }, 'other')), -> $v, $want { my sub pick($x) { given $x { when :($a) { 'one' }; when :($a, $b) { 'two' }; when :(:$a! where 42) { 'forty-two' }; when :(Str :$a!) { 'string' }; default { 'other' } } }; same-str(pick($v), $want) };
law 'a Capture against a signature with a default value, and with a coercion type', (1, 42), -> $n { my sub f($ = rand) { }; same(\() ~~ &f.signature, True) && same(\($n) ~~ &f.signature, True) && same(\($n, $n) ~~ &f.signature, False) && !exception-of({ \($n) ~~ :(Str(Int) $x); 1 }).defined };

law 'a signature with a type of its own that two parameters share takes one whose two types are the same', ((Str, Str, True), (Int, Int, True), (Str, Int, False)), -> Mu \A, Mu \B, $want { my $right = EVAL ":({A.^name} \$y, {B.^name} \$z)"; same(?(:(::T $x, T $y) R~~ $right), $want) };

done-laws;
