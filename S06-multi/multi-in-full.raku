# Laws behind roast/S06-multi/by-trait.t, lexical-multis.t, positional-vs-named.t, proto.t, subsignature.t, syntax.t,
# type-based.t and value-based.t: the calls of those files with the answers written beside them
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub names($e) { $e.defined ?? ($e.^name eq 'X::Comp::Group' ?? (|($e.panic // Empty), |$e.sorrows).map(*.^name).join(' ') !! $e.^name) !! 'lives' }

# ---- positionals against names, for every order of the names and both orders of declaration ----

my @earths =
    '(:$me!, :$him!, :$her!) {"me $me him $him her $her"}', '(:$me!, :$him!) {"me $me him $him"}', '(:$me) {"me $me"}', '(:$him) {"him $him"}',
    '($me, :$you!) {"pos $me you $you"}', '($me, :$her!) {"pos $me her $her"}', '($me, $you) {"pos $me pos $you"}', '($me, $you, :$her!) {"pos $me pos $you her $her"}';
my %earth = (<declared reversed> X <plain captured>).map(-> ($order, $form) {
    my @lines = $order eq 'declared' ?? @earths !! @earths.reverse;
    @lines .= map({ .subst(/^ '(' (<-[)]>*) ')'/, { "(|c($0))" }) }) if $form eq 'captured';
    "$order $form" => EVAL @lines.map({ "my multi f$_; " }).join ~ '&f' });
my @asked = (\(me => 1), 'me 1'), (\(him => 2), 'him 2'),
    |(\(me => 1, him => 2), \(him => 2, me => 1)).map({ ($_, 'me 1 him 2') }),
    |(\(me => 1, him => 2, her => 3), \(him => 2, me => 1, her => 3), \(her => 3, me => 1, him => 2), \(her => 3, him => 2, me => 1),
      \(me => 1, her => 3, him => 2), \(him => 2, her => 3, me => 1)).map({ ($_, 'me 1 him 2 her 3') }),
    (\('b', you => 4), 'pos b you 4'), (\('c', her => 3), 'pos c her 3'), (\('d', 'e'), 'pos d pos e'), (\('f', 'g', her => 3), 'pos f pos g her 3');
law 'the names and the number of positionals choose the candidate, in whatever order either is written', @asked, -> $c, $want {
    %earth.keys.sort.map(-> $k { $k => same-str((try %earth{$k}(|$c)) // $!.^name, $want) }).List };

# ---- is rw and native candidates ----

my $log = '';
my multi uno(Int $ro)       { $log ~= 'ro '; 1 + $ro }
my multi uno(int $rw is rw) { $log ~= 'native '; $rw * 2 }
my multi uno(Int $rw is rw) { $log ~= 'rw '; ++$rw }
law 'of Int, int is rw and Int is rw: a value, a native variable and a variable each find their own', (42, 99, 50, 0, -3), -> $x {
    $log = '';
    my $var = $x; my int $native = $x;
    my $r := (uno(42), uno($var), uno($native)).List;
    alike($r, (43, $x + 1, $x * 2)) && equal($var, $x + 1) && equal($native, $x) && same-str($log, 'ro rw native ') };
law 'a native variable goes to the int is rw candidate, a literal to the other', (42, 1, 0), -> $x {
    my multi f(int $v is rw) { 1 }
    my multi f(Int $v)       { 2 }
    my int $native = $x;
    ('variable' => equal(f($native), 1), 'declared in the call' => equal(f(my int $here = 42), 1), 'literal' => equal(f(1), 2)) };
law 'a call made many times keeps telling a variable from a value', (500,), -> $times {
    my multi f($x is rw) { 1 }
    my multi f($x)       { 2 }
    my @value = (^$times).map({ f([]) });
    my @variable;
    for ^$times { @variable.push: f($ = []) }
    ('values' => alike(@value.unique.List, (2,)), 'variables' => alike(@variable.unique.List, (1,)), 'each' => equal(+@variable, $times)) };

# ---- programs that are refused, and by which exception ----

my @refused =
    ('a lexical multi outside its block', '{ my multi lexi() { 42 } }; lexi()', 'X::Undeclared::Symbols'),
    ('two lexical multis outside their blocks', '{ my multi lex() { 1 }; { my multi lex($x) { 2 } } }; lex("kava")', 'X::Undeclared::Symbols'),
    ('a value the proto does not accept', 'my proto f(Int $x) {*}; my multi f($) { "default" }; f "foo"', 'X::TypeCheck::Argument'),
    ('two subs of one name', 'sub i2(Int $x, Str $y) {1}; sub i2(Int $x, Str $y) {2}', 'X::Redeclaration'),
    ('a multi and a sub', 'multi sub i1(Int $x) {}; sub i1(Int $x, Str $y) {}', 'X::Redeclaration'),
    ('two protos', 'proto r($a){}; proto r($c,$d){};', 'X::Redeclaration'),
    ('a variable and a sub', 'my &x; sub x {}', 'X::Redeclaration'),
    ('our multis without a proto', 'my class R { our multi sub a(Int $x) { 1 }; our multi sub a(Str $x) { 2 } }', 'X::Declaration::Scope::Multi'),
;
law 'the exception names what is wrong with the declaration or the call', @refused, -> $what, $program, $type {
    my $e = exception-of({ EVAL $program });
    my @all = $e.defined && $e.^name eq 'X::Comp::Group' ?? (|($e.panic // Empty), |$e.sorrows) !! ($e,);
    @all.first({ .defined && $_ ~~ ::($type) }).defined || Mismatch.new(got => names($e), want => $type) };
law 'a candidate of an inner block is not there in the outer one', (1, 'pivo'), -> $v {
    my multi lex() { 1 }
    my @in;
    { my multi lex($x) { 2 }; @in = lex(), lex('syr') }
    alike(@in, [1, 2]) && equal(lex(), 1) && throws-a({ EVAL 'lex($v)' }) };
law 'programs that must compile', (
    'class TestA { has $.b; proto method b {} }', 'class TestB { proto method b {}; has $.b }', 'multi foo($a where { $_ == False } = True) { }; foo(False)',
    'multi with($a where { $_ > 1 } = 2) { $a }; with() == 2 or die', 'multi e() { nextsame }; e()'), -> $program {
    same-str(names(exception-of({ EVAL "\{ $program \}; 1" })), 'lives') };
law 'a multi is no number, and has its name as a string', [1], -> $ {
    my multi foo()   { }
    my multi foo($x) { }
    ('number' => throws-a({ +&foo }), 'string' => (quietly ~&foo).contains('foo')) };

# ---- declarations without a signature, and what a multi may hold ----

multi sub bare { 'empty' }
multi sub bare($a) { 'one' }
multi barer { 'empty' }
multi barer($a) { 'one' }
law 'a multi written without a signature takes no arguments', (42, 'x', Any), -> $v {
    ('multi sub' => alike((bare(), bare($v)), <empty one>), 'multi' => alike((barer(), barer($v)), <empty one>), 'two' => throws-a({ EVAL 'bare(1, 2)' })) };
law 'a nameless method made inside a multi is called by .$', (21, -4, 0), -> $x {
    my multi sub kangaroo() { return method () { self * 2 } }
    my $m = kangaroo();
    equal($x.$m(), 2 * $x) };
law 'a required scalar slurpy needs one argument at least', ((), (1,), (1, 2, 3), (1 .. 3,)), -> @args {
    my proto mmd(*@) {*}
    my multi mmd()           { 1 }
    my multi mmd(*$x, *@xs)  { 2 }
    equal(mmd(|@args), @args ?? 2 !! 1) };

# ---- protos ----

my class A { }
my class B { }
my proto bar(| ($x)) { * }
my multi bar(| (A $x)) { 2 }
my multi bar(| (B $x)) { 3 }
my multi bar(| where { $_[0] == 42 }) { 1 }
law 'an anonymous capture chooses by the type inside it and by a where clause', ((A.new, 2), (B.new, 3), (42, 1), (41, 'X::Multi::NoMatch')), -> $v, $want {
    same-str((try bar($v)) // $!.^name, $want) };
law 'a proto of a reduction is called by the reduction, with all that follows it', (1,), -> $ {
    proto prefix:<[+]>(*@args) { my $sum = 0; $sum = $sum + $_ for @args; $sum * 2 }
    alike(([+] 1, 2, 3), 12) };
my class Holder {
    our proto sub a(|) { * }
    our multi sub a(Int $x) { 'Int ' ~ $x }
    our multi sub a(Str $x) { 'Str ' ~ $x }
}
law 'our multis of a class, called from outside', ((3, 'Int 3'), ('f', 'Str f'), ([4, 5], 'X::Multi::NoMatch')), -> $v, $want { same-str((try Holder::a($v)) // $!.^name, $want) };

# ---- by type, by value and by where ----

my role Foo[\] { }
my class Bar {
    proto method baz($ --> Bool:D) {*}
    multi method baz(::T: $ where Foo[T] --> True) { }
    multi method baz($ --> False) { }
}
law 'a where clause may name a role of the captured type of the invocant', ((Foo[Bar], True), (Foo[Int], False), (42, False)), -> $v, $want { alike(Bar.baz($v), $want) };
my class Scissor { }; my class Paper { }; my class Stone { }
my multi faked(Scissor $x, Paper $y) { 1 }
my multi faked($x, $y where { $x.WHAT.gist eq $y.WHAT.gist }) { 0 }
my multi faked($x, $y) { -1 }
law 'a where clause that compares the types of two arguments', ((Scissor, Paper) X (Scissor, Paper, Stone)).map(*.List).eager.List, -> $a, $b {
    my $want = $a === Scissor && $b === Paper ?? 1 !! $a === $b ?? 0 !! -1;
    ('objects' => equal(faked($a.new, $b.new), $want), 'types' => equal(faked($a, $b), $want)) };
my multi m($x, $y where { $x == $y }) { 0 }
my multi m($x, $y) { 1 }
my multi y(::T $x, T $y) { 1 }
my multi y($x, $y) { 2 }
law 'a where clause and a captured type that look at both arguments', ((2, 3), (1, 1), (1, 2), (1, 2.5), (2.5, 2.5), (1, 1e0), ('1', 1)), -> $a, $b {
    ('where' => equal(m($a, $b), $a == $b ?? 0 !! 1), 'type' => equal(y($a, $b), $a.WHAT === $b.WHAT ?? 1 !! 2)) };
my multi nought($ where 0) { 1 }
my multi nought($x) { $x + 1 }
law 'a literal as the where clause', (0, 3, -1, 0e0, 2.5), -> $x { equal(nought($x), $x == 0 ?? 1 !! $x + 1) };
my multi typed(Int @a)   { 'Array of Int' }
my multi typed(Str @a)   { 'Array of Str' }
my multi typed(Array @a) { 'Array of Array' }
my multi typed(Int %a)   { 'Hash of Int' }
my multi typed(Str %a)   { 'Hash of Str' }
my multi typed(Array %a) { 'Hash of Array' }
law 'typed containers, also of Arrays, find the candidate of their type', [1], -> $ {
    my Int @i = 3, 4; my Str @s = <foo bar>; my Array @a = [1, 2], [3, 4];
    my Int %i = a => 1, b => 2; my Str %s = :a<b>, :b<c>; my Array %a = a => [1, 2], b => [3, 4];
    ('arrays' => alike((typed(@i), typed(@s), typed(@a)), ('Array of Int', 'Array of Str', 'Array of Array')),
     'hashes' => alike((typed(%i), typed(%s), typed(%a)), ('Hash of Int', 'Hash of Str', 'Hash of Array')),
     'empty' => alike((typed(my Int @), typed(my Str %)), ('Array of Int', 'Hash of Str')), 'untyped' => throws-a({ typed([1, 2]) }, X::Multi::NoMatch)) };
my class NotCool { method Int() { 42 } }
my multi coerced(Int() $) { 1 }
my multi coerced(Cool $) { 2 }
law 'Int() takes an Int and what is not Cool, also a type object', ((42, 1), ('omg', 2), (NotCool, 1), (NotCool.new, 1), (2.5, 2)), -> $v, $want { equal(coerced($v), $want) };
law 'the captured type as the return type: what is returned and refused is in the exception', (42, 0, -7), -> $x {
    my sub foo(::T \x --> T) { x }
    my sub bar(::T \x --> T) { x.Num }
    my $e = exception-of({ bar($x) });
    ('kept' => same(foo($x), $x), 'type' => same-str(names($e), 'X::TypeCheck::Return'), 'got' => same($e.?got, $x.Num)) };
my multi word('foo') { 1 }
my multi word('bar') { 2 }
my multi number(1) { 'a' }
my multi number(2) { 'b' }
my multi number(Int $x) { 'c' }
my multi number($x) { 'd' }
my multi number(-1) { 'e' }
law 'literals in a signature', (('foo', 1), ('bar', 2), ('baz', 'X::Multi::NoMatch'), ('', 'X::Multi::NoMatch'), ('Foo', 'X::Multi::NoMatch')), -> $v, $want { same-str((try word($v)) // $!.^name, $want) };
law 'number literals before Int before anything', ((1, 'a'), (2, 'b'), (3, 'c'), ('x', 'd'), (-1, 'e'), (1.5, 'd'), ('1', 'd'), (0, 'c')), -> $v, $want { same-str(number($v), $want) };

done-laws;
