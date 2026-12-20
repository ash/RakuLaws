# Laws behind roast/S02-types/anon_block.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = small-ints(:max(50)).list;
my @two  = (|((1, 3), (3, 4), (5, 6)), |pairs-of(@ints, @ints, :n(120))).List;

# What each kind of code is, and what it gives when called.
law 'a sub without a name is a Sub, a block and a pointy block are Blocks', @two, -> $x, $y { my $sub = sub { $x }; my $sub1 = sub ($a) { $x + $a }; my $block = { $x }; my $point = -> { $x }; my $point1 = -> $a { $x + $a }; my $point2 = -> $a, $b { $a + $b }; my $nested = -> $a { -> $b { $a + $b } };
    ('Sub' => so(($sub, $sub1).all ~~ Sub) && $sub.isa(Sub) && $sub1.isa(Sub), 'Block' => so(($block, $point, $point1, $point2, $nested, $nested($x)).all ~~ Block) && $block.isa(Block) && $point.isa(Block) && $nested($x).isa(Block), 'no Sub' => so(($block, $point, $point1).none ~~ Sub),
     'called' => same($sub(), $x) && same($block(), $x) && same($point(), $x), 'with arguments' => same($sub1($y), $x + $y) && same($point1($y), $x + $y) && same($point2($x, $y), $x + $y), 'nested' => same($nested($x)($y), $x + $y)) };
law 'code that takes nothing refuses an argument, and a block a named one', (1, 42, 'a', Any).List, -> $x { my $block = { 1 }; ('sub' => throws-a({ (sub { 1 })($x) }), 'pointy' => throws-a({ (-> { 1 })($x) }), 'block, named' => throws-a({ $block(foo => $x) }), 'the block still works' => $block() == 1) };
law 'too few or too many arguments for code with a signature', @ints.head(20).List, -> $x { my $f = -> $a, $b { $a }; throws-a({ $f($x) }) && throws-a({ $f($x, $x, $x) }) && same($f($x, 1), $x) && throws-a({ (sub ($a) { $a })() }) };

# Calling what is in a variable or a parameter.
law 'code is called through & and through a parameter, whatever kind of code it is', @ints, -> $x { my sub one { $x }; my proto mone(|) {*}; my multi mone() { $x }; my $block = { $x }; my $point = -> { $x }; my $anon = sub { $x };
    my @code = &one, &mone, $block, $point, $anon; my sub call(&c) { &c() };
    ('&name()' => same(&one(), $x) && same(&mone(), $x), '&^x()' => so(@code.map(-> $c { { &^c() }.($c) === $x }).all), '-> &x' => so(@code.map(-> $c { (-> &c { &c() }).($c) === $x }).all), 'sub (&x)' => so(@code.map(-> $c { (sub (&c) { &c() }).($c) === $x }).all), 'named sub' => so(@code.map(-> $c { call($c) === $x }).all)) };

# A block standing alone is run, a block in parentheses is not.
law 'a lone block is run where it stands, however the statements are separated', @ints, -> $x { my ($a, $b, $c, $d, $e, $f, $g, $h);
    {$a = $x};
    {$b = $x}
    {$c = $x}; {$d = $x + 1}
    {
        $e = $x
    }
    {
        $f = $x + 1
    };
    {$g = $x}; {$h = $x + 1};
    ('one' => same($a, $x) && same($b, $x), '; between' => same($c, $x) && same($d, $x + 1), 'on lines of their own' => same($e, $x) && same($f, $x + 1), '; after both' => same($g, $x) && same($h, $x + 1)) };
law 'lone blocks, written as a program: each runs once, in order', ('%s;%s', '%s;%s;', "%s\n%s", "%s\n%s;", "%s;\n%s").List, -> $shape { my $first = "\{ \@got.push(1) \}"; my $second = "\{ \@got.push(2) \}"; my $p = $shape.subst('%s', $first).subst('%s', $second); my @got = EVAL "my \@got; $p\n\@got"; alike(@got.List, (1, 2)) };
law 'a block in parentheses is not run', @ints, -> $x { my $foo; my $v = ({$foo = $x}); my $before = $foo.defined; my $r = $v(); !$before && same($foo, $x) && same($r, $x) && $v ~~ Block };
law 'a bare block as the last statement is run for its value, nested ones too', @ints, -> $x { my sub f { { $x } }; my sub g { { { $x } } }; same(f(), $x) && same((sub { { $x } }).(), $x) && same((sub { { { $x } } }).(), $x) && same(g(), $x) && same((do { { $x } }), $x) };
law 'a pointy block as the last statement is a value, not a call', @ints, -> $x { my $r = (sub { -> { $x } }).(); $r ~~ Block && !($r === $x) && same($r(), $x) };
law 'a bare block that wants an argument cannot be run where it stands', ('{ $^x }', '{ { $^x } }', '{ $^a + $^b }').List, -> $p { throws-a({ EVAL("(sub \{ $p \}).()") }) };
# More.
law 'a sub without a signature refuses a named argument too', (1, 'a').List, -> $x { throws-a({ (sub { 1 })(foo => $x) }) && throws-a({ (-> { 1 })(foo => $x) }) };
law 'assuming fixes the topic of a block that has no signature', @ints, -> $x { my $f = { $x + $_ }.assuming(1); same($f(), $x + 1) };

done-laws;
