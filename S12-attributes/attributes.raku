# Laws behind roast/S12-attributes/instance.t, class.t, defaults.t, inheritance.t, mutators.t, recursive.t, smiley.t,
# trusts.t and undeclared.t
# Not covered: the messages of useless `our $.a` accessors outside a class, and the `use attributes :D` pragma.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(12)), ints(:n(30));
my @values = flat @ints, small-rats(:n(30)), strings(:n(40)), True, False, 1e0, -0e0, 2.5e0, 3+4i, Int, Str, Any;
my @lists  = int-lists(:n(80));

# Construct, then read.
class Point { has $.x; has $.y; has $!z = 'private'; method z-inside { $!z }; method x-inside { $!x }; method x-self { $.x } }
law 'what new is given is what the accessors give back', pairs-of(@values, @values), -> $a, $b { my $p = Point.new(x => $a, y => $b);
    ('x' => same($p.x, $a), 'y' => same($p.y, $b), '$!x' => same($p.x-inside, $a), '$.x' => same($p.x-self, $a), 'isa' => $p.WHAT === Point, 'defined' => $p.defined) };
law 'the order of the named arguments does not matter', pairs-of(@values, @values), -> $a, $b { my $p = Point.new(y => $b, x => $a); my $q = Point.new(|%(x => $a, y => $b));
    ('x' => same($p.x, $a), 'y' => same($p.y, $b), 'slipped x' => same($q.x, $a), 'slipped y' => same($q.y, $b)) };
law 'an attribute not given stays undefined; unknown names are ignored', @values, -> $x { my $p = Point.new(y => $x, nosuch => $x); $p.x === Any && same($p.y, $x) };
law 'a private attribute has no accessor and new does not set it', @values, -> $x { my $p = Point.new(z => $x);
    ('inside' => same-str($p.z-inside, 'private'), 'outside' => throws-a({ $p.z }, X::Method::NotFound), 'can' => !$p.can('z')) };
law 'new takes no positional arguments',           @values, -> $x { throws-a({ Point.new($x) }, X::Constructor::Positional) };
law 'is built opens a private attribute to new, is built(False) closes a public one', @values, -> $x {
    my class Built { has $!in is built = 'in'; has $.out is built(False) = 'out'; method in { $!in } }
    my $given = Built.new(in => $x, out => $x); my $bare = Built.new;
    ('in' => same($given.in, $x), 'out' => same-str($given.out, 'out'), 'default in' => same-str($bare.in, 'in'), 'default out' => same-str($bare.out, 'out')) };
law 'attributes declared together in has ( ) are attributes like any other', pairs-of(@values, @values), -> $a, $b { my class Both { has ($.x, $.y); has ($!p, $!q); method set($v, $w) { ($!p, $!q) = $v, $w; self }; method got { ($!p, $!q) } }
    my $o = Both.new(x => $a, y => $b).set($b, $a); same($o.x, $a) && same($o.y, $b) && same($o.got[0], $b) && same($o.got[1], $a) };

# rw and ro.
class Cell { has $.ro; has $.rw is rw; has Int $.n is rw; has $!hidden; method set($v) { $!ro = $v; self } }
law 'an rw accessor stores what it is assigned, and touches nothing else', pairs-of(@values, @values), -> $a, $b { my $c = Cell.new(ro => $a, rw => $a); my $other = Cell.new(rw => $a); $c.rw = $b;
    ('rw' => same($c.rw, $b), 'ro' => same($c.ro, $a), 'other object' => same($other.rw, $a)) };
law 'a ro accessor refuses assignment; $! inside a method does not', pairs-of(@values, @values), -> $a, $b { my $c = Cell.new(ro => $a);
    ('throws' => throws-a({ $c.ro = $b }), 'kept' => same($c.ro, $a), 'set' => same($c.set($b).ro, $b)) };
law 'op= and ++ through an rw accessor',           pairs-of(@ints, @ints), -> $a, $b { my $c = Cell.new(rw => $a, n => $a); $c.rw += $b; $c.n++; my $old = $c.n--;
    ('+=' => equal($c.rw, $a + $b), '++ and --' => equal($c.n, $a), 'post' => equal($old, $a + 1)) };
law 'a typed attribute takes exactly the values of its type', @values, -> $x { my $c = Cell.new(n => 7); my $took = ?(try { $c.n = $x; 1 }); my $made = ?(try { Cell.new(n => $x); 1 });
    ('assign' => $took === ($x ~~ Int), 'new' => $made === ($x ~~ Int), 'value' => same($c.n, $x ~~ Int ?? $x !! 7), 'error' => ($x ~~ Int || throws-a({ Cell.new(n => $x) }, X::TypeCheck))) };
law 'an rw accessor method is marked rw',          [1], -> $ { Cell.^lookup('rw').rw && !Cell.^lookup('ro').rw };

# Defaults.
law 'the default is used exactly when no value is given, also when the value given is undefined', @values, -> $x {
    my class D { has $.a = 'default'; has $.b = 'default' }; my $o = D.new(a => $x);
    ('a' => same($o.a, $x), 'b' => same-str($o.b, 'default')) };
law 'defaults run once for each object that needs them, never at declaration', (0 .. 12).list, -> $n { my $ran = 0;
    my class Count { has $.v = ++$ran }; my $before = $ran; my @made = (^$n).map({ Count.new }).eager; my $after = $ran; Count.new(v => 0);
    ('before' => equal($before, 0), 'made' => equal($after, $n), 'given' => equal($ran, $n), 'values' => alike(@made.map(*.v).List, (1 .. $n).List)) };
law 'a later default sees the attributes before it', pairs-of(@ints, @ints), -> $a, $b { my class Chain { has $.a = 1; has $.b = $!a + 1; has $.c = $!a * self.b; has $.s = self }
    my $none = Chain.new; my $one = Chain.new(a => $a); my $two = Chain.new(b => $b, a => $a); my $last = Chain.new(c => $b);
    ('none' => alike(($none.a, $none.b, $none.c), (1, 2, 2)), 'a' => alike(($one.a, $one.b, $one.c), ($a, $a + 1, $a * ($a + 1))), 'a and b' => equal($two.c, $a * $b), 'c' => equal($last.c, $b),
     'self' => $one.s === $one) };
law 'a closure as a default is kept as a closure', @values, -> $x { my class Lazy { has $.code = { $x }; has &.call = { $x } }; my $o = Lazy.new;
    $o.code ~~ Callable && same($o.code.(), $x) && same($o.call.(), $x) && so($o.can('call')) };
law 'array and hash defaults are fresh in each object', @lists, -> $l { my class Fresh { has @.a = $l.list; has %.h = k => $l.elems }; my $p = Fresh.new; my $q = Fresh.new; $p.a.push(99); $p.h<new> = 1;
    ('p' => alike($p.a.List, (|$l, 99)), 'q' => alike($q.a.List, $l.List), 'q hash' => alike($q.h, { k => $l.elems })) };

# Arrays and hashes as attributes.
class Bag2 { has @.a; has %.h; has Int @.ints is rw; has Int %.counts is rw; method fill(@v) { @!a = @v; self }; method fill-h(%v) { %!h = %v; self } }
law 'an array attribute is an Array of the values given', @lists, -> $l { my $o = Bag2.new(a => $l.list); my $set = Bag2.new.fill($l);
    ('type' => $o.a.WHAT === Array, 'values' => alike($o.a.List, $l.List), 'itemized is one value' => equal(Bag2.new(a => $[|$l]).a.elems, 1), 'set inside' => alike($set.a.List, $l.List), 'empty' => Bag2.new.a ~~ Array && !Bag2.new.a) };
law 'the array given to new is copied, not shared', @lists, -> $l { my @mine = $l.list; my $o = Bag2.new(a => @mine); @mine.push(99); alike($o.a.List, $l.List) };
law 'a hash attribute is a Hash of the pairs given', @lists, -> $l { my %want = $l.map({ "k$_" => $_ }); my $o = Bag2.new(h => %want); my $set = Bag2.new.fill-h(%want);
    ('type' => $o.h.WHAT === Hash, 'pairs' => alike($o.h, %want), 'set inside' => alike($set.h, %want), 'from pairs' => alike(Bag2.new(h => %want.pairs.list).h, %want)) };
law 'elements of an array or hash attribute can be changed, the attribute cannot', pairs-of(@values, (0 .. 5).list), -> $x, $i { my $o = Bag2.new; $o.a[$i] = $x; $o.h{"k$i"} = $x;
    ('element' => same($o.a[$i], $x), 'elems' => equal($o.a.elems, $i + 1), 'key' => same($o.h{"k$i"}, $x)) };
law 'a typed array or hash attribute checks every element', @values, -> $x { my $o = Bag2.new(ints => (1, 2), counts => { a => 1 }); my $ok = $x ~~ Int;
    ('of' => $o.ints.of === Int && $o.counts.of === Int, 'push' => ?(try { $o.ints.push($x); 1 }) === $ok, 'assign' => ?(try { $o.ints = 1, $x; 1 }) === $ok, 'key' => ?(try { $o.counts<b> = $x; 1 }) === $ok,
     'new' => ?(try { Bag2.new(ints => ($x,)); 1 }) === $ok, 'kept' => equal($o.ints.elems, 2) || $ok) };

# Class attributes.
law 'a class attribute is one variable for the class, its instances and its subclasses', pairs-of(@values, @values), -> $a, $b { my class Shared { my $.all = 'start'; has $.own }
    my class Heir is Shared { }; my $p = Shared.new; my $q = Heir.new; my $start = $p.all; $p.all = $a; my $seen = $q.all; Heir.all = $b;
    ('through an instance' => same($seen, $a), 'through a subclass' => same($p.all, $b), 'class' => same(Shared.all, $b)) };
law 'a method of the same name takes the place of the accessor', pairs-of(@values, @values), -> $a, $b { my class Own { has $.v; method v { $b }; method raw { $!v } }; my $o = Own.new(v => $a); same($o.v, $b) && same($o.raw, $a) };

# Inheritance.
law 'parent and child attributes of one name are two attributes', pairs-of(@values, @values), -> $a, $b { my class P { has $!v = 'parent'; has $.w is rw; method pv { $!v }; method pw { $!w } }; my class C is P { has $!v = 'child'; has $.w is rw; method cv { $!v }; method cw { $!w } }
    my $o = C.new(w => $a); $o.P::w = $b;
    ('private' => $o.pv eq 'parent' && $o.cv eq 'child', 'child' => same($o.cw, $a), 'parent' => same($o.pw, $b), 'accessor' => same($o.w, $a)) };
law 'inherited attributes are set by new and read by the inherited accessor', triples-of(@values, @values, @values), -> $a, $b, $c { my class G { has $.g }; my class P is G { has $.p }; my class C is P { has $.c; method all { ($.g, $.p, $.c) } }
    my $o = C.new(g => $a, p => $b, c => $c); same($o.g, $a) && same($o.p, $b) && same($o.c, $c) && same($o.all[0], $a) && same($o.all[1], $b) && same($o.all[2], $c) };
law '$.x asks the object, $!x reads the attribute', pairs-of(@values, @values), -> $a, $b { my class P { has $.x; method dot { $.x }; method bang { $!x } }; my class C is P { method x { $b } }; my $o = C.new(x => $a); same($o.dot, $b) && same($o.bang, $a) };

# An accessor that returns a Proxy.
law 'assigning to a Proxy accessor runs STORE once, reading runs FETCH', pairs-of(@ints, @ints), -> $a, $b { my @log;
    my class M { has Int $.v = $a; method v is rw { Proxy.new(FETCH => -> $ { $!v }, STORE => -> $, Int $new { @log.push($new); $!v = $new + 1 }) } }
    my $o = M.new; my $was = +$o.v; $o.v = $b;
    ('default' => equal($was, $a), 'stored' => equal($o.v, $b + 1), 'log' => alike(@log.List, ($b,)), 'typed' => throws-a({ $o.v = 'no' })) };

# Recursive types.
class Node { has Int $.value; has Node $.next is rw; method list { my @v; my $n = self; while $n.defined { @v.push($n.value); $n = $n.next }; @v }; method length { 1 + ($!next.defined ?? $!next.length !! 0) } }
law 'a linked list of nodes holds the list',       @lists.grep(*.elems).list, -> $l { my $head = Node; $head = Node.new(value => $_, next => $head) for $l.reverse;
    ('values' => alike($head.list.List, $l.List), 'length' => equal($head.length, $l.elems)) };
law 'a ring of n nodes comes back after n steps and not before', (1 .. 12).list, -> $n { my @n = (^$n).map({ Node.new(value => $_) }); @n[$_].next = @n[($_ + 1) % $n] for ^$n;
    my $at = @n[0]; my @seen; for ^$n { @seen.push($at.value); $at = $at.next }; $at === @n[0] && alike(@seen.List, (^$n).List) };
law 'an attribute of the type ::?CLASS is of the class it is written in', @ints, -> $x { my class C { has ::?CLASS $.peer is rw; has $.v }; my class D is C { }; my $c = C.new(v => $x); my $d = D.new(peer => $c); $c.peer = $d;
    $d.peer === $c && $c.peer.peer === $c && equal($d.peer.v, $x) && throws-a({ $c.peer = $x }) };

# :D, :U and :_ on an attribute.
law 'has T:D takes defined values, has T:U type objects, has T:_ both', @values.grep(* ~~ Int).list, -> $x { my class S { has Int:D $.d is rw = 0; has Int:U $.u is rw; has Int:_ $.e is rw }
    ('D' => ?(try { S.new(d => $x); 1 }) === $x.defined, 'U' => ?(try { S.new(u => $x); 1 }) === !$x.defined, '_' => same(S.new(e => $x).e, $x),
     'assign D' => ?(try { S.new.d = $x; 1 }) === $x.defined, 'assign U' => ?(try { S.new.u = $x; 1 }) === !$x.defined, 'bare' => S.new.u === Int) };
law 'has T:D needs a default or is required',      (Int, Str, Rat, Bool, Num), -> \t { my $n = t.^name;
    throws-a({ EVAL "my class C \{ has {$n}:D \$.a \}" }, X::Syntax::Variable::MissingInitializer) && ?(try { EVAL "my class C \{ has {$n}:D \$.a is required \}"; 1 }) && ?(try { EVAL "my class C \{ has $n \$.a \}"; 1 }) };

# Private attributes are private.
my @names = (words-domain(:n(8)).map(*.lc) , 'x', 'with-dash').flat.map({ "n$_" }).unique.list;
law 'an undeclared $!name is a compile-time error that names it', @names, -> $n { my $e = exception-of({ EVAL "my class C \{ method m \{ \$!$n \} \}" });
    ('type' => $e ~~ X::Attribute::Undeclared, 'names it' => $e.defined && $e.message.contains($n)) };
law 'a private attribute of the parent is undeclared in the child', @names, -> $n { throws-a({ EVAL "my class P \{ has \$!$n \}; my class C is P \{ method m \{ \$!$n \} \}" }, X::Attribute::Undeclared) };
law 'has outside a class is an error',             @names, -> $n { throws-a({ EVAL "has \$.$n" }, X::Attribute::NoPackage) };
law 'a private method is open to the class itself and to those it trusts', @values, -> $x { my class Friend { ... }
    my class Vault { trusts Friend; has $!secret; submethod TWEAK(:$!secret) { }; method !secret { $!secret }; method mine { self!secret } }
    my class Friend { method look($v) { $v!Vault::secret } }; my class Heir is Vault { }; my $v = Vault.new(secret => $x);
    ('itself' => same($v.mine, $x), 'trusted' => same(Friend.look($v), $x), 'a subclass instance' => same(Friend.look(Heir.new(secret => $x)), $x), 'not public' => throws-a({ $v.secret }, X::Method::NotFound)) };
law 'a class that is not trusted cannot call a private method', ('Stranger', 'Sub is Friend', 'Vault2 is Vault'), -> $decl {
    throws-a({ EVAL "my class Friend \{ ... \}; my class Vault \{ trusts Friend; method !s \{ 1 \} \}; my class Friend \{ \}; my class $decl \{ method look(\$v) \{ \$v!Vault::s \} \}" }, X::Method::Private::Permission) };

done-laws;
