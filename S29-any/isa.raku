# Laws behind roast/S29-any/isa.t, are.t (most of its laws are in S32-list/join.raku) and cmp.t
# Not covered: of cmp.t only what S03-operators/comparison.raku does not say
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

class Thing { }; class Thing::Other is Thing { }; role Doing { }; class Doer does Doing { }
my @classes = Int, Str, Cool, Any, Mu, Array, List, Hash, Map, Rat, Num, Thing, Thing::Other, Doer, Bool, IntStr, Pair, Date;
my @values = 1, 'a', [1, 2], [1, 2, 3, 4], (1, 2), { a => 1 }, 1.5, 1e0, Thing.new, Thing::Other.new, Doer.new, True, <5>, (a => 1), Date.new(2026, 12, 19), Map.new;

# Every value with every class.
my @cross = (@values X @classes).map({ (.[0], .[1]<>) }).List;
law 'x.isa(C) says whether C is among the classes x is made from', @cross, -> $x, \C { same($x.isa(C), ?$x.^mro.grep({ $_ =:= C }).elems) };
law 'a type object and its instance give the same answer', @cross, -> $x, \C { same($x.WHAT.isa(C), $x.isa(C)) };
law 'isa takes the name of the class too',         @cross, -> $x, \C { same($x.isa(C.^name), $x.isa(C)) };
law 'every value isa its own class and Mu',        @values, -> $x { $x.isa($x.WHAT) === True && $x.isa(Mu) === True };
law 'isa goes up: if x isa C and C isa D, then x isa D', triples-of(@values, @classes, @classes), -> $x, \C, \D { !($x.isa(C) && C.isa(D)) || $x.isa(D) };
law 'isa is False for roles, also one the class does', ((1, Real), (1, Numeric), ([1, 2], Positional), ({ a => 1 }, Associative), (Doer.new, Doing), (Doing.new, Doing)), -> $x, \R { same($x.isa(R), False) && $x ~~ R };
law 'isa takes exactly one argument',              @values, -> $x { throws-a({ $x.isa }) && throws-a({ $x.isa(Int, Str) }) };
law 'Same, Less and More as numbers are 0, -1 and 1, as cmp gives them', pairs-of((-9 .. 9), (-9 .. 9), :n(100)), -> $a, $b { equal(+($a cmp $b), ($a - $b).sign) && same((~$a) cmp (~$a), Same) };

# are, where classes share only a role or the answer is no (the rest is in S32-list/join.raku).
class Doer2 does Doing { }; class Deeper is Doer2 { };
law 'are of values whose classes share a role is that role', ((DateTime.now, Date.today), (Date.today, DateTime.now, Date.today)).map({ ($_, Dateish) }).List, -> $l, \T { $l.are === T };
law 'also a role of one\'s own, unless a class is nearer', (((Doer.new, Doer2.new), Doing), ((Doer.new, Deeper.new), Doing), ((Deeper.new, Doer2.new), Doer2), ((Doer, Doer2), Doing)), -> $l, \T { $l.are === T };
law 'are with a type that does not fit is a Failure that names both', ((Int, Str), (Str, Int), (Date, Int), (Any, Int), (Int, Rat)), -> \T, \U { my $r := T.are(U); my $e = $r ~~ Failure ?? $r.exception !! Nil; $r.so if $r ~~ Failure;
    ('type' => $e ~~ X::AdHoc, 'message' => same-str($e.defined ?? $e.message !! '', "Expected '{U.^name}' but got '{T.^name}'"), 'one that fits' => T.are(T) === True) };
use MONKEY-SEE-NO-EVAL;
law 'isa is no sub',                                ('isa([1], Array)', 'isa(1, Int)', 'isa 1, Int'), -> $t { throws-a({ EVAL $t }, X::Undeclared::Symbols) };

# are of numbers and strings: from the narrowest type to the widest, the first that has all of them.
my @wider = Int, Rat, Num, Complex, Str, Real, Numeric, Cool;
my @plain = 1, 2, 1.2, pi, i, 'one', 'a';
my @are = (<a b c>, (1, 1.2, pi), (1, 1.2, pi, i), (1, 'one'), |(^150).map({ (^(1 + rnd(5))).map({ one-of(@plain) }).eager.List })).List;
law 'are gives the narrowest type that has every element', @are, -> $l { $l.are === @wider.first(-> \T { so $l.map(* ~~ T).all }) };
law 'are with a type is True where every element is of it, and otherwise a Failure with the first that is not', (@are X (Int, Str, Real, Numeric, Cool, Any)).map({ (.[0], .[1]<>) }).List, -> $l, \U { my $n = (^$l).first({ $l[$_] !~~ U }); my $r := $l.are(U); my $e = $r ~~ Failure ?? $r.exception !! Nil; $r.so if $r ~~ Failure;
    $n.defined ?? $e ~~ X::AdHoc && same-str($e.message, "Expected '{U.^name}' but got '{$l[$n].^name}' in element $n") !! $r === True };
law 'are of nothing and of one type, with and without a type', (Int, Str, Date), -> \T { ('nothing' => ().are === Nil && ().are(T) === True, 'the type itself' => T.are === T && T.are(T) === True && T.are(Any) === True) };

done-laws;
