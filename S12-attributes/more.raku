# More laws behind roast/S12-attributes: class.t, instance.t, augment-and-initialization.t, defaults.t, native.t and undeclared.t; the programs with one answer each are in cases.raku
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat (0, 1, -1), ints(:n(30));
my @values = flat @ints, small-rats(:n(10)), strings(:n(20)), True, 2.5e0, Int, Str;
# Each program of a table gives what stands beside it.
sub text($v) { $v ~~ Positional ?? $v.map({ text($_) }).join(' ') !! $v.defined ?? ~$v !! $v.^name }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my $got = try { text(EVAL($program)) }; same-str($got // "died with {$!.^name}", $want) } }

# Class attributes declared with our, and an accessor that hides one.
law 'a class attribute declared with our can be assigned on the class and on its heirs', pairs-of(@values, @values), -> $a, $b { my class F { our $.bar = 23; our $.yada = 13 }; my class B is F { }; my $was = B.yada; B.yada = $a; my $one = F.yada; F.yada = $b; my $two = B.yada; my $obj = B.new.yada; F.yada = 13;
    ('start' => equal($was, 13), 'assigned by the heir' => same($one, $a), 'by the class' => same($two, $b), 'object' => same($obj, $b), 'the other' => equal(B.bar, 23)) };
law 'an accessor of an heir hides the class attribute of the parent: objects give their own, the class dies', @values, -> $x { my class F { our $.bar = 23 }; my class Q is F { has $.bar = $x }; my class M { my $.bar = 23 }; my class N is M { has $.bar = $x };
    ('object' => same(Q.new.bar, $x) && same(N.new.bar, $x), 'class' => throws-a({ Q.bar }) && throws-a({ N.bar }), 'parent' => equal(F.bar, 23) && equal(M.bar, 23)) };

# where on an attribute and on a parameter.
law 'an attribute cannot be named in the where of an attribute', ('$!a', '* > $!a', '{ $!a }', '{ $_ > $!a }', '* == $!a + 1'), -> $w { throws-a({ EVAL "my class C \{ has \$.a; has \$.b where $w \}" }, X::Syntax::NoSelf) };
law 'an attribute can be named in the default beside a where, and in the where of a parameter', @ints, -> $x { my class C { has $.a = $x; has $.b where *.defined = $!a + 1; method thunk($p where $!a == $x) { 1 }; method block($p where { $p == $!a }) { 2 }; method whatever($p where * == $!a) { 3 } }; my $o = C.new;
    ('default' => equal($o.b, $x + 1), 'thunk' => equal($o.thunk(42), 1), 'block' => equal($o.block($x), 2) && throws-a({ $o.block($x + 1) }), 'whatever' => equal($o.whatever($x), 3) && throws-a({ $o.whatever($x + 1) })) };

# Attributes added while a class is made, or later.
law 'has in a BEGIN EVAL is an attribute of the class around it, has in an EVAL is not', @ints, -> $x { my $in = EVAL("my class C \{ BEGIN EVAL q[has \$.x] \}; C.new(x => $x).x"); equal($in, $x) && throws-a({ EVAL("my class D \{ EVAL q[has \$.x] \}; D.new(x => $x).x") }) };
my $augmented = 0;
law 'augment adds attributes to a class that is there, with their defaults, and new sets the public ones', @ints.unique.head(25).List, -> $x { my $c = "Aug{$augmented++}"; EVAL "class $c \{ \}"; EVAL "use MONKEY-TYPING; augment class $c \{ has \$.t = $x; has \$!p = $x; method p \{ \$!p \} \}"; my \C = ::($c);
    ('public' => equal(C.new.t, $x), 'private' => equal(C.new.p, $x), 'given' => equal(C.new(t => 3).t, 3), 'private given' => equal(C.new(p => 4).p, $x), 'no accessor' => throws-a({ EVAL "use MONKEY-TYPING; augment class $c \{ has \$!q = 1 \}"; C.new.q }, X::Method::NotFound)) };
law 'what a build block gives is checked against the type of the attribute', ('1', '"foo"', '2.5', 'Int', 'Any'), -> $v { my $make = "my class F \{ has Int \$.a; BEGIN ::?CLASS.^attributes.head.set_build: -> |c \{ $v \} \}; F.new.a"; my $value = EVAL $v; $value ~~ Int ?? same(EVAL($make), $value) !! throws-a({ EVAL $make }, X::TypeCheck) };

# A typed array or hash attribute after something was refused.
class Typed { has Int @.a is rw; has Int %.h is rw }
sub typed() { my $o = Typed.new; $o.a = (2, 3); $o.a[2] = 4; $o.a.push: 5; $o.h = a => 1, b => 2; $o.h<c> = 3; $o.h.push: (d => 4); $o }
# Both engines keep what stands before the value they refuse: of 1, [2, 3] the 1 is pushed. Roast says that nothing is.
law 'what is refused leaves a typed attribute as it was', ('$o.a = <foo bar>', '$o.a[2] = $*IN', '$o.a.push: [2, 3]', '$o.a.push: 1, [2, 3]', '$o.a[42]<foo> = 3', '$o.a[1]<foo> = 3', '$o.a.unshift: "x"', '$o.a[4] = "x"', '$o.h = { :a<b> }', '$o.h<a> = "b"', '$o.h.push: (g => "f")', '$o.h<blubb><bla> = 3', '$o.h<a><bla> = 3'), -> $do { my $o = typed; my $e = exception-of { EVAL $do };
    ('refused' => $e.defined, 'array' => same-str($o.a.join('|'), '2|3|4|5'), 'hash' => same-str($o.h.sort.map({ .key ~ .value }).join('|'), 'a1|b2|c3|d4')) };
law 'what is accepted is stored in a typed attribute', @ints, -> $x { my $o = typed; $o.a.push: $x; $o.a[0] = $x; $o.h<e> = $x; $o.h.push: (f => $x); alike($o.a.List, ($x, 3, 4, 5, $x)) && alike($o.h<a b c d e f>, (1, 2, 3, 4, $x, $x)) };

law 'two attributes cannot have one accessor', (<$ @ % &> X <$ @ % &>).map(*.List).grep({ .[0] ne .[1] }).List, -> $a, $b { throws-a({ EVAL "my class C \{ has {$a}.a; has {$b}.a \}" }) };
law 'a method made outside the class reaches no private attribute', ('$!a', '$!a = 1', '@!a', 'self!C::a'), -> $use { throws-a({ EVAL "my class C \{ has \$!a \}; my \$a = C.new(a => 42); my \$m = method \{ return $use \}; \$a.\$m()" }) };
law 'a private attribute of a type object cannot be set or read', ('$!a = 68370', '$!a', '$!a++'), -> $use { throws-a({ EVAL "my class C \{ has \$!a; method m \{ $use \} \}; C.m()" }) };
law 'has outside a class says which attribute, and where it could be', (<$.x $!x @.long-name %.h &.c>), -> $n { my $e = exception-of { EVAL "has $n" }; $e ~~ X::Attribute::NoPackage && same-str($e.message, "You cannot declare attribute '$n' here; maybe you'd like a class or a role?") };
law 'a class gives the value of its method, and so does a role made into a class', (0, 23, 42, 539, 1337), -> $x { my class B { method hi() { $x } }; my role R { method hi() { $x } }; so(B.new) && so(R.new) && equal(B.new.hi, $x) && equal(R.new.hi, $x) };

# NativeCall types.
law 'a uint8 of a CStruct class keeps the value', (0, 1, 100, 127, 128, 200, 255), -> $x { my class C2 is repr('CStruct') { has uint8 $.ff is rw; has uint16 $.w is rw }; my $o = C2.new; $o.ff = $x; $o.w = $x * 256; same($o.ff, $x) && same($o.w, $x * 256) };

# More shapes of the laws in attributes.raku, clone.raku, delegation.raku and native.raku.
my %layouts = ('$.c, $.d', "\$.c,\n     \$.d,\n   ", ' $.c , $.d, ', '$.c,$.d').map(-> $list { $list => EVAL "my class P1 \{ has ($list) \}; my class P2 \{ has ($list); has (\$!e, \$!f); submethod BUILD(:\$!c, :\$!d, :\$!e, :\$!f) \{ \}; method t1 \{ \$!c + \$!d \}; method t3 \{ \$!e + \$!f \}; method set \{ \$!e = 1; \$!f = 3; \$!e + \$!f \} \}; (P1, P2)" });
law 'has ( ) may be laid out in any way, and BUILD may set each attribute in it', pairs-of(%layouts.keys.sort.List, pairs-of(@ints, @ints), :n(60)), -> $list, $p { my ($a, $b) = $p.list; my ($plain, $build) = %layouts{$list}.list; my $o = $plain.new(c => $a, d => $b); my $q = $build.new(c => $a, d => $b, e => $b, f => 5);
    ('new' => same($o.c, $a) && same($o.d, $b), 'BUILD' => same($q.c, $a) && same($q.d, $b), 'inside' => equal($q.t1, $a + $b) && equal($q.t3, $b + 5), 'set' => equal($build.new.set, 4)) };
law 'an rw array or hash attribute that was not given is there, and is written by element inside and outside', pairs-of(@ints, @ints), -> $x, $y { my class B { has @.bar is rw; has %.baz is rw; method set { @.bar[0] = $x; @.bar[1] = $y; %.baz<a> = $x } }; my $o = B.new; my $type = $o.bar.WHAT === Array && $o.baz.WHAT === Hash && !$o.bar && !$o.baz; $o.set; my @t = $o.bar; my %s = $o.baz; my $in = ($o.bar[0], $o.bar[1], $o.baz<a>); $o.bar[2] = $y; $o.baz<b> = $y;
    ('type' => $type, 'inside' => alike($in, ($x, $y, $x)), 'copied' => alike(@t.List, ($x, $y)) && alike(%s, { a => $x }), 'outside' => alike($o.bar.List, ($x, $y, $y)) && alike($o.baz, { a => $x, b => $y })) };
law 'an attribute reads the same on new itself, on what a sub returns, and after .= new', @values, -> $x { my class C { has $.a }; my sub f { C.new(:a($x)) }; my sub g { my C $o .= new(:a($x)); $o }; my $o = f(); ('in place' => same(C.new(:a($x)).a, $x), 'variable' => same($o.a, $x), 'f().a' => same(f().a, $x), 'g().a' => same(g().a, $x)) };
my @lists = int-lists(:n(40));
law 'clone takes an array or hash attribute in every form that new takes it', @lists, -> $l { my class C { has @.a; has Int @.i; has %.h }; my $o = C.new(a => [9], i => [1, 2], h => 'a' => 'b'); my @mine = $l.list; my %want = $l.map({ "k$_" => $_ });
    ('list' => alike($o.clone(a => $l.list).a.List, $l.List), 'array' => alike($o.clone(a => @mine).a.List, $l.List), ':a( )' => alike($o.clone(:a('c', 'd')).a.List, <c d>), 'typed' => alike($o.clone(i => @mine).i.List, $l.List) && $o.clone(i => @mine).i.of === Int, 'one pair' => alike($o.clone(h => 'c' => 'd').h, { c => 'd' }), 'hash' => alike($o.clone(h => %want).h, %want),
     'the original' => alike($o.a.List, (9,)) && alike($o.i.List, (1, 2)) && alike($o.h, { a => 'b' })) };
law 'the clone of an array or hash keeps its default, Nil too', <Nil 42 "x" Int>, -> $default { my ($array, $hash) = EVAL "my \@a is default($default) = 1, 2; my \%h is default($default) = a => 1; (\@a, \%h)"; my \d = EVAL $default; $array[0] = Nil; $hash<foo> = Nil; my @c := $array.clone; my %c := $hash.clone;
    ('array' => @c[0] === d && @c[7] === d && @c[1] == 2, 'hash' => %c<foo> === d && %c<bar> === d && %c<a> == 1, 'apart' => do { @c[1] = 5; %c<a> = 5; $array[1] == 2 && $hash<a> == 1 }) };
law 'clone(:a) does not reach a native attribute without accessor, as new(:a) does not', (0, 1, 666), -> $x { my class N { has int $a = 42; has num $b = 42e0; has str $c = '42'; has uint8 $.foo = 42; method all { ($a + 0, $b + 0e0, $c ~ '') } }; my $o = N.new.clone(:a($x), :b($x.Num), :c(~$x)); ('kept' => alike($o.all, (42, 42e0, '42')), 'as new' => $o eqv N.new(:a($x), :b($x.Num), :c(~$x)), 'with accessor' => equal(N.new.clone(:foo($x)).foo, $x % 256)) };
role Bk { method hi { 'role hi' }; method cool { 'role cool' } }
class Bk1 { method hi { 42 }; method cool { 1337 } }
class Bk2 { method hi { 23 }; method cool { 539 } }
my @fronts = (('"hi"', ('hi',)), ('<hi cool>', <hi cool>), (':hello<hi>', ('hello',)), ("(:ahoj<hi>, :w00t('cool'))", <ahoj w00t>), ('Bk', <hi cool>), ('Bk2', <hi cool>), ('/^hi|oo/', <hi cool>), ('*', <hi cool>)).kv.map(-> $i, ($form, @names) { $($form, @names, EVAL("my class Front$i \{ has \$.backend is rw handles $form \}; Front$i")) }).List;
law 'every form of handles: dies with no object behind, answers when there is one, and is not a child of it', pairs-of(@fronts, (Bk1, Bk2)), -> ($form, @names, $c), \t { my $o = $c.new; my %method = hello => 'hi', ahoj => 'hi', w00t => 'cool'; my $dead = so @names.map(-> $n { throws-a({ $o."$n"() }) }).all; $o.backend = t.new;
    ('nothing behind' => $dead, 'made' => $o.defined, 'answers' => so @names.map(-> $n { $o."$n"() == t."{%method{$n} // $n}"() }).all, 'old names' => !$form.contains(':') || throws-a({ $o.hi }), 'no child' => $o !~~ Bk && $o !~~ Bk1 && $o !~~ Bk2) };
my @nstrings = strings(:n(20)).grep(*.chars).List;        # 0 and the empty string, for which Rakudo takes the default, are in native.raku
law 'native attributes with defaults: read, given to new, then assigned, and in a string', pairs-of(@ints.grep({ 0 < .abs < 2 ** 62 }).List, @nstrings, :n(40)), -> $x, $s { my class N { has int $.i = 1; has num $.n = 1e0; has str $.s = 'vareniki'; has int $.iw is rw = 1; has num $.nw is rw = 1e0; has str $.sw is rw = 'vareniki'; method all { "$!iw $!nw $!sw" } }; my $num = $x / 8e0; my $d = N.new; my $g = N.new(i => $x, n => $num, s => $s, iw => $x, nw => $num, sw => $s); my &all = { ($_.i + 0, $_.n + 0e0, $_.s ~ '', $_.iw + 0, $_.nw + 0e0, $_.sw ~ '') }; my ($was, $given) = all($d), all($g); my $refused = so ($d, $g).map(-> $o { throws-a({ $o.sw = 42 }) && throws-a({ $o.sw = 4.2e0 }) && throws-a({ $o.iw = 4.2e0 }) && throws-a({ $o.iw = 'text' }) && throws-a({ $o.nw = 'text' }) && throws-a({ $o.nw = 42 }) }).all;
    for $d, $g { .iw = 42; .nw = 4.2e0; .sw = $s }; ('defaults' => alike($was, (1, 1e0, 'vareniki', 1, 1e0, 'vareniki')), 'given' => alike($given, ($x, $num, $s, $x, $num, $s)), 'refused' => $refused, 'assigned' => alike(all($d), (1, 1e0, 'vareniki', 42, 4.2e0, $s)) && alike(all($g), ($x, $num, $s, 42, 4.2e0, $s)), 'in a string' => same-str($d.all, "42 4.2 $s") && same-str($g.all, "42 4.2 $s")) };
law 'the comparisons on native attributes, also as ≤ ≥ ≠, run after run on one object', pairs-of((-5 .. 20).List, (-5 .. 20).List, :n(676)), -> $a, $b { my class Foo { has int $.x; has int $.y; method z { (--$!x ≤ ++$!y, $!x-- ≥ $!y++, $!x <= $!y, $!x >= $!y, $!x < $!y, $!x > $!y, $!x ≠ $!y, $!x != $!y, $!x == $!y, $!x === $!y, $!x, $!y) } }; my $o := Foo.new(x => $a, y => $b); my ($x, $y) = $a, $b;
    so (^5).map({ my $first = $x - 1 <= $y + 1; my $second = $first.defined && $x - 1 >= $y + 1; $x -= 2; $y += 2; my $c = $x <=> $y; alike($o.z, ($first, $second, $c != More, $c != Less, $c == Less, $c == More, $c != Same, $c != Same, $c == Same, $c == Same, $x, $y)) }).all };

# Arrays and hashes as attributes: what cannot be assigned stays, what new is given, and elements of the class itself.
law 'an array or hash attribute that is not rw refuses an assignment and keeps its elements', lists-of(@ints, :n(20)).grep(*.elems).List, -> $l { my class Fixed { has @.a; has %.h; method set(*@v) { @!a = @v; self } }; my $o = Fixed.new(h => { k => 1 }).set(|$l); my $array = throws-a({ $o.a = 4, 5, 6 }); my $hash = throws-a({ $o.h = { x => 1 } });
    ('array refused' => $array, 'array kept' => alike($o.a.List, $l.List), 'hash refused' => $hash, 'hash kept' => $o.h eqv { k => 1 }) };
class OneArg { has @.a; method count { my $c = 0; ++$c for self.a; $c } }
law 'new fills an array attribute with the items of a list or an Array, and with one item when it comes in a container', lists-of(@ints, :n(20)), -> $l { my $n = $l.elems; my %h = a => $l.List; my $v = [|$l]; my @v = |$l;
    ('a list' => equal(OneArg.new(a => $l.List).count, $n), '[ ]' => equal(OneArg.new(a => [|$l]).count, $n), 'an @-variable' => equal(OneArg.new(a => @v).count, $n) && equal(OneArg.new(:@v, :a(@v)).count, $n), '$[ ]' => equal(OneArg.new(a => $[|$l]).count, 1), 'a value of a hash' => equal(OneArg.new(a => %h<a>).count, 1), 'a $-variable' => equal(OneArg.new(a => $v).count, 1),
     '.list' => equal(OneArg.new(a => %h<a>.list).count, $n) && equal(OneArg.new(a => $v.list).count, $n), 'one value' => equal(OneArg.new(a => 5).count, 1)) };
law 'the elements that new gave an array or hash attribute can be assigned, and more can be added', pairs-of(lists-of(@ints, :n(20)).grep(*.elems).List, @values), -> $l, $x { my class R { has @.rw is rw; has @.ro; has %.h }; my %h = $l.map({ "k$_" => $_ }); my $o = R.new(:rw(|$l.List,), :ro($l.List), :%h); my $i = $l.elems div 2; my $k = "k$l[0]";
    $o.rw[$i] = $x; $o.ro[$i] = $x; $o.h{$k} = $x; $o.rw.push($x); $o.ro.push($x); my @want = |$l[^$i], $x, |$l[$i ^.. *], $x; ('rw' => alike($o.rw.List, @want.List), 'not rw' => alike($o.ro.List, @want.List), 'hash' => same($o.h{$k}, $x), 'the hash given' => same(%h{$k}, $l[0])) };
class Tree { has Tree @.a is rw; has Tree %.h is rw; has Tree @.b }
law 'an array or hash attribute may hold objects of its own class: not set, set, pushed, and nothing else', (0 .. 5).list, -> $i { my $t = Tree.new; my $start = $t.a[$i] === Tree && $t.h<k> === Tree; my $one = Tree.new; $t.a[$i] = $one; $t.h<k> = $one; my $p = Tree.new; $p.a.push($one) for ^$i; $p.b.push($one) for ^$i;
    ('not set' => $start, 'element' => $t.a[$i] === $one && equal($t.a.elems, $i + 1), 'key' => $t.h<k> === $one, 'push' => equal($p.a.elems, $i) && equal($p.b.elems, $i) && so($p.a.map(* === $one).all) && so($p.b.map(* === $one).all), 'another type' => throws-a({ $t.a[$i] = 5 }, X::TypeCheck) && throws-a({ $t.h<k> = 5 }, X::TypeCheck) && throws-a({ $p.b.push(5) }, X::TypeCheck)) };
class Peer { has Peer $.named is rw; has ::?CLASS $.class is rw }; class PeerChild is Peer { }
law 'an attribute of the class itself, by its name or by ::?CLASS, starts as that class, is set by new, and .= new makes an object of it, for a child too', (Peer, PeerChild), -> \t { my $a = t.new; my $start = $a.named === Peer && $a.class === Peer; my $b = t.new(named => $a, class => $a); my $given = $b.named === $a && $b.class === $a; $a.named = $b; $a.class = $b; my $ring = $b.named.named === $b && $b.class.class === $b;
    my $n = t.new; $n.named .= new; $n.class .= new; ('start' => $start, 'given' => $given, 'ring' => $ring, '.= new' => $n.named.defined && $n.named.WHAT === Peer && $n.class.defined && $n.class.WHAT === Peer, 'object' => $b.WHAT === t) };

# Code in attributes, and accessors with a Proxy.
law 'code in an attribute, by default or given: called inside as &!f() and from outside', pairs-of(@values, @values), -> $x, $y { my class Code { has &!p = sub { $x }; has &.b = { $x }; has &.q = -> $n { ($x, $n) }; method p { &!p() }; method in { &!b() }; method arg($n) { &!q($n) } }; my $o = Code.new; my $g = Code.new(b => { $y }, p => 1);
    ('private' => same($o.p, $x) && same($g.p, $x), 'inside' => same($o.in, $x) && same($g.in, $y), 'outside' => same($o.b.(), $x) && same($o.b().(), $x) && same($g.b.(), $y), 'argument' => same($o.arg($y)[1], $y) && same($o.q.($y)[1], $y)) };
law 'an accessor with a Proxy: new sets the attribute without calling it, each use calls it once', pairs-of(@ints, @ints), -> $a, $b { my $count = 0; my class M { has Int $.plain; has Int $.v = 0; method v is rw { $count++; return-rw Proxy.new(FETCH => sub ($ --> Int) { $!v }, STORE => sub ($, Int $new --> Int) { $!v = $new + 1 }) } }; my $o = M.new(:plain($a), :v($a)); my @n = $count; my $was = $o.v + 0; @n.push($count); $o.v = $b; @n.push($count); my $is = $o.v + 0; @n.push($count);
    ('given' => equal($was, $a), 'assigned' => equal($is, $b + 1), 'calls' => alike(@n.List, (0, 1, 2, 3)), 'plain' => equal($o.plain, $a) && throws-a({ $o.plain = 7 }) && equal($o.plain, $a)) };

# What the compiler says.
law 'an undeclared $!name, read or assigned, in a class or a role, is X::Attribute::Undeclared and the message names it', (<class role> X ('$!N', '$!N = 1', '$!N++', '"a $!N"', '@!N', '%!N<a>') X <d long-name>).List, -> ($kind, $use, $n) { my $e = exception-of { EVAL "my $kind C \{ method m \{ {$use.subst('N', $n)} \} \}; 1" }; ('type' => $e ~~ X::Attribute::Undeclared, 'names it' => $e.defined && $e.message.contains("!$n")) };

done-laws;
