# Laws behind roast/S12-construction/BUILD.t, TWEAK.t, new.t, construction.t, named-params-in-BUILD.t, autopairs.t and roles-6e.t
# Not covered: destruction.t (when an object is collected is not a law), and the order of BUILD in roles under 6.e.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(10)), ints(:n(40));
my @values = flat @ints, strings(:n(40)), small-rats(:n(20)), True, Int, Any;

# The order of BUILD and TWEAK: class by class from the top of the mro down, in each the defaults, BUILD, then TWEAK.
my @shapes = (^64).map({ (($_ +& 1, $_ +& 2), ($_ +& 4, $_ +& 8), ($_ +& 16, $_ +& 32)).map(*.map(?*).List).List }).List;   # (BUILD, TWEAK) for three classes
law 'BUILD and TWEAK run from the oldest class to the youngest, BUILD before TWEAK in each', @shapes, -> $s { my @log;
    my sub body($n) { my ($b, $t) = $s[$n].list; ($b ?? "submethod BUILD \{ \@log.push('B$n') \}; " !! '') ~ ($t ?? "submethod TWEAK \{ \@log.push('T$n') \}" !! '') };
    my $id = 'S' ~ $s.flat(:hammer).map(+*).join; my $c = EVAL "my class A$id \{ {body(0)} \}; my class B$id is A$id \{ {body(1)} \}; my class C$id is B$id \{ {body(2)} \}; C$id"; $c.new;
    alike(@log.List, (^3).map(-> $n { |(("B$n") xx ?$s[$n][0]), |(("T$n") xx ?$s[$n][1]) }).flat.List) };
my @log;
class Top1 { submethod BUILD { @log.push('Top1') } }
class Top2 { submethod BUILD { @log.push('Top2') } }
class Mid is Top1 is Top2 { submethod BUILD { @log.push('Mid') } }
class Low is Mid { submethod BUILD { @log.push('Low') } }
law 'with several parents every BUILD runs once, in the reverse of the mro', (Top1, Top2, Mid, Low), -> \t { @log = (); t.new; alike(@log.List, t.^mro.reverse.map(*.^name).grep({ $_ ne 'Any' && $_ ne 'Mu' }).List) };

# Arguments of BUILD and TWEAK.
law 'BUILD and TWEAK get the named arguments of new', triples-of(@values, @values, @values), -> $a, $b, $c { my class P { has $.a; has @.seen; submethod BUILD(:$!a, *%rest) { @!seen.push(%rest.keys.sort.join(' ')) }; submethod TWEAK(*%all) { @!seen.push(%all.keys.sort.join(' ')) } }; my class K is P { has $.b; submethod TWEAK(:$c) { $!b = $c } };
    my $o = K.new(a => $a, b => $b, c => $c); same($o.a, $a) && same($o.b, $c) && alike($o.seen.List, ('b c', 'a b c')) };
law 'a BUILD that binds nothing leaves the attributes to their defaults', @values, -> $x { my class B { has $.v = 'default'; has $.w; submethod BUILD { } }; my $o = B.new(v => $x, w => $x); $o.v eq 'default' && $o.w === Any };
law ':$!x in BUILD sets the attribute, its default stands in when not given', @values, -> $x { my class B { has $.x; has $.y; has $!z; submethod BUILD(:$!x = 'dx', :$!y, :$!z) { }; method z { $!z } }; my $o = B.new(:$x, z => $x); my $bare = B.new;
    ('given' => same($o.x, $x), 'private' => same($o.z, $x), 'not given' => $bare.x eq 'dx' && !$bare.y.defined) };
law 'BUILD may take arguments that are not attributes', @ints, -> $x { my class B { has $.double; submethod BUILD(Int :$value = 1) { $!double = $value * 2 } }; equal(B.new(value => $x).double, 2 * $x) && equal(B.new.double, 2) && throws-a({ B.new(value => 'text') }) };
law 'a default is kept when BUILD is there and does not touch the attribute', @ints, -> $x { my class B { has $.a = $x; has $.b = $!a + 1; submethod BUILD { } }; equal(B.new.a, $x) && equal(B.new.b, $x + 1) };
law 'TWEAK sees the attributes set by new and by the defaults, and has the last word', @ints, -> $x { my class T { has $.a = 5; has $.sum; has $.seen; submethod TWEAK { $!seen = $!a; $!sum = $!a + 1; $!a *= 2 } }; my $o = T.new(a => $x); my $d = T.new;
    ('seen' => equal($o.seen, $x), 'sum' => equal($o.sum, $x + 1), 'changed' => equal($o.a, 2 * $x), 'default' => equal($d.seen, 5) && equal($d.a, 10)) };
law 'TWEAK may refuse: new throws what it throws',  @ints, -> $x { my class Positive-Only { has $.v; submethod TWEAK { die "not positive: $!v" unless $!v > 0 } }; my $e = exception-of({ Positive-Only.new(v => $x) }); $x > 0 ?? !$e.defined !! $e ~~ X::AdHoc && same-str($e.message, "not positive: $x") };
law 'fail in BUILD makes new return a Failure with the message', words-domain(:n(30)), -> $w { my class F { submethod BUILD { fail $w } }; my $r = F.new; $r ~~ Failure && !$r.defined && same-str($r.exception.message, $w) };
law 'TWEAK of a parent runs on the attributes of a child object', pairs-of(@ints, @ints), -> $a, $b { my class P { has $.x; submethod TWEAK { $!x *= 2 } }; my class C is P { has $.y; submethod TWEAK(:$y) { $!y = 2 * $y + $.x } }; my $o = C.new(x => $a, y => $b); equal($o.x, 2 * $a) && equal($o.y, 2 * $b + 2 * $a) };
law 'BUILD and TWEAK from a role run when the class has none', @values, -> $x { my $n = 0; my role R { has $!in; submethod TWEAK { $!in = $x; $n++ }; method in { $!in } }; my class C does R { }; my role B { has $!b; submethod BUILD(:$!b) { }; method b { $!b } }; my class D does B { };
    same(C.new.in, $x) && equal($n, 1) && same(D.new(b => $x).b, $x) };
law 'a sized array can be made from an attribute in BUILD and TWEAK', (0 .. 20).list, -> $n { my ($b, $t); my class S { has $.n; submethod BUILD(:$!n) { my @a[$!n + 1]; $b = @a.elems }; submethod TWEAK { my @a[$!n + 2]; $t = @a.shape } }; S.new(:$n); equal($b, $n + 1) && alike($t, ($n + 2,)) };

# new, bless and constructors of one's own.
class Pt { has $.x; has $.y; multi method new(Int $x, $y) { self.bless(:$x, :$y) }; multi method new(Str $s) { self.new(x => $s, y => 'str') }; method origin { self.bless(x => 0, y => 0) } }
class Pt3 is Pt { has $.z = 'z' }
law 'a positional new beside the named one',       pairs-of(@ints, @values), -> $a, $b { my $p = Pt.new($a, $b); my $q = Pt.new(x => $a, y => $b);
    ('positional' => same($p.x, $a) && same($p.y, $b), 'named' => same($q.x, $a) && same($q.y, $b), 'the same' => $p eqv $q, 'by another new' => same(Pt.new("s$a").x, "s$a"), 'none fits' => throws-a({ Pt.new(1, 2, 3) })) };
law 'bless makes an object of the class it is called on', (Pt, Pt3), -> \t { t.origin.WHAT === t && t.new(1, 2).WHAT === t && t.new('s').WHAT === t && t.origin.x == 0 && (t === Pt || t.origin.z eq 'z') };
law 'a constructor can pass on with nextwith, callsame, callwith and Mu::new', @values, -> $x { my class N { has $.v; method new($v) { nextwith(:$v) } }; my class M { has $.v; method new($v) { self.Mu::new(:$v) } }; my class C { has $.v is rw; method new { my $o = callsame; $o.v = $x; $o } }; my class W { has $.v; method new($v) { callwith(:$v) } };
    same(N.new($x).v, $x) && same(M.new($x).v, $x) && same(C.new.v, $x) && same(W.new($x).v, $x) };
law '.=new on a typed variable',                   pairs-of(@values, @values), -> $a, $b { my Pt $p .= new(x => $a, y => $b); my $x = $a; my Pt $q .= new(:$x); my Pt $r .= new: x => $a, y => $b;
    same($p.x, $a) && same($p.y, $b) && same($q.x, $a) && $p eqv $r && $p.WHAT === Pt };
law 'the attributes of all parents are set by one new', pairs-of(int-lists(:n(40)), int-lists(:n(40))), -> $p, $q { my class A { has @.a }; my class B { has @.b }; my class C is A is B { has @.c }; my class D is C { }; my $o = D.new(a => $p.list, b => $q.list, c => (1, 2)); alike($o.a.List, $p.List) && alike($o.b.List, $q.List) && alike($o.c.List, (1, 2)) };
law 'CREATE makes an object without running anything; its containers are there', @values, -> $x { my $ran = 0; my class C { has $.v is rw = ++$ran; has @.a; has %.h; submethod TWEAK { $ran++ } }; my $o = C.CREATE; $o.a.push($x); $o.h<k> = $x; $o.v = $x;
    equal($ran, 0) && $o.defined && same($o.a[0], $x) && same($o.h<k>, $x) && same($o.v, $x) };
law 'new on an instance makes a new object of its class, without its values', pairs-of(@values, @values), -> $a, $b { my $p = Pt.new(x => $a, y => $b); my $q = $p.new(x => $b); $q.WHAT === Pt && same($q.x, $b) && $q.y === Any && same($p.x, $a) };
law 'native attributes through BUILD and TWEAK',   pairs-of((-100 .. 100).list, (0 .. 255).list), -> $i, $u { my class N { has int $.i; has num $.n; has str $.s; has uint8 $.u; submethod BUILD(:$!i, :$!s) { }; submethod TWEAK(:$!u, num :$!n) { } }; my $o = N.new(:$i, n => $i.Num, s => ~$i, :$u);
    alike(($o.i, $o.n, $o.s, $o.u), ($i, $i.Num, ~$i, $u)) };
law 'a private attribute named in the signature of BUILD may be left out', pairs-of(@values, int-lists(:n(60))), -> $x, $l { my class C { has $!s; has @!a; has %!h; submethod BUILD(:$!s, :@!a, :%!h) { }; method all { ($!s, @!a.List, %!h.elems) } };
    alike(C.new.all, (Any, (), 0)) && same(C.new(s => $x).all[0], $x) && alike(C.new(a => $l.list).all[1], $l.List) && C.new(h => { k => $x }).all[2] == 1 };

done-laws;
