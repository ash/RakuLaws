# Laws behind roast/S06-signature/types.t, type-capture.t, definite-return.t and scalar-type.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @rats   = small-rats(:n(60));
my @mixed  = (|@ints.head(10), 2.5, -0.5, 1e0, 2+3i, 'a', '12', True, (1, 2), [1, 2], { a => 1 }, Int, Str, Rat, Any, Array, Hash).map(*.item).eager.List;
my %takes  = Int => sub (Int $) { 1 }, 'Int:D' => sub (Int:D $) { 1 }, Str => sub (Str $) { 1 }, Numeric => sub (Numeric $) { 1 }, Cool => sub (Cool $) { 1 },
             Real => sub (Real $) { 1 }, Any => sub (Any $) { 1 }, Positional => sub (Positional $) { 1 }, Associative => sub (Associative $) { 1 }, 'Any:U' => sub (Any:U $) { 1 };
my %types  = Int => Int, 'Int:D' => Int:D, Str => Str, Numeric => Numeric, Cool => Cool, Real => Real, Any => Any, Positional => Positional, Associative => Associative, 'Any:U' => Any:U;

law 'a typed parameter takes exactly what smartmatches its type', @mixed, -> $v {
    %takes.keys.sort.map(-> $t { $t => (!exception-of({ %takes{$t}($v) }).defined === ?($v ~~ %types{$t})) }).eager.List };
law 'the same for a subset, and for a where clause', @ints, -> $x {
    my subset Even of Int where * %% 2;
    my sub s(Even $v) { 1 }
    my sub w(Int $v where * %% 2) { 1 }
    my sub b(Int $v where { $_ %% 2 }) { 1 }
    (s => &s, w => &w, b => &b).map(-> $p { $p.key => (!exception-of({ $p.value.($x) }).defined === $x %% 2) }).eager.List };
law 'a parameter with a literal takes that value only', pairs-of((-3 .. 3).list, (-3 .. 3).list, :n(40)), -> $a, $b {
    my &i = EVAL "sub ($a) \{ 1 \}";
    my &s = EVAL "sub ('v$a') \{ 1 \}";
    my &r = EVAL "sub ({ $a + 0.5 }) \{ 1 \}";
    my $same = $a == $b;
    ('Int' => !exception-of({ i($b) }).defined === $same, 'Str' => !exception-of({ s("v$b") }).defined === $same, 'Rat' => !exception-of({ r($b + 0.5) }).defined === $same, 'other type' => throws-a({ i(~$a) })) };
law 'an argument goes through a $ parameter with its type', @mixed, -> $v {
    my sub f($x) { $x.WHAT }
    f($v) === $v.WHAT };
law 'the type of a definite return is checked, the return type is what .returns says', (Int, Str, Rat, List).list, -> $t {
    my &f = EVAL "sub (\$x --> {$t.^name}) \{ \$x \}";
    ('returns' => &f.returns === $t, 'of' => &f.of === $t, 'signature.returns' => &f.signature.returns === $t, 'Callable' => &f ~~ Callable[$t]) };

# Type captures.
law 'a type capture is the type of the argument', @mixed, -> $v {
    my sub f(::T $x) { T }
    my sub g(::T $x) { my T $y = $x; $y }
    ('T' => f($v) === $v.WHAT, 'a variable of type T' => g($v) eqv $v) };
law 'a captured type binds the parameters after it', pairs-of((1, 2.5, 'a', 1e0, True).map(*.item).eager.List, (2, 0.5, 'b', 2e0, False).map(*.item).eager.List, :n(60)), -> $a, $b {
    my sub f(::T $x, T $y) { 1 }
    !exception-of({ f($a, $b) }).defined === ?($b ~~ $a.WHAT) };
law 'a captured type in the body: other values are refused, Nil gives the type', pairs-of(@ints, @rats, :n(60)), -> $i, $r {
    my sub f(::T $x, $other) { my T $y = $other; $y }
    my sub g(::T $x) { my T $y = $x; $y = Nil; $y }
    ('same type' => f($i, 7) === 7, 'other type' => throws-a({ f($i, $r) }), 'Nil' => g($i) === Int && g($r) === Rat) };
law 'a captured type works in an inner block, a closure and a loop', @mixed.grep(*.defined).list, -> $v {
    my sub f(::T $x) { { T } }
    my sub g(::T $x) { -> { T } }
    my sub h(::T $x) { my @t; for 1 .. 2 { @t.push(T) }; @t }
    ('block' => f($v) === $v.WHAT, 'closure' => g($v)() === $v.WHAT, 'loop' => h($v).all === $v.WHAT) };
law 'a captured type as the return type', pairs-of(@ints, @rats, :n(60)), -> $i, $r {
    my sub f(::T \t, $v --> T) { $v }
    ('fits' => f(Int, $i) === $i, 'does not' => throws-a({ f(Int, $r) }, X::TypeCheck::Return), 'smiley' => f(Int:D, $i) === $i && throws-a({ f(Int:D, Int) }, X::TypeCheck::Return)) };
law 'a captured type as a coercion', pairs-of(@ints, @rats, :n(60)), -> $i, $r {
    my sub f(::T $a, T(Cool) $b) { $b }
    same(f($i, $r), $r.Int) && same(f($r, $i), $i.Rat) };

# Definite return values.
law 'a value after the arrow is what the sub gives, whatever its last statement', @ints.grep(* >= 0).head(25).list, -> $x {
    my &f = EVAL "sub (--> $x) \{ 'other' \}";
    my &g = EVAL "sub (--> $x) \{ return \}";
    my &h = EVAL "-> --> $x \{ 'other' \}";
    ('sub' => same(f(), $x), 'bare return' => same(g(), $x), 'pointy' => same(h(), $x)) };
law 'the same for other literals, constants and Nil', (('"nine"', 'nine'), ('True', True), ('False', False), ('pi', pi), ('2.5', 2.5)), -> $text, $want {
    EVAL("sub (--> $text) \{ 42 \}")() === $want };
law '--> Nil gives Nil and still runs the body', @ints, -> $x {
    my $ran = 0;
    my sub f(--> Nil) { $ran = $x; $x }
    f() === Nil && $ran === $x };
law 'return with a value is an error when the signature gives the value', ('Nil', '5', 'True', '"a"'), -> $t {
    throws-a({ EVAL "sub f(--> $t) \{ return 1 \}" }) };
law 'a Failure passes in place of a definite value', words-domain(:n(20)), -> $w {
    my sub f(--> 5) { fail $w }
    my $r = f();
    ('Failure' => $r ~~ Failure, 'message' => same-str($r.exception.message, $w), 'handled' => !$r.so) };

law 'returns T says the same as --> T, and lets the same through, with return and without it', ((Int, 3), (Int, 'm'), (Int, 2.5), (Str, 'm'), (Str, 3), (Rat, 2.5), (Rat, 3), (List, (1, 2)), (List, 5)), -> $t, $v {
    my $name = $t.^name;
    my ($with, $without, $arrow) = EVAL "my sub f(\$x) returns $name \{ return \$x }; my sub g(\$x) returns  $name \{ \$x }; (&f, &g, -> () --> $name \{ })";
    my $fits = $v.^name eq $name;
    my sub passes(&f) { my $e = exception-of({ f($v) }); $e.defined ?? ($e ~~ X::TypeCheck::Return ?? False !! $e.^name) !! True }
    ('return' => alike(passes($with), $fits), 'no return' => alike(passes($without), $fits), '.returns' => $with.returns === $t && $without.returns === $t, '.of' => $with.of === $t && $without.of === $t,
     'Callable' => ?($with ~~ Callable[$t]) && ?($without ~~ Callable[$t]), 'a pointy block with empty parentheses' => $arrow.of === $t) };

law 'returns T says it for an anonymous sub too', (Int, Str, Rat, List), -> $t {
    my &f = EVAL "sub (\$x) returns {$t.^name} \{ return \$x }";
    ('.returns' => &f.returns === $t, '.of' => &f.of === $t, 'Callable' => ?(&f ~~ Callable[$t]), 'another value' => throws-a({ f(1e0) }, X::TypeCheck::Return)) };

done-laws;
