# Laws behind the single cases of roast/S12-coercion: coercion-types.t, coercion-methods.t, coercion-return.t and parameterized.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(8)), ints(:n(20));
my @values = flat @ints, small-rats(:n(20)), 2.5e0, True, 'abc', '12';

# COERCE, chosen by the value.
class C1 { has $.value; has Mu $.by; multi method new(::?CLASS:U: Date:D $d) { self.new(:value($d.year), :by($*COERCION-TYPE)) }; proto method COERCE(Any $) {*}; multi method COERCE(Numeric:D $n) { self.new(:value($n * 2)) }; multi method COERCE(Bool:D $b) { C1.new(:value(!$b)) }; multi method COERCE(Array \v) { self.new(:value(~v)) } }
class C2 is C1 { submethod COERCE(Numeric:D $v) { self.new(:value("'$v'")) } }
class C3 is C2 { multi method COERCE(Pair:D $p) { self.new(:value($p.kv)) } }
law 'the narrowest COERCE is called: a Bool is not taken for a number, an Array goes by its own', (|@ints, 2.5, 1e0, True, False, [1, 2], ['a', 'b']), -> $x { my C1(Any) $v = $x; my sub f(C1(Any) $p) { $p }; my $want = $x ~~ Bool ?? !$x !! $x ~~ Numeric ?? $x * 2 !! ~$x; ('type' => $v.WHAT === C1 && f($x).WHAT === C1, 'value' => same($v.value, $want), 'parameter' => same(f($x).value, $want)) };
law 'the method new, called to coerce, knows the coercion type', (2000 .. 2010).list, -> $y { my $d = Date.new($y, 1, 1); my C1(Any) $v = $d; my C1(Date) $w = $d; ('value' => same($v.value, $y), 'type' => $v.by === C1(Any), 'another type' => $w.by === C1(Date), 'not called to coerce' => !C1.new(value => 1).by.defined) };
law 'a child has the COERCE of a grandparent and its own; one that makes the wrong class is refused', (1,), -> $ { my C3(Any) $v = ['a', 'b']; my $a = $v; $v = (a => 'pair'); ('inherited' => $a.WHAT === C3 && same-str($a.value, 'a b'), 'its own' => $v.WHAT === C3 && same-str($v.value.join(' '), 'a pair'), 'makes the parent' => throws-a({ $v = False }, X::Coerce::Impossible) && throws-a({ my C3(Any) $w = True }, X::Coerce::Impossible), 'no candidate' => throws-a({ $v = Int }, X::Coerce::Impossible)) };

# Return types: what passes, and what each refusal is.
class Made { has $.val; multi method COERCE($val) { self.new(:$val) } }
subset Long of Str:D(Numeric) where *.chars > 3;
subset SmallVal of Rat where { .abs < 0.5 };
sub as-str($x --> Str(Numeric:D)) { $x }
sub as-made($x --> Made:D()) { $x }
sub as-long($x --> Long) { $x }
sub as-small($x --> SmallVal:D()) { $x }
law 'Nil and a Failure pass every coercive return type as they are', (&as-str, &as-made, &as-long, &as-small), -> &f { my $f = Failure.new('kept'); my $r = f($f); my $is = $r ~~ Failure; my $same = $r === $f; $f.so; $r.so; ('Nil' => f(Nil) === Nil, 'Failure' => $is && $same) };
law 'a return type that is a subset of a coercion type coerces, then asks the subset', (flat @ints.map(* * 100), 13, 12345, 1.5, 'text', 'abc', Int), -> $x { my $ok = $x.defined && (~$x).chars > 3; $ok ?? same(as-long($x), ~$x) !! quietly throws-a({ as-long($x) }, X::TypeCheck::Return) };
law 'a return type that coerces to a subset: what does not land in it is X::Coerce::Impossible', (0.2, '0.2', 0.45, '-0.3', 0, '1.3', 1.3, 7), -> $x { $x.Rat.abs < 0.5 ?? same(as-small($x), $x.Rat) !! throws-a({ as-small($x) }, X::Coerce::Impossible) };
law 'a return type T(F): the wrong type is X::TypeCheck::Return, a conversion that gives another type X::Coerce::Impossible', (13, 'x', 2.5), -> $x { my class ANumeric does Numeric { method Str { $x } }; my $ok = $x ~~ Str; ('conversion' => $ok ?? same(as-str(ANumeric.new), $x) !! throws-a({ as-str(ANumeric.new) }, X::Coerce::Impossible), 'type object' => throws-a({ as-str(Int) }, X::TypeCheck::Return), 'list' => throws-a({ as-str([1, 2]) }, X::TypeCheck::Return)) };

# Parameters.
law 'what a coercive parameter refuses is X::TypeCheck::Binding::Parameter, and the message names the type', (Any, Cool, [1], Mu), -> \x { my sub g(Str(Cool:D) $v) { $v }; my sub f(Str:D(Cool:D) $v) { $v }; my sub h(Str(Cool) $v) { $v }; my $list = x ~~ Array;
    ('Str(Cool:D)' => $list || (throws-a({ g(x) }, X::TypeCheck::Binding::Parameter) && exception-of({ g(x) }).message.contains('Cool:D')), 'Str:D(Cool:D)' => $list || (throws-a({ f(x) }, X::TypeCheck::Binding::Parameter) && exception-of({ f(x) }).message.contains('Cool:D')), 'Str(Cool)' => $list || x === Cool || throws-a({ h(x) }, X::TypeCheck::Binding)) };
law 'a subset of a coercion type on an optional parameter, and on a multi', @ints, -> $x { my subset ForceInt of Int(); my sub foo(ForceInt $f?) { $f }; my multi bar(ForceInt $f) { $f }; my multi bar($a, $b) { 'two' }; ('given' => same(foo(~$x), $x) && same(foo($x), $x), 'not given' => !foo().defined, 'multi' => same(bar(~$x), $x) && bar(1, 2) eq 'two') };
law 'a coercion to a subset with a condition takes what fits', (@ints, 'abc', (1, 2, 3)).flat.list, -> $x { my subset ZInt of Cool where *.elems; my sub foo(ZInt(Cool) $Z) { $Z }; same(foo($x), $x) };
law 'a coercion from the child of a type is the coercion from the type', @ints, -> $x { my class SStr is Str { }; my sub foo(Int:D(Str:D) $i) { $i }; my $s = SStr.new(:value(~$x)); same(foo($s), $x) && same(foo(~$x), $x) };
law 'a destructured named parameter coerces the value of a hash', words-domain(:n(10)), -> $w { my %m = $w => 1; my sub f(% (Str(Any) :$suffix)) { %m{$suffix} }; my regex word { .+ }; my $match = $w.match(/<suffix=&word>/); ('a match' => equal(f($match.hash), 1) && equal(f({ suffix => $w }), 1), 'in map' => alike(($match, $match)».hash.map(-> % (Str(Any) :$suffix) { %m{$suffix} }).List, (1, 1))) };
law 'a name without a sigil in Int(a) is the value', (flat @ints, 2.5, '7'), -> \a { same(Int(a), a.Int) && same(Str(a), a.Str) && same(Rat(a), a.Rat) };

# A role with a coercion type as its parameter.
law 'a coercion type given to a role: COERCE is called, and what it does not take is a binding error', @values, -> $x { my role R[::T] { method foo(T $var) { $var } }; my class Holder { has Str:D $.value is required; method COERCE(::?CLASS:U: Any:D $v) { self.new(:value($v.Str)) } }; my class A does R[Str:D(Numeric)] { }; my class B does R[Holder:D(Cool)] { };
    my role Two[::T1, ::T2] { method foo(T1 $a, T2 $b) { $a, $b } }; my class C does Two[Int:D(Str), Bool(Any)] { }; my $h = B.new.foo($x);
    ('Str' => $x ~~ Numeric | Str ?? same(A.new.foo($x), ~$x) !! True, 'COERCE' => $h.WHAT === Holder && same($h.value, ~$x), 'refused' => throws-a({ A.new.foo([1, 2]) }, X::TypeCheck::Binding::Parameter) && throws-a({ C.new.foo([1, 2], 1) }, X::TypeCheck::Binding::Parameter), 'two' => alike(C.new.foo('42', $x), (42, ?$x))) };

# Values written out, so that a wrong conversion method cannot give the right answer on both sides.
my @written = ('24', 24, 24e0, 24.0), ('3.141', 3, 3.141e0, 3.141), ('-7', -7, -7e0, -7.0), ('0', 0, 0e0, 0.0), ('42.13', 42, 42.13e0, 42.13), ('1e2', 100, 100e0, 100.0);
law 'a string assigned to a variable, an array or a hash of a number type by coercion is the number that it writes', @written, -> $s, $i, $n, $r { my Int(Any) $vi = 0; $vi = $s; my Num(Any) $vn = $s; my Rat(Str) $vr = $s; my Rat(Str) @a = $s, $r, $s; my Num(Any) %h = a => $s, b => True, c => $n; my Int(Any) %i = a => $s; my %k{Int(Str)} = $s => 1;
    ('Int' => same($vi, $i), 'Num' => same($vn, $n), 'Rat' => same($vr, $r), 'array' => alike(@a.List, ($r, $r, $r)), 'hash' => alike(%h<a b c>.List, ($n, 1e0, $n)) && same(%i<a>, $i), 'key' => alike(%k.keys.List, ($i,))) };
law 'a number that goes through Str(...) is the text of that number', ((42, '42'), (42.12, '42.12'), (1e0, '1'), (12345, '12345'), (-5, '-5'), (0.5, '0.5'), (2.5e0, '2.5'), ('The Answer', 'The Answer')), -> $x, $text { my Str(Any) $v = $x; my sub f(Str(Any) $p) { $p }; my sub g($y --> Str(Numeric:D)) { $y };
    ('return' => same(g($x), $text), 'variable' => same($v, $text), 'parameter' => same(f($x), $text), 'call' => same(Str($x), $text)) };
law 'a coercive return type judges each value by itself, whatever was returned before', (('Str(Numeric:D)', 'Int', '42', '42'), ('Str(Numeric:D)', '42', '43', '43'), ('Small()', '0.25', '1.5', 'refused'), ('Small()', '1.5', '0.25', '0.25'), ('Str(Numeric:D)', '4.5', 'Rat', 'refused'), ('Int(Cool:D)', 'Str', '"7"', '7')), -> $type, $first, $second, $want {
    my &f = EVAL 'my subset Small of Rat where { .abs < 0.5 }; sub ($x --> ' ~ $type ~ ') { $x }'; my ($a, $b) = EVAL("($first, $second)"); my $one = try { f($a).defined }; my $two = try { ~f($b) }; same-str($two // 'refused', $want) };

# Coercive parameters, wherever a parameter may stand.
law 'a coercive parameter of a sub, a method, a multi method, a block and a name makes its type of a list and of one value', (|(flat @ints, 'text', 2.5).map({ ($_, False).item }), ((1, 2), True).item, ([3, 4, 5], True).item, ((), True).item), -> $t { my ($x, $many) = $t.list; my @want = $many ?? |$x !! $x;
    my class M { method m(Array(Any) $v) { $v }; multi method w(Array(Any) $v) { $v }; method s(Str(Any) $v) { $v }; method n(Array(Any) :$v) { $v } }; my sub f(Array(Any) $v) { $v }; my &b = -> Array(Any) $v { $v };
    my %got = sub => f($x), method => M.m($x), object => M.new.m($x), multi => M.w($x), block => b($x), named => M.n(v => $x); |%got.sort(*.key).map({ .key => .value.WHAT === Array && alike(.value.List, @want.List) }), 'Str' => same-str(M.s($x), ~$x) };

done-laws;
