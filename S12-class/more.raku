# More laws behind roast/S12-class: names, hidden and hides, augment, clone, accessors with ++; the programs with one answer each are in cases.raku
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
use MONKEY-TYPING;

my @ints   = flat (0, 1, -1), ints(:n(20));
my @values = flat @ints, strings(:n(20)), small-rats(:n(10)), True;
my @lists  = int-lists(:n(40));
# Names.
law 'the .raku of a class is its name, of an object of a class with no attributes name.new', <Cafoo Zed Long::Name A::B::C>, -> $n { my $c := EVAL "my class $n \{ \}; $n"; ('class' => same-str($c.raku, $n), 'object' => same-str($c.new.raku, "$n.new"), 'isa by ::' => EVAL("my class $n \{ \}; {$n}.new.isa(" ~ '::' ~ $n ~ ')') === True) };
law 'new on a string makes a string, whatever class it names', ('Foo', 'Int', 'Any', ''), -> $s { my class Foo { }; $s.new.WHAT === Str && same-str($s.new.WHAT.gist, '(Str)') && same-str($s.new, '') };
law 'a class that is itself, by is, by also is or through its stub, is refused, and the message names it', (<Cafoo Zed> X ('class N is N { }', 'class N { also is N }', 'class ::N { ... }; class N is ::N { }')).map(*.List).List, -> $n, $form { my $c = $n ~ $++; my $e = exception-of { EVAL $form.subst(/ <|w> N <|w> /, $c, :g) }; $e.defined && $e.message.contains($c) && so $e.message ~~ /'cannot inherit from itself'/ };
law 'the error of an unknown class in a package says the whole name', <NoSuch::Subclass Nope::Nope>, -> $n { my $e = exception-of { EVAL "$n.new()" }; $e.defined && $e.message.contains($n) };
law 'a method of a package that was never declared dies, though a class beside it was', <Romeo Verona::Streets>, -> $p { throws-a({ EVAL "my class {$p}::Tango \{ \}; {$p}::Juliet.rt64686" }) };

law 'a clone of an object is of all the classes the object is', @values, -> $x { my class P { has $.v }; my class C is P { }; my $c = C.new(v => $x).clone; $c ~~ C && $c ~~ P && $c.isa(C) && $c.isa(P) && same($c.v, $x) && P.new.clone !~~ C };
law 'a uint8 attribute with a Proxy beside its accessor', (0, 66, 128, 255), -> $x { my class A { has uint8 $.i = 0xFF; method ii is rw { Proxy.new(FETCH => -> $ { $!i }, STORE => -> $, $_ { $!i = $_ }) } }; my $a = A.new; my $start = ($a.i, $a.ii + 0); my $said = ($a.ii = $x) + 0; alike($start, (255, 255)) && equal($said, $x) && equal($a.i, $x) && equal($a.ii, $x) };
law '++ and -- on accessors: allowed by is rw on the class, refused without', @ints, -> $x { my class Ro { has $.v }; my class Rw is rw { has $.v; has $.n }; my $r = Ro.new(v => $x); my $w = Rw.new(v => $x); $w.v++; $w.n++; my $up = $w.v; $w.v--; $w.v--;
    ('refused' => throws-a({ $r.v++ }) && throws-a({ $r.v-- }) && equal($r.v, $x), 'up' => equal($up, $x + 1), 'down' => equal($w.v, $x - 1), 'from nothing' => equal($w.n, 1)) };

# hidden and hides.
law 'is hidden: no *%_, unknown names are refused, and deferral passes over the class', (0, 1, 42), -> $x { my class Foo { our &m1 = method m1($a) { 1 } }; my class Bar is Foo is hidden { our &m1 = method m1($a) { 2 } }; my class Baz is Bar { method m1($a) { nextsame } }; my class Plain is Foo { method m1($a) { 4 } }; my class Faz hides Plain { method m1($a) { nextsame } };
    ('plain' => equal(Foo.new.m1($x, :x<1>, :y<2>), 1), 'refused' => throws-a({ Bar.new.m1($x, :x<1>, :y<2>) }), 'without names' => equal(Bar.new.m1($x), 2), 'signature' => !&Bar::m1.signature.raku.contains('*%_') && &Foo::m1.signature.raku.contains('*%_'), 'passes over' => equal(Baz.new.m1($x), 1), 'hides' => equal(Faz.new.m1($x), 1)) };
law 'a method with *%_ of its own before *@_, and Grammar.parse with a name it does not know', (0, 1, 5), -> $n { my class C { method foo(*%_, *@_) { @_.elems ~ '/' ~ %_.elems } }; my grammar G { rule TOP { . } }; same-str(C.new.foo(|(1 xx $n), :a, :b), "$n/2") && same-str(C.new.foo, '0/0') && same-str(~G.parse('f', :subclass_arg_to_ignore), 'f') };

# augment.
augment class Array { method law-there { 'array' ~ self.elems } }
augment class Hash  { method law-there { 'hash' ~ self.elems } }
law 'a method added to Array or Hash is there on empty and full ones, named, bare and in a scalar', @lists, -> $l { my @e; my @a = $l.list; my %e; my %h = $l.map({ "k$_" => $_ }); my $item = [|$l]; my $hash = $%h; my $n = 'array' ~ $l.elems; my $m = 'hash' ~ %h.elems;
    ('empty' => @e.law-there eq 'array0' && %e.law-there eq 'hash0' && [].law-there eq 'array0', 'named' => same-str(@a.law-there, $n) && same-str(%h.law-there, $m), 'bare' => same-str([|$l].law-there, $n) && same-str({ foo => 'bar' }.law-there, 'hash1'), 'scalar' => same-str($item.law-there, $n) && same-str($hash.law-there, $m)) };
law 'a method .value on a pair, bare and in a variable', strings(:n(20)), -> $s { my $p = :key($s); same-str((:key($s)).value, $s) && same-str($p.value, $s) && same-str((:key<value>).value, 'value') };
law 'the message about a stub that stayed a stub lists it', <Aa Stub::Bb>, -> $n { my $e = exception-of { EVAL "class $n \{ ... \}; $n.WHAT" }; $e ~~ X::Package::Stubbed && same-str($e.message, "The following packages were stubbed but not defined:\n    $n") };

law '$.v in a sub of the class is X::Syntax::NoSelf, in a method it is the attribute', ('$.v', '@.v', '"text $.v"', '{ $.v }()', '$.v + 1'), -> $use { throws-a({ EVAL "my class C \{ has \$.v; sub bomb \{ $use \} \}" }, X::Syntax::NoSelf) && EVAL("my class C \{ has \$.v; method fine \{ $use \} \}; C.new(v => 5).fine").defined };

# What an object is, whatever its class declares.
my @bodies = '', 'has $.bar;', 'has $.bar = "baz";', 'has $.bar is rw;', 'has $!bar;', 'has $!bar = "baz";', 'has $.tail is rw; has @.legs; has $!brain; method set_legs(*@legs) { @.legs = @legs }; method inc_brain () { $!brain++ }', 'has $.name; method describe() { "flavour" }',
    'has $.bar is rw; has $.baz is rw; has $!hidden; submethod BUILD(:$!bar, :$!baz, :$!hidden) {}; method get_hidden() { $!hidden }', 'has $.bar is rw; has $!hidden; has $.baz; submethod BUILD (:$!hidden, :$!bar = 10, :$!baz?) { $!baz = 5; }', 'has $.bar is rw; has $.baz is rw; submethod BUILD (:$!bar = 10, :$!baz?) { $!baz = 9; return; }',
    'has $.a; has $.b; submethod BUILD(:$foo, :$bar) { $!a = $foo; $!b = $bar; }', 'has $.a; has $.b; submethod BUILD($self: :$foo, :$bar) { $!a = $foo; $!b = $bar; }', 'has $.v; submethod BUILD (Str :$value) { $!v = $value; }', 'has $.v; submethod TWEAK { $!v = 1 }', 'method new { self.bless }';
my @made = @bodies.kv.map(-> $i, $body { $("Obj$i", $body, EVAL("my class Obj$i \{ $body \}; Obj$i")) }).List;
law 'an object is defined and of its class, whatever the class declares and new is given', pairs-of(@made, (%(), %(bar => 1), %(bar => 1, hidden => 3), %(value => 'bar'), %(foo => 'c', bar => 'd')), :n(80)), -> $class, $args { my ($n, $body, $c) = $class.list; my ($o, $p) = $body.contains('method new') ?? ($c.new, $c.new) !! ($c.new(|$args), $c.new(|$args));
    ('~~' => $o ~~ $c, 'isa' => $o.isa($c) && $o.isa($n) && !$o.isa('Nope'), 'WHAT' => $o.WHAT === $c, 'defined' => $o.defined && !$c.defined, 'another' => $o !=== $p, 'raku' => $o.raku.starts-with("$n.new")) };
law 'a class with a longer name is no child of the shorter one, unless it says so', <Foo A::B One::Two::Three X::Law>, -> $n { my ($outer, $inner, $child) = EVAL "class $n\::L \{ method m \{ 'outer' \} \}; class $n\::L::In \{ method m \{ 'inner' \} \}; class $n\::L::Ch is $n\::L \{ method n \{ 'child' \} \}; ($n\::L, $n\::L::In, $n\::L::Ch)"; my $i = $inner.new; my $c = $child.new;
    ('its own' => $i ~~ $inner && $i.isa($inner) && $i.defined, 'not of the outer' => !$i.isa($outer) && $i !~~ $outer && !$inner.isa($outer) && $i.m eq 'inner', 'child' => $c ~~ $child && $c ~~ $outer && $child.isa($outer) && $child.isa($child) && !$outer.isa($child), 'HOW' => ?$child.HOW.isa($child, $outer) && ?$child.HOW.isa($child, $child) && !$inner.HOW.isa($inner, $outer), 'inherited and own' => $c.m eq 'outer' && $c.n eq 'child') };
law 'the declaration of a class is the class, and a variable of the class starts as it', <Named Long::Named>, -> $n { my ($x, $c, $o, $v, $w) = EVAL "my \$x = my class $n \{ method m \{ 3 \} \}; my $n \$v; my $n \$w .= new; (\$x, $n, (my class {$n}B \{ \}).new ~~ {$n}B:D, \$v, \$w)";
    ('declaration' => $x === $c && $x.new.m == 3, 'in ( )' => $o === True, 'variable' => !$v.defined && $v === $c, '.= new' => $w.defined && $w ~~ $c) };

# Parent and child.
law 'a parent method that calls self.f gets the f of the child, on classes and on objects', @values, -> $x { my class C { method h { 42 } }; my class B is C { method g { self.f } }; my class A is B { method f { $x } }; my class AA { method i { 108 } }; my class D is A is AA { method f { 2 } };
    ('class' => same(A.g, $x) && same(A.new.g, $x), 'two levels' => A.h == 42 && D.h == 42, 'second parent' => D.i == 108, 'overridden' => D.f == 2 && D.g == 2, 'no f' => throws-a({ B.g })) };
my %run = <bar value attr bar2>.map(-> $n { $n => EVAL('my class Par-N { has $.N is rw; has $.with = 9; has $.ro = "baz" }; my class Kid-N is Par-N { has $.Nk is rw; has $.with = 10 }; -> $x { my $o = Kid-N.new; my @was = $o.N.defined, $o.N().defined, $o.Nk.defined, $o.Nk().defined; $o.N = $x; $o.Nk = $x; my $refused = !(try { $o.ro = $x; 1 }); (@was.List, $o.N, $o.N(), $o.Nk, $o.ro, $o.ro(), $o.with, Par-N.new.with, $refused, Par-N.new.N.defined) }'.subst('Nk', $n ~ "-k", :g).subst(/ N <!alpha> /, $n, :g)) });
law 'accessors of one\'s own and of the parent: undefined until set, with ( ) or without, and set when they are rw', pairs-of(%run.keys.sort.List, @values), -> $n, $x { my @r = %run{$n}($x);
    ('before' => alike(@r[0], (False, False, False, False)), 'inherited' => same(@r[1], $x) && same(@r[2], $x), 'own' => same(@r[3], $x), 'default' => same-str(@r[4], 'baz') && same-str(@r[5], 'baz'), 'default of the child' => @r[6] == 10 && @r[7] == 9, 'ro' => @r[8], 'another object' => !@r[9]) };
law 'what an inherited method returns as self is the child object, with the methods of the child', pairs-of(@values, @values), -> $x, $y { my class P { has $!priv = 23; method baz { 'P' }; method me { self }; method j { $x }; method get { $!priv } }; my class Z is P { }; my class K is P { has $!priv = 42; method baz { 'K' }; method fud { 'fud' }; method super { self.P::baz }; method j { $y }; method k { Z.new.j } }; my $o = K.new; my $name = 'me';
    ('self' => $o.me === $o && $o."$name"() === $o, 'chain' => $o.me.baz eq 'K' && $o.me.me.fud eq 'fud' && $o.me.super eq 'P', 'inside another class' => same($o.k, $x) && same($o.j, $y), 'private of the parent' => $o.get == 23 && $o.P::get == 23 && $o.me.P::get == 23) };
law 'a constructor of the child that goes through the constructor of the parent', @values, -> $x { my class A { method new { self.bless } }; my class B is A { has $.c is rw; method new { my $obj = callsame; $obj.c = $x; return $obj } }; my class C is B { }; my class N is A { has $.d = $x; method new { nextsame } };
    ('callsame' => same(B.new.c, $x) && B.new.WHAT === B, 'a child of it' => same(C.new.c, $x) && C.new.WHAT === C, 'nextsame' => same(N.new.d, $x) && N.new.WHAT === N) };
my @also = (^4).map(-> $at { my @has = 'has $.a', 'has $.b', 'has $.c'; @has.splice($at, 0, 'also is rw'); EVAL "my class C \{ {@has.join('; ')}; has \$.ro is readonly \}; C" }).List;
law 'also is rw holds for the attributes before it and after it', pairs-of((^4).List, @ints, :n(40)), -> $at, $x { my $o = @also[$at].new(a => $x, b => $x, c => $x, ro => $x); $o.a++; $o.b--; $o.c = 5;
    ('++' => equal($o.a, $x + 1), '--' => equal($o.b, $x - 1), '=' => equal($o.c, 5), 'readonly' => throws-a({ $o.ro++ }) && throws-a({ $o.ro = 1 }) && equal($o.ro, $x)) };
law 'a child of Array or Hash in a variable with @ or % has its own methods', @lists, -> $l { my class Stack is Array { method summary { self.join(', ') } }; my class Dict is Hash { method names { self.keys.sort.join(' ') } }; my @a := Stack.new; @a.push: |$l; my %h := Dict.new; %h{"k$_"} = $_ for $l.list; same-str(@a.summary, $l.join(', ')) && equal(@a.elems, $l.elems) && same-str(%h.names, $l.map({ "k$_" }).unique.sort.join(' ')) };

done-laws;
