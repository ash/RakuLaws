# Laws behind roast/S06-advanced/return.t, return_function.t and return-prioritization.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @mixed = (flat @ints.head(12), 'a', '7', 2.5, 1e0, True, Int, Str, Cool, Rat, Any).map(*.item).eager.List;

# A return type lets through what matches it, and Nil and a Failure besides.
my subset Odd of Int:D where * % 2;
sub to-int($x --> Int)        { $x }
sub to-int-ret($x --> Int)    { return $x }
sub to-defined($x --> Int:D)  { $x }
sub to-odd($x --> Odd)        { $x }
sub to-cool($x) returns Cool  { $x }
law 'a return type lets through exactly what smartmatches it', @mixed, -> $x {
    my sub lived(&f) { my $e = exception-of({ f($x) }); $e.defined ?? ($e ~~ X::TypeCheck::Return ?? 'refused' !! $e.^name) !! 'passed' }
    my sub want($ok) { $ok ?? 'passed' !! 'refused' }
    ('Int' => same-str(lived(&to-int), want($x ~~ Int)), 'return' => same-str(lived(&to-int-ret), want($x ~~ Int)),
     'Int:D' => same-str(lived(&to-defined), want($x ~~ Int:D)), 'subset' => same-str(lived(&to-odd), want($x ~~ Odd)),
     'returns' => same-str(lived(&to-cool), want($x ~~ Cool))) };
law 'what a return type lets through is unchanged', @ints, -> $x {
    to-int($x) === $x && to-int-ret($x) === $x && to-defined($x) === $x && to-cool($x) === $x };
law 'Nil and a Failure pass every return type', (&to-int, &to-int-ret, &to-defined, &to-odd, &to-cool), -> &f {
    my $failure = f(Failure.new('not this time'));
    ('Nil' => f(Nil) === Nil, 'Failure' => $failure ~~ Failure, 'handled' => !$failure.so) };
law 'returns, of and --> say the same', [1], -> $ {
    my sub a(--> Int) { 1 }
    my sub b() returns Int { 1 }
    my Int sub c() { 1 }
    ('-->' => &a.returns === Int && &a.of === Int, 'returns' => &b.returns === Int && &b.of === Int, 'my Int sub' => &c.returns === Int && &c.of === Int) };

# What comes back, and as what.
law 'an empty return is Nil, return Empty and return slip are nothing in a list', pairs-of(@ints, @ints, :n(60)), -> $a, $b {
    my sub bare { return }
    my sub body { }
    my sub empty { return Empty }
    my sub slipped { return slip }
    my sub list { return () }
    ('bare' => bare() === Nil && body() === Nil, 'Empty' => alike([$a, empty(), $b], [$a, $b]), 'slip' => alike([$a, slipped(), $b], [$a, $b]),
     '()' => equal([$a, list(), $b].elems, 3), 'array of ()' => equal((my @l = list()).elems, 0), 'array of Nil' => alike((my @m = bare()), [Any])) };
law 'return Slip puts its items into the list around the call', int-lists, -> @l {
    my sub f { return @l.Slip }
    my sub g { |@l }
    ('return' => alike([0, f(), 0], [0, |@l, 0]), 'last statement' => alike([0, g(), 0], [0, |@l, 0])) };
law 'an array comes back as that very array; a list as a list', int-lists, -> @l {
    my @mine = @l;
    my sub arr { return @mine }
    my sub item { my $r = [@l]; return $r }
    my sub lst { return @l.List }
    arr().push(99);
    ('same array' => equal(@mine.elems, @l.elems + 1), 'in a scalar' => item() ~~ Array && equal(item().elems, @l.elems),
     'list' => lst() ~~ List && lst() !~~ Array && alike(lst(), @l.List)) };
law 'return with a colonpair returns a Pair in the list, not a named argument', pairs-of(@ints, @ints, :n(60)), -> $a, $b {
    my sub f { return $a, :c($b) }
    my sub one { return :c($b) }
    ('elems' => equal(f().elems, 2), 'key' => same-str(f()[1].key, 'c'), 'value' => f()[1].value === $b, 'alone' => alike(one(), (c => $b))) };
law 'a returned Pair, flattened with |, is a named argument', @ints, -> $x {
    my sub f { return :x($x) }
    my sub g($y = 'none', :$x) { "$y $x" }
    same-str(g(|(f)), "none $x") };
law '.return is return', @ints, -> $x {
    my $after = False;
    my sub f { $x.return; $after = True }
    f() === $x && !$after };
law 'return in a parameter default leaves the sub before its body', @ints, -> $x {
    my $ran = False;
    my sub f($v = return $x) { $ran = True; 'body' }
    my $without = f();
    ('default' => $without === $x, 'body not run' => !$ran, 'given' => same-str(f(1), 'body')) };

# A return in a block leaves the routine the block was written in, however far down it runs.
law 'return in a block passed down k calls returns from the sub that wrote it', pairs-of((0 .. 12).list, @ints, :n(80)), -> $k, $x {
    my $unwound = 0;
    my sub down(&block, $n) { if $n { down(&block, $n - 1) } else { block() }; $unwound++; 'down' }
    my sub f { down({ return $x }, $k); 'after' }
    ('value' => f() === $x, 'nothing after it ran' => equal($unwound, 0)) };
law 'the same through methods, and with a pointy block', pairs-of((0 .. 6).list, @ints, :n(60)), -> $k, $x {
    my class C { method down(&block, $n) { $n ?? self.down(&block, $n - 1) !! block($n + $x); 'down' } }
    my sub f { C.new.down(-> $v { return $v }, $k); 'after' }
    equal(f(), $x) };

# return and LEAVE.
law 'LEAVE runs after return has its value', @ints, -> $x {
    my $v = $x;
    my $left = 0;
    my sub f { LEAVE { $left++; $v = 0 }; return $v + 1 }
    ('value' => equal(f(), $x + 1), 'left once' => equal($left, 1)) };
law 'LEAVE runs in every frame a return passes', (0 .. 8).list, -> $k {
    my @left;
    my sub down(&b, $n) { LEAVE @left.push($n); $n ?? down(&b, $n - 1) !! b() }
    my sub f { down({ return 'out' }, $k); 'after' }
    same-str(f(), 'out') && alike(@left, [0 .. $k]) };
law 'a return in the LEAVE of the same sub wins', pairs-of(@ints, @ints, :n(60)), -> $x, $y {
    my sub explicit { LEAVE return $y; return $x }
    my sub implicit { LEAVE return $y; $x }
    ('over return' => explicit() === $y, 'over the last statement' => implicit() === $y) };
law 'a return in the LEAVE of a sub on the way does not stop a return', pairs-of(@ints, @ints, :n(60)), -> $x, $y {
    my $after = False;
    my sub s(&code) { LEAVE return $y; code() }
    my sub t(&code) { s(&code); $after = True }
    my sub f { t({ return $x }); 'after' }
    f() === $x && !$after };

done-laws;
