# Laws behind roast/S14-roles/anonymous.t, basic.t, composition.t, conflicts.t, instantiation.t, lexical.t, mixin-6e.t, namespaced.t,
# rw.t, stubs.t and typecheck.t: the forms that composition.raku and mixin.raku leave out.
# Not covered: submethods-6e.t, where one `does` of several roles runs the BUILD of each (6.e only).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @values = flat (0, 1, -1), ints(:n(20)), '', strings(:n(20)), 2.5, True;
my @words  = words-domain(:n(12));

# Mixing into a container.
role Flagged { has $.flag is rw = 42; method hello { 'hello ' ~ $!flag } }
role Tagged  { has $.tag is rw; method tagged { "<{$!tag // ''}>" } }
law 'a hash that does a role is the same hash and does that role, also an anonymous one', pairs-of(@values, (0 .. 6).list), -> $v, $n { my %want = (^$n).map({ "k$_" => $_ }); my sub make($c) { role { has $.cool = $c } }; my $named = %(|%want); my $literal = %(|%want); my $variable = %(|%want); my $made = %(|%want); my $role = role { has $.cool = 'yeah' };
    $named does Flagged; $literal does role { has $.cool = 'yeah' }; $variable does $role; $made does make($v);
    ('contents' => so(($named, $literal, $variable, $made).map(-> $h { $h.elems == $n && $h.keys.sort.List eqv %want.keys.sort.List && %want.keys.grep(-> $k { !($h{$k} eqv %want{$k}) }).elems == 0 }).all), 'attribute' => $literal.cool eq 'yeah' && $variable.cool eq 'yeah' && same($made.cool, $v) && $named.flag == 42,
     'does' => $named.HOW.does($named, Flagged) === True && $named.^does(Flagged) === True && $named ~~ Flagged && $variable ~~ $role, 'not another' => $named.^does(Tagged) === False && $literal !~~ $role) };
law 'does gives the default of an rw attribute, and an assignment to it gives the new value', @values, -> $v { my $o = class { }.new; my $r = $o does Flagged; my $was = $o.flag; my $now = ($o.flag = $v); ('defined' => $r.defined && $o.defined, 'default' => equal($was, 42), 'assignment' => same($now, $v), 'kept' => same($o.flag, $v)) };
law 'does with a list of roles mixes in all of them, and the object keeps what it had', (|((100, 42), (100, 13)), |pairs-of(@values, @values)).List, -> $x, $t { my class C { has $.x }; my $o = C.new(:$x); $o does (Flagged, Tagged); $o.tag = $t; ('old' => same($o.x, $x), 'new' => same($o.tag, $t) && same-str($o.tagged, "<$t>") && same-str($o.hello, 'hello 42'), 'does' => $o ~~ Flagged && $o ~~ Tagged && $o ~~ C) };
law 'x but a list answers .List, x but an array answers .Array', (|((True, [1, 2]),), |pairs-of(@values, int-lists(:n(30)).grep(*.elems).List)).List, -> $v, $l { my $a = $v but $l.list.List; my $b = $v but [|$l]; alike($a.List, $l.list.List) && alike($b.Array, [|$l]) };
law 'the type object of a kind of code with True mixed in is true, and still that type', (Block, Code, Sub, Method, Routine, WhateverCode), -> \t { my $b = t but True; ('true' => so($b) === True, 'the type' => $b ~~ t && $b ~~ Callable, 'WHICH' => $b.WHICH.defined && $b === $b, 'the type itself' => so(t) === False) };
law 'a routine changed by a trait is still Callable', (sub () is nodal { }, sub ($x) is nodal { $x }, method () is nodal { }, sub () { }), -> &f { &f ~~ Callable && &f ~~ Routine && &f ~~ Code };

# In the body of a class or of a role.
law 'also does in the body is does in the header',  @values, -> $x { my role R { method x { $x } }; my role S { method s { 's' } }; my class B { also does R; also does S }; my class H does R does S { }; ('matches' => B.new ~~ R && B ~~ S, 'method' => same(B.new.x, $x) && same(H.new.x, $x), 'roles' => alike(B.^roles.map(*.^name).sort.List, H.^roles.map(*.^name).sort.List)) };
law 'a method of a role sees the object when it is called as self.Role::m', (|((42, 1), (42, 42)), |pairs-of(@values, @values)).List, -> $v, $w { my role A { has $.attr; method m($x) { ($!attr, $x, self) } }; my class C does A { method m($x) { self.A::m($x) }; method other($x) { self.A::m($x) } }; my $o = C.new(attr => $v); same($o.m($w)[0], $v) && same($o.m($w)[1], $w) && $o.m($w)[2] === $o && same($o.other($w)[0], $v) };
law 'self.Role::m runs that method and no other',   lists-of(<sentry pet>, :n(30), :max(6)), -> $calls { my %ran; my role Sentry { method shake { %ran<sentry>++; 'A' } }; my role Pet { method shake { %ran<pet>++; 'B' } }; my class General does Sentry does Pet { method shake($w) { %ran<general>++; $w eq 'sentry' ?? self.Sentry::shake() !! self.Pet::shake() } }; my $o = General.new; my @got = $calls.map({ $o.shake($_) });
    ('answers' => alike(@got.List, $calls.map({ $_ eq 'sentry' ?? 'A' !! 'B' }).List), 'runs' => equal(%ran<sentry> // 0, $calls.grep('sentry').elems) && equal(%ran<pet> // 0, $calls.grep('pet').elems) && equal(%ran<general> // 0, $calls.elems)) };
law 'a default of a role may read another attribute, and an attribute may be of the role', @values, -> $n { my role Rule { has $.number; has $.twice = ($!number, $!number) }; my class W does Rule { has Rule $.r .= new(:$!number) }; my $o = W.new(number => $n); ('own' => same($o.number, $n), 'deeper' => same($o.r.number, $n) && $o.r ~~ Rule && $o.r !~~ W, 'computed' => alike($o.twice, ($n, $n)) && alike($o.r.twice, ($n, $n))) };
class Two-Ways { has $.in; method foo { 'foo ' ~ $!in }; method aie { 'aie ' ~ $!in } }
law 'handles on an attribute of a role is composed into the class', @values, -> $x { my $in = Two-Ways.new(in => $x); my role One { has Two-Ways $.bar handles 'aie' }; my role All { has Two-Ways $.bar handles * }; my class C does One { }; my class D does All { }; my $c = C.new(bar => $in); my $d = D.new(bar => $in);
    ('one name' => same-str($c.aie, "aie $x") && throws-a({ $c.foo }, X::Method::NotFound), 'all' => same-str($d.foo, "foo $x") && same-str($d.aie, "aie $x") && throws-a({ $d.nosuch }, X::Method::NotFound)) };
law 'a parent role reached through two parents that are roles gives its method once', @values, -> $x { my $calls = 0; my role Top { method foo { $calls++; $x } }; my role L does Top { }; my role R does Top { }; my class D is L is R { }; my class E does L does R { }; same(D.new.foo, $x) && same(E.new.foo, $x) && $calls == 2 };
law 'a role matches the roles it does, not the other way round', (1 .. 4).list, -> $n { my @all = EVAL (^4).map({ "my role A$_ \{ \}; " }).join ~ "my role Zed {(^$n).map({ "does A$_ " }).join} \{ \}; my role Yed does Zed \{ \}; (A0, A1, A2, A3, Zed, Yed)"; my \z = @all[4]; my \y = @all[5];
    ('does' => so((^4).map(-> $i { (z ~~ @all[$i]) === ($i < $n) }).all), 'through another' => so((^4).map(-> $i { (y ~~ @all[$i]) === ($i < $n) }).all) && y ~~ z, 'not back' => so((^4).map(-> $i { @all[$i] !~~ z }).all) && z !~~ y) };
law 'self.gist in a role, and the gist of its type object, show the name', @words, -> $w { my @got = EVAL "my role Named-$w \{ method s \{ self.gist \} \}; (Named-{$w}.s, Named-{$w}.gist)"; @got[0].contains("Named-$w") && same-str(@got[1], "(Named-$w)") };
law 'a name in two parts: the gist is the short one, and classes with any name can do the role', @words, -> $w { my @got = EVAL "my role Outer{$w}::In$w \{ method foo \{ '$w' \} \}; my class Plain does Outer{$w}::In$w \{ \}; my class Long{$w}::Name does Outer{$w}::In$w \{ \}; (Outer{$w}::In{$w}.WHAT.gist, Plain.new.foo, Long{$w}::Name.new.foo, Outer{$w}::In{$w}.^name)"; alike(@got.List, ("(In$w)", $w, $w, "Outer{$w}::In$w")) };
law 'a role itself answers any of its methods, not only new', @values, -> $x { my role R { has $.d = 'd'; method m($v) { ($v, self.defined) }; method two { $x } }; ('on the type' => alike(R.m($x), ($x, False)) && same(R.two, $x), 'on an object' => alike(R.new.m($x), ($x, True)) && R.new.d eq 'd' && R.new ~~ R) };
law 'my $.x in a role composes, and a role may name its own methods in its block', words-domain(:n(5)), -> $w { my @got = EVAL "my role R \{ my \$.r = '$w'; method r2 \{ '$w' \} \}; my class C does R \{ \}; my role Calls \{ method foo \{ '$w' \}; Calls.foo \}; (C.new.r2, R.r2, C.r2)"; alike(@got.List, ($w, $w, $w)) };
law 'a name that is not declared, or no longer visible, is X::Undeclared::Symbols', ('my %h; %h ~~ Zzbaz', '0 but Zzbaz', '{ my class R3 { }; R3 }; R3', '{ my role R4 { }; R4 }; R4'), -> $p { throws-a({ EVAL $p }, X::Undeclared::Symbols) };

# rw and readonly, through roles that do roles.
role RW is rw { has $.r; has $.ro is readonly }
role Also-RW { has $.r; also is rw; has $.ro is readonly }
role RW-up does RW { }
role Also-RW-up does Also-RW { }
role Plain-R { has $.r; has $.ro }
role Plain-up does Plain-R { }
class RW-C does RW { }
class RW-D does RW-up { }
class Also-C does Also-RW { }
class Also-D does Also-RW-up { }
class Plain-C does Plain-R { }
class Plain-D does Plain-up { }
law 'is rw, also is rw and readonly go with the role into roles, puns and classes', (|((RW, Also-RW, RW-up, Also-RW-up, RW-C, RW-D, Also-C, Also-D) X True), |((Plain-R, Plain-up, Plain-C, Plain-D) X False)), -> $p { my \t = $p[0]; my $rw = $p[1]; my $o = t.new(r => 41, ro => 12); my $e = exception-of({ $o.r++ }); ('rw' => $e.defined === !$rw && $o.r == ($rw ?? 42 !! 41), 'readonly' => throws-a({ $o.ro++ }) && $o.ro == 12) };

done-laws;
