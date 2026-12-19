# Laws behind roast/S06-advanced/lexical-subs.t, stub.t and callframe.t
# Not covered: caller.t (caller is not in Raku 6.d: callframe replaced it, and Roast does not run the file)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat small-ints(:max(9)), ints(:n(30));

law 'the innermost sub of a name is the one called, and the outer one is back after the block', (1 .. 10).list, -> $n {
    my $code = '-1';
    for (1 .. $n).reverse -> $i { $code = "do \{ my sub f \{ $i \}; my \@r = f(); \@r.append($code); \@r.push(f()); |\@r \}" }
    my @got = flat EVAL "[$code]";
    alike(@got, [|(1 .. $n), -1, |(1 .. $n).reverse]) };
law 'a lexical sub is not seen outside its block', <f g-h i'j>, -> $name {
    ('inside' => equal(EVAL("\{ my sub $name \{ 42 \}; $name\() \}()"), 42),
     'outside' => throws-a({ EVAL "\{ my sub $name \{ 42 \} \}; $name\()" }, X::Undeclared::Symbols)) };
law 'a &parameter hides the sub of its name, only inside', @ints, -> $x {
    my sub foo($v) { $v + 1 }
    my sub call(&foo) { foo($x) }
    ('inside' => equal(call(* * 2), $x * 2), 'outside' => equal(foo($x), $x + 1)) };
sub infix:<@@>($a, $b) { $a + $b }
law 'a parameter named as an operator changes the operator inside the sub', pairs-of(@ints, @ints, :n(80)), -> $a, $b {
    my sub with-op(&infix:<@@>) { $a @@ $b }
    ('inside' => equal(with-op({ $^p * $^q }), $a * $b), 'outside' => equal($a @@ $b, $a + $b)) };
law 'a lexical sub may be called before its declaration', @ints, -> $x {
    my $before = later($x);
    my sub later($v) { $v * 2 }
    equal($before, $x * 2) };
law 'a lexical sub closes over the block it is in, anew each time', int-lists(:n(40)), -> @l {
    my @subs = @l.map(-> $x { my sub f { $x }; &f });
    alike([@subs.map({ $_() })], [|@l]) };
law 'a second only sub of the same name is an error, unless the first was a stub', <a foo b-c>, -> $name {
    ('two' => throws-a({ EVAL "sub $name \{ 1 \}; sub $name \{ 2 \}" }, X::Redeclaration),
     'stub first' => equal(EVAL("sub $name \{ ... \}; sub $name \{ 2 \}; $name\()"), 2)) };

# Stubs.
law 'a stub may be declared; what calling it does is said by its dots', [1], -> $ {
    my sub dots  { ... }
    my sub bangs { !!! }
    my sub asks  { ??? }
    my $warned = 0;
    my $asked = do { CONTROL { when CX::Warn { $warned++; .resume } }; asks(); 'lived' };
    ('...' => throws-a({ dots() }, X::StubCode), '!!!' => throws-a({ bangs() }, X::StubCode), '??? lives' => same-str($asked // '', 'lived'), '??? warns' => equal($warned, 1)) };
law 'a stub with a message throws that message', words-domain(:n(30)), -> $w {
    my sub dots  { ... $w }
    my sub bangs { !!! $w }
    ('...' => same-str(exception-of({ dots() }).message, $w), '!!!' => same-str(exception-of({ bangs() }).message, $w)) };

# Call frames.
law 'callframe(0) is the sub itself, callframe(1) the one that called it', [1], -> $ {
    my sub inner { (callframe(0).code.name, callframe(1).code.name) }
    my sub outer { my $r = inner(); $r }
    alike(outer(), ('inner', 'outer')) };
law 'callframe(k) sees the variables of the k-th call back', (0 .. 8).list, -> $n {
    my sub f($k) { my $mine is dynamic = $k; my $r = $k ?? f($k - 1) !! look(); $r }
    my sub look { my @seen; my $i = 1; while $i <= $n + 1 { @seen.push: callframe($i).my<$mine>; $i++ }; @seen.List }
    alike(f($n), (0 .. $n).List) };
law 'callframe changes a dynamic variable of the caller and no other', @ints, -> $x {
    my sub set { callframe(1).my<$dyn> = $x; try callframe(1).my<$plain> = $x }
    my sub f { my $dyn is dynamic = 'old'; my $plain = 'old'; set(); ($dyn, $plain) }
    alike(f(), ($x, 'old')) };
law 'the line of callframe is the line of the call', (1 .. 12).list, -> $n {
    equal(EVAL("\n" x $n ~ 'sub () { callframe().line }()'), $n + 1) };

done-laws;
