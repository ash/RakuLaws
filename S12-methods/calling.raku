# Laws behind roast/S12-methods/calling_syntax.t, syntax.t, instance.t, accessors.t, chaining.t, class-and-instance.t,
# indirect_notation.t, method-vs-sub.t, lvalue.t, attribute-params.t, topic.t, typed-attributes.t and parallel-dispatch.t
# Not covered: the parse errors (`Foo->new`, `.doit ()`), which are examples of syntax.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints   = flat small-ints(:max(10)), ints(:n(40));
my @values = flat @ints, strings(:n(40)), small-rats(:n(20)), True, 2.5e0;
my @lists  = int-lists(:n(80));

class Thing { has $.v is rw; has @.l; has %.h; method id($x) { $x }; method pair($a, $b, :$sep = '|') { "$a$sep$b" }; method none { $!v }; method rest($a, *@r, *%n) { ($a, @r.List, %n.Map) }; method add($n) { $!v += $n; self }; method set($n) { $!v = $n; self }; method me { self } }

# Every way to write one call.
law 'the ways to write a call with arguments are one call', pairs-of(@values, @values), -> $a, $b { my $o = Thing.new; my $want = "$a-$b"; my $name = 'pair'; my $code = Thing.^lookup('pair'); my $part = 'ir';
    ('.m()' => same-str($o.pair($a, $b, sep => '-'), $want), '.m:' => same-str(($o.pair: $a, $b, sep => '-'), $want), 'm $o:' => same-str((pair $o: $a, $b, sep => '-'), $want), 'm($o:)' => same-str(pair($o: $a, $b, :sep<->), $want), '."m"' => same-str($o."pair"($a, $b, sep => '-'), $want), '."$name"' => same-str($o."$name"($a, $b, sep => '-'), $want),
     'built name' => same-str($o."pa$part"($a, $b, sep => '-'), $want), '.$code' => same-str($o.$code($a, $b, sep => '-'), $want), 'as a sub' => same-str($code($o, $a, $b, sep => '-'), $want), 'capture' => same-str($o.pair(|\($a, $b, sep => '-')), $want), 'hash and list' => same-str($o.pair(|($a, $b), |%(sep => '-')), $want), 'named first' => same-str($o.pair(sep => '-', $a, $b), $want)) };
law 'a call with no arguments: with parentheses, without, by name', @values, -> $x { my $o = Thing.new(v => $x); my $n = 'none'; same($o.none, $x) && same($o.none(), $x) && same($o."$n"(), $x) && same((none $o:), $x) && same($o.\ none, $x) && same($o .none, $x) };
law 'on the topic',                                @values, -> $x { given Thing.new(v => $x) { same(.none, $x) && same(.id($x), $x) && same((.id: $x), $x) && same($_.&{ .v }, $x) } };
law '.&sub calls the sub with the invocant first', pairs-of(@values, @values), -> $a, $b { my sub join2($x, $y = 'no', :$z = '') { "$x,$y$z" }; my &anon = { "<$_>" }; same-str($a.&join2, "$a,no") && same-str($a.&join2($b), "$a,$b") && same-str($a.&join2($b, z => '!'), "$a,$b!") && same-str($a.&anon, "<$a>") && same-str($a.&{ "($^q)" }, "($a)") };
law 'an anonymous method called with .$',          @values, -> $x { my $m = method ($y = 1) { (self, $y) }; my $o = Thing.new(v => $x); $o.$m[0] === $o && same($o.$m($x)[1], $x) && same((anon method named { self.v })($o), $x) && $x.$m[0] === $x };
law 'a slurpy method',                             pairs-of(@values, @lists), -> $x, $l { my $got = Thing.new.rest($x, |$l, k => $x); same($got[0], $x) && alike($got[1], $l.List) && alike($got[2], Map.new((k => $x))) };
law 'a call to a name that does not exist throws and names it', words-domain(:n(40)), -> $w { my $n = "no-$w"; my $e = exception-of({ Thing.new."$n"() }); $e ~~ X::Method::NotFound && same-str($e.method, $n) && same-str($e.typename, 'Thing') && throws-a({ $w."$n"() }, X::Method::NotFound) };
law '.? on a missing method is Nil, on one that is there the call', @values, -> $x { my $o = Thing.new(v => $x); $o.?nosuch === Nil && $o.?"nosuch"(1) === Nil && same($o.?none, $x) && same($o.?id($x), $x) };
law 'a method and a sub of one name do not meet', @values, -> $x { my sub id($v) { "sub $v" }; my $o = Thing.new; same-str(id($x), "sub $x") && same($o.id($x), $x) && same(id($o: $x), $x) && same-str($x.&id, "sub $x") };

# Chaining, class and instance.
law 'a chain of calls that return self works on one object', int-lists(:n(60)), -> $l { my $o = Thing.new(v => 0); my $end = $o; $end = $end.add($_) for $l.list; $end === $o && equal($o.v, $l.sum) && $o.set(3).add(4).me === $o && equal($o.v, 7) };
law 'a method without attributes works on the type object, with them it throws', @values, -> $x { same(Thing.id($x), $x) && Thing.me === Thing && throws-a({ Thing.none }) };
law 'Type:U and Type:D invocants choose the candidate, or refuse', @ints, -> $x { my class C { has $.b = 7; multi method which(::?CLASS:U: $v) { "U$v" }; multi method which(::?CLASS:D: $v) { "D$v" }; method inst(C:D $me: $v) { $me.b + $v }; method type(C:U: $v) { $v } };
    ('U' => same-str(C.which($x), "U$x"), 'D' => same-str(C.new.which($x), "D$x"), 'instance only' => equal(C.new.inst($x), 7 + $x) && throws-a({ C.inst($x) }, X::Parameter::InvalidConcreteness), 'type only' => equal(C.type($x), $x) && throws-a({ C.new.type($x) }, X::Parameter::InvalidConcreteness)) };
law 'my and our methods are not in the method table', @values, -> $x { my class C { my method hidden($v) { $v }; our method shared($v) { $v }; method call($v) { hidden(self, $v) } }; same(C.call($x), $x) && throws-a({ C.hidden($x) }, X::Method::NotFound) && throws-a({ C.shared($x) }, X::Method::NotFound) && same(C::<&shared>(C, $x), $x) };
law 'the topic in a method: the invocant only when it is named $_', @values, -> $x { my class C { has $.v; method plain { $_ }; method topic($_:) { .v } }; my $o = C.new(v => $x); my $seen; { $_ = 'outer'; $seen = $o.plain }; !$seen.defined && same($o.topic, $x) };

# $.x, @.x, %.x and self.
law '$.l is one item, @.l flattens, %.h is a hash', @lists, -> $l { my class C { has @.l; has %.h; method item-count { my $n = 0; $n++ for $.l; $n }; method list-count { my $n = 0; $n++ for @.l; $n }; method hash-count { my $n = 0; $n++ for %.h; $n }; method args { $.l2(1, 2) }; method l2($a, $b) { $a + $b }; method colon { $.l2: 3, 4 } }; my %h = $l.map({ "k$_" => 1 }); my $o = C.new(l => $l.list, :%h);
    ('$.' => equal($o.item-count, 1), '@.' => equal($o.list-count, $l.elems), '%.' => equal($o.hash-count, %h.elems), '$.m(args)' => equal($o.args, 3), '$.m: args' => equal($o.colon, 7)) };
law 'a qualified accessor can be assigned',        pairs-of(@values, @values), -> $a, $b { my $o = Thing.new(v => $a); $o.Thing::v = $b; same($o.v, $b) };

# Attributes as parameters; lvalue methods.
law 'an attribute as a parameter takes the argument', pairs-of(@values, @lists), -> $x, $l { my class A { has $.s; has @.a; has %.h; has int $!i; method s1($!s) { 's' }; method s2(:$!s) { 'n' }; method a1(@!a) { 'a' }; method a2(*@!a) { 'sa' }; method h1(%!h) { 'h' }; method h2(*%!h) { 'sh' }; method i1($!i) { $!i + 1 } };
    my $o = A.new; my %h = k => $x; my $ret = $o.s1($x); my $s = $o.s; my $o2 = A.new; $o2.s2(s => $x); my $a1 = do { $o.a1([|$l]); $o.a.List }; my $a2 = do { $o2.a2(|$l); $o2.a.List }; $o.h1(%h); $o2.h2(|%h);
    ('returns' => $ret eq 's', 'positional' => same($s, $x), 'named' => same($o2.s, $x), 'array' => alike($a1, $l.List), 'slurpy array' => alike($a2, $l.List), 'hash' => alike($o.h.Hash, %h), 'slurpy hash' => alike($o2.h.Hash, %h), 'native' => equal($o.i1($l.elems), $l.elems + 1)) };
law 'an is rw method returns the container it names', pairs-of(@values, @values), -> $a, $b { my class L { has $.p; has @.q; method explicit is rw { return-rw $!p }; method implicit is rw { $!p }; method plain { $!p }; method elem($i) is rw { @!q[$i] } }; my $o = L.new(p => $a); $o.explicit = $b; my $one = $o.p; $o.implicit = $a; my $two = $o.p; $o.elem(2) = $b;
    ('return-rw' => same($one, $b), 'last value' => same($two, $a), 'element' => same($o.q[2], $b) && $o.q.elems == 3, 'not rw' => throws-a({ $o.plain = $b }), 'temp' => do { { temp $o.implicit = $b }; same($o.p, $a) }) };

# Hyper method calls.
law '».m calls the method on each, in place order', @lists, -> $l { my @o = $l.map({ Thing.new(v => $_) }); my $name = 'id';
    ('values' => alike(@o».v.List, $l.List), 'arguments' => alike(@o».id(5).List, (5 xx $l.elems).List), 'by name' => alike(@o»."$name"(6).List, (6 xx $l.elems).List), 'changes' => alike(do { @o».add(1); @o.map(*.v).List }, $l.map(* + 1).List), '>>' => alike(@o>>.v.List, @o».v.List),
     '».?' => alike(@o».?v.List, @o».v.List) && @o».?nosuch.elems == $l.elems, '».&' => alike($l».&{ $_ * 2 }.List, $l.map(* * 2).List), '».missing' => !$l || throws-a({ @o».nosuch })) };
law '».=m changes the elements in place',          @lists, -> $l { my @a = $l.list; @a».=abs; alike(@a.List, $l.map(*.abs).List) };
law '».+m and ».*m give a list for each',          @lists, -> $l { my class P { has $.v; method d($n) { $!v * $n } }; my class K is P { method d($n) { $.v * $n + 1 } }; my @o = $l.map({ K.new(v => $_) }); alike(@o».+d(2).map(*.List).List, $l.map({ ($_ * 2 + 1, $_ * 2) }).List) && alike(@o».*d(2).map(*.List).List, @o».+d(2).map(*.List).List) && @o».*nosuch.map(*.elems).sum == 0 };

law 'a native attribute as a parameter, by position and by name', pairs-of((-300 .. 300).list, (-9 .. 9).list), -> $i, $k { my $n = $i / 8e0; my class C { has int $!i; has num $!n; has str $!s; method pi($!i) { }; method pn($!n) { }; method ps($!s) { }; method ni(:$!i) { }; method nn(:$!n) { }; method ns(:$!s) { }; method all { ($!i + 0, $!n + 0e0, $!s ~ '') } };
    my $o = C.new; $o.pi: $i; $o.pn: $n; $o.ps: "$k"; my $p = C.new; $p.ni: i => $i; $p.nn: n => $n; $p.ns: s => "$k"; alike($o.all, ($i, $n, "$k")) && alike($p.all, ($i, $n, "$k")) };
class Counts { has $.count is rw; trusts GLOBAL; method !up { $!count++ }; method hyper(@o) { @o»!Counts::up }; method ascii(@o) { @o>>!Counts::up } }
law '».! and >>.! call a private method on each object', @lists, -> $l { my @o = $l.map({ Counts.new(count => $_) }); my $was = [|Counts.hyper(@o)]; my $one = [@o.map(*.count)].List; my $again = [|Counts.ascii(@o)]; my $two = [@o.map(*.count)].List; my $out = [|@o»!Counts::up];
    ('results' => alike($was.List, $l.List) && alike($again.List, $l.map(* + 1).List), 'changed' => alike($one, $l.map(* + 1).List) && alike($two, $l.map(* + 2).List), 'from outside, when trusted' => alike($out.List, $l.map(* + 2).List) && alike(@o.map(*.count).List, $l.map(* + 3).List)) };
law 'a method nobody has: ».* gives an empty list for each, ».+ throws', @lists.grep(*.elems).List, -> $l { my @o = $l.map({ Thing.new(v => $_) }); alike(@o».*not-here.map(*.List).List, (() xx $l.elems).List) && alike(@o>>.*not-here.map(*.List).List, (() xx $l.elems).List) && throws-a({ @o».+not-here }, X::Method::NotFound) && throws-a({ @o>>.+not-here }, X::Method::NotFound) };
law '».$(code) and ».&(code) call the code with each element', @lists, -> $l { my &f = * + 42; my $want = $l.map(* + 42).List; alike($l.list».$(* + 42).List, $want) && alike($l.list».&(* + 42).List, $want) && alike($l.list».$(&f).List, $want) && alike($l.list».&f.List, $want) };
law 'a method in a variable is called even when it has the name of a macro', @values, -> $x { my class C { has $.v; method WHAT { 'mine' } }; my $o = C.new(v => $x); my $meth = method { self.v }; my $what = anon method WHAT { ('called', self.v) }; same($o.$meth, $x) && $o.$what[0] eq 'called' && same($o.$what[1], $x) && $o."WHAT"() eq 'mine' && $o.WHAT === C };
my @things = (3 => (Int, Numeric, Real, Cool, Any, Mu), 2.5 => (Rat, Numeric, Real, Cool, Any), 2e0 => (Num, Numeric, Real, Cool), 'a' => (Str, Stringy, Cool, Any), (1, 2) => (List, Positional, Iterable, Cool), %(a => 1) => (Hash, Associative, Map, Iterable),
    (sub ($x) { $x }) => (Sub, Routine, Block, Code, Callable), (-> $x { $x }) => (Block, Code, Callable), (method { 1 }) => (Method, Routine, Code, Callable), / a / => (Regex, Method, Routine, Code), (1 .. 2) => (Range, Positional, Iterable));
law 'the type of a value is its class, and matches the parents and roles of that class', @things, -> $p { my $v = $p.key; my @t = $p.value.list; ('class' => $v.WHAT === @t[0], 'the type matches' => so(@t.map({ $v.WHAT ~~ $_ }).all), 'the value too' => so(@t.map({ $v ~~ $_ }).all), 'nothing else' => $v.WHAT !~~ Exception && $v.WHAT !~~ Failure) };
law 'the number of a type object is 0, with a warning', (Match, Int, Str, Rat, Num, Cool, Any), -> \t { my $warned = 0; my $n; { $n = +t; CONTROL { when CX::Warn { $warned++; .resume } } }; $n == 0 && ($warned > 0) };

done-laws;
