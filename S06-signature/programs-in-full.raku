# Laws behind the files of roast/S06-signature/: the subs those files declare, called as they call them,
# with the values they must give. One table for each subject.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# What a program gives, or the name of its exception.
sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }

# ---- arity.t ----

my @arities = ('', 0, 0), ('$a', 1, 1), ('$a, $b', 2, 2), ('$a, $b, @c', 3, 3), ('$a, $b, @c, %d', 4, 4), ('$x?, $y?', 0, 2), ('$x, :$y', 1, 1), ('$x, :$y!, :$z', 1, 1),
    ('$', 1, 1), ('$, $', 2, 2), ('$, $, @', 3, 3), ('$, $, @, %', 4, 4), ('*@a', 0, Inf), ('*%a', 0, 0), ('$a, $b, $c?', 2, 3);
law 'arity and count of a sub and of a pointy block with a signature', @arities, -> $sig, $arity, $count {
    my (&s, &p) = EVAL "(sub ($sig) \{ }), (-> {$sig} \{ })";
    ('sub' => &s.arity == $arity && &s.count == $count, 'pointy block' => &p.arity == $arity && &p.count == $count) };
law 'arity and count of a block with placeholders and of the pointy block with those parameters', (1, 2, 3), -> $n {
    my @l = <a b c>.head($n);
    my (&b, &p) = EVAL 'my $x = { ' ~ @l.map('$^' ~ *).join(',') ~ ' }; my $y = -> ' ~ @l.map('$' ~ *).join(', ') ~ ' { ' ~ @l.map('$' ~ *).join(',') ~ ' }; ($x, $y)';
    ('arity' => equal(&b.arity, $n) && equal(&p.arity, $n), 'count' => equal(&b.count, $n) && equal(&p.count, $n)) };
law 'the parameters counted here and in a sub that was given the code', (-> $a, $b, $c? { }, { $^a }, sub { }, -> *@a, :$n { }).map({ (.item, .signature.params.elems) }).List, -> $code, $n {
    my sub indirect-count(Code $c) { +$c.signature.params }
    equal(indirect-count($code), $n) && equal(+$code.signature.params, $n) };
law 'assuming takes an argument away from the copy, not from the sub', [1], -> $ {
    my sub a($a, $b, $c) { 42 }
    my &b = &a.assuming(1);
    ('original' => equal(&a.arity, 3), 'copy' => equal(&b.arity, 2)) };
my class WithMethod { our method f($x: $y) { $y * 2 }; our method g($x: $y, $z) { $y + $z } }
law 'a method in our, with its invocant assumed', ((3, 11), (0, -1), (7, 7)), -> $y, $z {
    my &f = &WithMethod::f.assuming(WithMethod.new);
    my &g = &WithMethod::g.assuming(WithMethod.new);
    equal(f($y), 2 * $y) && equal(g($y, $z), $y + $z) };

# ---- values ----

sub by-example($name, @programs) { law $name, @programs, -> $program, $want { my $g = got($program); $want ~~ Callable ?? ?$want($g) !! alike($g, $want) } }
by-example 'closure parameters, called without an argument, with a signature and with a return type', (
    ('my sub testit(&t) { t() }; my sub returntrue { return 1 }; my $code = {1}; (testit({1}), testit($code), testit(&returntrue)).List', (1, 1, 1)),
    ('my sub testit(&t:(Int)) { t(12) }; my sub i(Int $x) { $x }; testit(&i)', 12),
    ('my sub testit(&t:(Int)) { True }; my sub i(Int $x) { $x }; testit(&i)', True),
    ('my sub testit(&t:(Int --> Bool)) { t(3) }; my Bool sub ib(Int $x) { return True }; testit(&ib)', True),
    ('my class Dog { }; my sub foo(&b:(Dog --> Bool)) { "called" }; foo(sub (Dog $x --> Bool) { $x })', 'called'),
    ('my sub a(&foo) { foo(4) }; my $c = 2; a(sub ($x) { $c = 3 * $x }); $c', 12),
    ('my sub tester2(&my-sub) { 1 }; tester2({ "block" })', 1));
by-example 'multi dispatch on closures, one candidate with a return type and one with Mu', ((('-> $a, $b { }', 'Two'), ('-> Int $a { }', 'Int'), ('-> Str $a { }', 'Str'), ('&tb', 'Str --> Bool')).map(-> ($arg, $want) {
    ('my proto t1(|) {*}; my multi t1(&c:(Int)) { "Int" }; my multi t1(&c:(Str)) { "Str" }; my multi t1(&c:(Str --> Bool)) { "Str --> Bool" }; my multi t1(&c:(Mu, Mu)) { "Two" }; my sub tb(Str $x --> Bool) { True }; my $arg = ' ~ $arg ~ '; t1($arg)', $want).item }).List);
by-example 'default values', (
    ('my sub doubler($x) { 2 * $x }; my sub v(Code $f = &doubler) { return $f(5) }; (v, v({ 3 * $_ })).List', (10, 15)),
    ('package MyPack { sub double($x) { return 2 * $x }; our sub val_v(Code :$func = &double) is export { return $func(5) } }; MyPack::val_v', 10),
    ('my sub d($x = (1, 2)) { $x[0] }; d()', 1), ('my sub rt(Bool :$x) { $x }; rt(:x)', True),
    ('my sub a($a=1 --> Hash) { my %h = ($a => "foo") }; (a(2)<2>:exists, a()<1>, a(2).^name).List', (True, 'foo', 'Hash')),
    ('my sub b($b=1, --> Hash) { my %h = ($b => "foo") }; (b(2)<2>:exists, b()<1>).List', (True, 'foo')),
    ('-> $a = 0 { $a }(42)', 42), ('my sub foo($r = rx{foo}) { $r ~~ Regex }; foo()', True), ('my sub a($x = 4) { return $x }; (a(3), a()).List', (3, 4)));
by-example 'definite return values', (
    ('my sub f(--> Nil) { 1 }; f() =:= Nil', True), ('my sub f(--> 2) { 3 }; f()', 2), ('my sub f(--> 6) { return }; f()', 6), ('my sub f(--> "nine") { 42 }; f()', 'nine'), ('my sub f(--> "ten") { }; f()', 'ten'),
    ('my sub f(--> True) { False }; f()', True), ('my sub f(--> False) { True }; f()', False), ('my sub f(--> pi) { True }; f()', pi), ('constant indiana-pi = 3; my sub f(--> indiana-pi) { True }; f()', 3),
    ('my $p = -> --> 42 { }; $p()', 42), ('my $p = -> --> Nil { sin(1) }; $p() === Nil', True),
    ('my $here = False; my sub f(--> Empty) { 1, { ++$here; last } ... * }; my $n = f().elems; ($n, ?$here).List', (0, True)),
    ('my sub f(--> 5) { fail "five" }; my $f = f(); my $r = ($f ~~ Failure, $f.exception.message); $f.so; $r.List', (True, 'five')));
by-example 'what subs do with their positionals', (
    ('my sub a { $_ }; my sub h($a, $b, $d) { $d ?? h($b, $a, $d - 1) !! $a ~ $b }; h("a", "b", 1)', 'ba'),
    ('my sub count($a) { my $x = 0; $x++ for $a.list; $x }; my @b; (count([1, 2, 3, 4]), count(@b = 1, 2, 3, 4), count((1, 2, 3))).List', (4, 4, 3)),
    ('my sub pa(@a) { @a.WHAT }; my @b = 2, 3; pa(@b) === Array', True), ('my sub t1(@a) { return +@a }; my sub t2(@a) { return t1(@a) }; my @a = 1..8; t2(@a)', 8),
    ('my sub two(@a, @b) { return @a[0] + @b[0] }; two([100, 5], [20, 300])', 120), ('my sub f(%b) { %b.WHAT === Hash }; my %h = "a".."d" Z 1..4; f(%h) && %h.WHAT === Hash', True),
    ('my sub foo($arg) { return $arg.WHAT }; my sub ma { return ["were", "there"] }; my sub mh { return { "z" => "y", "x" => "w" } }; (foo([]), foo(["hello"]), foo(["hello", "world"]), foo(ma()), foo(hash()), foo({ "a" => "b" }), foo({ "a" => "b", "c" => "d" }), foo(mh())).map(*.^name).List', ('Array' xx 4, 'Hash' xx 4).flat.List),
    ('my sub rt { return { @_.join } }; rt().(1, 2, 3)', '123'), ('my sub ident(\x) { x }; ident("foo")', 'foo'),
    ('my sub simple { "simple" }; simple()', 'simple'), ('my sub p { @_[0] }; (p("alpha"), p().defined).List', ('alpha', False)), ('my sub n { %_<bravo> }; (n(:bravo<charlie>), n().defined).List', ('charlie', False)),
    ('my sub both { @_[1] ~ %_<delta> }; (both("x", :delta<echo>, "foxtrot"), quietly both()).List', ('foxtrotecho', '')),
    ('my sub t { @_[0] = "changed"; @_[0] }; my $x = "sanity"; (t($x), $x).List', ('changed', 'sanity')));
by-example 'placeholders', (
    ('my sub t { ($^tene, $:DietCoke, $^chlorophyl, $:moritz, $^mncharity, $:TimToady, @_[1], %_<bar>, @_[0], %_<foo>, @_[2], %_<baz>).List }; t(1, 2, 3, :moritz(4), :TimToady(5), :DietCoke(6), 7, 8, 9, :foo(10), :bar(11), :baz(12))', (3, 6, 1, 4, 2, 5, 8, 11, 7, 10, 9, 12)),
    ('my sub one { $:bla }; one(:bla(2))', 2), ('my sub two { ($:b, $:a).List }; two(:a(2), :b(1))', (1, 2)), ('use isms "Perl5"; { $:F }(:42F)', 42),
    ('my sub f { ($^foo, $foo).List }; f(5)', (5, 5)), ('my $t = ""; for 1, 2 { $t ~= $^a ~ $^a ~ "|" }; $t', '11|22|'), ('my sub r { "$^c is $^a and $^b" }; r("cake", "tasty", "so on")', 'so on is cake and tasty'),
    ('my sub inner(*@a) { @a.join(", ") }; my sub outer { &^c($^a, $^b) }; outer("x", "y", &inner)', 'x, y'),
    ('my sub p { (@_[0], +@_).List }; p(1)', (1, 1)), ('my sub n { %_<a> }; n(:a(1))', 1), ('my sub b { (@_[1], %_<a>, @_[0], %_<b>).List }; b(5, :b(6), 3, :a(4))', (3, 4, 5, 6)),
    ('my @r; my sub f { push @r, @_[0]; push @r, @_[1] }; f(<foo bar>); @r', ['foo', 'bar']), ('my sub w { (@_[2], @_[1], @_[0], +@_).List }; w("a", "b", "c", "d")', ('c', 'b', 'a', 4)),
    ('my sub pc { &^a }; pc({ ; }).^name', 'Block'), ('my sub ph { %^a }; ph({:x})', { x => True }), ('my sub pa { @^a }; pa([1, 2])', [1, 2]));

# ---- names ----

my $foo2 = 'my sub foo2(:$x = 3, :$y = 5) { $x + $y }; ';
my $formalize = 'my sub formalize($text, :$case, :$justify) { return ($text, $case, $justify) }; ';
my $assigned = 'my sub a($x, :$y = $x) { $y }; ';
by-example 'named parameters and their arguments', (
    ('my sub c(:$w = 4) { return $w }; my $w = 5; (c(w => 3), c(:$w), c()).List', (3, 5, 4)), ('my sub foo(:$x = 3) { $x }; (foo(), foo(x => 5), foo(:x<5>)).List', (3, 5, <5>)),
    ($foo2 ~ '(foo2(), foo2(x => 5), foo2(y => 3), foo2(x => 10, y => 10), foo2(:x(5)), foo2(:y(3)), foo2(:x(10), :y(10)), foo2(x => 10, :y(10)), foo2(:x(10), y => 10)).List', (8, 10, 6, 20, 10, 6, 20, 20, 20)),
    ($assigned ~ '(a(5), a(5, y => 2), a("y" => 2)).List', (5, 2, 'y' => 2)), ($assigned ~ 'my $var = "y"; a($var => 2)', 'y' => 2),
    ($formalize ~ 'formalize("title", case => "upper")', ('title', 'upper', Any)), ($formalize ~ 'formalize("title", justify => "left")', ('title', Any, 'left')), ($formalize ~ 'formalize("title", :justify<right>, :case<title>)', ('title', 'title', 'right')),
    ('my sub s(*%args) { return %args }; s(hobbit => "Frodo", wizard => "Gandalf")', { hobbit => 'Frodo', wizard => 'Gandalf' }),
    ('my sub s(:$grass, *%rest) { return ($grass, %rest) }; s(sky => "blue", grass => "green", fire => "red")', ('green', { sky => 'blue', fire => 'red' })),
    ('my sub t(Int :$x) { 1 }; (t(:x(42)), t()).List', (1, 1)), ('my sub r(:y($x)) { $x }; (r(:y(42)), r(y => 42)).List', (42, 42)), ('my sub a(:$x, :foo($y) = $x) { $y }; (a(x => 2), a(foo => 3)).List', (2, 3)),
    ('my sub foo(:color(:$colour)) { $colour + 1 }; my $s; for ^100000 { $s += foo(:color($_)) }; $s', 5000050000),
    ('my sub t(:@a) { @a.join("|") }; (t(:a(3, 4, 5)), t(:a[3, 4, 5]), t(:a<3 4 5>)).List', ('3|4|5', '3|4|5', '3|4|5')),
    ('my $ber = 99; my @seen; my class Z { method z($v?, :$foo, :$bar) { @seen.push: $v, $foo, $bar; True } }; -> $ where .z: 42, :foo:bar($ber) { }(Z); @seen.head(3).List', (42, True, 99)),
    ('my sub t(:i(:%j)) { %j.keys.[0] }; t(i => { a => 1 })', 'a'), ('my sub m(:x(:$y)!) { $y }; (m(y => 2), m(x => 3)).List', (2, 3)), ('my sub rt123956 (:t( :$th )) { $th }; rt123956( th => 5 )', 5),
    ('my sub q(:$x = 5) { $x }; q()', 5));

# ---- optional parameters ----

my $two = 'my sub o($p?, $q?) { (defined($p) ?? $p !! "undef") ~ "|" ~ (defined($q) ?? $q !! "undef") }; ';
by-example 'optional parameters, given and left out', (
    ('my sub o($p?) { defined($p) ?? $p !! "undef" }; (o("abc"), o()).List', ('abc', 'undef')), ($two ~ '(o("a", "b"), o("a"), o()).List', ('a|b', 'a|undef', 'undef|undef')), ($two.subst('$p?, $q?', 'Str $p?, Str $q?') ~ '(o("a", "b"), o("a"), o()).List', ('a|b', 'a|undef', 'undef|undef')),
    ('my sub o(Int $p?) { defined($p) ?? $p !! "undef" }; (o(2), o()).List', (2, 'undef')), ('my sub a(@x?) { @x.elems }; my sub b(@x? is copy) { @x.elems }; my sub c(%x?) { %x.keys.elems }; my sub d(%x? is copy) { %x.keys.elems }; (a(), b(), c(), d()).List', (0, 0, 0, 0)),
    ('my sub a(Int @foo?) { @foo.push(42); @foo }; a()', Array[Int].new(42)), ('my sub a(Int @foo?) { @foo.push(42); @foo }; a(Array[Int].new(1))', Array[Int].new(1, 42)),
    ('my sub h(Int %foo?) { %foo<bar> = 42; %foo }; h()', (my Int % = :bar(42))), ('my sub h(Int %foo?) { %foo<bar> = 42; %foo }; h(my Int % = :baz(1))', (my Int % = :baz(1), :bar(42))),
    ('my sub t(Int $x?) { $x }; t() === Int', True), ('my sub h(%h?) { %h<a> = "b"; %h }; h().keys.List', ('a',)), ('my sub h(%h?) { %h }; h() eqv ().hash', True));
law 'an array or a hash not given by name is a new one of its full type', ((-> :@l { @l }, Array), (-> Str :@l { @l }, Array[Str]), (-> :%h { %h }, Hash), (-> Str :%h { %h }, Hash[Str]), (-> Int :%h { %h }, Hash[Int])), -> &f, Mu \type {
    ('type' => f().WHAT =:= type, 'a thing' => f().DEFINITE) };

# ---- slurpies ----

my $three = 'my sub foo1(:$n, *%h, *@a) { $n }; my sub foo2(:$n, *%h, *@a) { (%h<x> // 0) + %h<y> + (%h<n> // 0) }; my sub foo3(:$n, *%h, *@a) { [+] @a }; ';
by-example 'slurpy parameters beside others', (
    ('my sub e(*@a) { @a.elems }; my sub j(*@a) { @a.join("|") }; (e(1), e(1, 2, 5), j(1), j(1, 2, 5)).List', (1, 3, '1', '1|2|5')), ('my sub m($p, *@s) { "|$p|" ~ @s.join("!") }; (m(1), m(1, 2, 3)).List', ('|1|', '|1|2!3')),
    ('my sub a(*@a) { ~@a[0] }; my sub b(*@a is raw) { ~@a[0] }; my sub c(*@a is copy) { ~@a[0] }; (a(1, 2, 3), b(1, 2, 3), c(1, 2, 3)).List', ('1', '1', '1')), ('my sub f(*@m) { @m.shift; return @m }; f(5).elems', 0),
    ($three ~ '(foo1(1, x => 20, y => 300, 4000), foo2(1, x => 20, y => 300, 4000), foo3(1, x => 20, y => 300, 4000)).List', (Any, 320, 4001)), ($three ~ '(foo1(1, n => 20, y => 300, 4000), foo2(1, n => 20, y => 300, 4000), foo3(1, n => 20, y => 300, 4000)).List', (20, 300, 4001)),
    ('my sub foo($n, *%h) { ($n, %h<n>, %h<y>) }; foo 1, n => 20, y => 300', (1, 20, 300)),
    ('my sub foo(:$n!, *%h, *@a) { $n + @a.sum }; foo 1, n => 20, y => 300, 4000', 4021), ('my sub foo(:$n is required, *%h, *@a) { $n + @a.sum }; foo 1, n => 20, y => 300, 4000', 4021),
    ('my sub a(*$f, *$s, *@r) { $f }; my sub b(*$f, *$s, *@r) { $s }; my sub c(*$f, *$s, *@r) { [+] @r }; (a(1, 2, 3, 4, 5), b(1, 2, 3, 4, 5), c(1, 2, 3, 4, 5)).List', (1, 2, 12)),
    ('-> *@a { @a[+0] }.([5])', 5), ('my sub c(*@a is copy) { return @a }; my @x = <a b c>; my @c = c(@x); @c[0]', 'a'), ('-> *@ ($?), *%h { -> *%z { %z.elems }(|%h) }()', 0),
    ('my sub bar(*@x) { @x.elems }; bar(reverse(1, 2))', 2), ('my sub baz($a, $b) { return "a: $a b: $b" }; my sub invoke(*@args) { baz(|@args) }; invoke(1, 2)', 'a: 1 b: 2'),
    ('my sub invoke2($f, *@args) { $f(|@args) }; invoke2(sub ($a, $b) { return "a: $a b: $b" }, 1, 2)', 'a: 1 b: 2'), ('my sub f1(*%h) { %h.raku }; my sub f2(*%h) { f1(|%h) }; EVAL(f2(:a(4))).<a>', 4), ('join("|", |(1..5))', '1|2|3|4|5'),
    ('my sub f(+a) { a }; my \s = f((1, 2, 3).grep({ $_ })); (s.WHAT === Seq, s.List)', (True, (1, 2, 3))), ('my sub f(+@a) { @a }; my \s = f((1, 2, 3).grep({ $_ })); my @r; push @r, $_ for s; push @r, $_ for s; (s.WHAT === List, @r.List)', (True, (1, 2, 3, 1, 2, 3))));
my @one-arg = ('1, 2, 3', 3), ('(1, 2, 3)', 3), ('[1, 2, 3]', 3), ('1..3', 3), ('(1...3)', 3), ('(1, 2, 3), 4', 2), ('[1, 2, 3], 4', 2), ('1..3, 4', 2);
law 'the one argument rule: a list, an array, a range or a sequence alone gives its elements, beside another it is one', @one-arg, -> $args, $n {
    my ($a, $b, $c, $d) = EVAL "my sub a(+\@foo) \{ \@foo }; my sub b(+foo) \{ foo }; my sub c(\$x, :\$y, +\@foo) \{ \@foo }; my sub d(\$x, :\$y, +foo) \{ foo }; (a($args).elems, b($args).elems, c(0, :y, $args).elems, d(0, :y, $args).elems)";
    ('+@foo' => equal($a, $n), '+foo' => equal($b, $n), '+@foo after others' => equal($c, $n), '+foo after others' => equal($d, $n)) };
law '**@ with one array, with two behind a semicolon, as a sub and as a multi', (('my @a1 = <a b c>; my @a2 = <d e f>;', '@a1; @a2', ('a b c', 'd e f')), ('my @a1 = <a b c>;', '@a1', ('a b c',))), -> $arrays, $args, $want {
    my ($sub, $multi) = EVAL "my sub f(**\@AoA) \{ \@AoA }; my multi sub g(**\@AoA) \{ \@AoA }; $arrays (f($args).map(\{ ~\$_ }).List, g($args).map(\{ ~\$_ }).List)";
    ('sub' => alike($sub, $want), 'multi' => alike($multi, $want)) };
law 'about as many flattened arguments as a call may have: taken whole, or refused with an exception', (65534 .. 65538).List, -> $n {
    my sub foo(|c) { c.list.elems }
    my $got; my $e = exception-of({ $got = foo(1, |(2 xx $n)) });
    $e.defined || equal($got, $n + 1) };

# ---- code, sigilless, captures, types ----

by-example 'code called through a variable', (
    ('my $foo = sub () { 42 }; $foo.()', 42), ('my $foo = -> { 42 }; $foo.()', 42), ('my $foo = { 100 + $^x }; $foo.(42)', 142), ('my $foo = sub { 100 + (@_[0] // -1) }; ($foo.(42), $foo.()).List', (142, 99)), ('my $foo = sub ($x) { 100 + $x }; $foo.(42)', 142),
    ('my $mk = sub { my $x = 0; return sub { $x++ } }; my $a = $mk(); my $b = $mk(); ($a(), $a(), $b(), $b()).List', (0, 1, 0, 1)),
    ('(sub () { 42 }, -> { 42 }, { 100 + $^x }, sub { @_[0] }, sub ($x) { $x }).map({ (.isa(Code), .isa(Block), .isa(Routine), .isa(Sub)).join(" ") }).List', ('True True True True', 'True True False False', 'True True False False', 'True True True True', 'True True True True')));
by-example 'sigilless parameters and captures', (
    ('my sub is-item(\x) { x.VAR !=== x }; (is-item((1, 2, 3)), is-item($[1, 2, 3])).List', (False, True)), ('my sub swap(\x, \y) { my $z = y; y = x; x = $z }; my $a = 5; my $b = 3; swap($a, $b); "$a|$b"', '3|5'),
    ('my sub p(&c, |args) { c(|args) }; my sub j(|args) { args.list.join("|") }; (p(-> $a, $b { $a + $b }, 2, 3), j("foo", 42), j(p(-> $a, $b { $a + $b }, 2, 3), 42), p({ $:l ~ $:w }, :w<6>, :l<p>)).List', (5, 'foo|42', '5|42', 'p6')));
by-example 'captured types', (
    ('my class Foo { }; my sub b(::T $x) { T }; (b(42) === Int, b(4.2) === Rat, b(Foo.new) === Foo).List', (True, True, True)), ('my sub t(::T $x, T $y) { 1 }; t(42, 42)', 1), ('my sub d(::T $x) { my T $y = 4.2; 1 }; d(3.3)', 1),
    ('my sub foo(::T) { { my T $b; $b === Int } }; foo(1)', True), ('my sub f(::T $g) { for ($g) -> T $h { return $h ~ ":" ~ T.raku } }; f("blah")', 'blah:Str'),
    ('my sub accum(::T \a, T(Cool) \b) { a += b }; my $t = 3; accum($t, 2/3); my $u = 3.0; accum($u, 2/3); ($t, $u).List', (3, 3 + 2/3)), ('my sub f(::T \x) { my T $t; $t = Nil; $t }; f(Rat) === Rat', True));
by-example 'unpacking', (
    ('my sub foo($x, [$y, *@z]) { return "$x|$y|" ~ @z.join(";") }; my @a = 2, 3, 4, 5; foo(1, @a)', '1|2|3;4;5'), ('my sub bar([$x, $y, $z]) { return $x * $y * $z }; my @a = 2, 3, 4, 5; bar(@a[0..2])', 24),
    ('my sub baz([$x, $y?, $z?]) { return "$x|$y.gist()|$z.gist()" }; (baz([2]), baz([2, 3]), baz([2, 3, 4])).List', ('2|(Any)|(Any)', '2|3|(Any)', '2|3|4')), ('my sub blat($x, @a [$a, *@b]) { return $x == 1 ?? @a.join("|") !! "$a-" ~ @b.join("-") }; (blat(1, [2, 3, 4]), blat(2, [2, 3, 4])).List', ('2|3|4', '2-3-4')),
    ('my $t = ""; for a => 1, b => 2 -> Pair $p (:$key, :$value) { $t ~= "|$key,$value" }; $t', '|a,1|b,2'), ('my class A { has $.x }; my $t = ""; for A.new(x => 4), A.new(x => 2) -> $ (:$x) { $t ~= $x }; $t', '42'),
    ('my multi f((Int :$value, *%)) { "Int $value" }; my multi f((Str :$value, *%)) { "Str $value" }; (f("a" => 3), f("a" => "x")).List', ('Int 3', 'Str x')),
    ('my sub t(%top (:$left, :$right, *%)) { $left eqv %top<left> && $right eqv %top<right> }; my %h = left => { left => "foo", right => "bar" }, right => { left => "baz", right => "qux" }; (t({ left => "abc", right => "def", a => 0, b => 1, c => 2 }), t(%h)).List', (True, True)),
    ('my sub t(%top (:left($east), :right($west), *%)) { ($east, $west).List }; t({ left => "abc", right => "def", a => 0 })', ('abc', 'def')),
    ('my class BinTree { has $.left is rw; has $.right is rw }; my sub t($top (:$left, :$right)) { $left === $top.left && $right === $top.right }; my $x = BinTree.new(left => "abc", right => "def"); my $a = t($x); $x.left = $x; $x.right = $x; ($a, t($x), $x.left === $x).List', (True, True, True)),
    ('my ($f, $o, @a); @a = 2, 3, 4; :($f, $o, $) := @a; ($f, $o).List', (2, 3)), ('my $x = (-> @a[3] { @a[1] })(my @b[3] = <a b c>); $x', 'b'), ('my @a[1]; my @b[1]; @a = @b; @a.gist', *.defined));
law 'one body for two signatures: each call finds its own, with one state', (('("a", 3)', '(3, "b")', ('s:a i:3', 's:b i:3')), ('("x", 0)', '(1, "")', ('s:x i:0', 's: i:1'))), -> $p, $q, $want {
    alike(got('my multi sub si(Str $s, Int $i) | (Int $i, Str $s) { "s:$s i:$i" }; (si' ~ $p ~ ', si' ~ $q ~ ').List'), $want) };
by-example 'one body for more signatures, with names among them, and a state variable that all share', (
    ('my multi sub three(Str $s, Int $i, Num :$n) | (Int $i, Str :$s, Num :$n) | (Num :$s, Int :$i, Str :$n) { "$s $i $n" }; (three("abc", 3, :n(2.3e0)), three(4, :s<x>, :n(2.3e0)), three(:i(4), :s(0.2e0), :n("f"))).List', ('abc 3 2.3', 'x 4 2.3', '0.2 4 f')),
    ('my multi sub count(Str $s, Int $i) | (Int $i, Str $s) { state $x = 0; ++$x }; (count("a", 3), count("a", 2), count(2, "a")).List', (1, 2, 3)));

done-laws;
