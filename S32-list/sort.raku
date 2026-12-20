# Laws behind roast/S32-list/sort.t and minmax.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @full  = @lists.grep(*.elems).list;                       # not empty
my @words = lists-of(words-domain(:n(60)).eager.List, :n(120));
my @mixed = lists-of(finite-reals(:n(40)), :n(120));
my @ab    = pairs-of((-20 .. 20).list, (-20 .. 20).list);

# ---- sort ----

law 'a sorted list is in order',                 @lists, -> @a { ?([<=] @a.sort) };
law 'a sorted list of reals of any type is in order', @mixed, -> @a { ?([<=] @a.sort) };
law 'sorted strings are in order by le',         @words, -> @a { ?([le] @a.sort) };
law 'sort keeps the elements',                   @lists, -> @a { alike(@a.sort.Bag, @a.Bag) && equal(@a.sort.elems, @a.elems) };
law 'sort is idempotent',                        @lists, -> @a { alike(@a.sort.sort.List, @a.sort.List) };
law 'sort leaves its list alone',                @lists, -> @a { my @b = @a; @b.sort; alike(@b.List, @a.List) };
law 'sort gives a Seq',                          @lists, -> @a { @a.sort ~~ Seq };
law 'the sub and the method agree',              @lists, -> @a {
    ('sort' => alike(sort(@a).List, @a.sort.List), 'with a block' => alike(sort(-*, @a).List, @a.sort(-*).List),
     'with a comparator' => alike(sort({ $^b <=> $^a }, @a).List, @a.sort({ $^b <=> $^a }).List)) };
law 'the order of the list does not matter',     @lists, -> @a { alike(@a.reverse.sort.List, @a.sort.List) };
law 'sort is sort by cmp',                       @lists, -> @a { alike(@a.sort(&[cmp]).List, @a.sort.List) && alike(@a.sort(&[<=>]).List, @a.sort.List) };
law 'a reversed comparator gives the reversed order', @lists, -> @a { alike(@a.sort({ $^b <=> $^a }).List, @a.sort.reverse.List) };
law 'sorting by the negation gives the reversed order', @lists, -> @a { alike(@a.sort(-*).List, @a.sort.reverse.List) };
law 'a key block sorts as a comparator on the keys', @lists, -> @a { alike(@a.sort(*.abs).List, @a.sort({ $^a.abs <=> $^b.abs }).List) };
law 'the keys of a sort by key are in order',    @lists, -> @a { ?([<=] @a.sort(*.abs).map(*.abs)) };
law 'sort is stable: equal keys keep their order', @lists, -> @a {
    my @s = @a.pairs.sort(*.value);
    ?([<=] @s.map(*.value)) && so @s.rotor(2 => -1).map({ .[0].value != .[1].value || .[0].key < .[1].key }).all };
law 'sort with a comparator is stable',          @lists, -> @a {
    my @s = @a.pairs.sort({ $^a.value.abs <=> $^b.value.abs });
    so @s.rotor(2 => -1).map({ .[0].value.abs != .[1].value.abs || .[0].key < .[1].key }).all };
law 'numbers sorted as strings are in string order', @lists, -> @a {
    ('by leg' => ?([le] @a.sort(&[leg]).map(~*)), 'by ~*' => alike(@a.sort(~*).List, @a.sort(&[leg]).List),
     'by *.Str' => alike(@a.sort(*.Str).List, @a.sort({ $^a.Str cmp $^b.Str }).List)) };
law 'strings sort by length, then stay as they were', @words, -> @a {
    my @s = @a.sort(*.chars); ?([<=] @s.map(*.chars)) && alike(@s.Bag, @a.Bag) };
law 'sort :k gives the indices that sort the list', @lists, -> @a {
    ('values' => alike(@a[@a.sort(:k)].List, @a.sort.List), 'a permutation' => alike(@a.sort(:k).sort.List, @a.keys.List),
     'sub' => alike(sort(@a, :k).List, @a.sort(:k).List), 'by key' => alike(@a[@a.sort(*.abs, :k)].List, @a.sort(*.abs).List)) };
law 'a sorted range is the range',               @ab, -> $a, $b { alike(($a .. $b).sort.List, ($a .. $b).List) && alike(($a .. $b).reverse.sort.List, ($a .. $b).List) };
law 'the sort of one value is that value',       (-10 .. 10).list, -> $x { alike($x.sort.List, ($x,)) && alike(sort($x).List, ($x,)) };

# ---- min and max ----

law 'min and max are the ends of the sorted list', @full, -> @a {
    ('min' => same(@a.min, @a.sort.head), 'max' => same(@a.max, @a.sort.tail)) };
law 'min and max of reals of any type',          @mixed.grep(*.elems).list, -> @a {
    ('min' => equal(@a.min, @a.sort.head), 'max' => equal(@a.max, @a.sort.tail)) };
law 'min is below every element and max above',  @full, -> @a { so (@a.min <= @a.all) && so (@a.max >= @a.all) };
law 'min and max are elements of the list',      @full, -> @a { so (@a.min == @a.any) && so (@a.max == @a.any) };
law 'max(xs) == -min(-xs)',                      @full, -> @a { equal(@a.max, -@a.map(-*).min) };
law 'the subs and the methods agree',            @full, -> @a {
    ('min' => same(min(@a), @a.min), 'max' => same(max(@a), @a.max), 'minmax' => alike(minmax(@a), @a.minmax),
     'min of a slip' => same(min(|@a), @a.min), 'max of a slip' => same(max(|@a), @a.max)) };
law 'min and max of nothing are the infinities', [1], -> $ {
    ('min' => same(().min, Inf), 'max' => same(().max, -Inf), 'sub min' => same(min(()), Inf), 'sub max' => same(max(()), -Inf)) };
law 'min and max with a key',                    @full, -> @a {
    ('min' => equal(@a.min(*.abs).abs, @a.map(*.abs).min), 'max' => equal(@a.max(*.abs).abs, @a.map(*.abs).max),
     'the first smallest' => same(@a.min(*.abs), @a.sort(*.abs).head),
     'sub :by' => same(min(@a, :by(*.abs)), @a.min(*.abs)) && same(max(@a, :by(*.abs)), @a.max(*.abs))) };
law 'min and max with a comparator',             @full, -> @a {
    ('min' => same(@a.min({ $^a <=> $^b }), @a.min), 'max' => same(@a.max({ $^a <=> $^b }), @a.max),
     'reversed' => same(@a.min({ $^b <=> $^a }), @a.max) && same(@a.max({ $^b <=> $^a }), @a.min)) };
law 'min and max of strings',                    @words.grep(*.elems).list, -> @a {
    ('min' => same(@a.min, @a.sort.head), 'max' => same(@a.max, @a.sort.tail)) };
law 'infix min and max pick one of the two',     @ab, -> $a, $b {
    ('min' => same($a min $b, $a <= $b ?? $a !! $b), 'max' => same($a max $b, $a >= $b ?? $a !! $b),
     'sum' => equal(($a min $b) + ($a max $b), $a + $b), 'order' => ($a min $b) <= ($a max $b)) };
law 'infix min and max commute',                 @ab, -> $a, $b { same($a min $b, $b min $a) && same($a max $b, $b max $a) };
law 'infix min and max associate',               triples-of((-9 .. 9).list, (-9 .. 9).list, (-9 .. 9).list), -> $a, $b, $c {
    same(($a min $b) min $c, $a min ($b min $c)) && same(($a max $b) max $c, $a max ($b max $c)) && same($a min $b min $c, min($a, $b, $c)) };
law 'min and max absorb each other',             @ab, -> $a, $b { same($a min ($a max $b), $a) && same($a max ($a min $b), $a) };
law 'min and max of a concatenation',            pairs-of(@full, @full), -> @a, @b {
    ('min' => same((|@a, |@b).min, @a.min min @b.min), 'max' => same((|@a, |@b).max, @a.max max @b.max)) };
law '[min] and [max] are min and max',           @full, -> @a { same(([min] @a), @a.min) && same(([max] @a), @a.max) };
law 'min and max :k :v :kv :p name every place of the extreme', @full, -> @a {
    my @k = @a.grep(* == @a.min, :k); my @K = @a.grep(* == @a.max, :k);
    ('min :k' => alike(@a.min(:k).List, @k.List), 'max :k' => alike(@a.max(:k).List, @K.List),
     'min :v' => alike(@a.min(:v).List, @a[@k].List), 'max :v' => alike(@a.max(:v).List, @a[@K].List),
     'min :kv' => alike(@a.min(:kv).List, @k.map({ |($_, @a[$_]) }).List), 'max :p' => alike(@a.max(:p).List, @K.map({ $_ => @a[$_] }).List)) };

# ---- minmax ----

law 'minmax is the range from min to max',       @full, -> @a { alike(@a.minmax, @a.min .. @a.max) };
law 'minmax holds every element',                @full, -> @a { so @a.all ~~ @a.minmax };
law 'minmax of a concatenation',                 pairs-of(@full, @full), -> @a, @b {
    alike((|@a, |@b).minmax, (@a.min min @b.min) .. (@a.max max @b.max)) };
law 'infix minmax of two lists spans both',      pairs-of(@full, @full), -> @a, @b {
    alike((@a minmax @b), (|@a, |@b).minmax) };
law 'minmax with a key',                         @full, -> @a { my $r = @a.minmax(*.abs);
    equal($r.min.abs, @a.map(*.abs).min) && equal($r.max.abs, @a.map(*.abs).max) };
law 'minmax of nothing is the empty range',      [1], -> $ { alike(().minmax, Inf .. -Inf) };

table 'sort-mixed', lists-of((1, 2, 10, '1', '2', '10', 'a', 'B', 1.5, 2e0, -1), :n(60), :max(5)), -> @a { @a.sort.List };
table 'max-by-abs', @full, -> @a { @a.max(*.abs) };

# ---- sort against orders written out ----

# Each pool stands in its right order. A list drawn from it by places has to come back in the order of the places.
my @pools = ((-Inf, -3.05, -1e-07, 0, 0.1, 1.1, 2, 42, 2 ** 70, Inf, NaN), 
    |('-5 0 00 007 7 42 00123 123 420', '-1e0 900e-0 900e0 90e1 9e2 1e3', '-0.5 0042.0 42.0 242.0 1242.0', '0042i 42i 42i1 42i66', '42 42.0 42e0 42i0', '1 1.0 1e0 2 10 010.5').map(*.words.map(&val).List), ('', 'A', 'Zed', 'a', 'ab', 'b', 'we'));
my @drawn = @pools.map(-> @p { slip((^30).map({ my @at = (^rnd(9)).map({ rnd(+@p) }); ((@at.map({ @p[$_] }).List, (^@p).map(-> $i { |(@p[$i] xx +@at.grep($i)) }).List, @at.List)) })) }).List;
sub spell(@e) { @e.map({ .^name ~ ' ' ~ ($_ ~~ Str ?? .Str !! .raku) }).join(' | ') }
law 'numbers with Inf and NaN, allomorphs and strings sort into the order written out', @drawn, -> ($l, $want, $at) { ('method' => same-str(spell($l.sort), spell($want)), 'sub' => same-str(spell(sort($l<>)), spell($want)), 'sub, slip' => same-str(spell(sort(|$l, '')), spell(sort((|$l, '')))) ) };
sub by-hand(@e, &before) { my @s; for @e -> \v { my $i = +@s; $i-- while $i > 0 && before(v, @s[$i - 1]); @s.splice($i, 0, (v,)) }; @s.List }
law 'a comparator may give a Bool: True puts the second first, False leaves them; and so does any number above, or not above, zero', @lists, -> @a {
    ('<' => alike(@a.sort({ $^a < $^b }).List, by-hand(@a, * > *)), '>' => alike(@a.sort({ $^a > $^b }).List, by-hand(@a, * < *)), 'lt' => alike(@a.sort(-> $a, $b { ~$a gt ~$b }).List, by-hand(@a, * lt *)),
     'minus' => alike(@a.sort(* - *).List, by-hand(@a, * < *)), 'always -1' => alike(@a.sort(-> $, $ { -1 }).List, @a.List), 'always 0' => alike(@a.sort(-> $, $ { 0 }).List, @a.List), 'always False' => alike(@a.sort(-> $, $ { False }).List, @a.List),
     'always Same' => alike(@a.sort(-> $, $ { Same }).List, @a.List)) };
law 'a block that does not look at its element keeps the order', pairs-of((|@lists.head(40), |@words.head(40)), ({ 0 }, { 'x' }, { 1 }, -> $ { 7 }, { Inf })), -> @a, &same { ('method' => alike(@a.sort(&same).List, @a.List), 'sub' => alike(sort(&same, @a).List, @a.List)) };
sub no-argument () { 0 }
law 'a comparator that takes no argument is refused', (2, 3, 10).List, -> $n { my @a = 1 .. $n;
    ('sub' => throws-a({ @a.sort(&no-argument).eager }, Exception), 'block' => throws-a({ @a.sort(-> { 0 }).eager }, Exception), 'rand' => throws-a({ use MONKEY-SEE-NO-EVAL; EVAL '(1 .. 10).sort(&rand).eager' }, Exception)) };
law 'the sort of a hash is a list of its pairs', (^40).map({ my @k = <raku perl a b zz Q x1>.grep({ rnd(2) }); (@k.List, @k.map({ rnd(5) }).eager.List) }).List, -> @k, @v { my %h = @k Z=> @v; my @p = by-hand((@k Z=> @v).List, { $^x.key lt $^y.key });
    ('by key' => alike(%h.sort(*.key).List, @p.List), 'plain' => alike(%h.sort.List, @p.List), 'pairs' => %h.sort.grep(Pair) == %h, 'by value, then key' => alike(%h.sort({ .value, .key }).List, by-hand(@p, { $^x.value < $^y.value })),
     'by value' => same-str(%h.sort(*.value).map(*.value).join(' '), by-hand(@v, * < *).join(' ')), 'all there' => alike(%h.sort(*.value).Bag, (@k Z=> @v).Bag)) };

# ---- min, max and minmax against the same orders ----

# Two allomorphs of one number: the infix forms may keep either.
sub alike-number($got, $want) { $got ~~ Allomorph && $want ~~ Allomorph && $got.Numeric == $want.Numeric || alike($got, $want) }
my @drawn-full = @drawn.grep({ .[2] && .[0].none === NaN }).List;
law 'min and max in every form give the ends of the order written out, and leave the list alone', @drawn-full, -> ($l, $want, $at) { my @a = @$l; my $lo := $want[0]; my $hi := $want[*-1];
    ('.min' => alike($l.min, $lo), '.max' => alike($l.max, $hi), 'min()' => alike(min(@a), $lo), 'max()' => alike(max(@a), $hi), '[min]' => alike-number(([min] @$l), $lo), '[max]' => alike-number(([max] @$l), $hi),
     'min(|)' => alike(min(|@$l), $lo), 'max(|)' => alike(max(|@$l), $hi), 'the list' => alike(@a.List, $l.List)) };
law 'min and max of one value are that value', (|@pools.map({ |$_ }).grep({ $_ !=== NaN }), True, 'x', 1/3).List, -> $v { ('min' => alike($v.min, $v), 'max' => alike($v.max, $v), 'one in a list' => alike(($v,).min, $v) && alike(($v,).max, $v) && alike([$v,].min, $v) && alike(min(($v,)), $v)) };
my @shapes = (\(:k), -> $i, \v { $i }), (\(:v), -> $i, \v { v }), (\(:kv), -> $i, \v { |($i, v) }), (\(:p), -> $i, \v { $i => v });
law 'min and max with :k, :v, :kv and :p, sub and method, name every place of the extreme, or none', pairs-of((|@drawn.grep({ .[0].none === NaN }), |(((), (), ()) xx 4)).List, @shapes), -> $x, $y { my @a = |$x[0]; my @at := $x[2]; my &shape = $y[1]; my $c = $y[0]; my ($lo, $hi) = Inf, -Inf; for @at { $lo = $_ if $_ < $lo; $hi = $_ if $_ > $hi };
    my $min := (^@a).grep({ @at[$_] == $lo }).map({ shape($_, @a[$_]<>) }).List; my $max := (^@a).grep({ @at[$_] == $hi }).map({ shape($_, @a[$_]<>) }).List;
    ('.min' => alike(@a.min(|$c).List, $min), 'min()' => alike(min(@a, |$c).List, $min), '.max' => alike(@a.max(|$c).List, $max), 'max()' => alike(max(@a, |$c).List, $max), 'the list' => alike(@a.List, $x[0].List)) };
law 'one value that is not a list is at place 0 for min and max', pairs-of((42, 'a', 2.5, ''), @shapes), -> $v, $y { ('min' => alike($v.min(|$y[0]).List, ($y[1](0, $v)).List), 'max' => alike($v.max(|$y[0]).List, ($y[1](0, $v)).List)) };
# Roast's words, as drawn values are: the list, its values in order, and none of the places.
my $roast-words = (<one two three four five six>.List, <five four one six three two>.List, (0, 1));
law 'the extremes of the parts, empty ones too, put together are the extremes of the whole', (|(|((0, 2), (2, 4), (2, 6), (0, 6), (6, 6)).map({ ($roast-words, $_) })), |pairs-of(@drawn-full, pairs-of((0 .. 9).list, (0 .. 9).list, :n(20)))).List, -> $x, $cut { my @a := $x[0]; my ($i, $j) = $cut.map(* min @a.elems).minmax.bounds; my $lo := $x[1][0]; my $hi := $x[1][*-1]; 
    my @p = @a[^$i], @a[$i ..^ $j], @a[$j ..^ @a.elems];
    ('infix min' => alike-number(@p[0].min min @p[1].min min @p[2].min, $lo), '[min]' => alike-number(([min] @p.map(*.min)), $lo), '.min' => alike(@p.map(*.min).min, $lo), 'infix max' => alike-number(@p[0].max max @p[1].max max @p[2].max, $hi), '[max]' => alike-number(([max] @p.map(*.max)), $hi), '.max' => alike(@p.map(*.max).max, $hi)) };
law 'minmax is the range between the ends of the order written out: of the whole, of one value, of parts put together', (|(|((0, 2), (2, 4), (2, 6), (0, 6), (6, 6)).map({ ($roast-words, $_) })), |pairs-of(@drawn-full.grep({ .[0].none ~~ Complex && !(.[0].first({ .WHAT === Str }) && .[0].first(Numeric)) }).List, pairs-of((0 .. 9).list, (0 .. 9).list, :n(20)))).List, -> $x, $cut { my @a := $x[0]; my ($i, $j) = $cut.map(* min @a.elems).minmax.bounds; my $lo := $x[1][0]; my $hi := $x[1][*-1]; my $span = Range.new($lo, $hi);
    my @p = @a[^$i], @a[$i ..^ $j], @a[$j ..^ @a.elems];
    ('.minmax' => alike(@a.minmax, $span), 'minmax()' => alike(minmax(@a), $span), 'one value' => alike($lo.minmax, Range.new($lo, $lo)), 'infix minmax' => alike(((@p[0].minmax minmax @p[1].minmax) minmax @p[2].minmax), $span), '[minmax]' => alike(([minmax] @p[0].minmax, @p[1].minmax, @p[2].minmax), $span), '.minmax of the parts' => alike((@p[0].minmax.item, @p[1].minmax.item, @p[2].minmax.item).minmax, $span)) };
law '[min] and [max] of a long range and a number take the range as one thing', triples-of((-5, 0, 42).list, (43, 420000000000000, 2 ** 70, Inf).list, (-700, -6, 41.5, 43, 700, 1e20).list), -> $from, $to, $x { my $r = $from .. $to;
    ('[min]' => alike(([min] $from .. $to, $x), $x < $from ?? $x !! $r), '[max]' => alike(([max] $from .. $to, $x), $x > $from ?? $x !! $r)) };
sub ends(@e, &before) { my $lo = @e[0]; my $hi = @e[0]; for @e { $lo = $_ if before($_, $lo); $hi = $_ if before($hi, $_) }; Range.new($lo, $hi) }
law 'minmax with a comparator or a key goes from the first least to the first greatest, of a list and of a range', (|@full, |(-10 .. 9, -3 .. 8, 2 .. 5, 4 .. 4, -7 .. -2)).List, -> $l { my @e = |$l; my @a = @e; my $want = ends(@e, *.abs < *.abs); my $plain = ends(@e, * < *);
    ('method' => alike($l.minmax({ $^a.abs <=> $^b.abs }), $want), 'sub' => alike(minmax(:by({ $^a.abs <=> $^b.abs }), @a), $want), 'key' => alike($l.minmax(*.abs), $want), 'sub, key' => alike(minmax(@a, :by(*.abs)), $want), 'no change' => alike($l.minmax({ $^a <=> $^b }), $plain) && alike(minmax(:by({ $^a <=> $^b }), @a), $plain),
     'backwards' => alike($l.minmax({ $^b <=> $^a }), ends(@e, * > *))) };

done-laws;
