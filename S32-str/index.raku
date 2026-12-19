# Laws behind roast/S32-str/index.t, rindex.t, indices.t, contains.t, starts-with.t and ends-with.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Haystacks over a small alphabet, so that needles are found often and overlap.
my @small = flat '', 'a', 'aa', 'aaa', 'aaaa', 'abab', 'ababab', 'abcabc', 'foo', 'banana', 'éaé', 'x𝄞x𝄞',
    (^120).map({ (^rnd(11)).map({ one-of(<a a b c é>) }).join });
my @s = flat @small, strings(:n(60));
my @needles = flat '', 'a', 'b', 'aa', 'ab', 'ba', 'aba', 'é', 'c', 'zz', ' ', 'A', 'an', 'ana', '𝄞';
my @hn = pairs-of(@s, @needles);
# A haystack with a needle that is in it, and where.
my @in = (^400).map({ my $x = one-of(@s); my $i = rnd($x.chars + 1); my $n = rnd(4); ($x, $x.substr($i, $n), $i) }).list;
# A haystack, a needle and a position within the haystack.
my @hnp = (^400).map({ my $x = one-of(@s); ($x, one-of(@needles), rnd($x.chars + 1)) }).list;

sub at($x, $t) { (0 .. $x.chars).grep({ $x.substr($_, $t.chars) eq $t }).List }    # every place $t is at

# index
law 'index is the first place the needle is at', @hn, -> $x, $t { my @p = at($x, $t);
    @p ?? same($x.index($t), @p[0]) !! $x.index($t) === Nil };
law 'a part of a string is found at or before where it is', @in, -> $x, $t, $i { my $r = $x.index($t);
    $r.defined && $r <= $i && same-str($x.substr($r, $t.chars), $t) };
law 'index from a position is the first place at or after it', @hnp, -> $x, $t, $p { my @p = at($x, $t).grep(* >= $p);
    @p ?? same($x.index($t, $p), @p[0]) !! $x.index($t, $p) === Nil };
law 'index from 0 is index',                 @hn, -> $x, $t { $x.index($t, 0) === $x.index($t) };
law 'the empty needle is found where the search starts', @hnp, -> $x, $t, $p {
    ('index' => same($x.index('', $p), $p), 'start' => same($x.index(''), 0), 'rindex' => same($x.rindex(''), $x.chars)) };
law 'the sub index agrees with the method',  @hnp, -> $x, $t, $p {
    index($x, $t) === $x.index($t) && index($x, $t, $p) === $x.index($t, $p) };
law 'index answers with an Int or Nil',      @hn, -> $x, $t { my \r = $x.index($t); r === Nil || r.WHAT === Int };
law 'a needle longer than the haystack is not found', @s, -> $x {
    $x.index($x ~ 'q') === Nil && $x.rindex($x ~ 'q') === Nil && !$x.contains('q' ~ $x) };
law 'a string is found in itself at 0',      @s, -> $x { same($x.index($x), 0) && same($x.rindex($x), 0) };
law 'index after concatenation',             pairs-of(@s, @needles), -> $x, $t { my $r = $x.index($t);
    ('kept' => !$r.defined || ($x ~ 'q').index($t) === $r, 'shifted' => !$r.defined || ('q' ~ $x).index($t, 1) === $r + 1) };
law 'nothing is found from a position past the end', @hn, -> $x, $t {
    ('index' => $x.index($t, $x.chars + 1) === Nil, 'contains' => $x.contains($t, $x.chars + 1) === False,
     'indices' => alike($x.indices($t, $x.chars + 1).List, ())) };
law 'a negative position is a Failure of X::OutOfRange', @hn, -> $x, $t {
    my $i = $x.index($t, -1); my $r = $x.rindex($t, -1);
    my $ok = $i ~~ Failure && $i.exception ~~ X::OutOfRange && $r ~~ Failure && $r.exception ~~ X::OutOfRange;
    $i.so; $r.so; $ok };
law 'the position may be any Real or a numeric string', @hnp, -> $x, $t, $p {
    $x.index($t, $p + 0.5) === $x.index($t, $p) && $x.index($t, ~$p) === $x.index($t, $p) && $x.index($t, $p.Num) === $x.index($t, $p) };

# rindex
law 'rindex is the last place the needle is at', @hn, -> $x, $t { my @p = at($x, $t);
    @p ?? same($x.rindex($t), @p[*-1]) !! $x.rindex($t) === Nil };
law 'rindex up to a position is the last place at or before it', @hnp, -> $x, $t, $p { my @p = at($x, $t).grep(* <= $p);
    @p ?? same($x.rindex($t, $p), @p[*-1]) !! $x.rindex($t, $p) === Nil };
law 'rindex is never before index',          @hn, -> $x, $t { my ($i, $r) = $x.index($t), $x.rindex($t);
    $i.defined == $r.defined && (!$i.defined || $i <= $r) };
law 'the sub rindex agrees with the method', @hnp, -> $x, $t, $p {
    rindex($x, $t) === $x.rindex($t) && (try rindex($x, $t, $p)) === (try $x.rindex($t, $p)) };
law 'rindex is index in the flipped string', @hn.grep({ $_[0].chars == $_[0].codes }).list, -> $x, $t { my $r = $x.flip.index($t.flip);
    $r.defined ?? same($x.rindex($t), $x.chars - $t.chars - $r) !! $x.rindex($t) === Nil };

# indices
law 'indices with :overlap is every place the needle is at', @hn, -> $x, $t { alike($x.indices($t, :overlap).List, at($x, $t)) };
law 'indices takes the first place, then the next one clear of it', @hn, -> $x, $t {
    my @want; my $from = 0;
    for at($x, $t) { if $_ >= $from { @want.push: $_; $from = $_ + ($t.chars max 1) } }
    alike($x.indices($t).List, @want.List) };
law 'indices starts with index and, overlapping, ends with rindex', @hn, -> $x, $t { my @o = $x.indices($t, :overlap);
    ('first' => $x.indices($t).head === $x.index($t), 'last' => @o.tail === $x.rindex($t),
     'none' => ?@o == $x.contains($t)) };
law 'indices from a position is the rest of the overlapping indices', @hnp, -> $x, $t, $p {
    alike($x.indices($t, $p, :overlap).List, at($x, $t).grep(* >= $p).List) && $x.indices($t, $p).head === $x.index($t, $p) };
law 'the sub indices agrees with the method', @hnp, -> $x, $t, $p {
    ('plain' => alike(indices($x, $t).List, $x.indices($t).List), 'overlap' => alike(indices($x, $t, :overlap).List, $x.indices($t, :overlap).List),
     'from' => alike(indices($x, $t, $p).List, $x.indices($t, $p).List)) };
law 'indices that do not overlap are as many as the pieces of split, less one', @hn.grep({ $_[1].chars }).list, -> $x, $t {
    equal($x.indices($t).elems, $x.split($t).elems - 1) };
law 'indices is a List of Ints',             @hn, -> $x, $t { my $r = $x.indices($t); $r ~~ List && so $r.all ~~ Int };

# contains, starts-with, ends-with
law 'contains is whether index finds it',    @hn, -> $x, $t { same($x.contains($t), $x.index($t).defined) };
law 'contains from a position is whether index from it finds it', @hnp, -> $x, $t, $p {
    same($x.contains($t, $p), $x.index($t, $p).defined) };
law 'starts-with compares the first characters', @hn, -> $x, $t { same($x.starts-with($t), $x.substr(0, $t.chars) eq $t) };
law 'ends-with compares the last characters', @hn, -> $x, $t {
    same($x.ends-with($t), $x.chars >= $t.chars && $x.substr($x.chars - $t.chars) eq $t) };
law 'starts-with and ends-with are index 0 and rindex at the end', @hn, -> $x, $t {
    ('starts' => $x.starts-with($t) == ($x.index($t) === 0), 'ends' => $x.ends-with($t) == ($x.rindex($t) === $x.chars - $t.chars)) };
law 'a string contains, starts with and ends with its parts', @in, -> $x, $t, $i {
    ('contains' => $x.contains($t), 'starts' => $x.starts-with($x.substr(0, $i)), 'ends' => $x.ends-with($x.substr($i)),
     'itself' => $x.contains($x) && $x.starts-with($x) && $x.ends-with($x), 'empty' => $x.contains('') && $x.starts-with('') && $x.ends-with('')) };
law 'a concatenation starts with its left side, ends with its right, contains the middle', triples-of(@s, @needles, @s), -> $a, $b, $c {
    my $x = $a ~ $b ~ $c;
    ('starts' => $x.starts-with($a), 'ends' => $x.ends-with($c), 'contains' => $x.contains($b),
     'index' => $x.index($b) <= $a.chars, 'rindex' => $x.rindex($b) >= $a.chars) };
law 'ends-with is starts-with of the flipped strings', @hn.grep({ $_[0].chars == $_[0].codes }).list, -> $x, $t {
    same($x.ends-with($t), $x.flip.starts-with($t.flip)) };
law 'contains is transitive',                @in, -> $x, $t, $i { my $u = $t.substr($t.chars div 2);
    $x.contains($u) && (!$t.chars || $x.contains($t.substr(0, 1))) };
law 'the answers are Bools',                 @hn, -> $x, $t {
    $x.contains($t).WHAT === Bool && $x.starts-with($t).WHAT === Bool && $x.ends-with($t).WHAT === Bool };
law 'contains takes a regex',                @hn.grep({ $_[1].chars }).list, -> $x, $t { same($x.contains(/ $t /), $x.contains($t)) };
law 'a number is searched as its string',    pairs-of(ints(:n(80)), (0 .. 9)), -> $v, $d { my $x = ~$v;
    ('contains' => same($v.contains($d), $x.contains(~$d)), 'index' => $v.index($d) === $x.index(~$d), 'rindex' => $v.rindex($d) === $x.rindex(~$d),
     'starts' => same($v.starts-with($d), $x.starts-with(~$d)), 'ends' => same($v.ends-with($d), $x.ends-with(~$d)),
     'indices' => alike($v.indices($d).List, $x.indices(~$d).List)) };

# :i (ignorecase) and :m (ignoremark)
my @ai = pairs-of(ascii-strings(:n(80), :max(8)), ('', 'a', 'A', 'b', 'B', 'ab', 'aB', 'Ab', 'z', '1', ' '));
law ':i is the same search on the lower-cased strings', @ai, -> $x, $t { my ($lx, $lt) = $x.lc, $t.lc;
    ('index' => $x.index($t, :i) === $lx.index($lt),
     'contains' => same($x.contains($t, :i), $lx.contains($lt)), 'starts' => same($x.starts-with($t, :i), $lx.starts-with($lt)),
     'ends' => same($x.ends-with($t, :i), $lx.ends-with($lt)), 'indices' => alike($x.indices($t, :i).List, $lx.indices($lt).List)) };
law ':ignorecase is :i, and :!i is no adverb', @ai, -> $x, $t {
    ('index' => $x.index($t, :ignorecase) === $x.index($t, :i) && $x.index($t, :!i) === $x.index($t),
     'contains' => $x.contains($t, :ignorecase) === $x.contains($t, :i) && $x.contains($t, :!i) === $x.contains($t),
     'starts' => $x.starts-with($t, :ignorecase) === $x.starts-with($t, :i) && $x.starts-with($t, :!i) === $x.starts-with($t),
     'ends' => $x.ends-with($t, :ignorecase) === $x.ends-with($t, :i) && $x.ends-with($t, :!i) === $x.ends-with($t)) };
law 'with :i a string is found in itself whatever the case', ascii-strings(:n(80)), -> $x {
    ('contains' => $x.uc.contains($x.lc, :i), 'starts' => $x.lc.starts-with($x.uc, :i), 'ends' => $x.uc.ends-with($x.lc, :i),
     'index' => $x.uc.index($x.lc, :i) === 0) };
law ':m changes nothing where there are no marks', @ai, -> $x, $t {
    ('index' => $x.index($t, :m) === $x.index($t), 'contains' => same($x.contains($t, :m), $x.contains($t)),
     'starts' => same($x.starts-with($t, :m), $x.starts-with($t)), 'ends' => same($x.ends-with($t, :m), $x.ends-with($t)),
     'both' => $x.index($t, :i, :m) === $x.index($t, :i)) };
my @marked = (^80).map({ (^rnd(7)).map({ one-of(<a e o à é ô ü n ñ>) }).join }).list;
law 'with :m a string is found in the same string with other marks', pairs-of(@marked, @marked), -> $x, $t {
    my ($bx, $bt) = $x.samemark('a'), $t.samemark('a');
    ('contains' => same($x.contains($t, :m), $bx.contains($bt)), 'index' => $x.index($t, :m) === $bx.index($bt),
     'starts' => same($x.starts-with($t, :ignoremark), $bx.starts-with($bt)), 'ends' => same($x.ends-with($t, :m), $bx.ends-with($bt))) };

table 'index',    pairs-of(@small.head(40), @needles, :n(150)), -> $x, $t { $x.index($t) };
table 'index at', triples-of(('', 'a', 'abab', 'banana'), ('', 'a', 'an', 'b'), (-1 .. 7), :n(120)), -> $x, $t, $p { $x.index($t, $p) };
table 'rindex at', triples-of(('', 'a', 'abab', 'banana'), ('', 'a', 'an', 'b'), (-1 .. 7), :n(120)), -> $x, $t, $p { $x.rindex($t, $p) };
table 'indices',  pairs-of(@small.head(40), @needles, :n(150)), -> $x, $t { $x.indices($t).List };
table 'contains at', triples-of(('', 'a', 'abab', 'banana'), ('', 'a', 'an', 'b'), (-1 .. 7), :n(120)), -> $x, $t, $p { $x.contains($t, $p) };

done-laws;
