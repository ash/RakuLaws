# Laws behind roast/S29-any/isa.t and cmp.t
# Not covered: are.t (its laws are in S32-list/join.raku); of cmp.t only what S03-operators/comparison.raku does not say
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

class Thing { }; class Thing::Other is Thing { }; role Doing { }; class Doer does Doing { }
my @classes = Int, Str, Cool, Any, Mu, Array, List, Hash, Map, Rat, Num, Thing, Thing::Other, Doer, Bool, IntStr, Pair, Date;
my @values = 1, 'a', [1, 2], (1, 2), { a => 1 }, 1.5, 1e0, Thing.new, Thing::Other.new, Doer.new, True, <5>, (a => 1), Date.new(2026, 12, 19), Map.new;

law 'x.isa(C) says whether C is among the classes x is made from', pairs-of(@values, @classes), -> $x, \C { same($x.isa(C), ?$x.^mro.grep({ $_ =:= C }).elems) };
law 'a type object and its instance give the same answer', pairs-of(@values, @classes), -> $x, \C { same($x.WHAT.isa(C), $x.isa(C)) };
law 'isa takes the name of the class too',         pairs-of(@values, @classes), -> $x, \C { same($x.isa(C.^name), $x.isa(C)) };
law 'every value isa its own class and Mu',        @values, -> $x { $x.isa($x.WHAT) === True && $x.isa(Mu) === True };
law 'isa goes up: if x isa C and C isa D, then x isa D', triples-of(@values, @classes, @classes), -> $x, \C, \D { !($x.isa(C) && C.isa(D)) || $x.isa(D) };
law 'isa is False for roles, also one the class does', ((1, Real), (1, Numeric), ([1, 2], Positional), ({ a => 1 }, Associative), (Doer.new, Doing), (Doing.new, Doing)), -> $x, \R { same($x.isa(R), False) && $x ~~ R };
law 'isa takes exactly one argument',              @values, -> $x { throws-a({ $x.isa }) && throws-a({ $x.isa(Int, Str) }) };
law 'Same, Less and More as numbers are 0, -1 and 1, as cmp gives them', pairs-of((-9 .. 9), (-9 .. 9), :n(100)), -> $a, $b { equal(+($a cmp $b), ($a - $b).sign) && same((~$a) cmp (~$a), Same) };

done-laws;
