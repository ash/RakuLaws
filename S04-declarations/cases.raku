# Laws behind roast/S04-declarations/constant.t, multiple.t, my-6e.t, our.t, smiley.t, state.t and will.t:
# short programs and what they give, programs that do not compile and the exception each is refused with, over tables of such programs.
# Not covered: what only v6.e has, the will traits Rakudo does not have (init, post), constants as types.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A refused program: the source, the type of the exception, and what its attributes have to match.
sub refused($src, $type, %attributes) {
    my $e = exception-of({ EVAL $src });
    return Mismatch.new(got => ($e.defined ?? $e.^name !! 'no exception'), want => $type.^name, how => 'thrown') unless $e.defined && $e ~~ $type;
    for %attributes.sort -> $p { my $got = $e."{$p.key}"(); return Mismatch.new(:$got, want => $p.value, how => $p.key) unless $got ~~ $p.value }
    True
}

# ---- constants ----

my @constants = ('sub foo0 { "OH NOES" }; constant foo0 = 5; (foo0, foo0())', (5, 'OH NOES')), ('sub foo1($x) { $x + 1 }; my constant foo1 = 5; (foo1, foo1(7))', (5, 8)), ('constant λ = 42; λ', 42), ('constant été-ß = 7; été-ß', 7), ('my Num constant baz = 42e0; baz', 42e0), ('my Int constant qux = 42; qux', 42),
    ('constant $foo = 582; constant $bar = $foo; $bar', 582), ('constant foo9 = 582; constant bar9 = foo9; bar9', 582), ('package Shave { constant yak = "shaving" }; Shave::yak', 'shaving'), ('package Shave2 { our constant yak = "shaving" }; Shave2::yak', 'shaving'), ('package Local { constant True = 42; our $r = True }; $Local::r', 42),
    ('class Ticketed { has $.val }; my Ticketed constant Ticket .= new(:val("dot-equals assignment")); (Ticket.WHAT === Ticketed, Ticket.val)', (True, 'dot-equals assignment')), ('my constant $x = 64522; try { $x += 2 }; $x', 64522), ('my constant grtz = 42; try { EVAL q[grtz = 23] }; grtz', 42),
    ('module Exporting { constant $constant-regex is export = /fo*/; constant &constant-sub is export = sub { "win" } }; import Exporting; (&constant-sub(), constant-sub(), ~("xfoo" ~~ $constant-regex), "bar" ~~ $constant-regex)', ('win', 'win', 'foo', Nil));
law 'constants: the value each program gives', @constants, -> $src, $want { alike((EVAL $src), $want) };
law 'a name of a package that is a my constant is not known by its full name', ('package Hid1 { my constant yak = "shaving" }; Hid1::yak', 'package Hid2 { my constant $yak = "shaving" }; $Hid2::yak // die "undefined"'), -> $src { throws-a({ my $r = EVAL $src; $r.so }, Exception) };

# ---- my and our ----

my @scoped = ('my $x = my $y = 0; ($x, $y)', (0, 0)), ('my (%h?); %h<a> = 1; %h<a>', 1), ('my $r = do { my ::a $a; "typed by a name" }; $r', 'typed by a name'), ('my $at; sub foo2(*%p) { $at = %p<a>; { my %p; %p<a> = 1 } }; foo2(a => "b"); $at', 'b'), ('my $at; sub later(*%p) { $at = %p<a>; my %p; }; later(a => "b"); $at', 'b'),
    ('my $x = 4; sub elsewhere($s) { EVAL $s }; elsewhere(q[$x + 1])', 5), ('sub elsewhere($s) { EVAL $s }; my $r = elsewhere(q[!$y.defined]); my $y = 4; $r', True), ('my $r = &x.name; sub x {}; $r', 'x'), ('my $a; my $x if 0; $a = $x; $a.defined', False), ('my $a; do { die "foo"; my $x; CATCH { default { $a = $x.defined } } }; $a', False),
    ('my $a; do { die "foo"; my Int $x; CATCH { default { $a = ?($x ~~ Int) } } }; $a', True), ('my $r = late().defined; my $x; sub late { $x }; $r', False), ('my $before = &OUR::lexical-a().defined; { my $a = 42; our sub lexical-a() { $a } }; ($before, &OUR::lexical-a())', (False, 42)),
    ('my $x = 3; class Seen { has $.y = $x; }; Seen.new.y', 3), ('multi f(@a) { "one array" }; multi f(*@a) { "many" }; f(my @a = (1, 2, 3))', 'one array'), ('my sub {42}()', 42), ('my $bad = 0; try { EVAL q[$bad = 1; no_such_routine()] }; $bad', 0), ('my $f; $f = 5; my $f; $f', 5), ('my $e1 = my $e2 = 42', 42), ('my $e1 = my $e2 = 42; $e1', 42), ('my $e1 = my $e2 = 42; $e2', 42),
    ('my @tracker; my $outer; sub t() { my $inner = $outer++; @tracker.push($inner) and t() for $inner ?? () !! ^2; }; t(); @tracker.join(", ")', '0, 0'), ('my $x; not SETTING::<$x>:exists', True), ('my $d = 1; { my $d = 3 }; $d', 1), ('my $c = 1; if 1 { $c = 2 }; $c', 2),
    ('sub foo( :$input ) { my $input //= 1; $input }; 1', 1), ('my (Int $a, Num $b); $a = 1; $b = 1e0; ($a, $b)', (1, 1e0)),
    ('sub foo() { our $foo10 = 3 }; my $r = foo(); ($r, (our $foo10), $foo10)', (3, 3, 3)), ('class PiClass { our $pi = 3 }; $PiClass::pi', 3), ('our @e1 = 1..3; @OUR::e1[1]', 2), ('our %e2 = a => 1; %OUR::e2<a>', 1), ('our @f1; our %f2; (@f1.WHAT === Array, %f2.WHAT === Hash)', (True, True)), ('package Gee { our $msg; our sub talk { $msg } }; $Gee::msg = "hello"; Gee::talk', 'hello');
law 'my and our: the value each program gives', @scoped, -> $src, $want { alike((quietly EVAL $src), $want) };

my @wrong = ('&x()', X::Undeclared::Symbols, %()), ('no_such_routine()', X::Undeclared::Symbols, %()), ('my $a ($b, $c); $b = 42', X::Syntax, %()), ('my Any :D $a', X::Syntax::Malformed, %()), ('my Any ^:D $a', X::Syntax::Malformed, %()), ('my Int $a of Str', X::Syntax::Variable::ConflictingTypes, %()), ('my Int $a of Str is default("z") of Rat', X::Comp::Group, %()),
    ('my Int $x = "abc";', X::TypeCheck, %()), ('my (Str $s) = 3', X::TypeCheck, %()),
    ('constant ($a, $b) = (3, 4)', X::Syntax::Missing, %()), ('constant Mouse = Rat; constant Mouse = Rat', X::Redeclaration, %(symbol => 'Mouse')),
    ('sub foo {1; }; sub foo($x) {1; };', X::Redeclaration, %(symbol => 'foo', message => { .contains('multi') })), ('only sub foo {1; }; sub foo($x) {1; };', X::Redeclaration, %(symbol => 'foo')), ('role RR { }; class RR { };', X::Redeclaration, %(symbol => 'RR', message => { !.contains('multi') })), ('class RC { }; class RC { };', X::Redeclaration, %(symbol => 'RC', message => { !.contains('multi') })),
    ('my Int:D $a', X::Syntax::Variable::MissingInitializer, %(type => 'Int:D')), ('my Int:foo $a', X::InvalidTypeSmiley, %(name => 'foo')), ('use variables', X::Pragma::MustOneOf, %(name => 'variables')), ('no variables', X::Pragma::CannotWhat, %(what => 'no', name => 'variables')), ('use variables "bar"', X::Pragma::UnknownArg, %(name => 'variables', arg => 'bar')),
    ('use variables :U, :D', X::Pragma::OnlyOne, %(name => 'variables')), ('use variables :foo', X::InvalidTypeSmiley, %(name => 'foo'));
law 'declarations that are refused: the type of the exception and what it knows', @wrong, -> $src, $type, %attributes { refused($src, $type, %attributes) };

# ---- types with a smiley ----

law 'a variable of type Int:D changed through MY::, in parentheses, or with a default', (111, 0, -5), -> $n { my Int:D $j = 256; MY::<$j> = $n; my $set = $j; try { MY::<$j> = Int }; my $kept = $j; try { $j = Int }; my Int:D ($x = 5); my $start = $x; $x = $n; my Int:D $z is default(-9) = $n; my $w = $z; my Int:D $bare is default(0); my Int:D @array is default(-9) = $n, $n; @array[0] = Nil; $z = Nil;
    ('MY::' => same($set, $n), 'MY:: with the type' => same($kept, $n), 'with the type' => same($j, $n), 'in parentheses' => same($start, 5) && same($x, $n) && throws-a({ $x = Int }, X::TypeCheck::Assignment), 'default' => same($bare, 0) && same($w, $n) && same($z, -9) && same(@array[0], -9),
     'an element' => throws-a({ @array[0] = Int }, X::TypeCheck::Assignment) && same-str(exception-of({ @array[0] = Int }).symbol, '@array')) };
law 'use variables :D leaves a variable without a type alone', ('use variables :D; my $x = 1; 1', 'use variables :D; my $x; 1', 'use variables :D; my ($x, @y); 1'), -> $src { my $p = run $*EXECUTABLE, '-e', $src.subst(/'1' $/, 'print "lived"'), :out, :err; $p.err.slurp(:close); same-str($p.out.slurp(:close), 'lived') };

# ---- state ----

law 'a state variable given its value by //=', (17, 0, -3), -> $x { my sub f { state $v //= $x; $v++; return $v }; my sub g { (state $svar) }; my sub h { state $v //= $x; ++$v }; g(); alike([f(), f(), f()], [$x + 1, $x + 2, $x + 3]) && same(h(), $x + 1) };
law 'a state variable without a value, in a sub, in a loop, in a closure made anew in a loop, and in a multi', (1 .. 7).list, -> $n { my sub inc { state $svar; $svar++; return $svar }; my @loop; for ^$n { state $svar; $svar++; @loop.push: $svar }; my @tracker; for ^$n { my $x = sub { state $s++; @tracker.push: $s }; $x() }; my $multi = EVAL '-> $n { my multi foo { state $foo = 42; ++$foo }; [foo() xx $n] }';
    ('sub' => alike([inc() xx $n], [1 .. $n]), 'loop' => alike(@loop, [1 .. $n]), 'made anew' => alike(@tracker, [1 xx $n]), 'multi' => alike($multi($n), [43 ..^ 43 + $n])) };
law 'closures made by one block share its state variable', pairs-of((42, 0, -7), (0 .. 5).list), -> $x, $n { my $gen = { state $svar = $x; my $ret = { $svar++ } }; my $a = $gen(); $a() for ^$n; my $b = $gen(); same($b(), $x + $n) && same($a(), $x + $n + 1) };
law 'state (@foo) = a list is set once, from an array or from a call', int-lists(:n(40)).grep(*.elems).List, -> $l { my @bar = $l.list; my $calls = 0; my sub give { $calls++; |$l }; my sub t1 { state (@foo) = @bar; my $x = @foo.join('|'); @foo[0]++; $x }; my sub t2 { state (@foo) = give(); my $x = @foo.join('|'); @foo[0]++; $x };
    my @want = $l.join('|'), ($l[0] + 1, |$l.skip).join('|'), ($l[0] + 2, |$l.skip).join('|'); ('array' => alike([t1(), t1(), t1()], @want), 'call' => alike([t2(), t2(), t2()], @want) && same($calls, 1), 'the source' => alike(@bar, [$l.list])) };
law 'clones of a block have each a state of their own, set at their first call', (0 .. 4).list, -> $n { my $i = $n; my $func = { state $x = $i++; $x }; my ($a, $b) = $func.clone, $func.clone; my @got = $a(), $b(), $a(), $b(); alike(@got, [$n, $n + 1, $n, $n + 1]) };
law 'state in other places: a replacement, a where clause, do loop, a string, after a return', (1 .. 6).list, -> $n { my $str = 'abc'; my $re = { state $a = 0; $str ~~ s/^(.)/{ $a++ }/ }; $re() for ^$n;
    my subset Growing of Int where { $_ < state $x++ }; my Growing $y = -4; my $high = throws-a({ $y = 900000 }); $y = $_ for 1 .. $n; my @arr = do loop { state $x = 0; last if ++$x > $n; $x }; my @in; for ^2 { for ^$n { @in.push("{ (state $a)++ }") } }; my sub f($x) { return 'early' if $x; state $y = 5; $y }; f(1);
    ('s///' => same-str($str, "{$n - 1}bc"), 'where' => $high && same($y, $n), 'do loop' => alike(@arr, [1 .. $n]), 'string' => alike(@in, ['0' xx 2 * $n]) || Mismatch.new(got => @in, want => 'all "0"'), 'not reached first' => same(f(0), 5)) };
law 'state declared twice, or with ++ at once, compiles', ('state $x; state $x; 1', 'state $i++; 1', 'state $x; $x // 1'), -> $src { same((quietly EVAL $src), 1) };
law 'an anonymous state variable set again and again by an inner sub', (1,), -> $ { my sub foo() { $ = 42 }; my $n = 0; for ^200_000 { $ = foo; $n++ }; same($n, 200_000) && same(foo(), 42) };

# ---- will ----

law 'will pre and will enter run before the block, will undo and not will keep when it gives nothing defined', (1, Nil, 0, Any), -> $last { my $t = ''; { my $d will pre { $t ~= 'a' }; my $dd will enter { $t ~= 'b' }; $t ~= '|'; my $e will leave { $t ~= 'c' }; my $k will keep { $t ~= 'e' }; my $u will undo { $t ~= 'f' }; $last }; same-str($t.substr(0, 3), 'ab|') && same-str($t.substr(3).comb.sort.join, $last.defined ?? 'ce' !! 'cf') };
law 'in a loop, will first, next, last and undo, at their times', (1 .. 5).list, -> $n { my $for = ''; my @is; for ^$n { my $g will first { $for ~= 'a' }; my $h will next { $for ~= 'b' }; my $i will last { $for ~= 'c' }; @is.push: $for; my $ii will keep { $for ~= 'd' }; my $iii will undo { $for ~= 'e' }; Nil }
    ('seen inside' => alike(@is, [(^$n).map({ 'a' ~ 'eb' x $_ })]), 'in the end' => same-str($for, 'a' ~ 'eb' x $n ~ 'c')) };
law 'will leave of a class, of a variable with a value, many times; will begin has the variable as topic', (1, 4000), -> $n { my $i = 0; for ^$n { my $x will leave { ++$i } = 42 }; my $got = EVAL 'my $l = 0; my $in; my $what; my @a will begin { $what = $_.WHAT.raku }; my class Leaves { my $boo will leave { $l = 1 }; $in = $l }; ($in, $l, $what)'; ('each time' => same($i, $n), 'class' => alike($got.head(2).List, (0, 1)), 'topic' => same-str($got[2], 'Array')) };
law 'an unknown will trait is refused and its block does not run', <foo bar leav>, -> $w { my $seen = 42; throws-a({ EVAL "my \$a will $w \{ \$seen = 1 \}" }) && same($seen, 42) };

# ---- constants that Rakudo does not take yet, as Roast states them ----

law 'a constant can be a type: only its value fits', (42, 'a'), -> $v { my sub with-type($code) { EVAL 'my constant AsType = ' ~ $v.raku ~ '; ' ~ $code.subst('V', $v.raku, :g) }; ('its value' => same((try with-type 'my AsType $x = V; $x'), $v), 'another' => throws-a({ with-type 'my AsType $x = 43; 1' }, X::TypeCheck), 'another later' => throws-a({ with-type 'my AsType $x = V; $x = 43; 1' }, X::TypeCheck)) };
law 'COMPILING:: finds the constants of the code being compiled', (8224, 0), -> $v { my sub got($code) { EVAL $code.subst('V', $v, :g) }; ('scalar' => same(got('my constant $c1 = V; my constant $c2 = try COMPILING::<$c1>; $c2'), $v), 'hash' => same(got('my constant %c3 = { :b(V) }; my constant $c4 = try COMPILING::<%c3><b>; $c4'), $v), 'array' => same(got('my constant @c5 = [1, 2, V]; my constant $c6 = try COMPILING::<@c5>[2]; $c6'), $v)) };
law 'a constant hash or array gives the value of another constant', (582, 0), -> $v { my sub got($code) { EVAL $code.subst('V', $v, :g) }; same(got('my constant %foo3 = { :a(V) }; my constant $bar3 = %foo3<a>; $bar3'), $v) && same(got('my constant @foo5 = 0, V; my constant $bar5 = @foo5[1]; $bar5'), $v) };

done-laws;
