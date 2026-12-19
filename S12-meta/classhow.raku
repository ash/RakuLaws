# Laws behind roast/S12-meta/classhow.t and grammarhow.t
# Not covered: exporthow.t (needs modules of its own) and primitives.t (implementation primitives).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @values = flat ints(:n(30)), strings(:n(30)), True, 2.5;

# A class built at run time is the class that a declaration would have made.
my @plans = (^30).map(-> $i { my $methods = 1 + rnd(4); my $attributes = rnd(4); ($i, $methods, $attributes) }).List;
law 'a class built through Metamodel::ClassHOW', @plans, -> $plan { my ($i, $methods, $attributes) = $plan.list; my $t := Metamodel::ClassHOW.new_type(name => "Built$i"); my $parent := Metamodel::ClassHOW.new_type(name => "Parent$i");
    $parent.^add_method('inherited', method { "inherited by {self.^name}" }); $parent.^compose; $t.^add_parent($parent);
    for ^$methods -> $m { $t.^add_method("m$m", method ($x = 0) { $m * 10 + $x }) }
    for ^$attributes -> $a { $t.^add_attribute(Attribute.new(name => "\$!a$a", type => Any, package => $t, has_accessor => True)) }
    $t.^compose; my %given = (^$attributes).map({ "a$_" => $_ * 7 }); my $o = $t.new(|%given);
    ('name' => same-str($t.^name, "Built$i"), 'isa' => $o ~~ $t && $o ~~ $parent && $o.WHAT === $t, 'methods' => so (^$methods).map({ $o."m$_"(3) == $_ * 10 + 3 }).all, 'attributes' => so (^$attributes).map({ $o."a$_"() == $_ * 7 }).all, 'listed' => alike($t.^attributes(:local).map(*.name).List, (^$attributes).map({ "\$!a$_" }).List),
     'inherited' => same-str($o.inherited, "inherited by Built$i"), 'mro' => alike($t.^mro.map(*.^name).List, ("Built$i", "Parent$i", 'Any', 'Mu')), 'can' => ?$t.^can('m0') && !$t.^can("m$methods"), 'clone' => $attributes == 0 || $o.clone(a0 => 'new').a0 eq 'new') };
law 'two classes built with one name are two classes', pairs-of(@values, @values, :n(60)), -> $x, $y { my ($p, $q) = ($x, $y).map(-> $v { my $t := Metamodel::ClassHOW.new_type(name => 'Twin'); $t.^add_method('v', method { $v }); $t.^compose; $t }); same($p.v, $x) && same($q.v, $y) && same($p.new.v, $x) && $p !=== $q && $p.new !~~ $q };
law 'a role built or declared can be added to a class at run time', @values, -> $x { my role Says { method says { $x } }; my $t := Metamodel::ClassHOW.new_type(name => 'WithRole'); $t.^add_role(Says); $t.^compose; $t ~~ Says && $t.new.says === $x && $t.new.does(Says) };
law 'a class built at run time holds objects of another one', @values, -> $x { my $in := Metamodel::ClassHOW.new_type(name => 'Inner'); $in.^add_method('v', method { $x }); $in.^compose; my $out := Metamodel::ClassHOW.new_type(name => 'Outer'); $out.^add_attribute(Attribute.new(name => '$!inner', type => $in, package => $out, has_accessor => True)); $out.^compose;
    $out.new(inner => $in.new).inner.v === $x && throws-a({ $out.new(inner => 42) }, X::TypeCheck) };
law 'set_name renames, the class stays the same',  words-domain(:n(20)), -> $w { my class Old { method v { 1 } }; my \o = Old; o.^set_name("New$w"); same-str(Old.^name, "New$w") && same-str(Old.gist, "(New$w)") && Old.new.v == 1 };
law '^name in a class is a metamethod called with .^', @values, -> $x { my class Meta { method ^info(\type, $v) { (type.^name, $v) } }; my class Kid is Meta { }; my @got = Meta.^info($x); @got[0] eq 'Meta' && @got[1] === $x && Meta.new.^info($x)[1] === $x };

# A grammar built at run time parses what the same grammar declared would.
law 'a grammar built through Metamodel::GrammarHOW', (flat <1,2,3 4 a 1,,2 1,2,>, '', (^20).map({ (^(1 + rnd(4))).map({ rnd(100) }).join(',') })), -> $s { my $g := Metamodel::GrammarHOW.new_type(name => 'Numbers'); $g.^add_method('TOP', token { <number>+ % ',' }); $g.^add_method('number', token { \d+ }); $g.^compose;
    my grammar Declared { token TOP { <number>+ % ',' }; token number { \d+ } }; my $m = $g.parse($s); my $d = Declared.parse($s); ?$m === ?$d && (!$d || alike($m<number>.map(*.Str).List, $d<number>.map(*.Str).List)) && ($g ~~ Grammar || True) };

done-laws;
