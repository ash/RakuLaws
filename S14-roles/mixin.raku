# Laws behind roast/S14-roles/mixin-6e.t, anonymous.t and parameterized-mixin.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints   = flat small-ints(:max(8)), ints(:n(40));
my @plain  = flat @ints, strings(:n(50)), small-rats(:n(20)), 2.5e0, 1e0, 3+4i;
my @values = flat @plain, [1, 2], { a => 1 }, (1 .. 3), (a => 1), set(1, 2);

role Tag { method tag { 'tagged' } }
role Note { has $.note is rw }
role Shout { method gist { callsame() ~ '!' } }

# but.
law 'x but R is x, and does R; x does not',        @values, -> $x { my $y = $x but Tag;
    ('does' => $y ~~ Tag && $y.does(Tag), 'method' => $y.tag eq 'tagged', 'type' => $y ~~ $x.WHAT && $y.isa($x.WHAT), 'original' => $x !~~ Tag && !$x.can('tag'), 'not the class' => !$x.WHAT.can('tag'), 'raku' => same-str($y.Str, $x.Str),
     'an object of a class' => do { my class Bar { }; my $c = Bar.new; my $before = $c ~~ Note; my $d = $c but Note; $c.defined && !$before && $d ~~ Note && $d ~~ Bar && $c !~~ Note }) };
law 'a mixin keeps the value in arithmetic, comparison and strings', pairs-of(@ints, @ints), -> $a, $b { my $x = $a but Tag; my $y = $b but Note; ('+' => equal($x + $y, $a + $b), '*' => equal($x * $b, $a * $b), '<=>' => ($x <=> $y) === ($a <=> $b), '~' => same-str("$x$y", "$a$b"), 'plain again' => !(($x + 0) ~~ Tag)) };
law 'mixins of strings are strings',               strings(:n(60)), -> $s { my $x = $s but Tag; $x eq $s && $x.chars == $s.chars && same-str($x.uc, $s.uc) && same-str($x ~ 'z', $s ~ 'z') && (?$x === ?$s) && { $s => 1 }{$x} == 1 };
law 'a role with an attribute: set through the mixin, separate in each', pairs-of(@plain, @plain), -> $x, $n { my $a = $x but Note($n); my $b = $x but Note; $b.note = 'b'; my $c = $a; ('given' => same($a.note, $n), 'set' => $b.note eq 'b', 'apart' => same($a.note, $n), 'assigned' => same($c.note, $n)) };
law 'several roles at once are the roles one after the other', pairs-of(@plain, @plain), -> $x, $n { my $a = $x but (Tag, Note); $a.note = $n; my $b = ($x but Tag) but Note($n); $a.tag eq 'tagged' && $b.tag eq 'tagged' && same($a.note, $n) && same($b.note, $n) && $a ~~ Tag && $a ~~ Note && $b ~~ Tag && $b ~~ Note };
law 'the last mixin is asked first; callsame goes on to the one before', @plain, -> $x { my role A { method m { 'A' } }; my role B { method m { 'B' ~ callsame } }; my role C { method m { 'C' ~ callsame } }; ((($x but A) but B) but C).m eq 'CBA' && (($x but C) but A).m eq 'A' };
law 'gist of the mixin may build on the gist of the value', @plain, -> $x { same-str(($x but Shout).gist, $x.gist ~ '!') };
law 'an anonymous role, also from a function',     (|((0, 42), (1, 42)), |pairs-of(@plain, @plain)).List, -> $x, $v { my sub with-cool($c) { role { has $.cool = $c } }; my $a = $x but role { method own { 'own' } }; my $b = $x but with-cool($v); $a.own eq 'own' && same($b.cool, $v) && (class { } but role { method answer { $v } }).answer === $v };
law 'a role with a value in brackets',             pairs-of(@plain, (1 .. 5).list), -> $x, $n { my role P[$p] { has $.p = $p }; my role T[::T] { method hi(T $v) { 1 } }; my $a = $x but P[$n]; my $b = $x but T[Int];
    ('value' => equal($a.p, $n), 'bare' => $a ~~ P, 'the same value' => $a.does(P[$n]) && !$a.does(P[$n + 1]), 'type' => $b.hi($n) == 1 && throws-a({ $b.hi('x') }), 'by type' => $b ~~ T[Int] && $b !~~ T[Str]) };

# but with a value: a method named after its type.
law 'x but a value answers the method named after the type of the value', pairs-of(@ints, strings(:n(30))), -> $n, $s { my $x = $n but $s; ('Str' => same-str($x.Str, $s) && same-str(~$x, $s), 'still the number' => equal($x + 0, $n) && $x ~~ Int, 'list' => do { my $y = True but ($n, $s); $y.Str eq $s && $y.Int == $n }, 'Array' => alike((True but [1, 2]).Array, [1, 2])) };
law '0 but True, 1 but False',                     @ints, -> $x { my $t = $x but True; my $f = $x but False; ?$t === True && ?$f === False && equal($t, $x) && equal($f, $x) && ($t ?? 'y' !! 'n') eq 'y' && ($f ?? 'y' !! 'n') eq 'n' && !$f === True };
law 'two values of one type conflict',             [1], -> $ { throws-a({ True but (1, 1) }) };

# does.
class Obj { has $.v is rw; method m { 'obj' } }
law 'does changes the object itself, whoever holds it', (|((100, 42), (100, 13)), |pairs-of(@plain, @plain)).List, -> $x, $n { my $o = Obj.new(v => $x); my $same = $o; my $other = Obj.new(v => $x); $o does Note; $o.note = $n; $o does Tag;
    ('attributes kept' => same($o.v, $x), 'new attribute' => same($o.note, $n), 'seen through another name' => $same ~~ Tag && same($same.note, $n), 'same object' => $o === $same, 'others' => $other !~~ Tag && $other !~~ Note, 'still' => $o ~~ Obj && $o.m eq 'obj') };
law 'does with a value sets the one attribute',    @plain, -> $x { my role A { has $.a is rw }; my role B { has $.b is rw }; my $o = Obj.new; $o does A($x); $o does B(2); same($o.a, $x) && $o.b == 2 };
law 'does on an array or a hash keeps its contents', int-lists(:n(60)), -> $l { my @a = $l.list; @a does Tag; my %h = $l.map({ "k$_" => $_ }); my %want = %h; %h does Note; %h.note = 'n'; @a.push(9); %h<z> = 1; ('array' => alike(@a.map(+*).List, (|$l, 9)) && @a.tag eq 'tagged' && @a ~~ Array, 'hash' => %h.note eq 'n' && equal(%h.elems, %want.elems + 1)) };
law 'does on an instance leaves the class alone', @plain, -> $x { my class C { }; my $o = C.new; $o does role { method extra { $x } }; same($o.extra, $x) && !C.can('extra') && !C.new.can('extra') && $o.^methods(:local).map(*.name).grep('extra').elems == 1 && same($o.?extra, $x) && alike($o.+extra.List, ($x,)) && alike($o.*extra.List, ($x,))
    && do { my role Hello { method say_hello(Str $to) { "Hello, $to" } }; my $p = C.new; defined($p does Hello) && same-str($p.say_hello("$x"), "Hello, $x") && throws-a({ $p.say_hello(Any) }) } };
law 'BUILD and TWEAK of the role run when it is mixed in, not those of the class', @plain, -> $x { my $class = 0; my $role = 0; my class C { has $.k = 'k'; submethod TWEAK { $class++ } }; my role R { has $.f; submethod TWEAK { $role++; $!f = $x } }; my $o = C.new(k => $x); my $p = $o but R; $class == 1 && $role == 1 && same($p.f, $x) && same($p.k, $x) };
law '.?, .+ and .* find a method that was mixed in', @plain, -> $x { my $o = Obj.new(v => $x) but role { method m { 'mix' }; method only { $x } }; $o.?m eq 'mix' && alike($o.*m.List, ('mix', 'obj')) && alike($o.+m.List, ('mix', 'obj')) && alike($o.*only.List, ($x,)) };
law 'a code object with a role is still that code', @ints, -> $x { my &f = -> $v { $v + 1 }; my $g = &f but Tag; my sub s($v) { $v * 2 }; my $h = &s but Note('n'); equal($g($x), $x + 1) && $g.tag eq 'tagged' && equal($h($x), 2 * $x) && $h.note eq 'n' && $g ~~ Callable && $h ~~ Sub };

table 'mixin-names', (1 but Tag, 'a' but Tag, (1 but Tag) but Note, Obj.new but Tag, 0 but True), -> $x { $x.^name.subst(/ '|' \d+ /, '', :g) };
done-laws;
