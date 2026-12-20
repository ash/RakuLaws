# Laws behind roast/S14-roles/parameterized-basic.t, parameterized-mixin.t, parameterized-type.t, parameter-subtyping.t, stubs.t,
# composition.t and typecheck.t: what parameterized.raku leaves out, and the stubs of multis.
# Not covered: `;;` in the parameters of a role, which Rakudo reads as a comma (parameterized-mixin.t:95-98).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat (0, 1, -1), ints(:n(20));
my @values = flat @ints, '', strings(:n(20)), 2.5, True;
my @types  = Int, Str, Rat, Array, Hash, Code;

# Which role the arguments choose.
role Arity { method x { 1 } }
role Arity[$a] { method x { "2 $a" } }
role Arity[$a, $b] { method x { "3 $a $b" } }
class Arity-none does Arity { }
class Arity-empty does Arity[] { }
law 'R[] is R, and the number of arguments chooses the role', (|((1, 1), (1, 2)), |pairs-of(@values, @values)).List, -> $a, $b { ('none' => equal(Arity-none.new.x, 1) && equal(Arity-empty.new.x, 1) && equal(Arity[].new.x, 1), 'one' => same-str(Arity[$a].new.x, "2 $a"), 'two' => same-str(Arity[$a, $b].new.x, "3 $a $b")) };
role Alike[::T $a, T $b] { method what { 'one type' } }
role Alike[$a, $b] { method what { 'two types' } }
my @alike = (@types X @types).List;
my @alike-classes = EVAL @alike.kv.map(-> $i, $p { "my class Al$i does Alike[{$p[0].^name}, {$p[1].^name}] \{ \}; " }).join ~ '(' ~ @alike.keys.map({ "Al$_" }).join(', ') ~ ')';
law '::T $a, T $b takes two arguments of one type, else the wider role is taken', (^@alike).List, -> $i { my ($a, $b) = @alike[$i].list; my \c = @alike-classes[$i]; my $want = $b ~~ $a ?? 'one type' !! 'two types'; same-str(c.new.what, $want) && same-str(c.what, $want) && same-str(Alike[$a, $b].new.what, $want) };
law 'an optional type parameter, and a named one with a where and a default', words-domain(:n(5)), -> $w { my @got = EVAL "my role A[::T \$?] \{ method t \{ '$w' \} \}; my class B does A[] \{ \}; my class B2 does A[Int] \{ \}; my role D[:\$bs where \{ True \} = 512] \{ method bs \{ \$bs \} \}; my class E does D \{ \}; my class F does D[bs => '$w'] \{ \}; (B.new.t, B2.new.t, E.new.bs, F.new.bs)"; alike(@got.List, ($w, $w, 512, $w)) };
law 'a default for a type parameter may be a role with a default of its own', @values, -> $x { my role R[::T = my role Q[::S = my role { method baz { 'OH HAI' } }] { method bar { S.baz } }] { method foo { T.bar } }; my role Other { method bar { $x } }; R.new.foo eq 'OH HAI' && same(R[Other].new.foo, $x) };
law 'a type parameter cannot be declared in the arguments', ('::T', '::T $x', 'Int, ::T'), -> $p { throws-a({ EVAL 'my role P[$x, $y?] { }; my class C does P[' ~ $p ~ '] { }' }) };
law 'a role with two values keeps both',          (|((4, 5), (5, 4)), |pairs-of(@ints, @ints)).List, -> $a, $b { my role Two[$x, $y] { has $.sum = $x + $y; method diff { $x - $y } }; my $o = Two[$a, $b].new; equal($o.sum, $a + $b) && equal($o.diff, $a - $b) };
module Exporter { our role B is export { method payload { 'none' } }; our role B[$x] is export { method payload { $x } } }
import Exporter;
law 'an exported role with parameters is used with its arguments after import', @values, -> $x { same(B[$x].payload, $x) && same(B[$x].new.payload, $x) && B.new.payload eq 'none' && same(Exporter::B[$x].new.payload, $x) };

# Types as arguments.
class Two-Faced { }
law 'a typed array attribute may start with the type itself', (Str, Int, Date, Two-Faced), -> \t { my role F[::T] { has T @.a = T }; my $o = F[t].new; $o.a[0] === t && $o.a.elems == 1 && $o.a.of === t && throws-a({ $o.a[0] = 1e0 }) };
role In1[::T] { }
role In2[::T] { }
role In3 { }
role Uses { }
role Uses[::T] does In1[T] { }
role Uses[::T, ::U] does In1[T] does In2[U] does In3 { }
law 'a role matches the roles it does with the arguments it passes on, and no others', (|((Int, Str, Str), (Int, Str, Int), (Str, Int, Str)), |triples-of(@types, @types, @types, :n(60))).List, -> \t, \u, \v { my \r = Uses[t, u];
    ('first' => (r ~~ In1[v]) === (t ~~ v), 'second' => (r ~~ In2[v]) === (u ~~ v), 'third' => r ~~ In3, 'one argument' => (Uses[t] ~~ In1[v]) === (t ~~ v) && Uses[t] !~~ In3 && Uses[t] !~~ In2[v], 'not back' => In1[t] !~~ r) };
role Method-Of { method foo { ::?ROLE.^name } }
role Does-It[::T] does T { }
class Parent-Of { method bar { ::?CLASS.^name } }
role Is-It[::T] is T { }
class Does-C does Does-It[Method-Of] { }
class Is-C does Is-It[Parent-Of] { }
law 'a role that does, or is, its argument matches it and nothing else', (Int, Numeric, Positional, Str), -> \other {
    ('does' => Does-It[Method-Of] ~~ Method-Of && Does-C ~~ Method-Of && Does-C.foo eq 'Method-Of', 'is' => Is-It[Parent-Of] ~~ Parent-Of && Is-C ~~ Parent-Of && Is-C.bar eq 'Parent-Of', 'nothing else' => Does-It[Method-Of] !~~ other && Is-It[Parent-Of] !~~ other, 'not back' => Method-Of !~~ Does-It[Method-Of] && Parent-Of !~~ Is-It[Parent-Of]) };
law 'a role group matches the parents of its plain role, a role with an argument its own', (1,), -> $ { my role T0 { }; my class P0 does T0 { }; my class P1 is P0 { }; my class P2 is P0 { }; my role G is P1 { }; my role G[::T] is P2 { }; my \g = G; my \r = G[Int];
    ('the group' => g ~~ P1 && g ~~ P0 && g ~~ T0 && g !~~ P2, 'with an argument' => r ~~ P2 && r ~~ P0 && r ~~ T0) };

# Roles with arguments mixed into a value.
role Valued[$val] { has $.attr = $val }
role Typed-Arg[::vartype] { method hi(vartype $foo) { 42 } }
role Pair-Of[Str $type, Str $name] { has $.type = $type; has $.name = $name }
law 'does R[value] gives the attribute, and the value does R and R[value]', (|((0, 42), (0, 23), (0, Code)), |pairs-of(@ints, @values)).List, -> $n, $v { my $a = $n; $a does Valued[$v];
    ('attribute' => same($a.attr, $v) && equal(+$a, $n), 'R' => $a.HOW.does($a, Valued) === True && $a.^does(Valued) === True, 'R[value]' => $a.HOW.does($a, Valued[$v]) === True && $a.^does(Valued[$v]) === True && $a ~~ Valued[$v], 'not another role' => $a.^does(Typed-Arg) === False) };
law 'does R[T] takes only values of T in its methods', ((Code, sub { }, 'text'), (Int, 5, 'text'), (Str, 'text', 5), (Positional, (1, 2), 5)), -> (\t, $yes, $no) { my $c = 0; $c does Typed-Arg[t]; $c.hi($yes) == 42 && throws-a({ $c.hi($no) }, X::TypeCheck::Binding) && $c.^does(Typed-Arg) === True && $c.^does(Typed-Arg[t]) === True };
law 'does R[a, b] gives both attributes',         (|(('type1', 'name1'), ('name1', 'type1')), |pairs-of(strings(:n(20)), strings(:n(20)), :n(40))).List, -> $s, $t { my $d = 0; $d does Pair-Of[$s, $t]; same-str($d.type, $s) && same-str($d.name, $t) && $d.^does(Pair-Of) === True && $d.HOW.does($d, Pair-Of) === True };

# R of T as a constraint, and T inside the role.
role Con[::T] { method x { T }; method own(T $v) { 'ok' }; method call-test { self.own(T.new) }; method call-fail { self.own(4.5) } }
class Con-Int does Con[Int] { }
class Con-Str does Con[Str] { }
class Con-Con-Int does Con[Con[Int]] { }
class Con-Con-Str does Con[Con[Str]] { }
law 'R of T takes the classes that do R[T], and no others', (Con-Int, Con-Str, Con[Int], Con[Str], Con-Con-Int, Con-Con-Str, Con[Con[Int]]), -> \c { my sub p(Con of Int $v) { $v.x }; my sub q(Con of Con of Int $v) { $v.call-test }; my $o = c.new; my $int = c === Con-Int || c === Con[Int]; my $con = c === Con-Con-Int || c === Con[Con[Int]];
    my &case = -> $takes, &var, &par, $gives { ('variable' => $takes ?? !exception-of(&var).defined !! throws-a(&var, X::TypeCheck), 'parameter' => $takes ?? par() eqv $gives !! throws-a(&par, X::TypeCheck)) };
    my @a = case($int, { my Con of Int $v = $o }, { p($o) }, Int); my @b = case($con, { my Con of Con of Int $v = $o }, { q($o) }, 'ok'); ('R of T' => so(@a.map(*.value === True).all), 'R of R of T' => so(@b.map(*.value === True).all)) };
law 'a role or a class as T is checked inside the role', (Con-Int, Con-Str, Con-Con-Int, Con-Con-Str, Con[Con-Con-Int], Con[Con-Int], Con[Str], Con[Int]), -> \c { my $o = c.new; $o.call-test eq 'ok' && throws-a({ $o.call-fail }, X::TypeCheck::Binding) };
role Node[::T] does Positional { has Node[T] @!children handles <AT-POS ASSIGN-POS BIND-POS elems>; has T $.data is rw }
law 'a role with a parameter that is a list of itself', int-lists(:n(30)).grep(*.elems).List, -> $l { my $tree = Node[Int].new; $tree.data = 3; for $l.kv -> $i, $v { $tree[$i] = Node[Int].new; $tree[$i].data = $v }; ('data' => equal($tree.data, 3) && alike((^$l.elems).map({ $tree[$_].data }).List, $l.list.List), 'a slice' => alike($tree[^$l.elems]>>.data.List, $l.list.List), 'elems' => equal($tree.elems, $l.elems), 'other type' => throws-a({ $tree[0] = Node[Str].new })) };
law 'a typed array keeps its own type where a wider one is asked for', @ints, -> $n { my class P { }; my class K is P { }; my sub modify(P @a, $v) { @a[0] = $v }; my K @k; my Numeric @wide; my Int @narrow = $n, $n + 1; @wide = @narrow; my $kid = K.new; modify(@k, $kid);
    ('wider value refused' => throws-a({ modify(@k, P.new) }, X::TypeCheck::Assignment), 'own value' => @k[0] === $kid, 'assignment' => equal(@wide[0], $n) && equal(@wide.elems, 2) && @wide.of === Numeric, 'then wider' => (@wide[0] = 1.5) == 1.5) };

# Stubs.
my $stubs = 'my role R1 { multi method m(Int $x) { ... }; multi method m(Str $x) { ... } }; my role R4 does R1 { }; my role R2 { multi method m(Int $x) { 99 }; multi method m(Str $x) { "ice" } }; my role R3 { multi method m(Int $x) { 101 }; multi method m(Str $x) { "dal" } }; ';
my $own = '{ multi method m(Int $x) { 42 }; multi method m(Str $x) { "own" } }';
my @plans = ("does R1 $own", (42, 'own')), ('does R1 does R2 { }', (99, 'ice')), ('does R2 does R1 { }', (99, 'ice')), ("does R4 $own", (42, 'own')), ('does R4 does R2 { }', (99, 'ice')), ("does R2 does R3 $own", (42, 'own')), ('does R3 { }', (101, 'dal')),
    ('does R1 { }', 'required'), ('does R4 { }', 'required'), ('does R1 { multi method m(Int $x) { 1 } }', 'required'), ('does R1 { multi method m(Str $x) { 1 } }', 'required'), ('does R2 does R3 { }', 'multiple roles');
law 'stubbed multis must all be filled, by the class or by one other role', @plans, -> ($body, $want) { my $got; my $e = exception-of({ $got = EVAL "$stubs my class C $body; (C.m(1), C.m('x'))" }); $want ~~ Str ?? $e.defined && $e.message.contains($want) !! !$e.defined && alike($got, $want) };
law 'a role may do a role with a stub; a stubbed role cannot be done; attributes of one name conflict', (1,), -> $ { my $e = exception-of({ EVAL 'my role R { has $.grfuffle }; my role S does R { has $.grfuffle }; S.new' });
    ('role to role' => EVAL('my role W { method a { ... } }; my role B does W { }; my class C does B { method a { 5 } }; C.a') == 5, 'class to role' => throws-a({ EVAL 'my role W { method a { ... } }; my class A does W { }' }), 'only a stub' => throws-a({ EVAL 'my role F { ... }; my class C does F { }' }, X::Role::Parametric::NoSuchCandidate),
     'role and role' => $e.defined && so($e.message.lc.contains(all <attribute conflict grfuffle>)), 'role and class' => throws-a({ EVAL 'my class A { method aie { 1 }; method foo { 2 } }; my role B { has A $.bar handles "aie" }; my class C does B { has A $.bar handles "foo" }' })) };
law 'a stubbed private method is filled by another role, in any order', @values, -> $x { my role P { method !foo { ($x, self.defined) } }; my role S { method !foo { ... }; method bar { self!foo } }; my class C does P does S { }; my class D does S does P { }; my class E does P does S { method baz { self!foo } }; alike(C.new.bar, ($x, True)) && alike(D.new.bar, ($x, True)) && alike(E.new.baz, ($x, True)) };
law 'the basic methods work on a role that has a stub', <gist raku DUMP item Str Bool defined so not WHICH WHERE Stringy Numeric Real>, -> $m { my role R { method m { ... } }; my role Full { method m { 1 } }; my $got; my $e = exception-of({ quietly { $got = R."$m"() } }); my $same = do { quietly { Full."$m"() } };
    ('lives' => !$e.defined, 'as for any role' => $m eq 'WHICH' | 'WHERE' | 'DUMP' || $got.raku.subst('Full', 'R') eq $same.raku.subst('Full', 'R')) };

done-laws;
