# Laws behind the mutable halves of roast/S02-types/sethash.t, baghash.t and mixhash.t:
# taking elements out, changing them through their views, and hash variables of these types.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(100));
my @full  = @lists.grep(*.elems).List;
my @keys  = (-6 .. 6).list;
my @hashy = SetHash, BagHash, MixHash;
my @counting = SetHash, BagHash;                # the two that have pick and grab
my @fixed = Set, Bag, Mix;

# A value as the named type, and what is in it as sorted pairs.
sub as($v, $T) { $v."{$T.^name}"() }
sub inside($s) { $s.pairs.sort({ .key.^name, .key, .value }).List }
# What is left when the items of one list are taken out of another, one for one.
sub less($l, $gone) { ($l.Bag (-) $gone.Bag) }
# The list a type holds: a SetHash has each element once.
sub held($l, $T) { $T === SetHash || $T === Set ?? $l.unique.List !! $l.List }

# grab: takes elements out.
law 'grab(n) gives min(n, total) elements and takes just those out', triples-of(@lists, (0 .. 10).list, @counting), -> $l, $n, $T {
    my $h = as($l, $T); my @g = $h.grab($n); my $all = held($l, $T);
    ('how many' => equal(@g.elems, min($n, $all.elems)), 'from it' => ?(@g.Bag (<=) $all.Bag), 'left' => alike($h.Bag, less($all, @g)),
     'total' => equal($h.total, $all.elems - @g.elems)) };
law 'grab without a number gives one element and takes it out', pairs-of(@full, @counting, :n(200)), -> $l, $T {
    my $h = as($l, $T); my $x = $h.grab; my $all = held($l, $T);
    ('from it' => ?($x (elem) $all), 'left' => alike($h.Bag, less($all, ($x,))), 'total' => equal($h.total, $all.elems - 1)) };
law 'grabbing one at a time ends, with every element seen', pairs-of(@full.map(*.map(* + 10).List), @counting, :n(60)), -> $l, $T {
    my $h = as($l, $T); my @seen; while $h.grab -> $x { @seen.push($x); last if @seen > 50 }; alike(@seen.sort.List, held($l, $T).sort.List) && !$h };
law 'grab and grabpairs of nothing, or of less than nothing, take nothing', triples-of(@lists, (0, -1, -2.5, -7).list, @counting), -> $l, $n, $T {
    my $h = as($l, $T); my $g = $h.grab($n).elems; my $p = $h.grabpairs($n).elems;
    ('grab' => equal($g, 0), 'grabpairs' => equal($p, 0), 'left' => alike(inside($h), inside(as($l, $T)))) };
law 'grab and pick from an empty one: Nil for one, an empty Seq for some', pairs-of((0, 1, 5, *, Inf, -1, * - 1).list, @counting), -> $n, $T {
    my $e = $T.new;
    ('one' => !$e.grab.defined && !$e.pick.defined, 'grab' => alike($e.grab($n), ().Seq), 'pick' => alike($e.pick($n), ().Seq),
     'still empty' => $e.elems == 0) };
law 'grab, pick and pickpairs take a fraction of a number as its whole part', triples-of(@lists, (0.5, 1.5, 2.5, 3.9, 2.2e0).list, @counting), -> $l, $n, $T {
    my $all = held($l, $T).elems;
    ('grab' => equal(as($l, $T).grab($n).elems, min($n.Int, $all)), 'pick' => equal(as($l, $T).pick($n).elems, min($n.Int, $all)),
     'pickpairs' => equal(as($l, $T).pickpairs($n).elems, min($n.Int, $l.unique.elems))) };
law 'a block as the number is asked with the total, or for pairs with the number of keys', pairs-of(@full, @counting), -> $l, $T {
    my $all = held($l, $T).elems; my $keys = $l.unique.elems; my $h = as($l, $T); my $g = as($l, $T); my @p = $g.grabpairs(* / 2);
    ('pick' => equal($h.pick(* / 2).elems, $all div 2), 'pickpairs' => equal($h.pickpairs(* / 2).elems, $keys div 2),
     'grabpairs' => equal(@p.elems, $keys div 2) && equal($g.elems, $keys - $keys div 2), 'grab' => equal($h.grab(* / 2).elems, $all div 2)) };
law 'grab(*) and grabpairs(*) give everything and leave nothing', pairs-of(@lists, @hashy), -> $l, $T { my $h = as($l, $T); my @e = $T === MixHash ?? held($l, $T) !! $h.grab(*); my $g = as($l, $T); my @p = $g.grabpairs(*);
    ('grab' => alike(@e.sort.List, held($l, $T).sort.List) && ($T === MixHash || $h.elems == 0 && $h.total == 0 && !$h),
     'grabpairs' => alike(@p.sort({ .key.^name, .key, .value }).List, inside(as($l, $T))) && $g.elems == 0 && $g.total == 0 && !$g) };
law 'grabpairs(n) gives min(n, elems) whole pairs and takes just those keys out', triples-of(@lists, (0 .. 8).list, @hashy), -> $l, $n, $T {
    my $h = as($l, $T); my $before = as($l, $T); my @g = $h.grabpairs($n);
    ('how many' => equal(@g.elems, min($n, $before.elems)), 'pairs' => so(@g.all ~~ Pair), 'each once' => equal(@g.map(*.key).unique.elems, @g.elems),
     'values' => so(@g.map({ .value eqv $before{.key} }).all), 'gone' => so($h{@g.map(*.key)}:!exists.all),
     'left' => equal($h.elems, $before.elems - @g.elems), 'whole' => alike(inside($before), (|@g, |$h.pairs).sort({ .key.^name, .key, .value }).List)) };
law 'grabpairs without a number gives one pair', pairs-of(@full, @hashy), -> $l, $T { my $h = as($l, $T); my $was = as($l, $T); my $p = $h.grabpairs;
    ('a pair' => $p ~~ Pair, 'value' => $p.value eqv $was{$p.key}, 'gone' => !($h{$p.key}:exists) && $h.elems == $was.elems - 1) };
law 'grab and grabpairs are refused by the types that cannot change', triples-of(@lists, (1, 2, 0, -1, *, * - 1, Inf, -Inf, NaN).list, @fixed), -> $l, $n, $T { my $s = as($l, $T);
    ('grabpairs' => throws-a({ $s.grabpairs }, X::Immutable), 'grabpairs n' => throws-a({ $s.grabpairs($n) }, X::Immutable),
     'grab' => $T === Mix ?? throws-a({ $s.grab }) !! throws-a({ $s.grab }, X::Immutable) && throws-a({ $s.grab($n) }, X::Immutable),
     'unchanged' => alike(inside($s), inside(as($l, $T)))) };
law 'a number that is NaN is refused', pairs-of(@full, (Set, SetHash, Bag, BagHash).list, :n(100)), -> $l, $T { my $s = as($l, $T);
    ('pick' => throws-a({ $s.pick(NaN) }), 'roll' => throws-a({ $s.roll(NaN) }), 'grab' => throws-a({ $s.grab(NaN) })) };
law 'a number that is NaN is refused by an empty set too', (Set, SetHash).list, -> $T { throws-a({ $T.new.pick(NaN) }) && throws-a({ $T.new.roll(NaN) }) };
law 'elements come out in no fixed order', (SetHash, BagHash, MixHash, Set, Bag, Mix).list, -> $T { my @k = 'a' .. 'z';
    my sub runs(&f) { my @r = (^4).map({ f().join }); @r.unique.elems > 1 && ?@r.grep(* ne @k.join) }
    ('grabpairs' => $T === @fixed.any || runs({ as(@k, $T).grabpairs(*).map(*.key) }), 'roll' => runs({ as(@k, $T).roll(26) }), 'pickpairs' => runs({ as(@k, $T).pickpairs(*).map(*.key) }),
     'grab' => $T !=== @counting.any || runs({ as(@k, $T).grab(*) }), 'pick' => $T === Mix || $T === MixHash || runs({ as(@k, $T).pick(*) })) };

# Very large counts.
my @huge = (10 ** 11, 2 ** 63 - 1, 2 ** 63, 10 ** 19, 2 ** 64 + 1, 10 ** 30).list;
law 'counts beyond a native integer are kept, added and taken from', pairs-of(@huge, (Bag, BagHash, Mix, MixHash).list, :n(60)), -> $n, $T {
    my $b = as((a => $n, b => 1), $T);
    ('kept' => same($b<a>, $n), 'total' => equal($b.total, $n + 1), '+' => equal(+$b, $n + 1), 'elems' => equal($b.elems, 2)) };
law 'a huge count can be set, stepped and grabbed from', @huge, -> $n { my $b = BagHash.new; $b<a> = $n; my $set = $b<a>; $b<a>++; my $up = $b<a>; $b<a>--; my @g = $b.grab(100); my %h is BagHash; %h<a> = $n;
    ('set' => same($set, $n), '++' => same($up, $n + 1), 'grab' => equal(@g.elems, 100) && so(@g.all eq 'a'), 'left' => equal($b.total, $n - 100), 'variable' => same(%h<a>, $n)) };
law 'a huge count is picked and rolled nearly always', pairs-of((10 ** 11, 10 ** 15).list, (Bag, BagHash).list, :n(8)), -> $n, $T { my $b = as((a => $n, b => 1), $T);
    my @p = $b.pick(100); my @r = $b.roll(1000);
    ('pick' => @p == 100 && @p.grep('b') < 2, 'roll' => @r == 1000 && @r.grep('b') < 2, 'one' => so($b.pick eq 'a' | 'b') && so($b.roll eq 'a' | 'b'), 'unchanged' => $b.total == $n + 1) };

# Looking does not take.
law 'roll, pick, pickpairs and the views leave it as it was', pairs-of(@lists, (Set, SetHash, Bag, BagHash).list), -> $l, $T { my $h = as($l, $T); my $was = inside($h);
    $h.roll; $h.roll(5).elems; $h.pick; $h.pick(3).elems; $h.pick(*).elems; $h.pickpairs if $h; $h.pickpairs(2).elems; $h.pickpairs(*).elems; $h.keys.elems; $h.kv.elems; $h.gist;
    alike(inside($h), $was) && equal($h.elems, $was.elems) };
law 'roll and pickpairs leave a Mix as it was', pairs-of(@lists, (Mix, MixHash).list), -> $l, $T { my $h = as($l, $T); my $was = inside($h);
    $h.roll; $h.roll(5).elems; $h.pickpairs(2).elems; alike(inside($h), $was) };

# Changing values through the views.
sub change($h, $how, &f) {
    given $how {
        when 'values' { f($_) for $h.values }
        when 'pairs'  { f(.value) for $h.pairs }
        when 'kv'     { for $h.kv -> \k, \v { f(v) } }
    }
    $h
}
my @how = <values pairs kv>;
law 'a value set through values, pairs or kv is set', triples-of(@lists, @how, pairs-of((BagHash, MixHash).list, (1, 2, 42, 10 ** 12).list, :n(20))), -> $l, $how, ($T, $n) {
    my $h = change(as($l, $T), $how, -> \v { v = $n }); alike(inside($h), $l.unique.map({ $_ => $n }).sort({ .key.^name, .key, .value }).List) };
law 'set to zero through values, pairs or kv, every element goes', triples-of(@lists, @how, @hashy), -> $l, $how, $T {
    my $h = change(as($l, $T), $how, -> \v { v = 0 }); ('elems' => equal($h.elems, 0), 'empty' => alike($h, $T.new), 'false' => !$h) };
law 'set to zero and back through the same view, every element stays', triples-of(@lists, @how, @hashy), -> $l, $how, $T {
    my $h = change(as($l, $T), $how, -> \v { v = 0; v = 1 }); alike(inside($h), inside(as($l.unique, $T))) };
law 'stepped down through values, pairs or kv, each count is one less, and at none the element goes', triples-of(@lists, @how, @hashy), -> $l, $how, $T {
    my $h = change(as($l, $T), $how, -> \v { v-- }); $T === SetHash ?? equal($h.elems, 0) !! alike($h.Bag, $l.Bag (-) $l.unique.Bag) };
law 'a negative value: a SetHash keeps the element, a BagHash drops it, a MixHash weighs it', triples-of(@lists, @how, (-1, -1.5, -20).list), -> $l, $how, $n {
    ('SetHash' => alike(change($l.SetHash, $how, -> \v { v = $n }), $l.SetHash),
     'BagHash' => alike(change($l.BagHash, $how, -> \v { v = $n }), BagHash.new),
     'MixHash' => alike(inside(change($l.MixHash, $how, -> \v { v = $n })), $l.unique.map({ $_ => $n }).sort({ .key.^name, .key, .value }).List)) };
law 'one value changed leaves the others', triples-of(@full, @how, (BagHash, MixHash).list), -> $l, $how, $T { my $h = as($l, $T); my $k = $l[0];
    if $how eq 'values' { my @k = $h.keys; my $i = @k.first($k, :k); my $n = 0; for $h.values { $_ = 99 if $n++ == $i } } elsif $how eq 'pairs' { for $h.pairs { .value = 99 if .key == $k } } else { for $h.kv -> \a, \v { v = 99 if a == $k } }
    ('set' => equal($h{$k}, 99), 'rest' => equal($h.total, $l.elems - $l.grep($k).elems + 99)) };
law 'text that is not a number is refused as a count, however it is put', triples-of(@full, (|@how, 'subscript').list, (BagHash, MixHash).list), -> $l, $how, $T { my $h = as($l, $T);
    ('refused' => throws-a({ $how eq 'subscript' ?? ($h{$l[0]} = 'foo') !! change($h, $how, -> \v { v = 'foo' }) }, X::Str::Numeric), 'unchanged' => alike($h, as($l, $T))) };
law 'a pair of one of these cannot be given another key', pairs-of(@full, (Set, SetHash, Bag, BagHash, Mix, MixHash).list), -> $l, $T { my $s = as($l, $T);
    throws-a({ $s.pairs[0].key = 99 }) && alike($s, as($l, $T)) };
law 'values, kv and pairs of the types that cannot change are read-only', triples-of(@full, @how, @fixed), -> $l, $how, $T { my $s = as($l, $T);
    ('=' => throws-a({ change($s, $how, -> \v { v = 22 }) }), '0' => throws-a({ change($s, $how, -> \v { v = 0 }) }), 'unchanged' => alike($s, as($l, $T))) };
law 'the lists of keys and of values cannot be assigned', pairs-of(@lists, (Set, SetHash, Bag, BagHash, Mix, MixHash).list), -> $l, $T { my $s = as($l, $T);
    ('keys' => throws-a({ $s.keys = <c d> }, X::Assignment::RO), 'values' => throws-a({ $s.values = 3, 4 }, X::Assignment::RO), 'unchanged' => alike($s, as($l, $T))) };
law 'a hyper step gives the old values and steps the original', pairs-of(@lists, @hashy), -> $l, $T { my $h = as($l, $T); my $old = $h>>--;
    ('old' => alike(inside($old), inside(as($l, $T))), 'new' => $T === SetHash ?? $h.elems == 0 !! alike($h.Bag, $l.Bag (-) $l.unique.Bag)) };
law 'a hyper method maps the values into a new one and leaves the original', pairs-of(@lists, (Bag, BagHash, Mix, MixHash).list), -> $l, $T { my $h = as($l, $T); my $new = $h>>.&{ 3 };
    ('new' => alike(inside($new), $l.unique.map({ $_ => 3 }).sort({ .key.^name, .key, .value }).List), 'type' => $new ~~ $T, 'original' => alike($h, as($l, $T))) };

# Elements by subscript.
law 'assigning nothing to a missing key does not make it', pairs-of(@lists, @hashy), -> $l, $T { my $h = as($l, $T); $h{99} = 0; alike($h, as($l, $T)) && !($h{99}:exists) };
law 'assigning a value gives the value as the type keeps it', pairs-of((1, 2, 7).list, @hashy), -> $n, $T { my $h = $T.new; my $got = ($h<x> = $n); my $want = $T === SetHash ?? True !! $n;
    same($got, $want) && same($h<x>, $want) };
law 'a negative count: none in a BagHash, kept in a MixHash, an element in a SetHash', pairs-of(@full, (-1, -2, -7).list), -> $l, $n { my ($s, $b, $m) = $l.SetHash, $l.BagHash, $l.MixHash; $_{$l[0]} = $n for $s, $b, $m;
    ('SetHash' => alike($s, $l.SetHash), 'BagHash' => !($b{$l[0]}:exists), 'MixHash' => equal($m{$l[0]}, $n)) };
law 'the steps on a missing key of a variable that holds nothing yet', @hashy, -> $T {
    my sub fresh(&f) { my $h = $T; my $r = f($h); ($r, $h<k>, $h.^name) }
    my ($yes, $no, $less) = $T === SetHash ?? (True, False, False) !! $T === BagHash ?? (1, 0, 0) !! (1, 0, -1);
    ('$++' => alike(fresh(-> $h is rw { $h<k>++ }), ($no, $yes, $T.^name)), '++$' => alike(fresh(-> $h is rw { ++$h<k> }), ($yes, $yes, $T.^name)),
     '$--' => alike(fresh(-> $h is rw { $h<k>-- }), ($no, $less, $T.^name)), '--$' => alike(fresh(-> $h is rw { --$h<k> }), ($less, $less, $T.^name)),
     '=' => alike(fresh(-> $h is rw { $h<k> = 2 }), ($T === SetHash ?? True !! 2, $T === SetHash ?? True !! 2, $T.^name))) };
law 'the same steps in a typed variable', (1,), -> $ { my SetHash $s; my BagHash $b; my MixHash $m; my SetHash $s2; my BagHash $b2; my MixHash $m2; my SetHash $s3; my BagHash $b3; my MixHash $m3;
    my @post = $s<k>++, $b<k>++, $m<k>++; my @dec = $s2<k>--, $b2<k>--, $m2<k>--; my @set = ($s3<k> = 2), ($b3<k> = 2), ($m3<k> = 2);
    ('++' => alike(@post.List, (False, 0, 0)) && alike(($s<k>, $b<k>, $m<k>), (True, 1, 1)),
     '--' => alike(@dec.List, (False, 0, 0)) && alike(($s2<k>, $b2<k>, $m2<k>), (False, 0, -1)),
     '=' => alike(@set.List, (True, 2, 2)) && alike(($s3<k>, $b3<k>, $m3<k>), (True, 2, 2))) };
law 'a variable of a type that cannot change does not come to life by assignment', @fixed, -> $T { throws-a({ my $s = $T; $s<as> = 2; $s }) };
law 'an element is the value the key had, not the variable it came in', pairs-of(@keys, @hashy), -> $k, $T { my $h = $T.new; my $i = $k; $h{$i} = 42; $i++;
    my $j = $k; my $g = as([$j], $T); $j++;
    alike($h.keys.List, ($k,)) && alike($g.keys.List, ($k,)) };

# Hash variables that are one of these.
law 'my %h is SetHash, BagHash, MixHash: made from a list, then used like one', pairs-of(@lists, @keys), -> $l, $k {
    my %s is SetHash = $l.List; my %b is BagHash = $l.List; my %m is MixHash = $l.List; my $has = ?$l.grep($k); my $n = $l.grep($k).elems;
    my @was = %s{$k}, %b{$k}, %m{$k}; my @type = %s.^name, %b.^name, %m.^name; my @elems = %s.elems, %b.elems, %m.elems;
    my @gone = (%s{$k}:delete), (%b{$k}:delete), (%m{$k}:delete);
    ('type' => alike(@type.List, <SetHash BagHash MixHash>), 'elems' => so(@elems.all == $l.unique.elems), 'read' => alike(@was.List, ($has, $n, $n)),
     'delete' => alike(@gone.List, ($has, $n, $n)), 'left' => so((%s, %b, %m).map(*.elems).all == $l.unique.elems - $has)) };
law 'my %h is SetHash, BagHash, MixHash: a new assignment replaces what was there', pairs-of(@lists, @lists), -> $l, $r {
    my %s is SetHash = $l.List; my %b is BagHash = $l.List; my %m is MixHash = $l.List; %s = $r.List; %b = $r.List; %m = $r.List;
    ('SetHash' => alike(inside(%s), inside($r.SetHash)), 'BagHash' => alike(inside(%b), inside($r.BagHash)), 'MixHash' => alike(inside(%m), inside($r.MixHash)),
     'type' => %s ~~ SetHash && %b ~~ BagHash && %m ~~ MixHash) };
my @weighed = (^60).map({ <a b c d>.map({ $_ => rnd(4) }).eager.List }).List;       # zeros among them
law 'my %h is SetHash, BagHash, MixHash: from pairs, a zero gives no key', @weighed, -> $l {
    my %s is SetHash = $l.List; my %b is BagHash = $l.List; my %m is MixHash = $l.List; my %want = $l.grep(*.value);
    ('keys' => so((%s, %b, %m).map({ .keys.sort.List eqv %want.keys.sort.List }).all), 'exists' => so($l.map({ (%b{.key}:exists) === ?.value && (%s{.key}:exists) === ?.value && (%m{.key}:exists) === ?.value }).all),
     'counts' => so($l.map({ %b{.key} eqv .value && %m{.key} eqv .value && %s{.key} === ?.value }).all), 'missing' => %b<zz> eqv 0 && %m<zz> eqv 0 && %s<zz> === False) };
law 'my %h is SetHash, BagHash, MixHash: ++, -- and 0 on one key', pairs-of(@weighed, <a b c d e>), -> $l, $k { my $n = $l.first(*.key eq $k).?value // 0;
    my sub all3(&f) { my %s is SetHash = $l.List; my %b is BagHash = $l.List; my %m is MixHash = $l.List; f(%s); f(%b); f(%m); ((%s, %b, %m).map({ $_{$k} }).List, (%s, %b, %m).map({ $_{$k}:exists }).List) }
    ('++' => alike(all3({ $^h{$k}++ }), ((True, $n + 1, $n + 1), (True, True, True))), '--' => alike(all3({ $^h{$k}-- }), ((False, max(0, $n - 1), $n - 1), (False, $n > 1, $n != 1))),
     '= 0' => alike(all3({ $^h{$k} = 0 }), ((False, 0, 0), (False, False, False)))) };
law 'a MixHash variable steps through 0 and below', (1,), -> $ { my %h is MixHash = a => 1; %h<a>--; my $at0 = (%h<a>:exists); my $r = %h<a>--;
    !$at0 && alike($r, 0) && %h<a> == -1 && (%h<a>:exists) };
law 'a variable that is any of the six, from one value', @keys, -> $k { my %s is SetHash = $k; my %b is BagHash = $k; my %m is MixHash = $k; my %S is Set = $k; my %B is Bag = $k; my %M is Mix = $k;
    so((%s, %b, %m, %S, %B, %M).map({ .elems == 1 && .keys.head === $k }).all) };
law 'a hash bound to one of these is that one', pairs-of(@full, @hashy), -> $l, $T { my $h = as($l, $T); my %v := $h; my $k = $l[0]; my $read = %v{$k} eqv $h{$k}; %v{99} = True; %v{$k} = 0;
    ('type' => %v ~~ $T, 'read' => $read, 'missing' => !%v{77} && %v{77} eqv $T.new{77}, 'written' => ?$h{99} && !($h{$k}:exists), 'same' => %v =:= $h || %v eqv $h) };
law 'my %h is Set, Bag, Mix: made once, and never changed', pairs-of(@full, @keys), -> $l, $k {
    my %s is Set = $l.List; my %b is Bag = $l.List; my %m is Mix = $l.List; my $n = $l.grep($k).elems;
    ('type' => alike((%s, %b, %m).map(*.^name).List, <Set Bag Mix>), 'read' => alike((%s{$k}, %b{$k}, %m{$k}), (?$n, $n, $n)), 'elems' => so((%s, %b, %m).map(*.elems).all == $l.unique.elems),
     'keys' => so((%s, %b, %m).map({ .keys.sort.List eqv $l.unique.sort.List }).all),
     'again' => throws-a({ %s = 1, 2 }) && throws-a({ %b = 1, 2 }) && throws-a({ %m = 1, 2 }),
     'delete' => throws-a({ %s{$l[0]}:delete }) && throws-a({ %b{$l[0]}:delete }) && throws-a({ %m{$l[0]}:delete }),
     'element' => throws-a({ %s{$l[0]} = False }) && throws-a({ %b{$l[0]} = 0 }) && throws-a({ %m{$l[0]} = 0 }),
     'unchanged' => alike(inside(%b), inside($l.Bag))) };
law 'a hash bound to a Set, Bag or Mix is that one, and refuses change', pairs-of(@full, @fixed), -> $l, $T { my %v := as($l, $T); my $k = $l[0];
    ('type' => %v ~~ $T, 'read' => %v{$k} eqv as($l, $T){$k}, 'missing' => !%v{77}, 'element' => throws-a({ %v{$k} = 1 }, X::Assignment::RO), 'new' => throws-a({ %v{77} = 1 }, X::Assignment::RO),
     'whole' => throws-a({ %v = as(<a b>, $T) }, X::Assignment::RO), 'delete' => throws-a({ %v{$k}:delete }), '++' => throws-a({ %v{$k}++ }), 'unchanged' => alike(%v, as($l, $T))) };
law 'the empty Set, Bag and Mix do not take on what a variable was given', @lists, -> $l { my %s is Set = $l.List; my %b is Bag = $l.List; my %m is Mix = $l.List;
    so((set(), bag(), mix()).map({ .elems == 0 && .keys.List eqv () }).all) };

# With a type for the elements.
law 'SetHash[Int], BagHash[Int], MixHash[Int] take Ints only', pairs-of(@lists, @hashy), -> $l, $T { my $P = $T.^parameterize(Int); my $h = $P.new(|$l); my $was = inside($h);
    ('holds' => alike($h.keys.sort.List, $l.unique.sort.List), 'keyof' => $P.keyof =:= Int && $h.keyof =:= Int, 'is one' => $h ~~ $T, 'of' => $P.of === $T.of,
     'refuses' => throws-a({ $h<x> = 1 }, X::TypeCheck::Binding), 'from the start' => throws-a({ $P.new(<a b c>) }, X::TypeCheck::Binding), 'unchanged' => alike(inside($h), $was)) };
law 'my %h is SetHash[Int] and the others take Ints only', (1,), -> $ { my %s is SetHash[Int] = 1, 2, 3; my %b is BagHash[Int] = 1, 2, 3; my %m is MixHash[Int] = 1, 2, 3;
    ('keys' => so((%s, %b, %m).map({ .keys.sort.List eqv (1, 2, 3) }).all), 'keyof' => so((%s, %b, %m).map({ .keyof =:= Int }).all),
     'refuse' => throws-a({ %s<foo> = True }) && throws-a({ %b<foo> = 42 }) && throws-a({ %m<foo> = 42e0 }),
     'from the start' => throws-a({ my %x is SetHash[Int] = <a b> }) && throws-a({ my %x is BagHash[Int] = <a b> }) && throws-a({ my %x is MixHash[Int] = <a b> })) };
law 'a class that is a SetHash can change itself', @keys, -> $k { my class Mine is SetHash { method foo($x) { self{$x} = True; self } }; my $m = Mine.new.foo($k); $m{$k} === True && $m ~~ SetHash && $m.elems == 1 };
law 'a SetHash that holds itself can still be written out', <Str gist raku>.list, -> $m { my %s is SetHash; %s ,= 1; %s."$m"() ~~ Str };

done-laws;
