# Laws behind roast/S12-coercion/coercion-types.t, coercion-methods.t, coercion-return.t and parameterized.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints   = flat small-ints(:max(8)), ints(:n(40));
my @rats   = small-rats(:n(40));
my @mixed  = flat @ints, @rats, @ints.map(~*), 2.5e0, True;
my @any    = flat @mixed, 'abc', Int, Str, Any, [1, 2], { a => 1 };

# T(F) takes an F, gives a T.
law 'a T(F) parameter binds exactly the values of F and T, and is a T inside', @any, -> $x { my sub f(Str(Cool:D) $v) { $v }; my sub g(Int(Rat:D) $v) { $v }; my $ok-f = $x.defined && $x ~~ Cool; my $ok-g = ($x ~~ Rat:D) || ($x ~~ Int);
    ('Str(Cool:D)' => ?(try { f($x); 1 }) === ($ok-f || $x ~~ Str), 'its value' => !$ok-f || same(f($x), $x.Str), 'Int(Rat:D)' => ?(try { g($x); 1 }) === $ok-g, 'its value too' => !($ok-g && $x.defined) || $x ~~ Bool || same(g($x), $x.Int)) };
law 'a value already of the target type is passed untouched', @ints, -> $x { my sub f(Int(Any) $v) { $v }; my sub g(Str(Any) $v) { $v }; my sub h(Array(Any) $v) { $v }; my @a = $x, 1; f($x) === $x && g("s$x") === "s$x" && h(@a) =:= @a || h(@a) === @a };
law 'coercion calls the method of the name of the type', @mixed, -> $x { my sub i(Int() $v) { $v }; my sub s(Str() $v) { $v }; my sub n(Num() $v) { $v }; my sub r(Rat() $v) { $v }; my sub b(Bool() $v) { $v }; my sub a(Array() $v) { $v };
    ('Int' => $x ~~ Bool || same(i($x), $x.Int), 'Str' => same(s($x), $x.Str), 'Num' => same(n($x), $x.Num), 'Rat' => $x ~~ Num || equal(r($x), $x.Rat), 'Bool' => same(b($x), $x.Bool), 'Array' => a($x) ~~ Array && equal(a($x).elems, 1)) };
law 'a variable, an array and a hash of a coercion type coerce on every assignment', pairs-of(@mixed, @mixed), -> $x, $y { my Str(Any) $s = $x; my $one = $s; $s = $y; my Str(Any) @a = $x, $y; @a.push($x); my Str(Any) %h = a => $x; %h<b> = $y;
    ('first' => same($one, ~$x), 'second' => same($s, ~$y), 'array' => alike(@a.List, (~$x, ~$y, ~$x)), 'hash' => alike(%h<a b>.List, (~$x, ~$y))) };
law 'a coercion that fails throws or leaves a Failure, never a number', strings(:n(40)).grep({ !defined try +$_ }).list, -> $s { my Int(Str) $v = '42'; my $threw = !(try { $v = $s; 1 }); my $failed = $v ~~ Failure; $v.so; $threw || $failed };
law 'nested coercions go through the type in the middle', @rats, -> $x { my Str(Int(Cool)) $v = $x; my sub f(Str(Int(Cool)) $p) { $p }; same($v, ~$x.Int) && same(f($x), ~$x.Int) };
law 'a coercion type as a key type of a hash',     @ints, -> $x { my %h{Int(Str)} = ~$x => 1; same(%h.keys[0], $x) && equal(%h{$x}, 1) };
law 'an optional coercive parameter not given is the target type', [1], -> $ { my sub f(Int(Str) $v?) { $v }; my sub g(Int(Str) :$n) { $n }; my sub h(Int(Str) $v = '7') { $v }; f() === Int && g() === Int && h() === 7 && g(n => '5') === 5 };
law 'multi dispatch on coercion types goes by the types accepted, source or target', @mixed, -> $x { my multi f(Int $v) { 'int' }; my multi f(Num(Rat) $v) { 'rat ' ~ $v.^name }; my multi f($v) { 'other' }; same-str(f($x), $x ~~ Int ?? 'int' !! $x ~~ Rat | Num ?? 'rat Num' !! 'other') };
law 'the gist of a coercion type, and what is inside', [1], -> $ { Str(Any).gist eq '(Str(Any))' && Int(Str).^name eq 'Int(Str)' && Int(Str).^target_type === Int && Int(Str).^constraint_type === Str };
law 'coercion to an enum',                         (0 .. 2).list, -> $n { my enum Abc <a b c>; my sub f(Abc(Any) $v) { $v }; f($n) ~~ Abc && equal(f($n).value, $n) && f(f($n)) === f($n) };

# COERCE and friends.
class Temp { has $.deg; has $.how; multi method COERCE(Int:D $n) { self.new(deg => $n, how => 'int') }; multi method COERCE(Str:D $s) { self.new(deg => +$s, how => 'str') }; multi method COERCE(Pair:D $p) { self.new(deg => $p.value, how => $p.key) } }
class WarmTemp is Temp { }
law 'T(v) and T() on a parameter or a variable use COERCE of T', @ints, -> $x { my sub f(Temp() $t) { $t }; my Temp() $v = $x; my Temp(Str) $w = ~$x; my $t = f($x);
    ('parameter' => $t ~~ Temp && same($t.deg, $x) && $t.how eq 'int', 'variable' => same($v.deg, $x), 'by type' => equal($w.deg, $x) && $w.how eq 'str', 'call' => same(Temp($x).deg, $x), 'pair' => f((kelvin => $x)).how eq 'kelvin', 'already' => f($t) === $t) };
law 'COERCE that has no candidate for the value is X::Coerce::Impossible', (1.5, 2e0, [1], Int, set(1)), -> $x { my sub f(Temp() $t) { $t }; throws-a({ f($x) }, X::Coerce::Impossible) && throws-a({ my Temp() $v = $x }, X::Coerce::Impossible) };
law 'COERCE of a child class makes the child',     @ints, -> $x { my sub f(WarmTemp() $t) { $t }; f($x).WHAT === WarmTemp && same(f($x).deg, $x) };
law 'COERCE that returns something else is refused', @ints, -> $x { my class Bad { method COERCE($v) { $v } }; my sub f(Bad() $b) { $b }; throws-a({ f($x) }, X::Coerce::Impossible) };
law 'a method named after the target comes before COERCE, new is the last resort', @ints, -> $x { my class ByNew { has $.v; multi method new(Int:D $n) { self.bless(v => $n) } }; my class Target { ... }; my class Source { has $.v; method Target { Target.new(v => $!v) } }; my class Target { has $.v; method COERCE($o) { self.new(v => 'COERCE') } };
    my sub n(ByNew() $b) { $b }; my sub t(Target() $b) { $b }; same(n($x).v, $x) && same(t(Source.new(v => $x)).v, $x) && same(t($x).v, 'COERCE') };
law 'a role coerces into an instance of its pun',  @ints, -> $x { my role R { has $.s; multi method COERCE(Int:D $n) { self.new(s => ~$n) } }; my sub f(R() $r) { $r }; f($x) ~~ R && same(f($x).s, ~$x) };

# Return types.
law 'a coercive return type coerces, lets Nil and Failure through, and refuses the rest', @any, -> $x { my sub f($v --> Str(Numeric:D)) { $v }; my $ok = $x ~~ Numeric:D || $x ~~ Str;
    ('accepts' => ?(try { f($x); 1 }) === $ok, 'value' => !$ok || !$x.defined || same(f($x), $x.Str), 'error' => $ok || throws-a({ f($x) }, X::TypeCheck::Return), 'Nil' => f(Nil) === Nil, 'Failure' => do { my $r = f(Failure.new('x')); my $is = $r ~~ Failure; $r.so; $is }) };
law 'a coercive return type works on methods and blocks, and with return', @mixed, -> $x { my class C { method m($v --> Str()) { $v }; method r($v --> Str()) { return $v } }; my $b = -> $v --> Str() { $v }; same(C.m($x), ~$x) && same(C.r($x), ~$x) && same($b($x), ~$x) };
law 'a coercion into a subset must land in the subset', @rats, -> $x { my subset Small of Int where { .abs < 5 }; my sub f($v --> Small()) { $v }; my sub g(Small() $v) { $v }; my $ok = $x.Int.abs < 5; ('return' => ?(try { f($x); 1 }) === $ok, 'parameter' => ?(try { g($x); 1 }) === $ok, 'value' => !$ok || (same(f($x), $x.Int) && same(g($x), $x.Int))) };

# A role with a coercion type as its parameter.
law 'a coercion type as a type parameter coerces in the methods of the role', @mixed, -> $x { my role Box[::T] { method take(T $v) { $v } }; my class StrBox does Box[Str:D(Cool)] { }; my role Two[::A, ::B] { method both(A $a, B $b) { ($a, $b) } }; my class IB does Two[Str(Any), Bool(Any)] { };
    same(StrBox.take($x), ~$x) && throws-a({ StrBox.take(Mu.new) }) && alike(IB.both($x, $x), (~$x, ?$x)) };

# More of COERCE, and of the targets with a smiley.
class SubTemp is Temp { submethod COERCE(Numeric:D $n) { self.new(deg => $n * 10, how => 'sub') } }
class SubSubTemp is SubTemp { multi method COERCE(List:D $l) { self.new(deg => $l[0], how => 'list') } }
law 'a submethod COERCE works for its own class, hides what it inherits there, and is not inherited', @ints, -> $x { my sub f(SubTemp() $t) { $t }; my sub g(SubSubTemp() $t) { $t }; my SubTemp() $v = $x;
    ('its class' => f($x).WHAT === SubTemp && equal(f($x).deg, $x * 10) && equal($v.deg, $x * 10), 'hides' => throws-a({ f(~$x) }, X::Coerce::Impossible), 'not inherited' => g($x).WHAT === SubSubTemp && same(g($x).deg, $x) && g($x).how eq 'int', 'grandparent' => same(g(~$x).deg, $x), 'own' => same(g(($x,)).deg, $x)) };
law 'a role with a multi new coerces into an instance of its pun', @ints, -> $x { my role R { has Str:D $.attr is required; multi method new(Int:D $n) { self.new(attr => "new $n") }; multi method COERCE(Str:D $s) { R.new(attr => "COERCE $s") } };
    my $n = R($x); my $s = R(~$x); ('new' => same-str($n.attr, "new $x"), 'COERCE' => same-str($s.attr, "COERCE $x"), 'pun' => $n.WHAT === R.^pun && $s.WHAT === R.^pun) };
law 'a return type T:D() makes a T with COERCE, and COERCE must return a defined one', @any, -> $x { my class Made { has $.val; multi method COERCE(Num) { Made }; multi method COERCE($val) { self.new(:$val) } }; my sub f($v --> Made:D()) { $v }; my class Nasty { multi method COERCE(Str) { ::?CLASS } }; my sub g($v --> Nasty:D()) { $v };
    ('a value' => $x ~~ Num || (f($x).WHAT === Made && f($x).val === $x), 'a type object from COERCE' => $x !~~ Num || throws-a({ f($x) }, X::Coerce::Impossible), 'a type object, or no candidate' => throws-a({ g($x) }, X::Coerce::Impossible), 'Nil' => f(Nil) === Nil) };
law 'the method named after the target must return the target, and a defined one for :D', (1,), -> $ { my class C { ... }; my class P { method C { C }; method D { 5 } }; my class C is P { }; my class D is P { };
    my sub c(C(P) $x) { $x }; my sub d(D(P) $x) { $x }; my sub cd(C:D(P) $x) { $x }; my sub s(Str:D(Cool:D) $x) { $x }; my sub t(Str(Cool:D) $x) { $x };
    ('right' => c(P) === C, 'another type' => throws-a({ d(P) }, X::Coerce::Impossible), 'not defined' => throws-a({ cd(P) }), 'source not defined' => throws-a({ s(Cool) }) && throws-a({ t(Cool) }), 'defined' => same-str(s(23), '23') && same-str(t(23), '23')) };
law 'a variable of a coercion type starts as the target type', (1,), -> $ { my Int(Any) $i; my Str() $s; my Rat(Str) $r; my Int() @a; my Int() %h; $i === Int && $s === Str && $r === Rat && @a.elems == 0 && %h.elems == 0 };
law 'a coercion type on the invocant gives the method the target', (1,), -> $ { my class Kid { ... }; my class Co { method Kid { Kid.new }; method inv(Kid(Co) \SELF:) { SELF } }; my class Kid is Co { }; Co.inv.WHAT === Kid && Kid.inv === Kid };
law 'a value T(F) does not take: Impossible from .^coerce, a type check in an assignment', (pi, 1, 2.5, True, [1], Any), -> $x { ('Int(Str)' => throws-a({ Str(Date).^coerce($x) }, X::Coerce::Impossible), 'variable' => throws-a({ my Rat(Str) $v = $x }, X::TypeCheck::Assignment) || $x ~~ Rat,
    'that it takes' => Int(Str).^coerce('42') === 42) };

table 'int-coercion', ('12', ' 12 ', '1e2', '1/2', 'x', '', 1.9, -1.9, 2e0, True, (1, 2, 3), { a => 1 }, 1 .. 4, '３'), -> $x { my Int() $v = $x; $v };
done-laws;
