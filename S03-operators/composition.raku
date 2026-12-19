# Laws behind roast/S03-operators/composition.t, infixed-function.t and names.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = ints(:n(80));
my @small = (-50 .. 50).list;
my @fs = (* + 1, * * 2, -*, *.abs, * ** 2, * - 7, { $_ div 3 }, { $_ +^ 5 });
my @fff = triples-of(pairs-of(@fs, @fs), @fs, @i);

law '(f ∘ g)(x) is f(g(x))',                 triples-of(@fs, @fs, @i), -> &f, &g, $x { same((&f ∘ &g)($x), f(g($x))) && same((&f o &g)($x), f(g($x))) };
law 'composition is associative',            @fff, -> (&f, &g), &h, $x { same(((&f ∘ &g) ∘ &h)($x), (&f ∘ (&g ∘ &h))($x)) && same((&f ∘ &g ∘ &h)($x), f(g(h($x)))) };
law 'composing with the identity changes nothing', pairs-of(@fs, @i), -> &f, $x { my &id = { $_ }; same((&f ∘ &id)($x), f($x)) && same((&id ∘ &f)($x), f($x)) };
law '[∘] composes a list, right to left',     pairs-of(lists-of(@fs, :n(40), :max(4)).grep(*.elems), @small), -> @f, $x { my $r = $x; $r = $_($r) for @f.reverse; same(([∘] @f)($x), $r) };
law 'a composition passes all arguments to the inner function', pairs-of(@small, @small), -> $a, $b { my &sum = -> $x, $y { $x + $y }; my &pair = -> $x { ($x, -$x) };
    same(({ $_ * 2 } ∘ &sum)($a, $b), ($a + $b) * 2) && same((&sum ∘ &pair)($a), 0) };
law 'the composition is Callable, with the count of the inner function', [1], -> $ { my &h = -> $x { $x } ∘ -> $a, $b { $a + $b }; &h ~~ Callable && &h.count == 2 && &h.arity == 2 };

# A function between brackets is an infix operator.
sub plus($a, $b)  { $a + $b }
sub minus($a, $b) { $a - $b }
law 'a [&f] b is f(a, b)',                   pairs-of(@i, @i), -> $a, $b { same($a [&plus] $b, plus($a, $b)) && same($a [&minus] $b, $a - $b) && same($a [&infix:<+>] $b, $a + $b) };
law 'an infixed function is left associative, and takes metaoperators', triples-of(@i, @i, @i), -> $a, $b, $c {
    same($a [&minus] $b [&minus] $c, ($a - $b) - $c) && same($a R[&minus] $b, $b - $a) && same(([[&plus]] $a, $b, $c), $a + $b + $c) && alike((($a, $b) Z[&minus] ($c, $c)).List, ($a - $c, $b - $c)) };

# An operator is a sub with a name.
law 'operators are subs under their long names', pairs-of(@i, @i.grep(* != 0)), -> $a, $b {
    ('+' => same(infix:<+>($a, $b), $a + $b), '-' => same(&infix:<->($a, $b), $a - $b), '*' => same(&[*]($a, $b), $a * $b), 'div' => same(&infix:<div>($a, $b), $a div $b),
     '<=>' => same(&infix:«<=>»($a, $b), $a <=> $b), '~' => same(&infix:<~>($a, $b), $a ~ $b), 'prefix -' => same(prefix:<->($a), -$a), 'prefix ~' => same(&prefix:<~>($a), ~$a),
     'min' => same(&infix:<min>($a, $b), $a min $b), '==' => same(&[==]($a, $b), $a == $b), 'postfix' => same(do { my $p = $a; postfix:<++>($p); $p }, $a + 1),
     '&[op] is the long name' => &[+] === &infix:<+>) };
law 'an operator sub can be passed and stored', pairs-of(@i, @i), -> $a, $b { my &op = &infix:<+>; my %ops = '+' => &[+], '-' => &[-], 'max' => &[max];
    same(op($a, $b), $a + $b) && same(%ops{'-'}($a, $b), $a - $b) && same(%ops<max>($a, $b), $a max $b) && same(($a, $b).reduce(&[*]), $a * $b) };

# Kept last and inside EVAL: a hash subscript whose key is an operator character.
use MONKEY-SEE-NO-EVAL;
law 'a hash key in angle brackets may be an operator symbol', <- + * / ~ == % x>, -> $k { my %h = $k => 5; equal(EVAL('%h<' ~ $k ~ '>'), 5) };

done-laws;
