# Laws behind roast/S02-packages/package-lookup.t: the program of Roast itself.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

class A { my $x = 10; method x { $A::x = 5; return $A::x; }; our sub foo() { 'I am foo' }; method lexical() { $x } }
law 'a class, its stash, its our sub, and $A::x made by a method beside the lexical $x', (1,), -> $ { my $a = A.new;
    ('Stash' => A::.WHAT === Stash, '<&foo>' => A::<&foo>.defined && A::<&foo>() eq 'I am foo', 'WHO' => A:: === A.WHO, 'x' => equal($a.x, 5), 'lexical' => equal($a.lexical, 10), 'again' => equal($a.x, 5) && equal($A::x, 5)) };
law 'my $A::y with a value, in a class there is and in a package there is not', ('my $A::y = 6; $A::y' => 6, 'my $LawsB::x = 7; $LawsB::x' => 7).map({ (.key, .value) }).List, -> $src, $want { equal(EVAL($src), $want) };

done-laws;
