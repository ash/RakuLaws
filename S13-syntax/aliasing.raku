# Laws behind roast/S13-syntax/aliasing.t (aliasing.rakudo.moar is its fudged copy)
# Not covered: the Roast file itself needs &method inside a class and ::=, which Rakudo does not have; these are the same ideas with := and the metaobject
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @pairs = pairs-of((-20 .. 20).list, (-20 .. 20).list, :n(100));

law 'a routine bound to another name is the same routine', @pairs, -> $a, $b { my sub f($x, $y) { $x * 2 - $y }; my &g := &f; my &h = &f; my constant &k = &infix:<->;
    ('bound' => &g =:= &f && same(g($a, $b), f($a, $b)), 'assigned' => &h === &f && same(h($a, $b), f($a, $b)), 'constant' => same(k($a, $b), $a - $b), 'name' => same-str(&g.name, 'f')) };
law 'an operator can be given another name', @pairs, -> $a, $b { my &infix:<plus> := &infix:<+>; my &prefix:<neg> := &prefix:<->; same($a plus $b, $a + $b) && same(neg $a, -$a) && same(([plus] $a, $b, 1), $a + $b + 1) };
class Aliased { has $.n; method bar($x) { $!n * $x } }
Aliased.^add_method('baz', Aliased.^lookup('bar'));
law 'a method added under a second name is the same method', @pairs, -> $a, $b { my $o = Aliased.new(n => $a); same($o.baz($b), $o.bar($b)) && same($o.baz($b), $a * $b) };
law 'a method taken out of its class can be called with .&', @pairs, -> $a, $b { my class Foo { has $.n; method bar($x) { $!n * $x } }; my &m = Foo.^lookup('bar'); my $o = Foo.new(n => $a); same($o.&m($b), $o.bar($b)) && same(m($o, $b), $o.bar($b)) };
law 'a variable bound to another follows it both ways', @pairs, -> $a, $b { my $x = $a; my $y := $x; $y = $b; my $one = $x; $x = $a + 1; same($one, $b) && same($y, $a + 1) };

done-laws;
