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

done-laws;
