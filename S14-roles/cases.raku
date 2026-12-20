# Laws behind roast/S14-roles/*.t: programs that must be refused, with the type, the attributes and the words of the exception,
# programs that stand alone, and what the general laws of composition.raku, mixin.raku, parameterized.raku, arguments.raku and composing.raku leave out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @values = flat 42, 0, -1, 100, 'Luthor', '', 2.5, True, ints(:n(15)), strings(:n(15));

my @refused =
    ('smart-match with no type', '1 ~~ Baz-no-such', X::Undeclared::Symbols, {}, <Baz-no-such>), ('but with no type', '0 but RT66178', X::Undeclared::Symbols, {}, <RT66178>),
    ('does a role nobody has', 'class Animal1 does NonExistentRole { }; 1', Exception, {}, <NonExistentRole>), ('does a class', 'class AClass1 { }; class BClass1 does AClass1 { }; 1', Exception, {}, <AClass1>), ('does itself', 'class Boo1 does Boo1 { }', Exception, {}, <Boo1>),
    ('role and class of one name', 'role RR1 { }; class RR1 { }', X::Redeclaration, { symbol => 'RR1' }, <RR1>), ('class does the role of its name', 'role RRR1 { }; class RRR1 does RRR1 { }', X::Redeclaration, { symbol => 'RRR1' }, <RRR1>),
    ('a type that is not there in a signature', 'role A1::B { method foo(A1::C $a) { } }', X::Parameter::InvalidType, {}, <A1::C>),
    ('one method from two roles', 'role CA1 { method foo { } }; role CB1 { method foo { } }; class CC1 does CA1 does CB1 { }', Exception, {}, <foo CA1 CB1>),
    ('one private method from two roles', 'role CD1 { method !foo() { 1 } }; role CE1 { method !foo() { 2 } }; class CF1 does CD1 does CE1 { }', Exception, {}, <foo CD1 CE1>),
    ('an attribute of a role again in the role that does it', 'role AT1 { has $.grfuffle }; role AS1 does AT1 { has $.grfuffle }; AS1.new', Exception, {}, <ttribute onflict grfuffle>),
    ('handles on two attributes of one name', 'class HA1 { method aie { }; method foo { } }; role HB1 { has HA1 $.bar handles "aie" }; class HC1 does HB1 { has HA1 $.bar handles "foo" }', Exception, {}, <bar>),
    ('a stub that is not filled', 'role WS1 { method a() { ... } }; class WA1 does WS1 { }', Exception, {}, <a WS1 required>), ('a stub and two that fill it', 'role WS2 { method a() { ... } }; role P1 { method a { 1 } }; role P2 { method a { 2 } }; class WE1 does WS2 does P1 does P2 { }', Exception, {}, <a P1 P2>),
    ('a stubbed multi filled for another type', 'role WM1 { multi method a(Int) { ... } }; class WH1 does WM1 { multi method a(Str) { } }', Exception, {}, <a required>),
    ('stubbed multis from a role of a role', 'role SR1 { multi method m(Int $x) { ... }; multi method m(Str $x) { ... } }; role SR2 does SR1 { }; class SC1 does SR2 { }', Exception, {}, <m required>),
    ('multis of one signature from two roles', 'role MR1 { multi method m(Int $x) { 1 } }; role MR2 { multi method m(Int $x) { 2 } }; class MC1 does MR1 does MR2 { }', Exception, {}, ('m', 'multiple roles')),
    ('a stubbed multi with ::?CLASS', 'role UM1 { multi method multi(::?CLASS:D: --> ::?CLASS) { ... } }; class UF1 does UM1 { }', X::Role::Unimplemented::Multi, {}, <multi>),
    ('a stubbed role', 'my role F119643 { ... }; class C119643 does F119643 { }', X::Role::Parametric::NoSuchCandidate, {}, <F119643>),
    ('my $!foo in a role', '{ role TA1 { my $!foo; }; role TB1 { my $!foo; }; class TC1 does TA1 does TB1 { } }', X::Syntax::Variable::Twigil, { twigil => '!', scope => 'my' }, ()),
    ('two values of one type mixed in', 'True but (1, 1)', Exception, {}, <Int resolved>),
    ('a value that no role takes', 'role MD1[Int $x where { $x %% 2 }] { }; class MN1 does MD1["foo"] { }', X::Role::Parametric::NoSuchCandidate, {}, <MD1>), ('too few arguments', 'role MD2[::T $a, T $b] { }; role MD2[$a, $b] { }; class WF1 does MD2[3] { }', X::Role::Parametric::NoSuchCandidate, {}, <MD2>),
    ('::T? for an optional type', 'role OA1[::T?] { }; class OB1 does OA1[] { }', X::Syntax::Malformed, {}, ()), ('a parameter of no type', 'role ABCD1[EFGH1] { }', X::Parameter::InvalidType, {}, <EFGH1>), ('::T in an argument', 'role PA1[$x] { }; class PC1 does PA1[::T] { }', Exception, {}, ()),
    ('an untyped array for a typed one', 'sub f(Int @x) { }; f([])', X::TypeCheck::Binding, {}, ('Positional[Int]',));
law 'a program that must be refused is, and the exception names what was wrong', @refused, -> $c { my ($what, $program, $type, $attr, $says) = $c.list; my $e = exception-of({ EVAL $program }); my @kinds = $e.defined ?? ($e, |($e.?panic // Empty), |($e.?sorrows // Empty), |($e.?worries // Empty)) !! ();
    my $hit = @kinds.first($type) // Nil; ('type' => $hit.defined || Mismatch.new(got => $e.^name, want => $type.^name), 'attributes' => $hit.defined && so($attr.map({ $hit."{.key}"() eq .value }).all), 'words' => $e.defined && so($says.map({ @kinds.map(*.message).join(' ').contains($_) }).all)) };

my @our-scope = ('class C { }', 'class'), ('subset Pint of Int;', 'subset'), ('enum Tea <green black fruit>', 'enum'), ('constant Answer = 42;', 'constant'), ('role R2 { }', 'role'), ('our sub foo() { }', 'sub'), ('our method foo() { }', 'method'), ('our $bar', 'variable');
law 'a declaration that a role cannot have is refused under its own name', @our-scope, -> $body, $what { my $e = exception-of({ EVAL "my role R \{ $body \}" }); $e ~~ X::Declaration::OurScopeInRole && same-str($e.declaration, $what) };

my @taken =
    ('a role declared in a sub by EVAL', 'sub rt { EVAL q[role RT123002 { }; 1] }; rt()', 1), ('a my role by itself', 'my role R1x { }; 1', 1), ('one name in two blocks', '{ my role R2x { } }; { my role R2x { } }; 2', 2), ('a role method called inside the role', 'role RT120931 { method foo { 7 }; RT120931.foo }; 3', 3),
    ('a stub filled by the class', 'role TW1 { method a() { ... } }; class TC2 does TW1 { method a() { 3 } }; TC2.a', 3), ('by a role', 'role TW2 { method a() { ... } }; role TP2 { method a() { 1 } }; class TD2 does TW2 does TP2 { }; TD2.a', 1), ('a stub in a role that does it', 'role TW3 { method a() { ... } }; role TB3 does TW3 { }; 4', 4),
    ('by the class, with two roles that also have it', 'role TW4 { method a() { ... } }; role TP4 { method a() { 1 } }; role TQ4 { method a() { 2 } }; class TF4 does TW4 does TP4 does TQ4 { method a() { 4 } }; TF4.a', 4), ('by a multi', 'role TW5 { method a() { ... } }; class TM5 does TW5 { multi method a() { "OHAI" } }; TM5.a', 'OHAI'),
    ('by a delegation', 'role TW6 { method a() { ... } }; class TI6 does TW6 { has TW6 $.with-stub handles <a> }; 6', 6), ('by a parent', 'role TW7 { method a() { ... } }; class TP7 { method a() { 5 } }; class TC7 is TP7 does TW7 { }; TC7.a', 5),
    ('by an accessor', 'role TW8 { method a() { ... } }; class TA8 does TW8 { has $.a }; TA8.new(a => 8).a', 8), ('by an accessor of the parent', 'role TW9 { method a() { ... } }; class TH9 { has $.a }; class TA9 is TH9 does TW9 { }; TA9.new(a => 9).a', 9),
    ('a stubbed multi filled for its type', 'role TW10 { multi method a(Int) { ... } }; class TG10 does TW10 { multi method a(Int) { 10 } }; TG10.a(1)', 10), ('a public attribute for a method', 'role TW11 { method x { ... } }; class TB11 does TW11 { has $.x }; TB11.new(x => 5).x', 5),
    ('a trait that looks at the roles of a role', 'role TR12[::T] { }; my @seen; multi sub trait_mod:<is>(Mu:U \T, :$looked-at12!) { @seen.push: T.^roles[0].^name }; role TS12[Int ::T] does TR12[T] is looked-at12 { }; @seen.elems', 1),
    
    ('an optional type parameter', 'role TO14[::T $?] { }; class TB14 does TO14[] { }; 14', 14), ('a named one with where and default', 'my role TO15[ :$bs where { True } = 512] { method b { $bs } }; class TB15 does TO15 { }; TB15.b', 512), ('the gist of a role', 'role TG16 { }; (TG16.gist, TG16.new.WHAT.gist, TG16::.gist.defined)', ('(TG16)', '(TG16)', True));
law 'a program that must be taken gives its value', @taken, -> $c { my ($what, $program, $want) = $c.list; my $got; my $e = exception-of({ $got = EVAL $program }); ('lives' => !$e.defined || Mismatch.new(got => $e, want => 'no exception'), 'value' => alike($got, $want)) };

# Roles in classes.
role Foo { }
class Bar does Foo { }
role InnerRole { has $.inner1 is rw; has $.inner2 is rw }
role OuterRole does InnerRole { has $.outer1 is rw; has $.outer2 is rw }
law 'the metaobject says that an object does a role, also one mixed in, and a role by itself is not defined', @values, -> $x { my $bar = Bar.new; my $baz = { a => $x }; my $was = $baz ~~ Foo; $baz does Foo; my $v = $x but Foo;
    ('class' => $bar ~~ Bar && $bar.HOW.does($bar, Foo) && $bar.^does(Foo) && $bar ~~ Foo, 'mixed in' => !$was && $baz.HOW.does($baz, Foo) && $baz.^does(Foo) && same($baz<a>, $x), 'on a value' => $v.HOW.does($v, Foo) && $v.^does(Foo), 'without it' => !$x.^does(Foo), 'role' => Foo.defined === False) };
law 'the attributes of a role and of the role it does, set on an object of the role', (|((2, 'red'), (3, 'dog')), |pairs-of(@values, @values)).List, -> $a, $b { my $w = OuterRole.new; $w.outer1 = $a; $w.outer2 = $b; $w.inner1 = $b; $w.inner2 = $a; same($w.outer1, $a) && same($w.outer2, $b) && same($w.inner1, $b) && same($w.inner2, $a) && OuterRole.new.inner1 === Any };
role HasLex { my $lex = 'Luthor'; method see { return $lex }; method up { uc 'a' } }
class SeesLex does HasLex { }
law 'a lexical of a role, and a sub of the setting, from a method of the role', (1, 2), -> $ { same-str(SeesLex.new.see, 'Luthor') && same-str(SeesLex.see, 'Luthor') && same-str(SeesLex.new.up, 'A') };
role Typed-Var { }
class Does-It does Typed-Var { }
class Has-It { has Typed-Var $.x is rw }
law 'a variable and an attribute of a role type, and what they refuse', (flat @values, Mu, Any, Does-It.new, Typed-Var.new, (42 but Typed-Var)), -> Mu $v { my $ok = $v.defined && $v ~~ Typed-Var; my Typed-Var $x; my $untouched = $x.raku eq 'Typed-Var'; my $a = exception-of({ my Typed-Var $y = $v }); my $b = exception-of({ $x = $v }); my $c = exception-of({ Has-It.new.x = $v });
    my $refused = so ($a, $b, $c).map({ $_ ~~ X::TypeCheck::Assignment }).all; $untouched && ($ok ?? !$a.defined && !$b.defined && !$c.defined && $x.WHICH eq $v.WHICH !! $refused && !$x.defined) };
law 'multis of a role that differ in a required named argument', pairs-of((1 .. 30).list, (1 .. 30).list), -> $a, $b { my role R { multi method foo(:$a!, ) { $a }; multi method foo(:$b!, ) { $b + 10 } }; my class C does R { }; equal(C.foo(:$a), $a) && equal(C.foo(:$b), $b + 10) && throws-a({ C.foo }) };
law '::?ROLE and ::?CLASS in a role or class that comes in as a parameter', (1,), -> $ { my role Foo2 { method foo { ::?ROLE.^name } }; my role RR[::T] does T { }; my class C does RR[Foo2] { }; my class Bar2 { method bar { ::?CLASS.^name } }; my role RC[::T] is T { }; my class D does RC[Bar2] { }; same-str(C.foo, 'Foo2') && C ~~ Foo2 && Foo2 !~~ RR[Foo2] && same-str(D.bar, 'Bar2') && D.isa(Bar2) };

# Roles with parameters.
role Par[Int $x where { $x % 2 == 0 }] { method what { 'even' } }
role Par[Int $x where { $x % 2 == 1 }] { method what { 'odd' } }
law 'the where on a role parameter chooses the role',  (-5 .. 12).list, -> $n { my $c = EVAL "class Par-C{$n + 5} does Par[$n] \{ \}"; my $want = $n %% 2 ?? 'even' !! 'odd'; same-str($c.new.what, $want) && same-str($c.what, $want) && same-str(Par[$n].new.what, $want) };
law 'the candidates of a role are as many as were declared', (1 .. 5).list, -> $n { my $r = "Cand$n"; my \t = EVAL (^$n).map(-> $k { "role $r" ~ ($k ?? '[' ~ (^$k).map({ "\$a$_" }).join(', ') ~ ']' !! '') ~ ' { }; ' }).join ~ $r; equal(t.HOW.candidates(t).elems, $n) && equal(t.^candidates.elems, $n) };
law 'a role names itself with its parameter in a method', (Int, Str, Array), -> \t { my role A[::T] { method a { A[T] }; method t { T } }; A[t].a === A[t] && A[t].new.a === A[t] && A[t].a.new.t === t };
class C0 { }
class C0-child is C0 { }
role Attr-Val[$val] { has $.attr = $val }
my $n = 0;   # numbers made anew: does changes the very object, which a literal would share
law 'a role with a value is mixed in, and the metaobject knows the value', @values, -> $x { my $a = 1000 + $n++; $a does Attr-Val[$x]; my $b = 5000 + $n++; $b does Attr-Val[42]; same($a.attr, $x) && equal($b.attr, 42) && $a.HOW.does($a, Attr-Val) && $a.^does(Attr-Val) && $a.HOW.does($a, Attr-Val[$x]) && $a.^does(Attr-Val[$x]) };
my $of = 'my role Of1[::T] { method x { T } }; my role Of2[::T] { method x { "ok" } }; my class C1 does Of1[Int] { }; my class C2 does Of1[Str] { }; my class C3 does Of2[Of2[Int]] { }; my class C4 does Of2[Of2[Str]] { }; ';
law 'R of T with the role itself, and nested',     (('Of1 of Int', 'x === Int', 'C1', 'C2'), ('Of1 of Int', 'x === Int', 'Of1[Int]', 'Of1[Str]'), ('Of2 of Of2 of Int', 'x eq "ok"', 'C3', 'C4'), ('Of2 of Of2 of Int', 'x eq "ok"', 'Of2[Of2[Int]]', 'Of2[Of2[Str]]')), -> $type, $sees, $good, $bad { my sub dies-there($s) { exception-of({ EVAL $of ~ $s }).defined };
    ('variable' => !dies-there("my $type \$v = $good.new; 1"), 'refused' => dies-there("my $type \$v = $bad.new; 1"), 'parameter' => exception-of({ EVAL $of ~ "my sub f($type \$x) \{ \$x.$sees \}; f($good.new) or die" }) === Nil, 'refused there' => dies-there("my sub f($type \$x) \{ \$x.x \}; f($bad.new)")) };

# Mixins.
law 'what does adds is all that is local to the object', (1,), -> $ { my role ProvidesFoo { method foo { } }; my class NoFoo { method bar { } }; alike((NoFoo.new does ProvidesFoo).^methods(:local)».name.List, ('foo',)) };
law 'a mixin in a loop, not as its last statement', (1 .. 12).list, -> $k { my $sum = 0; my $n = 25 * $k; for 1 .. $n -> $i { $sum += $i.raku; my $error = (my $val = (^10).min but !$sum); $error }; equal($sum, $n * ($n + 1) div 2) };
law 'a variable keeps its value with a list or an array mixed in', pairs-of(@values, (1 .. 6).list), -> $x, $n { my $a = True but [^$n]; my $b = True but (^$n).list.List; my $c = True but (1, 'x'); alike($a.Array, [^$n]) && alike($b.List, (^$n).List) && equal($c.Int, 1) && same-str($c.Str, 'x') && ?$a && ?$b };

# A module with a role, from a file.
my $dir = $*TMPDIR.add("laws-roles-$*PID"); mkdir $dir; my $mod = "LawsRole$*PID";
$dir.add("$mod.rakumod").spurt("unit module $mod; role R1 is export \{ method m \{ 'm' \} \}; role Other is export \{ \}");
law 'a role imported from a module is one role under its short and its full name', (1,), -> $ { alike(EVAL("use lib '$dir'; use $mod; my class T does R1 \{ \}; (T.^does(R1), T.^does({$mod}::R1), T ~~ R1, T ~~ {$mod}::R1, R1 === {$mod}::R1, T ~~ Other, T.m)"), (True, True, True, True, True, False, 'm')) };
sub clean($d) { for $d.dir { .d ?? clean($_) !! .unlink }; $d.rmdir }
try clean($dir);

# Roast has this in generic-subtyping.t; Rakudo 2026.11 refuses it.
law 'a role with a bounded type parameter passes it on to the role it does', ('R2[Cool] ~~ R1[Any]', 'R2[Cool] ~~ R2[Cool]', 'R2[Int] ~~ R2[Cool]'), -> $asks { my $got; my $e = exception-of({ $got = EVAL "my role R1[Any ::T] \{ \}; my role R2[Cool ::T] does R1[T] \{ \}; $asks" }); ('lives' => !$e.defined, 'matches' => $got === True) };

done-laws;
