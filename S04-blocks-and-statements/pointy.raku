# Laws behind roast/S04-blocks-and-statements/pointy.t and pointy-rw.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 8).list;
my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @two    = pairs-of(@ints, @ints, :n(150));
my @lists  = int-lists;

# A compile-time error of a class, alone or among those reported together.
sub is-error($e, $type) {
    $e ~~ $type || ($e.^name eq 'X::Comp::Group' && ?($e.panic ~~ $type || $e.sorrows.first($type).defined))
}

law 'a pointy block is called as a sub is: stored, with .(), or at once', @ints, -> $x {
    my $stored = -> $v { $v + 1 };
    my ($dot, $paren);
    -> $v { $dot = $v + 1 }.($x);
    -> $v { $paren = $v + 1 }($x);
    ('stored' => equal($stored($x), $x + 1), '.()' => equal($stored.($x), $x + 1), 'at once .()' => equal($dot, $x + 1),
     'at once ()' => equal($paren, $x + 1)) };
law 'a pointy block is a Block, not a Routine', [1], -> $x {
    my $b = -> $v { $v };
    $b ~~ Block && $b ~~ Code && $b !~~ Routine };
law 'a pointy block with k parameters has arity and count k', @counts, -> $k {
    my $b = EVAL '-> ' ~ (1 .. $k).map({ "\$p$_" }).join(', ') ~ ' { ' ~ ($k ?? (1 .. $k).map({ "\$p$_" }).join(' + ') !! '0') ~ ' }';
    my $wrong = try { $b(|(1 .. $k + 1)); 'lived' };
    ('arity' => equal($b.arity, $k), 'count' => equal($b.count, $k), 'sum' => equal($b(|(1 .. $k)), (1 .. $k).sum),
     'one too many' => !$wrong.defined) };
law 'a pointy block takes optional, default, named and slurpy parameters', @two, -> $a, $b {
    my $opt   = -> $p, $q? { $q.defined ?? $p + $q !! $p };
    my $def   = -> $p, $q = 10 { $p + $q };
    my $named = -> $p, :$scale = 1 { $p * $scale };
    my $slurp = -> *@all { @all.elems };
    ('optional' => equal($opt($a), $a) && equal($opt($a, $b), $a + $b), 'default' => equal($def($a), $a + 10) && equal($def($a, $b), $a + $b),
     'named' => equal($named($a), $a) && equal($named($a, scale => $b), $a * $b), 'slurpy' => equal($slurp($a, $b, $a), 3)) };
law 'the value of a pointy block is its last statement; an empty one gives Nil', @ints, -> $x {
    my $r = (-> { })();
    equal((-> $v { 1; $v * 2 })($x), $x * 2) && !$r.defined };
law 'a pointy block stands in a list without commas being needed after it', @ints, -> $x {
    my @a = ('one', -> $v { $v ** 2 }, 'three');
    ('elems' => equal(+@a, 3), 'code' => @a[1] ~~ Code, 'call' => equal(@a[1]($x), $x ** 2), 'last' => same-str(@a[2], 'three')) };
law 'return in a pointy block returns from the sub around it', @ints, -> $x {
    my $after = False;
    my sub outer { my $p = -> { return $x }; $p(); $after = True; 'outer' }
    outer() === $x && !$after };
law 'a pointy block sees the &?ROUTINE of the sub around it', <alpha beta>, -> $name {
    my $got = EVAL "sub $name \{ (-> \{ \&?ROUTINE.name \})() \}; {$name}()";
    same-str($got, $name) };
law 'a pointy block gets a junction whole, without one call for each value', @lists.grep(*.elems).list, -> @l {
    my $calls = 0;
    my $junction = False;
    for (any(@l),) -> $x { $calls++; $junction = $x ~~ Junction }
    equal($calls, 1) && $junction };
law 'a pointy parameter is read-only; is copy gives a copy; is rw and <-> give the variable', @ints, -> $x {
    my $v = $x;
    my $ro = try { (-> $p { $p = 0 })($v); 'lived' };
    my $copy = (-> $p is copy { $p += 1; $p })($v);
    my $after-copy = $v;
    (-> $p is rw { $p += 1 })($v);
    my $after-rw = $v;
    (<-> $p { $p += 1 })($v);
    ('read-only' => !$ro.defined, 'copy' => equal($copy, $x + 1) && $after-copy === $x, 'is rw' => equal($after-rw, $x + 1), '<->' => equal($v, $x + 2)) };
law 'is rw and <-> need a variable', @ints.head(20), -> $x {
    my $rw    = try { (-> $p is rw { $p })($x + 0); 'lived' };
    my $arrow = try { (<-> $p { $p = 1 })(42); 'lived' };
    !$rw.defined && !$arrow.defined };
law 'for with is rw or <-> changes the values of an array and of a hash', @lists, -> @l {
    my @a = @l;
    my @b = @l;
    my %h = @l.kv.map(-> $i, $v { "k$i" => $v });
    my %g = %h;
    for @a.values -> $v is rw { $v += 1 }
    for @b <-> $v { $v += 1 }
    for %h.values -> $v is rw { $v += 1 }
    for %g.values <-> $v { $v += 1 }
    my @want = @l.map(* + 1);
    ('array is rw' => alike(@a, @want), 'array <->' => alike(@b, @want),
     'hash is rw' => alike([(^@l.elems).map({ %h{"k$_"} })], @want), 'hash <->' => alike([(^@l.elems).map({ %g{"k$_"} })], @want)) };
law 'for over the value of a pair with is rw changes the variable in the pair', @ints, -> $x {
    my $var = $x;
    my $pair = (a => $var);
    for $pair.value -> $v is rw { $v += 1 }
    equal($pair.value, $x + 1) };
law 'last and redo in a pointy block that is no loop body are errors, after the code before them ran', (1 .. 9).list, -> $n {
    my $i = 0;
    my $s = -> { $i++; last if $i == $n; redo if $i < $n };
    my $r = try { $s(); 'lived' };
    !$r.defined && equal($i, $n) };
law 'placeholders are not allowed in a pointy block', [1], -> $x {
    my $r = try EVAL '{ -> { $^a, $^b } }; 1';
    !$r.defined && is-error($!, X::Signature::Placeholder) };

law 'a pointy block with a return type gives a value of that type, and refuses another', (1, 'a', 2.5, Nil, Int, (1, 2, 3), slip(1, 2, 3)).list, -> $v { my &b = -> --> Int { $v }; my &q = -> $x --> Int { $x };
    $v ~~ Int || $v === Nil ?? b() === $v && ($v === Nil || q($v) === $v) !! throws-a({ b() }, X::TypeCheck::Return) && throws-a({ q($v) }, X::TypeCheck::Return) };

# The forms of the Roast file.
law 'a block knows the line and the file it is written in', [1], -> $ {
    my $one = -> { }; my $line = $?LINE;
    my $two = -> $x {
        $x };
    ('line' => same($one.line, $line) && same($two.line, $line + 1), 'file' => same-str($one.file.IO.basename, $?FILE.IO.basename) && same-str($one.file.IO.absolute, $?FILE.IO.absolute)) };
law 'for over the value of a pair that holds a nameless variable', (42, 0, -1, 2.5), -> $x { my $pair = (a => my $ = $x); for $pair.value -> $v is rw { $v += 1 }; same($pair.value, $x + 1) };
law 'a junction kept in an array reaches a pointy block whole', ((3, 4), (1, 2, 3), (5, 5)), -> $l { my @a = any(|$l); my @got; for @a -> $x { @got.push: $x ~~ Junction }; my $b = -> $x { ... }; alike(@got, [True]) && same(@a.elems, 1) && same(so($b.signature.raku.contains('Any')), False) && $b.signature.params[0].type =:= Mu };
law 'a pointy block that does nothing can be made and called', [1], -> $ { my $x = -> {}; my $y = $x(); my $z = $x.(); same($y, Nil // $y) && !$y.defined && !$z.defined };
law 'only a setting may say {YOU_ARE_HERE}',  ('say -> {YOU_ARE_HERE}', '{YOU_ARE_HERE}', 'my $x = -> {YOU_ARE_HERE}; 1'), -> $src { throws-a({ EVAL $src }, X::Syntax::Reserved) };

law 'last, next and redo in a pointy block that no loop runs end it with an X::ControlFlow, after the code before them ran', (1 .. 9).list, -> $n {
    my $i = 0; my @e = (-> { $i++; last }, -> { $i++; next }, -> { $i++; redo }).map(-> &s { await start { my $e; { s(); CATCH { default { $e = $_ } } }; $e } }).eager;
    equal($i, 3) && alike(@e.map({ $_ ~~ X::ControlFlow }).List, (True, True, True)) };

done-laws;
