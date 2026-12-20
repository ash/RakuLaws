# Laws behind roast/S12-attributes/clone.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @values = flat ints(:n(40)), small-rats(:n(30)), strings(:n(40)), True, 2.5e0, Int, Any;
my @lists  = int-lists(:n(100));

class Thing { has $.a is rw; has $.b is rw; has $!p; submethod TWEAK(:$!p) { }; method p { $!p }; method set-p($v) { $!p = $v; self } }
class Heir is Thing { has $.c is rw }
law 'a clone has the type and the attributes of the original, and is another object', triples-of(@values, @values, @values), -> $a, $b, $c { my $o = Heir.new(:$a, :$b, :$c, p => $c); my $k = $o.clone;
    ('type' => $k.WHAT === Heir, 'a' => same($k.a, $a), 'b' => same($k.b, $b), 'c' => same($k.c, $c), 'private' => same($k.p, $c), 'another' => $k !=== $o) };
law 'clone(a => v) changes a, and only a, and only in the clone', triples-of(@values, @values, @values), -> $a, $b, $v { my $o = Heir.new(:$a, :$b, c => $a, p => $b); my $k = $o.clone(a => $v);
    ('changed' => same($k.a, $v), 'b' => same($k.b, $b), 'c' => same($k.c, $a), 'p' => same($k.p, $b), 'original' => same($o.a, $a)) };
law 'clone with changes is clone, then the changes', triples-of(@values, @values, @values), -> $a, $b, $v { my $o = Heir.new(:$a, :$b); my $k = $o.clone(b => $v, c => $a); my $m = $o.clone; $m.b = $v; $m.c = $a;
    same($k.a, $m.a) && same($k.b, $m.b) && same($k.c, $m.c) };
law 'scalar attributes of the two are separate',   triples-of(@values, @values, @values), -> $a, $b, $c { my $o = Thing.new(:$a, p => $a); my $k = $o.clone; $k.a = $b; $o.set-p($c);
    ('original' => same($o.a, $a), 'clone' => same($k.a, $b), 'private' => same($k.p, $a)) };
law 'clone does not run BUILD, TWEAK or the defaults', @values, -> $x { my $ran = 0; my class C { has $.v; has $.d = ++$ran; submethod BUILD(:$!v) { $ran++ }; submethod TWEAK { $ran++ } }
    my $o = C.new(v => $x); my $before = $ran; my $k = $o.clone; my $k2 = $o.clone(v => 1); equal($ran, $before) && same($k.v, $x) && equal($k2.v, 1) && equal($k.d, $o.d) };
law 'the clone of a clone',                        (1 .. 10).list, -> $n { my $o = Thing.new(a => 0); my @all = $o; @all.push: @all[*-1].clone(a => $_) for 1 .. $n; alike(@all.map(*.a).List, (0 .. $n).List) && equal(@all.map(*.WHICH).unique.elems, $n + 1) };
law 'the clone of a type object is the type object', (Int, Str, Thing, Heir, Array, Any, Mu), -> \t { t.clone === t };

# Array and hash attributes: the clone is shallow.
class Holder { has @.list; has %.map }
law 'an array or hash attribute is shared by the clone', @lists, -> $l { my $o = Holder.new(list => $l.list, map => { n => 1 }); my $k = $o.clone; $o.list.push(99); $k.map<new> = 2;
    ('array' => alike($k.list.List, (|$l, 99)), 'hash' => alike($o.map, { n => 1, new => 2 })) };
law 'an array or hash given to clone belongs to the clone alone', pairs-of(@lists, @lists), -> $p, $q { my $o = Holder.new(list => $p.list, map => { n => 1 }); my $k = $o.clone(list => $q.list, map => { m => 2 }); $k.list.push(99); $k.map<x> = 3;
    ('original' => alike($o.list.List, $p.List), 'clone' => alike($k.list.List, (|$q, 99)), 'type' => $k.list.WHAT === Array, 'original hash' => alike($o.map, { n => 1 }), 'clone hash' => alike($k.map, { m => 2, x => 3 })) };
law 'a clone method that copies, as the documentation writes it', @lists, -> $l { my class Deep { has @.list; has $.v; method clone { nextwith(:list(@!list.clone), |%_) } }; my $o = Deep.new(list => $l.list, v => 1); my $k = $o.clone(v => 2); $o.list.push(99);
    ('deep' => alike($k.list.List, $l.List), 'named' => equal($k.v, 2), 'original' => equal($o.v, 1)) };

# Clones of arrays, hashes and matches themselves.
law 'a cloned array does not see later changes of the original', @lists, -> $l { my @a = $l.list; my @b := @a.clone; my $same = @b eqv @a; @a.push(99); @a[0] = 77; @b.push(55);
    ('same' => $same, 'clone' => alike(@b.List, (|$l, 55)), 'original' => equal(@a[0], 77)) };
law 'a cloned hash does not see later changes of the original', @lists, -> $l { my %h = $l.map({ "k$_" => $_ }); my %want = %h.pairs; my %k := %h.clone; %h<new> = 1; %k<other> = 2;
    ('original' => !(%h<other>:exists), 'clone' => alike(%k, { %want, other => 2 })) };
law 'the clone of an array or hash keeps its type and its default', @lists, -> $l { my Int @a = $l.list; my Int %h = $l.map({ "k$_" => $_ }); my @d is default(42) = $l.list; my @c := @a.clone; my %c := %h.clone; my @e := @d.clone;
    ('array of' => @c.of === Int, 'hash of' => %c.of === Int, 'checks' => throws-a({ @c.push('x') }), 'default' => equal(@e[$l.elems + 3], 42)) };
law 'a cloned Match has the same captures',        ascii-strings(:n(60)).grep(*.chars > 1).list, -> $s { my $m = $s ~~ / $<first>=(.) $<rest>=(.*) /; my $k = $m.clone; same-str(~$k, ~$m) && same-str(~$k<first>, $s.substr(0, 1)) && same-str(~$k<rest>, $s.substr(1)) };

# Native attributes.
law 'native attributes are cloned and changed like the others', ((42, 666), |pairs-of((-200 .. 200).list, (0 .. 1000).list)).List, -> $x, $y { my class N { has int $.i; has num $.n; has str $.s; has uint8 $.u }; my $o = N.new(i => $x, n => $x.Num, s => ~$x, u => 1); my $k = $o.clone; my $m = $o.clone(i => $y, u => $y);
    ('clone' => alike(($k.i, $k.n, $k.s, $k.u), ($x, $x.Num, ~$x, 1)), 'changed' => alike(($m.i, $m.s, $m.u), ($y, ~$x, $y % 256)), 'original' => equal($o.i, $x)) };

done-laws;
