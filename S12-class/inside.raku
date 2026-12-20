# Laws behind roast/S12-class/attributes.t, attributes-required.t, magical-vars.t, anonymous.t, augment-supersede.t, basic.t,
# extending-arrays.t, inheritance.t, namespaced.t and stubs.t: required attributes next to others, attributes inside methods,
# what $?CLASS and friends are in a role, and how packages of every kind are declared.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
use MONKEY-TYPING;

my @ints   = flat (0, 1, -1), ints(:n(40));
my @values = flat @ints, strings(:n(40)), small-rats(:n(20)), True, 2.5e0;
my @lists  = int-lists(:n(80));
my @full   = @lists.grep(*.elems).List;
my @names  = (^8).map({ ('A' .. 'Z').list[rnd(26)] ~ (^(2 + rnd(5))).map({ one-of(['a' .. 'z']) }).join ~ 'Qq' }).unique.list;

# Required attributes.
law 'a required private attribute: BUILD may give it, otherwise new throws and names it', @values, -> $x { my class A { has $!t is required; submethod BUILD(:$!t = $x) { }; method t { $!t } }; my class B { has $!t is required };
    my class C { has $.value is required; submethod BUILD { $!value } }; my $e = exception-of({ B.new }); my $f = exception-of({ C.new });
    ('default of BUILD' => same(A.new.t, $x), 'given' => equal(A.new(t => 7).t, 7), 'not given' => $e ~~ X::Attribute::Required && same-str($e.name, '$!t'), 'only read in BUILD' => $f ~~ X::Attribute::Required && same-str($f.name, '$!value')) };
law 'X::Attribute::Required names the attribute that is missing', (<$.a $!a @.a %.a $.long-name> X ('', 'Int:D ', 'Any:D ')).grep({ .[0].starts-with('$') || !.[1] }).List, -> ($name, $type) {
    my $e = exception-of({ (EVAL "my class C \{ has $type$name is required; has \$.other = 5 \}; C").new(other => 1) }); $e ~~ X::Attribute::Required && same-str($e.name, $name.subst('.', '!')) };
law 'next to a required array or hash the others keep their defaults', pairs-of(@lists, @lists), -> $l, $m { my class A { has @.b = 1, 2, 3; has @.r is required }; my class H { has %.b = a => 1, b => 2; has %.r is required }; my %h = $l.map({ "k$_" => $_ });
    ('array default' => alike(A.new(r => $m.list).b, [1, 2, 3]), 'array given' => alike(A.new(b => $l.list, r => $m.list).b, $l.Array), 'range given' => alike(A.new(b => 4 .. 6, r => ()).b, [4, 5, 6]),
     'hash default' => alike(H.new(r => {}).b, { a => 1, b => 2 }), 'hash given' => alike(H.new(b => %h, r => {}).b, %h)) };

# Attributes inside methods.
law 'a private attribute is assigned and counted up inside the class only', @ints, -> $x { my class C { has $!x; method init($v) { $!x = $v; self }; method inc { $!x++ }; method get { $!x } }; my $o = C.new.init($x); my $was = $o.get; my $old = $o.inc;
    ('assigned' => equal($was, $x), 'inc' => equal($o.get, $x + 1), 'what ++ gives' => equal($old, $x), 'outside' => throws-a({ $o.x }, X::Method::NotFound)) };
law 'has $x is has $!x with $x for short', pairs-of(@values, @values), -> $a, $b { my class C { has $x; has ($p, $q); method set($v) { $x = $v; self }; method long { $!x }; method long-set($v) { $!x = $v; self }; method short { $x }; method both($v, $w) { $p = $v; $!q = $w; ($!p, $q) } };
    ('short then long' => same(C.new.set($a).long, $a), 'long then short' => same(C.new.long-set($b).short, $b), 'a list of them' => same(C.new.both($a, $b)[0], $a) && same(C.new.both($a, $b)[1], $b), 'no accessor' => !C.can('x')) };
law 'a range past the end gives Any for what is not there; a lazy one, or one to *, stops', (([1, 2, 3], 1, 4), ([1, 2, 3], 1, 3), |triples-of(@lists, (0 .. 9).list, (0 .. 12).list)).List, -> $l, $from, $to { my @y = $l.list; my class C { has @.x; method slice($a, $b) { [@.x[$a ..^ $b]] }; method lazily($a, $b) { [@.x[lazy $a ..^ $b]] }; method all { [@.x] } }; my $o = C.new(x => @y);
    my @there = ($from ..^ $to).grep(* < @y).map({ @y[$_] }); my @want = ($from ..^ $to).map({ $_ < @y ?? @y[$_] !! Any });
    ('plain' => alike([@y[$from ..^ $to]], @want), 'lazy' => alike([@y[lazy $from ..^ $to]], @there), 'in a method' => alike($o.slice($from, $to), @want), 'lazy in a method' => alike($o.lazily($from, $to), @there), 'whole' => alike($o.all, @y), 'to the end' => alike([@y[$from .. *]], [@y.skip($from)])) };
law 'has @.a of T is a typed array attribute', pairs-of(@full, (1.5, 'b', Any)), -> $l, $bad { my class C { has @.a of Int; has @.n of int; has %.h of Int }; my $o = C.new; $o.a = $l.list; $o.n = $l.list; $o.h<a> = $l[0];
    ('values' => alike($o.a.List, $l.List) && alike($o.n.map(+*).List, $l.List), 'of' => $o.a.of === Int && $o.h.of === Int && $o.n.of === int, 'refused' => throws-a({ $o.a = 1, $bad }) && throws-a({ $o.n = 1, $bad }) && throws-a({ $o.h<b> = $bad })) };
law 'the type of an attribute is written as the role of its sigil with its element type', (<Int Str Rat Any Pair> X (<@ Positional>, <% Associative>)).List, -> ($t, $p) { my $c = EVAL "my class C \{ has $t $p[0].x; has $p[0].plain; has $t \$.s \}; C"; my @a = $c.^attributes;
    ('typed' => same-str(@a[0].type.gist, '(' ~ $p[1] ~ '[' ~ $t ~ '])'), 'plain' => same-str(@a[1].type.gist, '(' ~ $p[1] ~ ')'), 'scalar' => same-str(@a[2].type.gist, "($t)")) };

# In a role, which class is this?
role Tells { method s { self }; method c { $?CLASS }; method cc { ::?CLASS }; method r { $?ROLE }; method rr { ::?ROLE }; method p { $?PACKAGE }; method made { $?CLASS.new } }
class TellsA does Tells { method dummy { 'A' } }
class TellsB does Tells { method dummy { 'B' } }
class TellsC is TellsA { method dummy { 'C' } }
law 'in a role $?CLASS is the class it is done in, $?ROLE and $?PACKAGE the role', (TellsA, TellsB), -> \t { my $o = t.new;
    ('self' => $o.s === $o && t.s === t, '$?CLASS' => $o.c === t && $o.cc === t, 'a working class' => same-str($o.made.dummy, $o.dummy) && same-str($o.c.new.dummy, $o.dummy), '$?ROLE' => $o.r ~~ Tells && $o.r.^name eq 'Tells' && $o.rr.^name eq 'Tells',
     '$?PACKAGE' => same-str($o.p.gist, '(Tells)')) };
law 'a child has the $?CLASS of the class that does the role', (1,), -> $ { my $o = TellsC.new; $o.c === TellsA && $o.cc === TellsA && $o.s === $o && $o.made.dummy eq 'A' };

# Packages.
my @kinds = <module class role grammar>;
law 'a stub of any kind can be defined later', @kinds, -> $k { ?(try { EVAL "my $k Stub-{$k} \{ ... \}; my $k Stub-{$k} \{ sub foo \{ 1 \} \}; 1" }) && ?(try { EVAL "$k Our-{$k} \{ ... \}; $k Our-{$k} \{ sub foo \{ 1 \} \}; 1" }) };
law 'a package stub can become a package or a class', <package class>, -> $k { my $n = "Pack-$k"; ?(try { EVAL "package $n \{ ... \}; $k $n \{ sub foo \{ 1 \} \}; 1" }) };
law 'a smiley or an unknown adverb on the name in a declaration is refused', (<class role grammar> X <D U no_such_adverb foo>).List, -> ($k, $adverb) { my $e = exception-of({ EVAL "my $k Adv{$k}{$adverb}:$adverb \{ \}" }); $e ~~ X::Syntax::Type::Adverb && same-str($e.adverb, $adverb) };
law 'a type nobody declared is an error wherever it is named', (@names.head(3) X ('my $x; $x ~~ N', 'N.new', 'say N', '5 but N', 'my $x = N', '(N, 1)', 'my @a = 1, 2; @a.grep(N)')).List, -> ($n, $use) { throws-a({ EVAL $use.subst('N', $n) }, X::Undeclared::Symbols) };
law 'a rule of a grammar inside a package is called by its long name', (<class module package grammar> X strings(:n(6), :max(6))).List, -> ($k, $s) { my &m = EVAL "my $k Out \{ our grammar In \{ token as \{ a+ \} \} \}; (-> \$v \{ (Out::In ~~ Grammar, \$v ~~ /^ <Out::In::as> \$/) \})"; my $r = m($s);
    ('a grammar' => $r[0], 'a string of a' => ?m('aaa')[1], 'another' => !m('bbb')[1], 'this one' => ?$r[1] === (?$s && $s eq 'a' x $s.chars)) };
law 'augment adds to a lexical class too', @values, -> $x { my class Lex { has $.v }; augment class Lex { method b { ('b', $!v) } }; same(Lex.new(v => $x).b[1], $x) && Lex.new.b[0] eq 'b' };
law 'a child of a core class takes its own attributes in new', @values, -> $x { my class P is Parameter { has $.own }; my class E is Exception { has $.own }; my class A is Attribute { has $.own }; my class G is Grammar { has $.own }; my class Any2 is Any { has $.own };
    ('Parameter' => same(P.new(own => $x).own, $x), 'Exception' => same(E.new(own => $x).own, $x), 'Grammar' => same(G.new(own => $x).own, $x), 'Any' => same(Any2.new(own => $x).own, $x)) };
law 'two roles mixed in one after the other are both there, on an array too', pairs-of(@full, @values), -> $l, $x { my role A { has $.a = 42 }; my role B { has $.b = $x }; my $array = ([|$l] but A) but B; my $one = (1 but B) but A;
    ('a' => equal($array.a, 42) && equal($one.a, 42), 'b' => same($array.b, $x) && same($one.b, $x), 'the array' => alike($array.List, $l.List) && $one == 1) };

# Roast marks this one as not passing yet.
law 'the type object of an anonymous class is written as ()', (1,), -> $ { my $c = class { }; same-str($c.gist, '()') && same-str($c.new.WHAT.gist, '()') };

done-laws;
