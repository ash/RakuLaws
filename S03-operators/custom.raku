# Laws behind roast/S03-operators/custom.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = ints(:n(80));
my @small = (-50 .. 50).list;

# Few operators, and short laws: every operator declared makes Rakudo derive a new grammar.
sub infix:<⊕>($a, $b) { $a + $b + 1 }                         # associative, with -1 as its identity
sub infix:<avg>($a, $b) is looser(&infix:<+>) { ($a + $b) / 2 }
sub infix:<pow>($a, $b) is assoc<right> is tighter(&infix:<*>) { $a ** $b }
sub prefix:<√>($a) { $a * $a }
sub postfix:<!>($n) { [*] 1 .. $n }
sub circumfix:<⟦ ⟧>(*@a) { @a.sum }

law 'a custom infix is its sub',             pairs-of(@i, @i), -> $a, $b { same($a ⊕ $b, $a + $b + 1) && same(infix:<⊕>($a, $b), $a ⊕ $b) && same(&[⊕]($a, $b), $a ⊕ $b) };
law 'a custom infix is left associative by default', triples-of(@i, @i, @i), -> $a, $b, $c { same($a ⊕ $b ⊕ $c, ($a ⊕ $b) ⊕ $c) };
law 'a custom infix takes the metaoperators', triples-of(@small, @small, @small), -> $a, $b, $c {
    ('[op]' => same(([⊕] $a, $b, $c), $a + $b + $c + 2), 'op=' => same(do { my $p = $a; $p ⊕= $b; $p }, $a ⊕ $b), 'Rop' => same($a R⊕ $b, $b ⊕ $a),
     'Zop' => alike((($a, $b) Z⊕ ($c, $c)).List, ($a ⊕ $c, $b ⊕ $c)), 'Xop' => alike((($a, $b) X⊕ ($c,)).List, ($a ⊕ $c, $b ⊕ $c)),
     'hyper' => alike(($a, $b) »⊕» $c, ($a ⊕ $c, $b ⊕ $c)), '[\op]' => alike(([\⊕] $a, $b, $c).List, ($a, $a ⊕ $b, $a ⊕ $b ⊕ $c))) };
law 'looser, tighter and assoc are obeyed', triples-of((1 .. 5).list, (1 .. 3).list, (1 .. 3).list), -> $a, $b, $c {
    ('looser than +' => same($a + $b avg $c + $a, (($a + $b) + ($c + $a)) / 2), 'tighter than *' => same($a * $b pow $c, $a * ($b ** $c)),
     'right assoc' => same($a pow $b pow $c, $a ** ($b ** $c)),
     'default: as +' => same($a ⊕ $b * $c, $a + ($b * $c) + 1)) };
law 'custom prefix, postfix and circumfix', pairs-of((0 .. 12).list, @small), -> $n, $a {
    ('prefix' => same(√$a, $a * $a), 'postfix' => same($n!, [*] 1 .. $n), 'circumfix' => same(⟦$a, $n, 1⟧, $a + $n + 1),
     'prefix binds tighter than infix' => same(√$a + 1, $a * $a + 1), 'postfix tighter than prefix' => same(-$n!, -([*] 1 .. $n))) };

done-laws;
