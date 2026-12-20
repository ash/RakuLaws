# Laws behind roast/S06-traits/is-copy.t, is-readonly.t, is-rw.t, native-is-rw.t and precedence.t
# Not covered: is-assoc.t lines 44 and 56 (they declare the same operators and ask for opposite answers).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = small-ints(:max(9));
my @words = words-domain(:n(20));
my @lists = int-lists(:n(60));

# ---- is copy ----

law 'an optional is copy parameter may be left out, a scalar, an array or a hash', @ints, -> $x { my sub h(%h? is copy) { %h<a> = $x; %h.elems ~ %h<a> }; my sub l(@a? is copy) { @a.push: $x; @a.elems ~ @a[0] }; my sub s($v? is copy) { my $had = $v.defined; $v = $x; "$had$v" }; my %mine = b => 1; my @mine = 5, 6; ('hash' => same-str(h(), "1$x") && same-str(h(%mine), "2$x"), 'array' => same-str(l(), "1$x") && same-str(l(@mine), '35'), 'scalar' => same-str(s(), "False$x") && same-str(s(1), "True$x"), 'the callers' => alike(%mine, %(b => 1)) && alike(@mine, [5, 6])) };
law 'whatever an is copy parameter was given can be replaced: a Whatever, a type, a list, code', @words, -> $w { my sub f($x is copy) { $x = $w; $x }; same-str(f(*), $w) && same-str(f(Int), $w) && same-str(f((1, 2)), $w) && same-str(f({ $_ }), $w) && same-str(f(* + 1), $w) };
law 'an is copy array can be sliced as any array', pairs-of(@lists.grep(*.elems).List, (1 .. 4).list, :n(60)), -> $l, $n { my @in = $l.list; my sub f(@a is copy) { my @slice = @a[0 ..^ $n].grep(*.defined); @a[0] = 99; (@slice, @a[^1], @a[* - 1]).List }; my $got = f(@in); ('slice' => alike($got[0], [$l.head($n)]), 'written' => alike($got[1], (99,)), 'callers' => alike(@in, [$l.list])) };
law 'is copy in a sub-signature gives a variable, also with a coercion', pairs-of((0 .. 99).list, @ints), -> $n, $x { my @got; with ("blah :v$n blah" ~~ / ':v' (\d+) /).list -> (Int() $v is copy) { @got.push: $v; $v++; @got.push: $v }; my sub f([$a is copy, $b]) { $a += $b; $a }; my @in = $n, $x; @got.push: f(@in); for (($n, $x),) -> ($a is copy, $b) { $a = $a * 2; @got.push: $a }; alike(@got, [$n, $n + 1, $n + $x, 2 * $n]) && alike(@in, [$n, $x]) };

# ---- is rw and containers ----

law 'VAR gives the container of a variable, which is always defined', @ints, -> $x { my $v = $x; my $empty; my @a = $x; ('initialized' => VAR($v).defined === True, 'empty' => VAR($empty).defined === True && !$empty.defined, 'element' => VAR(@a[0]).defined === True, 'class' => $v.VAR ~~ Scalar && VAR($v) ~~ Scalar) };
law 'the pairs of a hash are its entries: a value assigned to one is in the hash, with no is rw', @lists, -> $l { my %h = $l.map({ "k$_" => $_ }); my %was = %h; .value = .value * 2 for %h.pairs; my $once = alike(%h, %(%was.map({ .key => .value * 2 }))); for %h.pairs -> $p { $p.value += 100 }; if %h { %h.pairs[0].value = 'set' }; ('in a loop' => $once, 'in a parameter' => so(%h.values.grep(* !eqv 'set').map(* >= 0).all) || so(%h.keys.grep({ %h{$_} !eqv 'set' }).map({ %h{$_} == %was{$_} * 2 + 100 }).all), 'one' => %h ?? equal(+%h.values.grep(* eqv 'set'), 1) !! True) };
law 'a native num or str is rw is the variable of the caller, in a pointy block, a method and a sub', pairs-of(tame-nums(:n(20)), @words), -> $n, $w { my class C { method n(num $x is rw) { my $was = $x; $x = $n; $was }; method s(str $x is rw) { my $was = $x; $x = $w; $was } }; my &bn = -> num $x is rw { my $was = $x; $x = $n; $was }; my &bs = -> str $x is rw { my $was = $x; $x = $w; $was }; my sub n(num $x is rw) { $x = $n }; my sub s(str $x is rw) { $x = $w }; my num $a = 1e0; my num $b = 2e0; my num $c = 3e0; my str $d = 'old'; my str $e = 'older'; my str $f = 'oldest';
    my @was = bn($a), C.n($b), bs($d), C.s($e); n($c); s($f); ('seen inside' => alike(@was, [1e0, 2e0, 'old', 'older']), 'num' => $a === $n && $b === $n && $c === $n, 'str' => same-str($d, $w) && same-str($e, $w) && same-str($f, $w)) };

# ---- the level of a prefix and a postfix ----

sub postfix:<!>(Int $x) is tighter(&infix:<**>) { 2 * $x }
sub prefix:<'twice'>(Int $x) { 2 * $x }
sub postfix:<'then'>(Int $x) is looser(&prefix:<'twice'>) { 1 + $x }
sub postfix:<'first'>(Int $x) is tighter(&prefix:<'twice'>) { 1 + $x }
law 'a postfix stands before or after a prefix as it was declared, and before ** when tighter than it', pairs-of((0 .. 9).list, (0 .. 3).list), -> $a, $b { my ($x, $n) = $a, $b; ('looser' => equal('twice'($x)'then', 2 * $x + 1), 'tighter' => equal('twice'($x)'first', 2 * ($x + 1)), '**' => equal($x**$n!, $x ** (2 * $n)), 'a sum' => equal($n + $x!, $n + 2 * $x)) };
sub postfix:<¡>($n) { [*] 1 .. $n }
law 'a postfix with no level of its own is tighter than a minus, and a space before it is an error', (1 .. 9).list, -> $n { equal(-$n¡, -([*] 1 .. $n)) && equal(2 - $n¡, 2 - ([*] 1 .. $n)) && throws-a({ EVAL "sub postfix:<¡>(\$n) \{ \$n \}; $n ¡" }) };

done-laws;
