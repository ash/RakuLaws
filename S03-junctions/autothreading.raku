# Laws behind roast/S03-junctions/autothreading.t and associative.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @l  = int-lists(:n(150), :max(6));
my @x  = (-5 .. 5).list;
my @lx = pairs-of(@l, @x);
my @ne = @l.grep(*.elems).list;
# The values inside a junction, taken out by threading a function over it.
sub values-of(Mu \j) { my @v; (sub ($x) { @v.push: $x })(j); @v }
sub double($x) { $x * 2 }
sub add($a, $b) { $a + $b }
sub is-big($x) { $x > 2 }

law 'a function called with a junction is called once for each value', @l, -> @a { my $n = 0; my $r = (sub ($x) { $n++; $x })(any(@a)); equal($n, +@a) && $r ~~ Junction && alike(values-of(any(@a)).sort.List, @a.sort.List) };
law 'the result is a junction of the results, of the same kind', @lx, -> @a, $x {
    ('any' => same(so(double(any(@a)) == $x), so(any(@a.map(* * 2)) == $x)), 'all' => same(so(double(all(@a)) == $x), so(all(@a.map(* * 2)) == $x)),
     'one' => same(so(double(one(@a)) == $x), so(one(@a.map(* * 2)) == $x)), 'none' => same(so(double(none(@a)) == $x), so(none(@a.map(* * 2)) == $x))) };
law 'operators thread too',                  @lx, -> @a, $x {
    same(so((any(@a) + 1) == $x), so(any(@a.map(* + 1)) == $x)) && same(so((all(@a) * 2) > $x), so(all(@a.map(* * 2)) > $x)) && same(so((-any(@a)) == $x), so(any(@a.map(-*)) == $x))
    && same(so(($x - one(@a)) == 0), so(one(@a.map($x - *)) == 0)) && same(so((any(@a) ~ 'z') eq "{$x}z"), so(any(@a) == $x)) };
law 'methods thread too',                    @lx, -> @a, $x { same(so(any(@a).abs == $x), so(any(@a.map(*.abs)) == $x)) && same(so(all(@a).Str eq ~$x), so(all(@a) == $x)) && same(so(any(@a).is-prime), so @a.first(*.is-prime).defined) };
law 'a Bool function threads into a junction of Bools', @l, -> @a { same(so(is-big(any(@a))), +@a.grep(* > 2) > 0) && same(so(is-big(all(@a))), +@a.grep(* > 2) == +@a) && same(so(is-big(none(@a))), +@a.grep(* > 2) == 0)
    && same(so(is-big(one(@a))), +@a.grep(* > 2) == 1) };
law 'two junction arguments: every combination is tried', pairs-of(@ne, @ne), -> @a, @b { my $n = 0; my $r = (sub ($p, $q) { $n++; $p + $q })(any(@a), any(@b)); equal($n, @a * @b)
    && same(so(add(any(@a), any(@b)) == 0), so @a.first(-> $p { @b.first(* == -$p).defined }).defined) && same(so(add(all(@a), all(@b)) > 0), @a.min + @b.min > 0) };
law 'all threads before any when both are arguments', pairs-of(@ne, @ne), -> @a, @b { same(so(add(any(@a), all(@b)) > 0), @b.min + @a.max > 0) && same(so(add(all(@a), any(@b)) > 0), @a.min + @b.max > 0) };
law 'a parameter typed Mu or Junction, or of a pointy block, takes the junction whole', @l, -> @a { my $n = 0; my &whole = sub (Mu $j) { $n++; $j }; my &typed = sub (Junction $j) { $n += 10; 1 }; my &pointy = -> $j { $n += 100; 1 }; whole(any(@a)); typed(all(@a)); pointy(one(@a)); equal($n, 111) };
law 'a junction in a list or hash is stored, not threaded', @l, -> @a { my @store = any(@a), 1; my %h = k => all(@a); my $j = one(@a); equal(+@store, 2) && @store[0] ~~ Junction && %h<k> ~~ Junction && $j ~~ Junction };
law 'indexing with a junction gives a junction of the elements', pairs-of(@ne, @x), -> @a, $x { my @i = (^@a).list; same(so(@a[any(@i)] == $x), so(any(@a) == $x)) && same(so(@a[all(@i)] == $x), so(all(@a) == $x)) };
law 'a hash subscript threads over its keys', pairs-of(lists-of(<a b c d>, :n(60), :max(4)).grep(*.elems), (0 .. 3).list), -> @k, $x { my %h = a => 0, b => 1, c => 2, d => 3;
    same(so(%h{any(@k)} == $x), so @k.first({ %h{$_} == $x }).defined) && same(so(%h{all(@k)} == $x), +@k.grep({ %h{$_} == $x }) == +@k) };
law 'a sub called for its effect is called for each value', @ne, -> @a { my @seen; my &record = sub ($v) { @seen.push($v); Nil }; record(all(@a)); alike(@seen.sort.List, @a.sort.List) };
law 'junctions nest, and a nested any flattens in truth', triples-of(@ne, @ne, @x), -> @a, @b, $x { same(so(any(any(@a), any(@b)) == $x), so(any(|@a, |@b) == $x)) && same(so(all(all(@a), all(@b)) == $x), so(all(|@a, |@b) == $x))
    && same(so(any(all(@a), all(@b)) == $x), so(all(@a) == $x) || so(all(@b) == $x)) && same(so(all(any(@a), any(@b)) == $x), so(any(@a) == $x) && so(any(@b) == $x))
    && same(so(none(any(@a), any(@b)) == $x), !so(any(|@a, |@b) == $x)) };
law 'the junction operators are associative and commute in truth', triples-of(@x, @x, @x), -> $a, $b, $c {
    ('|' => same(so((($a | $b) | $c) == 1), so(($a | ($b | $c)) == 1)) && same(so(($a | $b) == 1), so(($b | $a) == 1)), '&' => same(so((($a & $b) & $c) == 1), so(($a & ($b & $c)) == 1)),
     '^ commutes' => same(so(($a ^ $b) == 1), so(($b ^ $a) == 1)), '& is tighter than |' => same(so(($a | $b & $c) == 1), $a == 1 || ($b == 1 && $c == 1)),
     '| distributes over &' => same(so(($a | ($b & $c)) == 1), so((($a | $b) & ($a | $c)) == 1))) };
law 'a junction of one value behaves as the value in truth', pairs-of(@x, @x), -> $a, $b { same(so(any($a) == $b), $a == $b) && same(so(all($a) == $b), $a == $b) && same(so(one($a) == $b), $a == $b) && same(so(none($a) == $b), $a != $b) };
law 'the gist of a junction names its kind and values', @ne, -> @a { any(@a).gist.starts-with('any(') && all(@a).gist.starts-with('all(') && one(@a).gist.starts-with('one(') && none(@a).gist.starts-with('none(')
    && same-str(any(@a).gist, 'any(' ~ @a.map(*.gist).join(', ') ~ ')') };

done-laws;
