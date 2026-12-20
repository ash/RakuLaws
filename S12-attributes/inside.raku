# Laws behind roast/S12-attributes/instance.t, class.t, defaults.t, delegation.t, mutators.t, native.t, recursive.t,
# trusts.t and undeclared.t: attributes used inside the methods of a class, what they start as, and where they cannot be used.
# Not covered: a trusted class reaching an attribute (not a method) as $obj!Class::attribute, which Rakudo does not have.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat (0, 1, -1), ints(:n(50));
my @values = flat @ints, small-rats(:n(20)), strings(:n(30)), True, False, 2.5e0, Int, Str, Any;
my @lists  = int-lists(:n(80));
my @full   = @lists.grep(*.elems).List;
my @int64  = @ints.grep({ -2 ** 63 <= $_ < 2 ** 63 }).List;

# The accessor.
law '.can finds the accessor of every public attribute, and no other', @values, -> $x { my class C { has $.plain; has $.default = $x; has $.rw is rw; has $!private = $x; has @.list; has %.map }; my $o = C.new;
    ('object' => so(<plain default rw list map>.map({ $o.can($_) }).all), 'class' => so(<plain default rw list map>.map({ C.can($_) }).all), 'the method' => same($o.can('default')[0]($o), $x),
     'private' => !$o.can('private') && !$o.can('nosuch'), 'empty' => !$o.plain.defined && !$o.rw.defined) };
law 'a class attribute starts with its value, on the class, on objects and on subclasses', @values, -> $x { my class C { our $.bar = $x; my $.foo = $x; has $.own }; my class D is C { };
    ('our' => same(C.bar, $x) && same(D.bar, $x), 'my' => same(C.foo, $x) && same(D.foo, $x), 'object' => same(C.new.foo, $x) && same(C.new.bar, $x) && same(D.new.foo, $x)) };
law 'in a role too, a method of the same name takes the place of the accessor', pairs-of(@values, @values), -> $a, $b { my role R { has $.v = $a; method v { $b }; method raw { $!v } }; my class C does R { };
    ('pun' => same(R.new.v, $b), 'class' => same(C.new.v, $b), 'attribute' => same(C.new.raw, $a)) };

# The value an attribute has before anything is stored.
law 'a typed attribute that is not set is its type, inside and outside', (Int, Str, Rat, Bool, Num, List, Hash, Code, Any), -> \t { my role R[::T] { has T $.pub; has T $!priv; method same { $!priv === T && $.pub === T && $!pub === T } }; my \o = R[t].new;
    ('public' => o.pub === t, 'inside' => o.same) };
law 'a typed array or hash attribute starts empty, and is of its type', (Int, Str, Rat, Any, Pair), -> \t { my role R[::T] { has T @.a is rw; has T %.h is rw; has T @!pa; has T %!ph; method pac { @!pa.elems }; method phc { %!ph.elems }; method pof { (@!pa.of, %!ph.of) } }; my $o = R[t].new;
    ('elems' => alike(($o.a.elems, $o.h.elems, $o.pac, $o.phc), (0, 0, 0, 0)), 'of' => $o.a.of === t && $o.h.of === t && $o.pof[0] === t && $o.pof[1] === t) };
class Z { has Z @.a is rw; has Z %.h is rw; has $.n }
law 'an element never set is the type object of the attribute, and one set is the object', (0 .. 20).list, -> $i { my $o = Z.new; my $was = ($o.a[$i], $o.h{"k$i"}); my $in = Z.new(n => $i); $o.a[$i] = $in; $o.h{"k$i"} = $in; my $p = Z.new; $p.a.push($in);
    ('before' => $was[0] === Z && $was[1] === Z, 'stored' => $o.a[$i] === $in && $o.h{"k$i"} === $in, 'class' => $o.a[$i].WHAT === Z && $o.h{"k$i"}.isa(Z), 'others' => $i == 0 || $o.a[0] === Z, 'push' => $p.a[0] === $in && $p.a.elems == 1) };
law 'a native attribute in a role takes its default, also mixed in with but', @int64, -> $x { my $o = 42 but role { has int $.i = $x; has num $.n = $x.Num; has str $.s = ~$x };
    ('int' => same($o.i, $x), 'num' => same($o.n, $x.Num), 'str' => same($o.s, ~$x), 'the number' => equal($o, 42)) };
law 'an attribute default sees the subs and variables inside and around its class', pairs-of(@values, @values), -> $a, $b { my sub outer { $a }; my class C { my sub inner { $b }; my $var = $b; has $.o = outer(); has $.i = inner(); has $.v = $var };
    same(C.new.o, $a) && same(C.new.i, $b) && same(C.new.v, $b) };
law 'a closure as a default runs when it is called, and not before', (0 .. 12).list, -> $n { my $ran = 0; my sub get { $ran++; 'got' }; my class C { has $.code = { get() }; has $.num = 10 };
    my @o = C.new xx 3; my $made = $ran; my $callable = so(@o.map(*.code).all ~~ Callable); my $looked = $ran; my @r = (^$n).map({ @o[$_ % 3].code.() }).eager; my $called = $ran; my $given = C.new(code => 'mine', num => 1); my $g = $given.code;
    ('new' => equal($made, 0), 'read' => $callable && equal($looked, 0), 'called' => equal($called, $n) && alike(@r.List, ('got' xx $n).List), 'given' => same-str($g, 'mine') && equal($ran, $n)) };
law 'self in a closure default is the object', pairs-of(@values, @values), -> $a, $b { my class C { has $.v; has $.cl = { self.v }; has $.again = { (self, $!v) }; has &!m = sub ($k) { (self, $k) }; method f($k) { &!m($k) } }; my $o = C.new(v => $a); my $p = C.new(v => $b);
    ('method' => same($o.cl.(), $a) && same($p.cl.(), $b), 'self' => $o.again.()[0] === $o && same($p.again.()[1], $b), 'a code attribute' => $o.f($a)[0] === $o && same($o.f($b)[1], $b)) };
law 'BUILD may name its invocant, and gets the object being made', pairs-of(@values, @values), -> $a, $b { my class C { has $.a; has $.b; has $.c; has $.me; method known { 'y' }; submethod BUILD($self: :$foo, :$bar) { $!a = $foo; $!b = $bar; $!c = $self.known; $!me = $self } }; my $o = C.new(foo => $a, bar => $b);
    ('arguments' => same($o.a, $a) && same($o.b, $b), 'method' => same-str($o.c, 'y'), 'the object' => $o.me === $o) };

# Changing attributes from inside.
class Counter { has $!n = 0; has Int $!typed = 0; has @.a is rw; has %.h is rw; has $.ro = 0;
    method inc { $!n++; ++$!typed; self }; method dec { $!n--; --$!typed; self }; method n { $!n }; method typed { $!typed }
    method take { shift @.a }; method put(@v) { @.a = @v; self }; method at($i) { @.a[$i] }; method from-end($i) { @.a[*-$i] }; method key($k) { %.h{$k} } }
law '++ and -- on a private attribute in a method add up', (0 .. 40).list, -> $n { my $o = Counter.new; my $other = Counter.new; $o.inc for ^$n; my $up = $o.n; $o.dec for ^($n div 2);
    ('up' => equal($up, $n), 'down' => equal($o.n, $n - $n div 2), 'typed' => equal($o.typed, $o.n), 'other object' => equal($other.n, 0)) };
law '@.a inside a method is the array itself: subscripts read it', @full, -> $l { my $o = Counter.new(a => $l.list, h => (^$l).map({ "k$_" => $l[$_] }).List); my $p = Counter.new.put($l.list);
    ('[i]' => alike((^$l).map({ $o.at($_) }).List, $l.List), '[*-i]' => alike((^$l).map({ $o.from-end($l - $_) }).List, $l.List), 'assigned' => alike((^$l).map({ $p.at($_) }).List, $l.List),
     '{k}' => alike((^$l).map({ $o.key("k$_") }).List, $l.List), 'an index that is not an Int' => alike((^$l).map({ $o.a[$_.Rat] }).List, $l.List) && alike((^$l).map({ $o.a[$_ + 0.5] }).List, $l.List)) };
law 'shift @.a in a method takes from the array of the object, however it was set', @full, -> $l { my $set = Counter.new; $set.a = $l.list; my $given = Counter.new(a => $l.list);
    so(($set, $given).map(-> $o { my $was = $o.a.List; my $first = $o.take; alike($was, $l.List) && same($first, $l[0]) && alike($o.a.List, $l.List[1 .. *]) && alike((^($l - 1)).map({ $o.take }).List, $l.List[1 .. *]) && $o.a.elems == 0 }).all) };
class ReadOnly { has @.a; has %.h; method set-a { @.a = 3, 2, 1 }; method set-h { %.h = a => 1 } }
law 'an array or hash attribute that is not rw cannot be assigned whole through its accessor', @full, -> $l { my $o = ReadOnly.new(a => $l.list, h => { k => 1 });
    ('from outside' => throws-a({ $o.a = 4, 5, 6 }), '@.a inside' => throws-a({ $o.set-a }), '%.h inside' => throws-a({ $o.set-h }), 'hash' => throws-a({ $o.h = { x => 1 } })) };

# Native attributes.
class Natives { has int $int = 1; has num $num = 1.2e0; has str $str = 'start'; method all { ($int + 0, $num + 0e0, $str ~ '') }; method set(:$i, :$n, :$s) { $int = $_ with $i; $num = $_ with $n; $str = $_ with $s; self }; method text { "$int $num $str" } }
law 'native attributes without a twigil have their defaults, and each is changed alone', pairs-of(@int64, strings(:n(40))), -> $i, $s { my $n = $i.Num / 4; my $o = Natives.new; my $before = $o.all; my $one = $o.set(:$i).all; my $two = $o.set(:$n).all; my $three = $o.set(:$s).all;
    ('defaults' => alike($before, (1, 1.2e0, 'start')), 'int' => alike($one, ($i, 1.2e0, 'start')), 'num' => alike($two, ($i, $n, 'start')), 'str' => alike($three, ($i, $n, $s)), 'in a string' => same-str($o.text, "$i $n $s"), 'another object' => alike(Natives.new.all, (1, 1.2e0, 'start'))) };
class NativeRO { has int $.i = 1; has num $.n = 1e0; has str $.s = 'one'; has num $.w is rw = 1e0 }
law 'a native attribute that is not rw refuses every value', @int64, -> $x { my $o = NativeRO.new;
    ('int' => throws-a({ $o.i = $x }), 'num' => throws-a({ $o.n = $x.Num }), 'str' => throws-a({ $o.s = ~$x }), 'kept' => alike(($o.i, $o.n, $o.s), (1, 1e0, 'one'))) };
law 'a native num attribute refuses an Int and a Rat', flat(@ints, small-rats(:n(30))).List, -> $x { my $o = NativeRO.new; throws-a({ $o.w = $x }) && same($o.w, 1e0) };
law 'an outer variable of the same name is not the attribute', @int64, -> $x { my $same = 'outer'; my class C { has int $same = 5; method get { $same }; method put(int $v) { $same = $v; self } };
    ('default' => equal(C.new.get, 5), 'set' => equal(C.new.put($x).get, $x), 'outer' => same-str($same, 'outer')) };

# A Proxy.
law 'a Proxy accessor is called once for each read and once for each write', (^60).map({ (^(1 + rnd(8))).map({ (rnd(2), rnd(100)) }).eager.List }).List, -> $steps { my $calls = 0;
    my class M { has Int $.v = 0; method v is rw { $calls++; return-rw Proxy.new(FETCH => sub ($ --> Int) { $!v }, STORE => sub ($, Int $new --> Int) { $!v = $new + 1 }) } }
    my $o = M.new(v => 6); my $before = $calls; my $now = 6; my $right = True; for $steps.list -> ($write, $x) { if $write { $o.v = $x; $now = $x + 1 } else { $right &&= $o.v == $now } }; my $after = $calls;
    ('new' => equal($before, 0), 'calls' => equal($after, $steps.elems), 'values' => $right && equal($o.v, $now)) };

# Types that hold themselves.
law 'a class attribute of its own class holds an object of it', @values, -> $x { my class B { my B $.attr; has $.v }; my $was = B.attr === B; my $b = B.new(v => $x); B.attr = $b; $was && B.attr === $b && same(B.attr.v, $x) && same($b.attr.v, $x) };
law 'a typed attribute holds an object of exactly that class', @values, -> $x { my class In { has $.v }; my class C { has In $.a; has C $.b is rw }; my $o = C.new(a => In.new(v => $x), b => C.new);
    ('a' => $o.a.WHAT === In && same($o.a.v, $x), 'b' => $o.b.WHAT === C && $o.b.b === C && $o.b.a === In, 'set' => ($o.b = C.new(a => In.new(v => $x))).a.v === $x) };
law '.= new on an attribute makes an object of its type, also when that is ::?CLASS', @values, -> $x { my class C { has ::?CLASS $.peer is rw; has C $.same is rw; has $.v }; my $o = C.new(v => $x); $o.peer .= new(v => $x); $o.same .= new;
    $o.peer.WHAT === C && $o.peer !=== $o && same($o.peer.v, $x) && $o.same.WHAT === C && !$o.same.v.defined };

# Objects that hold objects.
class Inner { has @.arr is rw; has %.hsh is rw; has $.id }
class Outer { has Inner $.obj }
law 'a clone shares the object in an attribute, unless it is given another', triples-of(@lists, @lists, @lists), -> $p, $q, $r { my $o = Outer.new(obj => Inner.new(arr => $p.list, id => 1)); my $same = $o.clone; my $diff = $o.clone(obj => Inner.new(arr => $q.list, id => 2)); my $first = ($diff.obj.arr.List, $o.obj.arr.List, $same.obj.arr.List);
    $diff.obj.arr = $r.list; my $second = ($diff.obj.arr.List, $o.obj.arr.List, $same.obj.arr.List); $o.obj.arr = $q.list; my $third = ($diff.obj.arr.List, $o.obj.arr.List, $same.obj.arr.List);
    ('cloned' => alike($first, ($q.List, $p.List, $p.List)), 'the one given changed' => alike($second, ($r.List, $p.List, $p.List)), 'the shared one changed' => alike($third, ($r.List, $q.List, $q.List)), 'the same object' => $same.obj === $o.obj && $diff.obj !=== $o.obj) };

# Delegation.
role Base { method c { 'c' }; method base { 'base' } }
role Back does Base { method a { 'a' }; method b { 'b' } }
law 'handles with a role delegates its methods and those of the roles it does, and is not doing the role', <a b c base>, -> $name { my class Pun does Back { method more { 1 } }; my class F { has $!backend handles Back = Pun.new; has $.open handles Back }; my $f = F.new;
    ('delegated' => same-str($f."$name"(), $name), 'not others' => throws-a({ $f.more }, X::Method::NotFound), 'the role' => !$f.does(Back) && !$f.does(Base) && $f !~~ Back, 'the backend' => Pun.new.does(Base)) };
law 'push and Str of a hash through handles', @full, -> $l { my class P { has %!data handles <push Str elems AT-KEY> }; my $p = P.new; my %h; for $l.list { $p.push: "k$_" => $_; %h.push: "k$_" => $_ }
    ('Str' => alike($p.Str.lines.sort.List, %h.Str.lines.sort.List), 'elems' => equal($p.elems, $l.unique.elems), 'a key pushed twice' => alike($l.unique.map({ $p{"k$_"}.List }).List, $l.unique.map(-> $x { $l.grep($x).List }).List)) };

law 'is rw on has ( ) is for each attribute in it', pairs-of(@values, @values), -> $a, $b { my class C { has ($.x, $.y) is rw; has ($.p, $.q) }; my $o = C.new(y => $a, p => $a); my $was = $o.y; $o.x = $b; $o.y = $b;
    ('new' => same($was, $a), 'assigned' => same($o.x, $b) && same($o.y, $b), 'without' => throws-a({ $o.p = $b }) && throws-a({ $o.q = $b }) && same($o.p, $a)) };

# Where an attribute cannot be used, and names that are not there.
# The errors of a program that does not compile, when there may be several.
sub errors-of($code) { my $e = exception-of({ EVAL $code }); $e ~~ X::Comp::Group ?? ($e.panic // Empty, |$e.sorrows).flat.List !! $e.defined ?? ($e,) !! () }
my @twigils = ('$.', '$!', '@.', '@!', '%.', '%!').list;
law 'an attribute outside a method has no object to be read from', (<$.a $!a @.a @!a %.a %!a>, |@twigils.map({ my $n = $_ ~ 'a'; ("class C \{ has $n; say $n \}", "class C \{ has $n; $n \}", "class C \{ has $n; sub f \{ $n \} \}") }), ('class C { my $.a; say $.a }', 'class C { our $.a; say $.a }', 'class C { has int $a; say $a }', 'class C { has $a; my $b = $a }')).flat.List, -> $code {
    my @e = errors-of($code); so(@e.any ~~ X::Syntax::NoSelf) || Mismatch.new(got => @e.map(*.^name).List, want => 'X::Syntax::NoSelf') };
law 'a private attribute not declared is an error, in a class and in a role, read, assigned or bound', (<class role> X <$ @ %> X ('', ' = 1', ' := 1', '.elems')).List, -> ($kind, $sigil, $use) { my $name = $sigil ~ '!' ~ ($kind eq 'role' ?? 'r' !! 'c') ~ 'x';
    throws-a({ EVAL "my $kind K \{ method m \{ $name$use \} \}; my class User \{ \}" }, X::Attribute::Undeclared) };
role NoName { method get { $.nosuch }; method set { $.nosuch = 1 } }
class NoNameEither { method get { $.nosuch }; method set { $.nosuch = 1 } }
class FromRole does NoName { }
law 'a public name not declared is a method that is not there', (NoNameEither, FromRole, NoName), -> \t {
    ('read' => throws-a({ t.new.get }, X::Method::NotFound), 'assigned' => throws-a({ t.new.set }, X::Method::NotFound)) };
law 'a trait nobody knows is refused on an attribute', (<$.a $!a @.a %!a> X <is will> X <bar nosuch odd-one>).List, -> ($name, $trait, $word) { my $e = exception-of({ EVAL "my class C \{ has $name $trait $word {$trait eq 'will' ?? '{ ... }' !! ''}; \}" });
    ('type' => $e ~~ X::Comp::Trait::Unknown, 'trait' => same-str($e.?type // '', $trait), 'name' => same-str($e.?subtype // '', $word), 'where' => ($e.?declaring // '').contains('attribute')) };
law 'a class that is not trusted reaches no private attribute, to read or to set', (<foo bar baz> X ('', ' = 1', ' = [1, 2]')).List, -> ($name, $use) {
    throws-a({ EVAL "my class A \{ has \$!foo = 1; has \@!bar; has \%!baz \}; my class C \{ method look(\$a) \{ \$a!A::$name$use \} \}; C.look(A.new)" }) };

done-laws;
