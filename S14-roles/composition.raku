# Laws behind roast/S14-roles/basic.t, composition.t, conflicts.t, stubs.t, crony.t, instantiation.t, rw.t, bool.t,
# lexical.t, namespaced.t and typecheck.t
# Not covered: versioning.t, submethods-6e.t and attributes-6e.t, which are about the language versions 6.c and 6.e.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @values = flat ints(:n(40)), strings(:n(40)), small-rats(:n(20)), True, 2.5e0;

# Generated roles: each has some of the methods a..e, a class does some of the roles and has some methods itself.
my @methods = <a b c d e>;
sub subset-of(@from, $chance) { @from.grep({ rnd(100) < $chance }).eager.List }
my @plans = (^35).map(-> $ { my $n = 1 + rnd(3); ((^$n).map({ subset-of(@methods, 35) }).eager.List, subset-of(@methods, 35)) }).List;
my $serial = 0;
sub compose($plan, $stubs = ()) { my ($roles, $own) = $plan.list; my $id = ++$serial; my @source;
    for $roles.kv -> $i, $has { @source.push: "my role R{$id}n$i \{ " ~ $has.map({ "method $_ \{ 'R$i' \}" }).join('; ') ~ ' }' }
    @source.push: "my role S$id \{ " ~ $stubs.map({ "method $_ \{ ... \}" }).join('; ') ~ ' }';
    @source.push: "my class C$id" ~ (^$roles).map({ " does R{$id}n$_" }).join ~ ($stubs ?? " does S$id" !! '') ~ ' { ' ~ $own.map({ "method $_ \{ 'class' \}" }).join('; ') ~ ' }';
    (EVAL @source.join("\n") ~ "\n(C$id, " ~ (^$roles).map({ "R{$id}n$_" }).join(', ') ~ ')').list }
sub clash($plan) { my ($roles, $own) = $plan.list; @methods.grep(-> $m { $m ne $own.any && $roles.grep(*.grep($m)).elems > 1 }).List }
law 'a class does its roles, or is refused when two bring one method it does not have', @plans, -> $p { my $clash = clash($p); my $e = exception-of({ compose($p) });
    ('refused' => $e.defined === ?$clash, 'names the method' => !$clash || $e.message.contains($clash.any)) };
law 'a method comes from the class, else from the role that has it', @plans.grep({ !clash($_) }).list, -> $p { my $c = compose($p)[0]; my ($roles, $own) = $p.list;
    my @want = @methods.map(-> $m { $m eq $own.any ?? 'class' !! ($roles.first(*.grep($m), :k) andthen "R$_" orelse 'none') }); alike(@methods.map(-> $m { $c.can($m) ?? $c.new."$m"() !! 'none' }).List, @want.List) };
law 'the composed class matches each of its roles, and no role matches the class', @plans.grep({ !clash($_) }).list, -> $p { my $made = compose($p); my $c = $made[0]; my @roles = $made[1 .. *]; so @roles.map({ $c ~~ $_ && $c.new ~~ $_ && $c.^does($_) && $_ !~~ $c && !$c.isa($_) }).all };
law 'a stub must be filled by the class or by another role', @plans.grep({ !clash($_) }).list, -> $p { my ($roles, $own) = $p.list; my @filled = @methods.grep(-> $m { $m eq $own.any || $roles.grep(*.grep($m)) }); my @open = @methods.grep(* ne @filled.any);
    ('filled' => !@filled || ?(try { compose($p, @filled); 1 }), 'open' => !@open || throws-a({ compose($p, @open) })) };

# Roles in roles, in parents, and by themselves.
role Named { has $.name; method hello { "hello $!name" }; method who { 'role' } }
role Aged does Named { has $.age is rw; method older { $!age++; self } }
class Person does Aged { method who { 'class' }; method role-who { self.Named::who } }
class Child is Person { }
law 'the attributes and methods of a role, and of the roles it does, are those of the class', pairs-of(@values, (0 .. 90).list), -> $n, $a { for Person, Child -> \t { my $p = t.new(name => $n, age => $a); return False unless same($p.name, $n) && equal($p.older.age, $a + 1) && same-str($p.hello, "hello $n") && $p.who eq 'class' && $p.role-who eq 'role' && $p ~~ Aged && $p ~~ Named }; True };
law 'a role by itself can be instantiated, and is its own pun', (|(('Rex', 3), ('', 0)), |pairs-of(@values, (0 .. 90).list)).List, -> $n, $a { my $o = Aged.new(name => $n, age => $a); my $q = Aged.new; ('attributes' => same($o.name, $n) && equal($o.age, $a), 'matches' => $o ~~ Aged && $o ~~ Named, 'one class' => $o.WHAT === $q.WHAT, 'name' => $o.^name eq 'Aged' && $o.WHAT.gist eq '(Aged)', 'undefined' => !Aged.defined) };
law 'a class may inherit from a role: the pun is the parent', @values, -> $n { my class C is Named { method who { 'C over ' ~ callsame } }; my $o = C.new(name => $n); same($o.name, $n) && $o.who eq 'C over role' && $o ~~ Named };
law 'one role reached by two ways is composed once', @values, -> $x { my role D { has $.v; method foo { $!v } }; my role L does D { }; my role R does D { }; my class C does L does R { }; my $o = C.new(v => $x); same($o.foo, $x) && equal(C.^attributes.elems, 1) && $o ~~ D };
law 'a conflict is resolved in the class by calling the one wanted', @values, -> $x { my role A { method m($v) { "A$v" } }; my role B { method m($v) { "B$v" } }; my class C does A does B { method m($v) { self.A::m($v) ~ self.B::m($v) } }; same-str(C.new.m($x), "A{$x}B$x") };
law 'a role that is a child of a class makes the class a child of it', @values, -> $x { my class P { method p { $x } }; my role R is P { }; my class C does R { }; C ~~ R && C ~~ P && C.isa(P) && same(C.new.p, $x) };
law 'private methods and attributes of a role belong to the class', @values, -> $x { my role R { has $!in = 1; method !priv { $!in }; method put($v) { $!in = $v; self }; method get { self!priv } }; my class C does R { method direct { $!in }; method call { self!priv } }; my $o = C.new.put($x); same($o.get, $x) && same($o.direct, $x) && same($o.call, $x) };
law 'a lexical of a role is seen by its methods',  @values, -> $x { my role R { my $shared = $x; method see { $shared }; method sub-of-setting { uc 'a' } }; my class C does R { }; C.new.sub-of-setting eq 'A' && (same(C.new.see, $x) || !C.new.see.defined) };
law 'a role of one name in two blocks is two roles', @values, -> $x { my $p = do { my role Twofold[::T] { method early { T } }; Twofold[Int].new }; my $q = do { my role Twofold[::T] { method late($v) { $v } }; Twofold[Int].new }; $p.early === Int && same($q.late($x), $x) && !$q.can('early') };
law 'a type parameter hides a role of its name that belongs to another block', (Int, Str), -> \t { { my role Kind { }; Kind.new }; my role Inner[::Kind] { method in { Kind } }; my role Outer[::Kind] does Inner[Kind] { }; Outer[t].new.in === t };
law 'is rw on a role is is rw on its attributes', pairs-of(@values, @values), -> $a, $b { my role R is rw { has $.p; has $.q is readonly }; my class C does R { }; my role O { has $.p }; my class N does O { }; for R, C -> \t { my $o = t.new(p => $a, q => $a); $o.p = $b; return False unless same($o.p, $b) && throws-a({ $o.q = $b }) && same($o.q, $a) }; throws-a({ O.new(p => $a).p = $b }) && throws-a({ N.new(p => $a).p = $b }) };

# Multis, stubs of other kinds, conflicts of attributes.
law 'the multis of several roles and the class are one set of candidates', @values, -> $x { my role A { multi method m(Int $v) { 'Int' } }; my role B { multi method m(Str $v) { 'Str' } }; my class C does A does B { multi method m($v) { 'Any' } }; same-str(C.m($x), $x ~~ Int ?? 'Int' !! $x ~~ Str ?? 'Str' !! 'Any') && equal(C.^lookup('m').candidates.elems, 3) && do { my @m = C.new.^methods.grep({ .name eq 'm' }); @m.elems == 1 && @m[0] ~~ Routine && @m[0].candidates.elems == 3 && so(@m[0].candidates.all ~~ Method) } };
law 'a multi of the class takes the place of the same candidate in a role', @values.grep(* ~~ Int | Str).list, -> $x { my role R { multi method m(Int $v) { 'role Int' }; multi method m(Str $v) { 'role Str' } }; my class C does R { multi method m(Int $v) { 'own Int' } }; same-str(C.m($x), $x ~~ Int ?? 'own Int' !! 'role Str') && do { my role Need { multi method m(Int $v) { ... }; multi method m(Str $v) { ... } }; my class D does Need does R { multi method m(Int $v) { 'own Int' } }; same-str(D.m($x), $x ~~ Int ?? 'own Int' !! 'role Str') } };
my @stub-cases = ('class G { }' => False, 'class G { method a { 3 } }' => True, 'class G { has $.a }' => True, 'class G { multi method a { 3 } }' => True, 'class P { method a { 5 } }; class G is P { }' => True, 'class P { has $.a }; class G is P { }' => True, 'role Q { method a { 1 } }; class G does Q { }' => True, 'class G { has $.b handles <a> }' => True, 'class G { method !a { 1 } }' => False);
law 'a stubbed method can be filled by a method, an accessor, a parent, a role or a delegation', @stub-cases, -> $c { my $source = 'my role WithStub { method a { ... } }; my ' ~ $c.key.subst('; class', '; my class').subst('class G', 'class G does WithStub'); ?(try { EVAL "$source; 1" }) === $c.value };
law 'a stubbed role or a class is not a role to do', ('my class A { }; my class B does A { }', 'my class B does NoSuch { }', 'my role B does B { }'), -> $source { throws-a({ EVAL $source }) };
law 'an attribute brought by two roles is a conflict', words-domain(:n(8)), -> $w { throws-a({ EVAL "my role A \{ has \$.x$w \}; my role B \{ has \$.x$w \}; my class C does A does B \{ \}" }) && throws-a({ EVAL "my role A \{ method !p$w \{ 1 \} \}; my role B \{ method !p$w \{ 2 \} \}; my class C does A does B \{ \}" }) };
law 'a role and a class cannot share a name',      words-domain(:n(8)), -> $w { throws-a({ EVAL "my role R$w \{ \}; my class R$w \{ \}" }, X::Redeclaration) };
law 'only lexical declarations go inside a role', ('class C { }', 'role Q { }', 'subset S of Int', 'enum E <a b>', 'constant K = 4', 'our sub f { }', 'our method m { }', 'our $v'), -> $d { throws-a({ EVAL "my role R \{ $d \}" }, X::Declaration::OurScopeInRole) };

# Roles as types.
law 'a role as a type takes exactly the values that do it', (Person.new, Child.new, Aged.new, Named.new, 1, 'a', 1 but Named, Person, Any, Mu.new), -> $x { my sub f(Named $v) { 1 }; my class H { has Named $.n is rw }; my $does = $x ~~ Named;
    ('parameter' => ?(try f($x)) === $does, 'variable' => ?(try { my Named $v = $x; 1 }) === $does, 'attribute' => ?(try { H.new(n => $x); 1 }) === $does, 'assigned' => ?(try { H.new.n = $x; 1 }) === $does) };
law 'an undefined variable of a role type is false, a defined one as its value', strings(:n(40)), -> $s { my Stringy $v; my $start = ?$v; $v = $s; $start === False && ?$v === ?$s };

table 'role-names', (Named, Aged, Person, Aged.new, Person.new), -> $x { ($x.^name, $x.WHAT.gist, $x.^roles.map(*.^name).join(' ')).join(' / ') };
law 'a method of a role reached by two ways is called, by the object and through both', @values.pick(40).eager.List, -> $x { my role D { method foo { $x }; method who { self } }; my role L does D { method l { self.foo } }; my role R does D { method r { self.foo } }; my class C does L does R { }; my $o = C.new; same($o.foo, $x) && same($o.l, $x) && same($o.r, $x) && $o.who === $o && C ~~ D && C ~~ L && C ~~ R };

done-laws;
