# Laws behind roast/S02-types/mix.t, mixhash.t and mix-iterator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @keys = <a b c d e f>;
# A list of pairs key => weight: weights are small Rats and Ints, negative ones too, never 0.
sub weights(Bool :$negative = True) {
    (^rnd(6)).map({ my $w = (1 + rnd(12)) / one-of((1, 1, 2, 4)); one-of(@keys) => ($negative && !rnd(4) ?? -$w !! $w) }).eager.List
}
my @pos  = |((), ('a' => 1,), ('a' => 1.5, 'a' => 2)), |(^120).map({ weights(:!negative) });
my @any  = |((), ('a' => -1,), ('a' => 1.5, 'b' => -2)), |(^120).map({ weights() });
my @two  = pairs-of(@pos, @pos, :n(300));
my @twoN = pairs-of(@any, @any, :n(300));
my @three = triples-of(@pos, @pos, @pos, :n(300));
my @ints = int-lists(:n(80));

sub weight-of($l, $k) { $l.grep(*.key eq $k).map(*.value).sum }
sub counts($m) { @keys.map({ $m{$_} }).List }
sub by-key($a, $b, &f) { @keys.map({ f($a{$_}, $b{$_}) }).List }
# Key by key with ==: a sum of Rats that comes to 0 is 0.0, a missing key is 0.
sub weigh($got, $want) { $got.elems == $want.elems && so(all($got.list Z== $want.list)) || Mismatch.new(:$got, :$want, how => 'key by key') }

# What a Mix is.
law 'a Mix adds up the weights of each key',        pairs-of(@any, @keys), -> $l, $k { equal($l.Mix{$k}, weight-of($l, $k)) };
law 'a key whose weights cancel is not in the Mix', @any,  -> $l { my $m = $l.Mix;
    alike($m.keys.sort.List, @keys.grep({ weight-of($l, $_) != 0 }).sort.List) && so $m.values.none == 0 };
law 'total is the sum of the weights',              @any,  -> $l { equal($l.Mix.total, $l.map(*.value).sum) && equal($l.Mix.elems, $l.Mix.keys.elems) };
law 'a Mix of plain elements counts them as a Bag does', @ints, -> $l {
    ('counts' => alike($l.Mix.pairs.sort.List, $l.Bag.pairs.sort.List), 'Bag' => alike($l.Mix.Bag, $l.Bag), 'mix' => alike(mix(|$l), $l.Mix),
     'new' => alike(Mix.new(|$l), $l.Mix), 'total' => equal($l.Mix.total, $l.elems)) };
law 'the order of the pairs does not matter',       @any,  -> $l { alike($l.reverse.Mix, $l.Mix) && $l.reverse.Mix === $l.Mix };
law 'a Mix from its own pairs is the same Mix',     @any,  -> $l { my $m = $l.Mix;
    ('pairs' => alike($m.pairs.Mix, $m), 'new-from-pairs' => alike(Mix.new-from-pairs($m.pairs), $m), 'hash' => alike($m.hash.Mix, $m)) };
law 'Mix.raku round trips',                         @any,  -> $l { use MONKEY-SEE-NO-EVAL; alike(EVAL($l.Mix.raku), $l.Mix) };
law 'a Mix is true iff it has a key',               @any,  -> $l { $l.Mix.Bool === ?$l.Mix.elems };
law 'a missing key weighs 0 and does not exist',    pairs-of(@any, @keys), -> $l, $k { my $m = $l.Mix;
    ($m{$k}:exists) === (weight-of($l, $k) != 0) && ($m{'zz'} == 0) && !($m{'zz'}:exists) };
law 'a Mix cannot be changed',                      @any,  -> $l { my $m = $l.Mix;
    ('assign' => !(try { $m<zz> = 2; 1 }), 'delete' => !(try { $m<a>:delete; 1 })) };
law 'membership is having the key',                 pairs-of(@any, @keys), -> $l, $k { my $m = $l.Mix; ($k (elem) $m) === ($m{$k}:exists) && ($k ∈ $m) === ($m{$k}:exists) };
law 'a Mix forgets weights as a Set: the keys',     @pos,  -> $l { alike($l.Mix.Set, $l.map(*.key).Set) };
law 'a Mix with whole positive weights is that Bag', @ints, -> $l { alike($l.Bag.Mix.Bag, $l.Bag) && alike($l.Bag.Mix, $l.Mix) };

# The operators, key by key (weights not negative).
# Of two equal weights of different types, 1 and 1.0, either may be given: so by ==.
law 'union is the larger weight',          @two, -> $a, $b { weigh(counts($a.Mix (|) $b.Mix), by-key($a.Mix, $b.Mix, &max)) };
law 'intersection is the smaller weight',  @two, -> $a, $b { weigh(counts($a.Mix (&) $b.Mix), by-key($a.Mix, $b.Mix, &min)) };
law 'addition adds the weights',           @twoN, -> $a, $b { weigh(counts($a.Mix (+) $b.Mix), by-key($a.Mix, $b.Mix, &[+])) };
law 'multiplication multiplies the weights', @twoN, -> $a, $b { weigh(counts($a.Mix (.) $b.Mix), by-key($a.Mix, $b.Mix, &[*])) };
law 'difference subtracts the weights, below 0 too', @twoN, -> $a, $b { weigh(counts($a.Mix (-) $b.Mix), by-key($a.Mix, $b.Mix, &[-])) };
law 'symmetric difference is the distance between the weights', @two, -> $a, $b {
    weigh(counts($a.Mix (^) $b.Mix), by-key($a.Mix, $b.Mix, { abs($^x - $^y) })) };
law 'the results are Mixes with no zero weight', @twoN, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix;
    so ($s (|) $t, $s (&) $t, $s (+) $t, $s (-) $t, $s (.) $t).map({ $_ ~~ Mix && so .values.none == 0 }).all };

# The algebra.
law 'union, intersection, addition and multiplication are commutative', @two, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix;
    ('|' => alike($s (|) $t, $t (|) $s), '&' => alike($s (&) $t, $t (&) $s), '+' => alike($s (+) $t, $t (+) $s), '.' => alike($s (.) $t, $t (.) $s)) };
law 'union, intersection and addition are associative', @three, -> $a, $b, $c { my ($s, $t, $u) = $a.Mix, $b.Mix, $c.Mix;
    ('|' => alike(($s (|) $t) (|) $u, $s (|) ($t (|) $u)), '&' => alike(($s (&) $t) (&) $u, $s (&) ($t (&) $u)),
     '+' => alike(($s (+) $t) (+) $u, $s (+) ($t (+) $u))) };
law 'the empty mix is the identity of addition and union', @pos, -> $l { my $m = $l.Mix;
    ('+' => alike($m (+) mix(), $m), '|' => alike($m (|) mix(), $m), '-' => alike($m (-) mix(), $m), '&' => alike($m (&) mix(), mix())) };
law 'a (-) a is empty; (a (+) b) (-) b is a', @twoN, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix;
    alike($s (-) $s, mix()) && alike(($s (+) $t) (-) $t, $s) };
law 'a (+) b is (a (|) b) (+) (a (&) b)',  @two, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix; alike($s (+) $t, ($s (|) $t) (+) ($s (&) $t)) };
law 'adding mixes is concatenating the pairs', @twoN, -> $a, $b { alike($a.Mix (+) $b.Mix, (|$a, |$b).Mix) };
law 'total of a sum is the sum of the totals', @twoN, -> $a, $b { equal(($a.Mix (+) $b.Mix).total, $a.Mix.total + $b.Mix.total) };
law 'the Unicode operators are the ASCII ones', @two, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix;
    ('∪' => alike($s ∪ $t, $s (|) $t), '∩' => alike($s ∩ $t, $s (&) $t), '⊎' => alike($s ⊎ $t, $s (+) $t), '⊍' => alike($s ⊍ $t, $s (.) $t),
     '∖' => alike($s ∖ $t, $s (-) $t), '⊆' => ($s ⊆ $t) === ($s (<=) $t), '⊇' => ($s ⊇ $t) === ($s (>=) $t)) };
law 'a Bag and a Mix give a Mix',          pairs-of(@ints, @pos), -> $l, $p {
    ('+' => alike($l.Bag (+) $p.Mix, $l.Mix (+) $p.Mix), '|' => alike($l.Bag (|) $p.Mix, $l.Mix (|) $p.Mix), '&' => ($l.Bag (&) $p.Mix) ~~ Mix) };

# Subsets.
law 'a (<=) b iff no weight of a is larger', @two, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix; ($s (<=) $t) === so by-key($s, $t, &[<=]).all };
law '(>=) mirrors (<=); (==) is equality', @two, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix;
    ('>=' => ($s (>=) $t) === ($t (<=) $s), '==' => ($s (==) $t) === ($s eqv $t), 'both' => (($s (<=) $t) && ($t (<=) $s)) === ($s eqv $t)) };
law 'the parts are below the whole',       @two, -> $a, $b { my ($s, $t) = $a.Mix, $b.Mix;
    ('&' => ($s (&) $t) (<=) $s, '|' => $s (<=) ($s (|) $t), '+' => $s (<=) ($s (+) $t)) };

# MixHash.
law 'a MixHash holds what the Mix holds',  @any, -> $l { my $h = $l.MixHash;
    ('type' => $h ~~ MixHash, 'weights' => alike(counts($h), counts($l.Mix)), 'Mix' => alike($h.Mix, $l.Mix), 'total' => equal($h.total, $l.Mix.total)) };
law 'h{k} += w adds a weight',             triples-of(@any, @keys, (-3, -1.5, 0.5, 2).list), -> $l, $k, $w { my $h = $l.MixHash; $h{$k} += $w;
    alike($h.Mix, (|$l, $k => $w).Mix) };
law 'assigning a weight sets it; 0 removes the key', triples-of(@any, @keys, (-2, 0, 0.0, 1.5, 3).list), -> $l, $k, $w { my $h = $l.MixHash; $h{$k} = $w;
    equal($h{$k}, $w) && ($h{$k}:exists) === ($w != 0) && equal($h.total, $l.Mix.total - weight-of($l, $k) + $w) };
law 'h{k}++ and h{k}-- move the weight by one, through 0 too', pairs-of(@any, @keys), -> $l, $k { my $h = $l.MixHash; $h{$k}++; my $g = $l.MixHash; $g{$k}--;
    equal($h{$k}, weight-of($l, $k) + 1) && equal($g{$k}, weight-of($l, $k) - 1) };
law 'delete gives the weight and removes the key', pairs-of(@any, @keys), -> $l, $k { my $h = $l.MixHash; my $w = $h{$k}:delete;
    my $was = $l.Mix{$k};
    ('weight' => equal($w, weight-of($l, $k)), 'same as h{k}' => same($w, $was), 'gone' => !($h{$k}:exists)) };
law 'a clone of a MixHash is independent', @any, -> $l { my $h = $l.MixHash; my $c = $h.clone; $c<zz> = 4; !$h<zz> && $c<zz> == 4 };

# Taking elements out.
law 'roll(n) gives n keys of a positive mix', pairs-of(@pos.grep(*.elems), (0 .. 8).list), -> $l, $n { my @r = $l.Mix.roll($n);
    equal(@r.elems, $n) && so @r.all (elem) $l.Mix };
law 'pick and grab are refused: weights are not counts', @pos.grep(*.elems).list, -> $l {
    ('pick' => !(try { $l.Mix.pick; 1 }), 'grab' => !(try { $l.MixHash.grab; 1 })) };

table 'mix-gist', ((), ('a' => 1,), ('a' => 1.5,), ('a' => -1,), ('a' => 1, 'a' => -1)), -> $l { $l.Mix.gist };

done-laws;
