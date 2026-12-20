# More laws behind roast/S12-construction: BUILD and TWEAK with native attributes and from roles, constructors of one's own
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
use MONKEY-TYPING;

my @ints   = flat small-ints(:max(5)), ints(:n(20));
my @values = flat @ints, strings(:n(20)), small-rats(:n(10)), True;
my @native = <int int8 int16 int32 int64 uint uint8 byte uint16 uint32 uint64>.map({ ($_, 100) }).Slip, <num num32 num64>.map({ ($_, 3e0) }).Slip, ('str', 'foo');
law 'a native attribute of any type is bound by the signature of BUILD and of TWEAK', @native, -> $t, $v { my $n = "N$t"; my \c = EVAL "my class $n \{ has $t \$.a; has $t \$.b; submethod BUILD(:\$!a) \{ \}; submethod TWEAK($t :\$!b) \{ \} \}; $n"; my $o = c.new(a => $v, b => $v); same($o.a, $v) && same($o.b, $v) };
law 'a method TWEAK from a role runs too, and sets its private attribute', @values, -> $x { my role Foo { has $!z; method TWEAK() { $!z = $x } }; my class A does Foo { method z { $!z } }; same(A.new.z, $x) };
law 'a fail in BUILD is an X::AdHoc in a Failure; die in it throws', words-domain(:n(10)), -> $w { my class Foo { submethod BUILD { fail $w } }; my class Bar { submethod BUILD { die $w } }; my $r = Foo.new; ('Failure' => $r ~~ Failure && $r.exception ~~ X::AdHoc && same-str($r.exception.message, $w) && !$r.so, 'die' => throws-a({ Bar.new }, X::AdHoc)) };

# new, bless and CREATE.
law 'a constructor of any name runs once for a call, new does not run it', @values, -> $x { my class Own { has $.x = 13; my $in = 0; method own { $in++; self.bless(:x($x)) }; method in { $in } }; my $a = Own.new; my $before = Own.in; my $o = Own.own; my $one = Own.in; Own.own; ('new' => equal($a.x, 13) && equal($before, 0), 'own' => $o.WHAT === Own && same($o.x, $x), 'count' => equal($one, 1) && equal(Own.in, 2)) };
law 'a new with the invocant named takes the positional', strings(:n(20)), -> $s { my class Foo { has $.a; method new($self: Str $string) { $self.bless(a => $string) } }; my $o = Foo.new($s); $o.WHAT === Foo && same($o.a, $s) && throws-a({ Foo.new(5) }) };
class MonkeyNew { has $.x is rw }
augment class MonkeyNew { method new() { self.bless(:x('called')) } }
law 'a method new added by augment is the one called', (1, 2), -> $ { same-str(MonkeyNew.new.x, 'called') && same-str(MonkeyNew.new().x, 'called') };
law 'a bless of its own gets what new was given',  @values, -> $x { my class A { has $.a; method bless(*%init) { my $o = self.CREATE.BUILDALL(Empty, %init); $o } }; my $o = A.new(a => $x); my $bare = A.new; $o.WHAT === A && same($o.a, $x) && $bare.defined && !$bare.a.defined };
law 'assignment to an rw attribute of an object made by CREATE', @values, -> $x { my class R { has %.env is rw; has @.l is rw; has $.s is rw }; my $a = R.CREATE; $a.env = foo => $x; $a.l = $x, 1; $a.s = $x; same($a.env<foo>, $x) && alike($a.l.List, ($x, 1)) && same($a.s, $x) };
law 'a multi new with a positional leaves the named one alone', @values, -> $x { my class R { has $.foo; multi method new($) { 'mine' } }; same(R.new(:foo($x)).foo, $x) && same-str(R.new(5), 'mine') && !R.new.foo.defined };
law 'a type object is not defined, and cannot be asked to build itself in place', <RtA RtB>, -> $n { my \t = EVAL "my class $n \{ \}; $n"; ('before' => !t.defined, 'refused' => throws-a({ EVAL "class X$n \{ \}; X$n .= new" }), 'still' => !t.defined, 'a variable of the type' => EVAL("my class L$n \{ \}; my L$n \$lex .= new; \$lex.defined && \$lex ~~ L$n")) };
law 'a package has no new that makes something',  <X Metamodel>, -> $n { throws-a({ EVAL "{$n}.new" }) };

# What BUILD does after its signature.
law 'the body of BUILD has the last word over its signature and its defaults, also when it ends with return', pairs-of(@values, @ints), -> $x, $n { my class A { has $.bar is rw; has $.baz is rw; has $!hidden; submethod BUILD (:$!hidden, :$!bar = 10, :$!baz?) { $!baz = 5; }; method hidden { $!hidden } }; my class B { has $.bar is rw; has $.baz is rw; submethod BUILD (:$!bar = 10, :$!baz?) { $!baz = 9; return; } }; my class C { has $.bar is rw; has $.baz; submethod BUILD (:$!bar = 5, :$!baz = 10) { $!baz = 2 * $!baz; } };
    my $a = A.new(bar => $x, baz => $x, hidden => $x); my $c = C.new(bar => $x, baz => $n); ('given' => same($a.bar, $x) && same($a.hidden, $x) && same(B.new(bar => $x).bar, $x) && same($c.bar, $x), 'body' => equal($a.baz, 5) && equal(B.new(baz => $x).baz, 9), 'doubled' => equal($c.baz, 2 * $n) && equal(C.new.baz, 20), 'defaults' => equal(A.new.bar, 10) && equal(B.new.bar, 10) && equal(C.new.bar, 5)) };
law 'new takes no positional argument, though BUILD has a positional parameter', @values, -> $x { my class P { has $.a; has $.b; submethod BUILD($foo, :$bar) { $!a = $foo; $!b = $bar } }; throws-a({ P.new($x, bar => 'd') }) && throws-a({ P.new($x) }) && throws-a({ P.new(bar => 'd') }) };

# What BUILD is told, and what it does to the attributes it only looks at.
law 'every BUILD and TWEAK of the hierarchy gets the same arguments of new, with their values', triples-of(@values, @values, (True, False)), -> $a, $b, $both { my @log; my class P { submethod BUILD(:$a, :$b = 'none') { @log.push(('PB', $a, $b)) }; submethod TWEAK(:$a, :$b = 'none') { @log.push(('PT', $a, $b)) } }; my class C is P { submethod BUILD(:$a, :$b = 'none') { @log.push(('CB', $a, $b)) } }; my class G is C { submethod BUILD(:$b = 'none', :$a) { @log.push(('GB', $a, $b)) }; submethod TWEAK(:$a, :$b = 'none') { @log.push(('GT', $a, $b)) } };
    my %args = :$a; %args<b> = $b if $both; G.new(|%args); my $want = $both ?? $b !! 'none'; ('order' => alike(@log.map(*[0]).List, <PB PT CB GB GT>), 'a' => so(@log.map({ same($_[1], $a) }).all), 'b' => so(@log.map({ same($_[2], $want) }).all)) };
law 'a BUILD that comes from a role binds its private attributes, with and without arguments', @values, -> $x { my role A { has $!a; has $!d; has @!l; submethod BUILD(:$!a, :$!d = 'dd', :@!l) { }; method all { ($!a, $!d, @!l.List) } }; my class B does A { }; my $none = B.new.all; my $given = B.new(a => $x, d => $x, l => ($x, 1)).all; ('none' => $none[0] === Any && same-str($none[1], 'dd') && $none[2] eqv (), 'given' => same($given[0], $x) && same($given[1], $x) && same($given[2][0], $x)) };
law 'a BUILD that only reads an attribute leaves its default, and what new was given is not used', pairs-of(@values, @values), -> $x, $y { my class P { has $.x = $x; has $.l = 'l'; submethod BUILD() { $!x } }; my class Q { has $.x = $x; submethod BUILD { my $see = $!x; 'sunk'; Nil } }; ('default' => same(P.new.x, $x) && same(Q.new.x, $x), 'given' => same(P.new(x => $y).x, $x) && same(Q.new(x => $y).x, $x), 'untouched' => same-str(P.new(l => $y).l, 'l')) };

done-laws;
