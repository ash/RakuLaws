# Laws behind roast/S12-class/basic.t, anonymous.t, lexical.t, namespaced.t, instantiate.t, literal.t, type-object.t,
# stubs.t, declaration-order.t, self-inheritance.t, attributes.t, attributes-required.t, parent_attributes.t, rw.t,
# magical-vars.t and interface-consistency.t
# Not covered: the run-the-compiler tests of stubs.t, and the parse errors of type adverbs in basic.t.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(10)), ints(:n(30));
my @values = flat @ints, strings(:n(40)), small-rats(:n(20)), True, 2.5e0;
my @names  = (^8).map({ ('A' .. 'Z').list[rnd(26)] ~ (^(2 + rnd(5))).map({ one-of(['a' .. 'z']) }).join ~ 'Zz' }).unique.list;

# Type objects and instances.
class Plain { has $.x; method m { 42 } }
class Plain::Inner { method m { 'inner' } }
law 'a type object: undefined, named, and its own WHAT', (Plain, Plain::Inner, Int, Str, Any, Mu, Array, Rat, Grammar), -> \t { my $n = t.^name; my $short = $n.split('::').tail;
    ('undefined' => !t.defined, 'WHAT' => t.WHAT === t, 'gist' => same-str(t.gist, "($short)"), 'raku' => same-str(t.raku, $n), 'false' => !t) };
law 'the string of a type object is empty, with a warning', (Plain, Int, Any, Array), -> \t { my $warned = 0; my $s; { $s = t.Str; CONTROL { when CX::Warn { $warned++; .resume } } }; same-str($s, '') && equal($warned, 1) };
law 'an instance is defined, true, of its class, and not another instance', @values, -> $x { my $p = Plain.new(:$x); my $q = Plain.new(:$x);
    ('defined' => $p.defined, 'true' => ?$p, 'WHAT' => $p.WHAT === Plain, 'isa' => $p.isa(Plain) && $p.isa('Plain') && !$p.isa('Nope'), 'smartmatch' => $p ~~ Plain && $p !~~ Plain::Inner, 'itself' => $p === $p, 'another' => $p !=== $q, 'eqv' => $p eqv $q) };
law '.raku of an instance is the code that makes it', @values[^30], -> $x { my class One { has $.x; has $.y; has $!hidden = 1 }; my $o = One.new(:$x, y => 'b'); my $copy = EVAL $o.raku; same($copy.x, $x) && same($copy.y, 'b') && $copy ~~ One };
law 'eqv of objects is eqv of their attributes',   pairs-of((-3 .. 3).list, (-3 .. 3).list, :n(100)), -> $a, $b { (Plain.new(x => $a) eqv Plain.new(x => $b)) === ($a eqv $b) };

# Classes from generated source.
law 'a class declared by name is found by that name, and a new one each time', @names, -> $n { my $c = EVAL "my class $n \{ method who \{ '$n' \}; method again \{ {$n} \} \}"; my $d = EVAL "my class $n \{ \}";
    ('name' => same-str($c.^name, $n), 'gist' => same-str($c.gist, "($n)"), 'method' => same-str($c.new.who, $n), 'inside' => $c.again === $c, 'distinct' => $c !=== $d) };
law 'a name in two blocks is two classes; outside the block it is unknown', @names, -> $n { my ($a, $b) = EVAL "(do \{ my class $n \{ method v \{ 1 \} \}; $n \}, do \{ my class $n \{ method v \{ 2 \} \}; $n \})";
    ('two' => $a !=== $b && $a.v == 1 && $b.v == 2, 'outside' => throws-a({ EVAL "\{ my class $n \{ \} \}; $n.new" }, X::Undeclared::Symbols)) };
law 'a nested class is reached through the outer name only', @names, -> $n { my ($in, $out) = EVAL "my class Outer \{ class $n \{ method v \{ 'in' \} \}; method v \{ 'out' \}; method get \{ $n \} \}; (Outer::$n, Outer)";
    ('in' => $in.v eq 'in', 'out' => $out.v eq 'out', 'the same' => $out.get === $in, 'name' => same-str($in.^name, "Outer::$n"), 'alone' => throws-a({ EVAL "my class Outer2 \{ class $n \{ \} \}; $n.new" }, X::Undeclared::Symbols)) };
law 'redeclaring a class is an error, a stub may be filled in once', @names, -> $n {
    ('twice' => throws-a({ EVAL "my class $n \{ \}; my class $n \{ \}" }, X::Redeclaration), 'stub' => (EVAL "my class $n \{ ... \}; my \$early = $n; my class $n \{ method v \{ 5 \} \}; \$early.v") == 5) };
law 'every kind of stub has to be defined in the end', (<... ??? !!! …> X <class role>).map(*.List).list, -> $yada, $kind {
    ('filled' => ?(try { EVAL "my $kind Foo \{ $yada \}; my $kind Foo \{ \}; 1" }), 'left' => ($kind eq 'role' || throws-a({ EVAL "my $kind Foo \{ $yada \}" }, X::Package::Stubbed))) };
law 'a class needs a declared parent, and not itself', @names, -> $n {
    ('unknown' => throws-a({ EVAL "my class C is $n \{ \}" }, X::Inheritance::UnknownParent), 'later' => throws-a({ EVAL "my class C is $n \{ \}; my class $n \{ \}" }, X::Inheritance::UnknownParent),
     'itself' => throws-a({ EVAL "my class $n is $n \{ \}" }, X::Inheritance::SelfInherit), 'in order' => ?(try { EVAL "my class $n \{ \}; my class C is $n \{ \}; 1" })) };
law 'an undeclared class name is an error that mentions it', @names, -> $n { my $e = exception-of({ EVAL "$n.new" }); $e ~~ X::Undeclared::Symbols && $e.message.contains($n) };

# Anonymous classes.
law 'an anonymous class has methods, attributes and parents like any other', @values, -> $x { my $c = class { has $.v; method twice { ($!v, $!v) } }; my $d = class :: is Plain { }; my $o = $c.new(v => $x);
    ('attribute' => same($o.v, $x), 'method' => equal($o.twice.elems, 2), 'isa' => $o ~~ $c, 'parent' => $d ~~ Plain && $d.new(:$x).m == 42, 'inherited attribute' => same($d.new(:$x).x, $x)) };
law 'two anonymous classes are never the same class', [1], -> $ { (class { }) !=== (class { }) };
law 'an anonymous class converts as its methods say', pairs-of(strings(:n(40)), @ints), -> $s, $n { my $o = (class { method Stringy { $s }; method Str { $s }; method Numeric { $n }; method Bool { $n %% 2 } }).new;
    ('~' => same-str(~$o, $s), '+' => equal(+$o, $n), '?' => ?$o === ($n %% 2), 'in a string' => same-str("<$o>", "<$s>"), 'arithmetic' => equal($o + 1, $n + 1)) };

# is required.
class Needs { has $.x is required; has $.why is required('because'); has @.a; has $.late = 5 }
law 'new throws exactly when a required attribute is missing', (^8).list, -> $bits { my %args; %args<x> = 1 if $bits +& 1; %args<why> = 2 if $bits +& 2; %args<late> = 3 if $bits +& 4;
    my $e = exception-of({ Needs.new(|%args) }); my $complete = ($bits +& 3) == 3;
    ('throws' => $e.defined !== $complete, 'type' => $complete || $e ~~ X::Attribute::Required, 'why' => ($bits +& 3) != 1 || same-str($e.why, 'because')) };
law 'a required array or hash is satisfied by any value, also an empty one', int-lists(:n(40)), -> $l { my class R { has @.a is required; has %.h is required }; my %h = $l.map({ "k$_" => 1 });
    my $o = R.new(a => $l.list, h => %h); alike($o.a.List, $l.List) && alike($o.h, %h) && throws-a({ R.new(a => $l.list) }, X::Attribute::Required) && throws-a({ R.new(h => %h) }, X::Attribute::Required) };
law 'required is checked before a default that reads the attribute runs', @ints, -> $x { my $ran = 0; my class S { has Int:D $.x is required; has Int:D $.y = do { $ran++; self.x + 1 } };
    equal(S.new(:$x).y, $x + 1) && equal($ran, 1) && throws-a({ S.new }, X::Attribute::Required) && equal($ran, 1) };
law 'a where on an attribute is checked in new and on assignment', @ints, -> $x { my class W { has Int $.x is rw where * > 0 = 1 }; my $o = W.new;
    ('new' => ?(try { W.new(:$x); 1 }) === ($x > 0), 'assign' => ?(try { $o.x = $x; 1 }) === ($x > 0), 'kept' => equal($o.x, $x > 0 ?? $x !! 1)) };
law 'has T $.a .= new(args) makes a T',            @values, -> $x { my class C { has Plain $.p .= new(:$x) }; C.new.p ~~ Plain:D && same(C.new.p.x, $x) && C.new.p !=== C.new.p };

# is rw and is readonly on the class.
law 'is rw on a class is is rw on each attribute not marked readonly', pairs-of(@values, @values), -> $a, $b { my class W is rw { has $.p; has $.q is readonly }; my class Also { has $.p; has $.q is readonly; also is rw };
    my @got = (W, Also).map(-> \t { my $o = t.new(p => $a, q => $a); $o.p = $b; my $refused = !(try { $o.q = $b; 1 }); ($o.p, $o.q, $refused) }).eager;
    ('W' => same(@got[0][0], $b) && same(@got[0][1], $a) && @got[0][2], 'also' => same(@got[1][0], $b) && same(@got[1][1], $a) && @got[1][2]) };

# self, $?CLASS and friends.
class Me { method s { self }; method named($me:) { $me }; method c { $?CLASS }; method cc { ::?CLASS }; method p { $?PACKAGE }; method call { self.s } }
class MySelf is Me { method s { (self, 'child') } }
law 'self is the invocant, $?CLASS the class of the source', [1], -> $ { my $m = Me.new; my $k = MySelf.new;
    ('self' => $m.s === $m, 'named' => $m.named === $m && $k.named === $k, 'type object' => Me.s === Me, 'class' => $m.c === Me && $m.cc === Me && $m.p === Me, 'inherited' => $k.c === Me, 'virtual' => $k.call[1] eq 'child') };
law 'self cannot be assigned and does not exist outside a method', [1], -> $ { throws-a({ EVAL 'my class C { method f { self = 5 } }; C.new.f' }) && throws-a({ EVAL 'self' }, X::Syntax::Self::WithoutObject) && throws-a({ EVAL 'my class C { has $.b; sub f { $.b } }' }, X::Syntax::NoSelf) };

# Every method takes unknown named arguments, a sub does not.
law 'a method ignores named arguments it does not know', pairs-of(@values, words-domain(:n(30))), -> $x, $k { my class C { method plain($a) { $a }; method all($a, *%h) { %h }; multi method many(Int $a) { 'int' }; multi method many($a) { 'any' } }; my sub s($a) { $a }; my %extra = "n$k" => $x;
    ('ignored' => same(C.plain($x, |%extra), $x), 'collected' => alike(C.all($x, |%extra), %extra), 'multi' => C.many($x, |%extra) eq ($x ~~ Int ?? 'int' !! 'any'), 'a sub does not' => throws-a({ s($x, |%extra) })) };
law 'the signature of a method shows *%_ unless it has its own', [1], -> $ { my class C { method a($x) { }; method b($x, *%own) { } }; C.^lookup('a').signature.raku.contains('*%_') && !C.^lookup('b').signature.raku.contains('*%_') };

table 'object-raku', @values[^60], -> $x { (class Shown { has $.x; has @.l; has $!p }).new(:$x, l => ($x,)).raku };
done-laws;
