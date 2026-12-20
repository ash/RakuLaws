# Laws behind the files of roast/S06-signature/: the calls and declarations those files expect to fail, with their
# exceptions; the programs that must only compile; and what introspection.t asks of each parameter.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# An exception may come alone or in a group with others.
sub all-of($e) { !$e.defined ?? () !! $e.^name eq 'X::Comp::Group' ?? (|($e.panic // Empty), |$e.sorrows).List !! ($e,) }
sub of-type($e, $type) { all-of($e).first({ $_ ~~ ::($type) }) }
sub refused($program, $type = 'Exception', %attributes = {}) {
    my $e = exception-of({ EVAL $program });
    my $x = of-type($e, $type);
    $x.defined or return Mismatch.new(got => $e.defined ?? $e.^name !! 'lives', want => $type);
    ('type' => True, |%attributes.sort.map(-> $p { $p.key => same-str(($x."$p.key()"()).raku, $p.value.raku) })).List }

# ---- calls that must fail ----

my $taking = 'my sub testit(&t:(Int)) { t(12) }; my sub str(Str $x) { "foo" }; testit(&str)';
my $bool   = 'my sub testit(&t:(Int --> Bool)) { t(3) }; my Bool sub sb(Str $x) { False }; my Int sub ii(Int $x) { 1 }; my Int sub si(Str $x) { 0 }; testit(&';
law 'code with another signature, or no code, for a closure parameter', ($taking, 'my sub testit(&t:(Int)) { True }; my sub str(Str $x) { "foo" }; testit(&str)', $bool ~ 'sb)', $bool ~ 'ii)', $bool ~ 'si)', 'my sub t(&f) { 1 }; t(42)', 'my sub t(&f) { 1 }; my sub no { 3 }; t(no)',
    'my multi t1(&c:(Int)) { 1 }; my multi t1(&c:(Str)) { 2 }; my multi t1(&c:(Str --> Bool)) { 3 }; my multi t1(&c:(Mu, Mu)) { 4 }; t1(-> { 3 })'), -> $p { refused($p) };
law 'Callable &x wants code that says it gives a Callable', [1], -> $ {
    my sub plain(&x) { 1 }
    my sub strict(Callable &x) { 1 }
    ('plain' => equal(plain({ 'block' }), 1), 'strict' => throws-a({ strict({ 'block' }) }, X::TypeCheck::Binding::Parameter), 'fits' => equal(strict(sub (--> Callable) { &say }), 1)) };
law 'a & parameter whose default has its own name starts as itself, not as the sub', [1], -> $ {
    my $tracker = 'untouched';
    my sub foo(&foo = &foo) { $tracker = &foo.defined }
    my $e = exception-of({ foo });
    ('lives' => !$e.defined, 'the inner one' => $tracker === False) };
law 'too many, too few or wrong arguments', (
    'my sub a($x = 4) { $x }; a(g => 7)', 'my sub c(:$w = 4) { $w }; my $y; c(:$y)', 'my sub foo(:$x = 3) { $x }; foo(4)', 'my sub foo2(:$x = 3, :$y = 5) { $x + $y }; foo2(4)', 'my sub foo2(:$x = 3, :$y = 5) { $x + $y }; foo2(4, 10)', 'my sub q(:$x = 5) { $x }; q("x" => 5)',
    'my sub m(:$p!) { $p }; m()', 'my sub m(:$p is required) { $p }; m()', 'my sub t(Int :$x) { 1 }; t("BBQ")', 'my sub r(:y($x)) { $x }; r(:x(23))', 'my sub t(:i(:%j)) { 1 }; t(:j)', 'my sub t(:i(:%j)) { 1 }; t(:i)', 'my sub m(:x(:$y)!) { $y }; m()',
    'my sub a_zero() { }; a_zero("hello", "world")', 'my sub e() { return }; e("RT #64344")', 'my sub m($p, *@s) { 1 }; m()', 'my sub foo($n, *%h) { 1 }; foo 1, x => 20, y => 300, 4000', 'my sub foo(:$n!, *%h, *@a) { 1 }; foo 1, x => 20, y => 300, 4000', 'my sub foo(:$n is required, *%h, *@a) { 1 }; foo 1, x => 20, y => 300, 4000',
    'my sub foo($w, $x?, :$y = 2) { 1 }; foo(1, Mu, "something_extra", :y(3))', 'my sub pa(@a) { 1 }; pa(3)', 'my sub ph(%h) { 1 }; ph(3)', 'my sub i($f, *@a) { $f(|@a) }; i(sub ($a, $b) { 1 }, 1, 2, 3)', 'my sub swap(\x, \y) { my $z = y; y = x; x = $z }; my $a = 5; swap(42, $a)',
    '(sub () { 42 })(23)', '(-> { 42 })(23)', '({ 100 + $^x })()', '(sub ($x) { 1 })()', '(sub ($x) { 1 })(42, 5)', 'my sub f(@a) { 1 }; f(1, 2)', 'my sub simple { 1 }; simple( :golf<hotel> )', 'my sub simple { 1 }; simple( "india" )', 'my sub p { @_[0] }; p( :victor<whiskey> )', 'my sub n { %_<b> }; n( "zulu" )',
    'my sub bar([$x, $y, $z]) { 1 }; bar [1, 2]', 'my sub bar([$x, $y, $z]) { 1 }; bar [1, 2, 3, 4]', 'my sub baz([$x, $y?, $z?]) { 1 }; baz([])', 'my sub baz([$x, $y?, $z?]) { 1 }; baz([2, 3, 4, 5])', 'my sub t(::T $x, T $y) { 1 }; t(42, 4.2)', 'my sub d(::T $x) { my T $y = 4.2; 1 }; d(42)',
    'my sub f($x) returns Int { return $x }; f("m")', 'my sub g($x) returns Int { $x }; g("m")', 'my sub f(--> Nil) { return 1 }; f()', 'my $d = "str"; my sub o(Int $x = $d) { }; o()',
    'my sub pa { @^a }; pa(42)', 'my sub ph { %^a }; ph(42)', 'my sub pc { &^a }; pc(42)'), -> $p { refused($p) };

# ---- exceptions with what they say ----

my @errors =
    ('-> &:(Int) {}({;})', 'X::TypeCheck::Binding::Parameter', {}), ('my sub f (Int &b:(--> Bool)) { }', 'X::Redeclaration', {}), ('my sub f(Mu:D $a) {}; f(Int)', 'X::Parameter::InvalidConcreteness', { expected => 'Mu', got => 'Int' }), ('my sub f(Mu:U $a) {}; f(123)', 'X::Parameter::InvalidConcreteness', { expected => 'Mu', got => 'Int' }),
    ('UInt.abs', 'X::Parameter::InvalidConcreteness', { expected => 'Int', got => 'UInt' }), ('my sub rt123789(int $x) { $x }; rt123789(Int)', 'Exception', {}),
    ('my class A { submethod BUILD(:$!notthere = 10) { } }; A.new', 'X::Attribute::Undeclared', {}), ('{$foo; $^foo;}(1)', 'X::Undeclared', {}), ('{my $foo; $^foo;}(1)', 'X::Redeclaration', {}),
    ('my $a; sub weird{ $a = 42; $^a * 2 }', 'X::Placeholder::NonPlaceholder', { variable_name => '$a', placeholder => '$^a', decl => 'sub' }), ('my $a; my $block = { $a = 42; $^a * 2 }', 'X::Placeholder::NonPlaceholder', { variable_name => '$a', placeholder => '$^a' }),
    ('sub wrong1 ($a?, $b) {...}', 'X::Parameter::WrongOrder', {}), ('sub wrong2 ($a = 1, $b) {...}', 'X::Parameter::WrongOrder', {}), ('sub wrong3 ($a = 0, $b) {...}', 'X::Parameter::WrongOrder', {}), ('sub rt66822($opt?, $req) { "$opt, $req" }', 'X::Parameter::WrongOrder', {}), ('sub rt65324(*@x, $oops) { say $oops }', 'X::Parameter::WrongOrder', {}),
    ('sub rt54804( $v, $w?, $x?, $y? ) { 1 }; rt54804( 1, , 3, )', 'X::Syntax::InfixInTermPosition', {}), ('sub foo($x? is rw) {}', 'X::Trait::Invalid', { type => 'is', subtype => 'rw' }), ('sub foo($x is rw = 42) {}', 'X::Trait::Invalid', { type => 'is', subtype => 'rw' }),
    ('sub foo(Int $x = "omg") { }', 'X::Parameter::Default::TypeCheck', {}), ('sub foo(Bool $b = sub { False }) {}', 'X::Parameter::Default::TypeCheck', {}), ('my class BSON::Javascript { }; multi c1 (BSON::Javascript :$js2 = "") { }', 'X::Parameter::Default::TypeCheck', {}),
    ('my sub f(--> Nil) { return Failure.new(X::AdHoc.new(4)) }', 'X::AdHoc', {}), ('sub quuux ($?VERSION) { ... }', 'X::Parameter::Twigil', {});
law 'the type of the exception and its attributes', @errors, -> $program, $type, %attributes {
    my $e = exception-of({ EVAL $program });
    my $x = of-type($e, $type);
    $x.defined
        ?? ('type' => True, |%attributes.sort.map(-> $p { my $v = $x."$p.key()"(); $p.key => same-str($v.defined ?? ~$v !! $v.^name, $p.value) })).List
        !! Mismatch.new(got => $e.defined ?? $e.^name !! 'lives', want => $type) };
law 'several signatures for one body: the same names in each, and only for a multi', ('multi sub x ($x, $y) | ($x, $y, $z) { 1 }', 'multi sub x ($x, $y) | ($x, @y) { 1 }', 'only sub y (Int $x, Str $y) | (Str $x, Int $y) { 1 }'), -> $p { refused($p) };
law 'the message of a refused call has the call with its types, and the signature', (
    ('sub foo(%h) { %h }; foo(1, 2); 1', ('(%h)', 'foo(Int, Int)')), ('sub rt72082(@a, $b) {}; rt72082(5)', ('rt72082(Int)', '(@a, $b)', 'signature')), ('sub foo(Str) {}; foo 42', ('foo(Int)', '(Str)', 'signature')), ('multi rt78670(Int) {}; my $str = "foo"; rt78670 $str', ('rt78670(Str', 'signature', '(Int'))), -> $program, @words {
    my $m = ~(exception-of({ EVAL $program }) // 'lives');
    (|@words.map({ $_ => ?$m.contains($_) }), 'call' => ?($m ~~ /:i call /)).List };

# ---- programs that must compile ----

law 'declarations that are fine', ('sub quuuux ($!) { ... }', 'sub foo(::T $?) {}', ':($:)', ':(::T $x)', 'sub q($x is copy) { my $y }', 'my sub p(:b(:$th)) { $th }', 'sub h(::T $x, T $y) { }; &h.signature.params[1].type.^name'), -> $p {
    my $e = exception-of({ EVAL "$p; 1" }); !$e.defined || Mismatch.new(got => $e.^name, want => 'compiles') };
law 'a program that only asks for .raku of a nameless \\ or | prints nothing, a Bool literal as a parameter is warned about', (
    ('sub wtvr(|) {}; &wtvr.raku', '', False), ('sub prcl(\\) {}; &prcl.raku', '', False), ('-> True  { }($)', '', True), ('-> False { }($)', '', True), ('-> Bool  { print "ok" }(True)', 'ok', False)), -> $program, $out, $warned {
    my $p = run $*EXECUTABLE, '-e', $program, :out, :err;
    my $got = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ('STDOUT' => same-str($got, $out), 'STDERR' => $warned ?? ?$err.contains('smartmatch') !! same-str($err, '')) };

# ---- what introspection.t asks ----

my constant @flags = <readonly rw copy raw slurpy optional invocant named>;
sub d-flags(*%set) { @flags.map({ %set{$_} // '' }).List }
my @asked =
    ('$x, Int $y?, :$z', '$x $y $z', ('111', '000', '000', '000', '000', '011', '000', '001')), (':x($a)! is rw, :$y is raw, :$z is copy', '$a $y $z', ('000', '100', '001', '010', '000', '011', '000', '111')),
    ('*@pos, *%named', '@pos %named', (Any, '00', '00', '00', '11', Any, '00', '01')), ('|c', 'c', (Any, '0', '0', Any, '0', Any, '0', '0')), ('\x', 'x', (Any, '0', '0', '1', '0', '0', '0', '0'));
law 'every flag of every parameter of a signature, and the names', @asked, -> $text, $names, @want {
    my $s = EVAL("sub ($text) \{ }").signature;
    my @p = $s.params;
    ('a list' => $s.params ~~ Positional, 'all are Parameters' => ?@p.map({ $_ ~~ Parameter }).all, 'names' => same-str(@p.map(*.name).join(' '), $names),
     |@flags.kv.map(-> $i, $f { |($f => same-str(@p.map({ ."$f"() ?? '1' !! '0' }).join, @want[$i]) if @want[$i].defined) })).List };
law 'named_names and the name of a parameter given by several names', ((':x($a)!', 'x', '$a'), (':x(:y(:z($a)))', 'x y z', '$a'), (':$b', 'b', '$b')), -> $text, $names, $name {
    my $p = EVAL(":($text)").params[0];
    same-str($p.named_names.sort.join(' '), $names) && same-str($p.name, $name) };
law 'the type of a parameter and its default', [1], -> $ {
    my sub a($x, Int $y?, :$z) { }
    my @l = &a.signature.params;
    my sub e($x = 3, $y = { 2 + 3 }) { }
    my @d = &e.signature.params>>.default;
    ('types' => @l[0].type === Any && @l[1].type === Int, 'code' => ?@d.map({ $_ ~~ Code }).all, 'first' => equal(@d[0].(), 3), 'second' => equal(@d[1].().(), 5)) };
law 'the constraints of a parameter with where, without one and with a literal', [1], -> $ {
    my sub f(Int $x where { $_ % 2 == 0 }) { }
    my sub g(Any $x where Int) { }
    my ($f, $g) = &f.signature.params[0], &g.signature.params[0];
    ('where' => ?(4 ~~ $f.constraints) && ?(5 !~~ $f.constraints), 'none' => ?(5 ~~ (-> $x { }).signature.params[0].constraints), 'a type' => ?(3 ~~ $g.constraints) && !(3.5 ~~ $g.constraints),
     'a literal' => ?(3 ~~ :(3).params[0].constraints) && :(3).params[0].type === Int) };
role WithClass { sub a($a, $b, ::?CLASS $c) { }; method foo { &a } }
class DoesIt does WithClass { }
law 'the text of a signature with ::?CLASS, and of the topic of a block', [1], -> $ {
    ('::?CLASS' => same-str(DoesIt.foo.signature.raku, ':($a, $b, ::?CLASS $c)'), 'topic' => ?({ $_ }.signature.params[0].raku ~~ / 'OUTER::<$_>' /)) };
law 'the prefix and the suffix of a parameter', (('$a', '', ''), ('*@a', '*', ''), ('**@a', '**', ''), ('*%s', '*', ''), ('+@a', '+', ''), (':$a', '', ''), ('$a?', '', '?'), (':$a!', '', '!'), ('@a = [1,2,3]', '', ''), (':@a = [1,2,3]', '', '')), -> $text, $prefix, $suffix {
    my $p = EVAL(":($text)").params[0];
    same-str($p.prefix, $prefix) && same-str($p.suffix, $suffix) };

done-laws;
