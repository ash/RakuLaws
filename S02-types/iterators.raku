# Laws behind roast/S02-types/range-iterator.t, set-iterator.t, bag-iterator.t and mix-iterator.t: every way an
# iterator can be read gives the same values, for a Range, Set, Bag or Mix and each of its views.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Pulls one at a time until the end.
sub pulled(&make) { my $i = make(); my @a; until (my \v := $i.pull-one) =:= IterationEnd { @a.push(v) }; @a.List }
# Every other method of an iterator, against the values that pull-one gives. The size is how many to ask for at a time.
sub every-way(&make, @want, Int $size) {
    my $n = @want.elems;
    my $i = make(); my @exactly;  Nil until $i.push-exactly(@exactly, $size) =:= IterationEnd;
    $i = make();    my @at-least; Nil until $i.push-at-least(@at-least, $size) =:= IterationEnd;
    $i = make();    my @all;      my $all-end := $i.push-all(@all);
    $i = make();    my @lazy;     my $lazy-end := $i.push-until-lazy(@lazy);
    $i = make();    my $sunk := $i.sink-all;
    $i = make();    my $skipped = 0; $skipped++ while $i.skip-one;
    my $after = True; my $direct = True;
    if $n { $i = make(); my $could = $i.skip-at-least($n - 1); my $last := $i.pull-one; $after = ?$could && $last eqv @want[$n - 1] && $i.pull-one =:= IterationEnd;
            $i = make(); my $one := $i.skip-at-least-pull-one($n - 1); $direct = $one eqv @want[$n - 1] && $i.pull-one =:= IterationEnd }
    $i = make();    my $counted = !$i.can('count-only') || $i.count-only == $n; my $true = !$i.can('bool-only') || ?$i.bool-only === ?$n; my @still; $i.push-all(@still);
    ('push-exactly' => alike(@exactly.List, @want.List), 'push-at-least' => alike(@at-least.List, @want.List), 'push-all' => alike(@all.List, @want.List) && $all-end =:= IterationEnd, 'push-until-lazy' => alike(@lazy.List, @want.List) && $lazy-end =:= IterationEnd,
     'sink-all' => $sunk =:= IterationEnd, 'skip-one' => equal($skipped, $n), 'skip-at-least' => $after, 'skip-at-least-pull-one' => $direct, 'count-only' => $counted, 'bool-only' => $true, 'counting pulls nothing' => alike(@still.List, @want.List))
}
# What each view should give, from the pairs in their order.
my @views = <self kv keys values pairs antipairs>;
sub view($x, $name) { $name eq 'self' ?? $x !! $x."$name"() }
my %from = kv => { .map({ |(.key, .value) }).List }, keys => { .map({ .key }).List }, values => { .map({ .value }).List }, pairs => { .map({ .key => .value }).List }, self => { .map({ .key => .value }).List },
    antipairs => { .map({ .value => .key }).List }, invert => { .map({ .value => .key }).List };
sub from-pairs(@pairs, $name) { %from{$name}(@pairs) }

my @flags = ((False, False), (True, False), (False, True), (True, True)).List;
my @froms = ((1, 26), ('a', 'z'), (1.1, 5.5), (3, 3), (2, 5), ('c', 'd'), (-2.5, 0.75), (5, 2), (0, 40)).List;
sub counted($a, $b, $xa, $xb) { my @all = $a ~~ Str ?? ($a.ord .. $b.ord).map(*.chr) !! (0 .. 100).map($a + *).grep(* <= $b); @all.shift if $xa && @all; $xb ?? @all.grep({ $_ ne $b }).List !! @all.List }
my @ranges = (@froms X @flags X @views).map({ (|.[0], |.[1], .[2], 1 + rnd(5)) }).List;
law 'a range and its views, read in every way an iterator has', @ranges, -> $a, $b, $xa, $xb, $name, $size { my $r = Range.new($a, $b, :excludes-min($xa), :excludes-max($xb)); my @m = counted($a, $b, $xa, $xb); my @want = $name eq 'self' ?? @m !! from-pairs(@m.kv.map(-> $k, $v { $k => $v }).List, $name);
    my &make = { view($r, $name).iterator }; ('pull-one' => alike(pulled(&make), @want.List), |every-way(&make, @want, $size)) };

my @lists = (|int-lists(:n(14)), <a b b c c c d d d d>.List, ('a' .. 'z').List, ()).List;
my @weights = (a => 1.1, b => 2.2, c => 3.3, d => 4.4).List;
my @both  = (|@lists.map(-> $l { |(Set, SetHash, Bag, BagHash, Mix, MixHash).map({ ($l, $_) }) }), (@weights, Mix), (@weights, MixHash)).List;
sub as($l, $T) { $l.list."{$T.^name}"() }
law 'the iterator of a Set, Bag or Mix gives a pair for each element with its weight', @both, -> $l, $T { my @p = pulled({ as($l, $T).iterator }); my $set = $T === Set || $T === SetHash; my %w{Any}; if $l.elems && $l[0] ~~ Pair { %w{.key} += .value for $l.list } else { %w{$_}++ for $l.list };
    ('each once' => equal(@p.elems, %w.elems), 'pairs' => !@p || so(@p.all ~~ Pair), 'weights' => so(@p.map({ .value === ($set ?? True !! %w{.key}) }).all)) };
law 'a Set, Bag or Mix and its views, read in every way an iterator has', (@both X (|@views, 'invert')).map({ (|.[0], .[1], 1 + rnd(5)) }).grep({ .[2] ne 'invert' || .[1] !=== Set && .[1] !=== SetHash }).List, -> $l, $T, $name, $size { my $s = as($l, $T); my @pairs = pulled({ $s.iterator }); my @want = from-pairs(@pairs, $name);
    my &make = { view($s, $name).iterator }; ('pull-one' => alike(pulled(&make), @want.List), |every-way(&make, @want, $size)) };

done-laws;
