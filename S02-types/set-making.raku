# Laws behind roast/S02-types/set.t, sethash.t, bag.t, baghash.t, mix.t, mixhash.t and baggy.t:
# how a Set, Bag or Mix (or the Hash kind of each) is made, what is refused, and turning one into another.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(100));
my @full  = @lists.grep(*.elems).List;
my @six   = Set, SetHash, Bag, BagHash, Mix, MixHash;
my @weighing = Bag, BagHash, Mix, MixHash;
my @making = (set => &set, bag => &bag, mix => &mix).List;
# Pairs of a name and a weight, zeros and repeated names among them.
my @weighed = (|((), (a => 0,), (a => 1, a => 2), (a => 0, b => 3)), |(^80).map({ (^rnd(7)).map({; one-of(<a b c d e>) => rnd(5) }).eager.List })).List;

sub as($v, $T) { $v."{$T.^name}"() }
# set for a Set, bag for a Bag, mix for a Mix, and .new for the others.
sub sub-for($T) { $T === Set ?? &set !! $T === Bag ?? &bag !! $T === Mix ?? &mix !! -> |c { $T.new(|c) } }
sub inside($s) { $s.pairs.sort({ .key.^name, .key.Str, .value }).List }
# The weight each name ends up with, in the way the type keeps it.
sub expected($l, $T) {
    my %sum; %sum{.key} += .value for $l.list;
    %sum.pairs.grep(*.value).map({ .key => ($T === Set || $T === SetHash ?? True !! .value) }).sort({ .key.^name, .key, .value }).List
}

# One argument that is a list gives its elements; more than one are the elements themselves.
law 'one list gives its elements; set, bag, mix and .new agree', pairs-of(@lists, @six), -> $l, $T { my $want = as($l, $T); my @a = $l.list; my $make = sub-for($T);
    ('new list' => alike($T.new($l.List), $want), 'new array' => alike($T.new(@a), $want), 'new slip' => alike($T.new(|$l), $want), 'new Seq' => alike($T.new($l.map(*.self)), $want),
     'sub list' => alike($make($l.List), $want), 'sub slip' => alike($make(|$l), $want), 'type' => $T.new(@a).WHAT === $T) };
law 'two arrays are two elements, with nothing flattened', triples-of(@full, @full, @six), -> $a, $b, $T { my $s = $T.new([|$a, 98], [|$b, 99]);
    ('elems' => equal($s.elems, 2), 'arrays' => so($s.keys.all ~~ Array), 'values' => alike($s.keys.map(*.List).sort(*[* - 1]).List, ((|$a, 98), (|$b, 99)))) };
law 'set, bag and mix flatten the lists they are given', pairs-of(@lists, @lists), -> $a, $b { my @all = |$a, |$b;
    ('set' => alike(set($a.List, $b.List), @all.Set), 'bag' => alike(bag($a.List, $b.List), @all.Bag), 'mix' => alike(mix($a.List, $b.List), @all.Mix)) };
law 'an item in a container is one element', pairs-of(@full, @six), -> $l, $T { my $array = $l.Array; my %h = a => 1, b => 2;
    ('array' => equal($T.new($array).elems, 1), 'hash' => equal($T.new($%h).elems, 1), 'sub array' => equal(set($array).elems, 1) && equal(bag($array).elems, 1) && equal(mix($array).elems, 1),
     'sub hash' => equal(set($%h).elems, 1) && equal(bag($%h).elems, 1) && equal(mix($%h).elems, 1)) };
law 'another Set, Bag or Mix of any kind is one element', triples-of(@full, @six, @six), -> $l, $In, $T { my $in = as($l, $In); my $s = $T.new($in);
    ('elems' => equal($s.elems, 1), 'the thing itself' => alike($s.keys[0], $in), 'set' => equal(set($in).elems, 1) && set($in).keys[0] eqv $in, 'bag' => equal(bag($in).elems, 1), 'mix' => equal(mix($in).elems, 1)) };
law 'a Set, Bag or Mix and a list are two elements', triples-of(@full, (Set, Bag, Mix).list, @six), -> $l, $In, $T { my $in = as($l, $In); my $s = $T.new($in, <c d>);
    ('elems' => equal($s.elems, 2), 'the thing itself' => alike($s.keys.first($In), $in), 'the list' => alike($s.keys.first(List), <c d>)) };
law 'pairs given to .new, set, bag or mix are elements, zero or not', pairs-of(@weighed, @six), -> $l, $T { my $n = $l.unique(:with(&[eqv])).elems; my $s = $T.new($l.list);
    ('elems' => equal($s.elems, $n), 'all pairs' => so($s.keys.all ~~ Pair) || !$n, 'count' => equal(+$T.new([$l.list]), $T === Set || $T === SetHash ?? $n !! $l.elems),
     'sub' => so(@making.map({ .value.($l.list).elems == $n }).all)) };
law 'a hash given to .new, set, bag or mix gives its pairs as elements', pairs-of(@weighed, @six), -> $l, $T { my %h = $l.list; my $s = $T.new(%h);
    ('elems' => equal($s.elems, %h.elems), 'pairs' => so($s.keys.all ~~ Pair) || !%h, 'the same' => so(%h.pairs.map(-> $p { ?$s.keys.grep({ $_ eqv $p }) }).all) || !%h, 'sub' => so(@making.map({ .value.(%h).elems == %h.elems }).all)) };
law 'a pair given by name is not an element', @six, -> $T { $T.new(a => 'b').elems == 0 && $T.new((a => 'b')).keys[0] eqv (a => 'b') && $T.new('a' => 'b').keys[0] eqv (a => 'b') };

# By a coercion, a pair is a key and its weight.
law 'pairs made into one: the values are weights that add up, and a key of none is not there', pairs-of(@weighed, @six), -> $l, $T { my $want = expected($l, $T);
    ('list' => alike(inside(as($l, $T)), $want), 'array' => alike(inside(as([|$l], $T)), $want), 'new-from-pairs' => alike(inside($T.new-from-pairs(|$l.list)), $want), 'type' => as($l, $T).WHAT === $T) };
law 'a hash made into one: its values are the weights', pairs-of(@weighed, @six), -> $l, $T { my %h = $l.list; alike(inside(as(%h, $T)), expected(%h.pairs, $T)) && as(%h, $T).WHAT === $T };
law 'one pair made into one',             triples-of(<a b>, (0, 1, 2, 100000).list, @six), -> $k, $n, $T { alike(inside(as($k => $n, $T)), expected(($k => $n,), $T)) };
law 'pairs and plain items together: an item weighs one', pairs-of(@weighed, @six), -> $l, $T { my @both = |$l, 'a', 'z', 'a'; alike(inside(as(@both, $T)), expected((|$l, a => 2, z => 1), $T)) };
law 'a list that holds an array and a hash gives the elements of both', triples-of(@full, @weighed, @six), -> $a, $l, $T { my %h = $l.list; my @a = $a.list;
    alike(inside(as((@a, %h), $T)), (|inside(as(@a, $T)), |inside(as(%h, $T))).sort({ .key.^name, .key.Str, .value }).List) };
law 'one value that is not a list made into one', pairs-of((42, -1, 'blue', '', 1.5, 2e0, True, False, 1+2i).list, @six), -> $v, $T { my $s = as($v, $T);
    ('type' => $s.WHAT === $T, 'elems' => equal($s.elems, 1), 'key' => same($s.keys[0], $v)) };
law 'truth decides for a Set, whatever kind of value it is', pairs-of((1, 0, 'x', '', True, False, 2.5, 0.0, 0e0, -3, Inf, (1,), ()).list, (Set, SetHash).list), -> $v, $T {
    ('pair' => equal(as((a => $v), $T).elems, $v.so.Int), 'hash' => equal(as({ a => $v }, $T).elems, $v.so.Int)) };
law 'a hash with keys that are not strings keeps them', pairs-of(@full, @six), -> $l, $T { my %h{Any}; %h{$_}++ for $l.list; my %t{Any} = $l.unique.map({ $_ => $_ });
    ('counts' => alike(as(%h, $T), as($l, $T)), 'by truth' => $T !=== Set && $T !=== SetHash || alike(as(%t, $T).keys.sort.List, $l.unique.grep(*.so).sort.List)) };

# What the keys are.
my @things = (1, '1', True, 1.0, 1e0, <1>, 2, 'a', False, 0, '', 1+0i).list;
law 'elements are told apart by type as well as value, and keep both', pairs-of(lists-of(@things, :n(120)), @six), -> $l, $T { my $s = as($l, $T);
    ('elems' => equal($s.elems, $l.unique.elems), 'kept' => so($l.map(-> $x { ?$s.keys.grep({ $_ === $x }) && ?$s{$x} }).all) || !$l) };
law 'numbers that are close but not the same are two elements', pairs-of(tame-nums(:n(60)).grep({ 1e-10 < .abs < 1e10 }).List, @six), -> $x, $T { my $y = $x * (1e0 + 4e-15); $x == $y || equal($T.new($x, $y).elems, 2) };
law '.1 + .2 is not .3 as a Num, and both fit', @six, -> $T { equal($T.new(.3e0, .1e0 + .2e0, 1e0, 1e0 + 4e-15).elems, 4) };

# What is refused.
law 'a list without an end is refused', pairs-of(@six, (1, 0, -3).list, :n(30)), -> $T, $from { my \lazy := ($from .. Inf);
    ('coerced' => throws-a({ as(lazy, $T) }, X::Cannot::Lazy), 'new' => throws-a({ $T.new(lazy) }, X::Cannot::Lazy), 'new-from-pairs' => throws-a({ $T.new-from-pairs(lazy) }, X::Cannot::Lazy)) };
law 'set, bag and mix refuse a list without an end', @making, -> $p { throws-a({ $p.value.(1 .. *) }, X::Cannot::Lazy) && throws-a({ $p.value.(1 ... *) }, X::Cannot::Lazy) };
law 'a lazy list that is refused names the type', @six, -> $T { my $e = exception-of({ as(^Inf, $T) }); $e ~~ X::Cannot::Lazy && $e.what eq $T.^name };
law 'text as a weight is refused',        pairs-of(<a foo x1 1x>, @weighing), -> $w, $T { throws-a({ as('k' => $w, $T) }, X::Str::Numeric) && throws-a({ $T.new-from-pairs('k' => $w) }, X::Str::Numeric) };
law 'Inf, NaN and a complex number as a weight are refused', pairs-of((Inf, -Inf, NaN, 3i, 1+2i).list, @weighing), -> $w, $T {
    ('coerced' => throws-a({ as('k' => $w, $T) }), 'new-from-pairs' => throws-a({ $T.new-from-pairs('k' => $w) }), 'in a hash' => throws-a({ as({ k => $w }, $T) })) };
law 'a Bag takes the whole part of a count, and nothing below one', pairs-of((0.4, 0.99, 1.5, 2.7, 3.2e0, -1, -2.5).list, (Bag, BagHash).list), -> $w, $T { my $b = as('k' => $w, $T);
    ('count' => equal($b<k>, max(0, $w.Int)), 'there' => ($b<k>:exists) === ($w.Int > 0)) };

# From one type to another.
law 'from any of the six to any other: the same keys', triples-of(@lists, @six, @six), -> $l, $From, $To { my $s = as($l, $From); my $t = as($s, $To);
    ('type' => $t.WHAT === $To, 'keys' => alike($t.keys.sort.List, $l.unique.sort.List), 'values' => alike($t, as($From === Set || $From === SetHash ?? $l.unique.List !! $l, $To)), 'original' => alike($s, as($l, $From))) };
law 'a Set made a Bag or a Mix: every element once', triples-of(@lists, (Set, SetHash).list, @weighing), -> $l, $From, $To { my $t = as(as($l, $From), $To); so($t.values.all === 1) || !$t };
law 'made the type it is already, it is equal; and a Hash kind is a new one or itself', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); alike(as($s, $T), $s) };
law 'a Mix made a Bag: the whole part of each weight, and none below one, without a word', pairs-of((^80).map({ <a b c d>.map({ $_ => (rnd(80) - 30) / 10 }).eager.List }).eager.List, (Mix, MixHash).list), -> $l, $From {
    my $want = $l.grep(*.value >= 1).map({ .key => .value.Int }).sort.List; my $said = 0; my ($b, $h);
    { CONTROL { when CX::Warn { $said++; .resume } }; my $m = as($l, $From); $b = $m.Bag; $h = $m.BagHash }
    ('Bag' => alike(inside($b), $want), 'BagHash' => alike(inside($h), $want), 'quiet' => $said == 0) };
law 'the empty list made one is the empty one', @lists.head(1), -> $ { ().Set =:= set() && ().Bag =:= bag() && ().Mix =:= mix() };
law 'the empty list made any of these can be asked for a key', (Set, SetHash, Bag, BagHash, Mix, MixHash, Map, Hash).list, -> $T { my %x := as((), $T); !%x<a> && !(%x<a>:exists) && %x.elems == 0 };
law 'the List and Array types, made one, are an element', (List, Array).list, -> $L { alike($L.Set, Set.new($L)) && alike($L.SetHash, SetHash.new($L)) && $L.Set.elems == 1 };
law 'from a Seq, a Range, words',         pairs-of((0 .. 12).list, @six), -> $n, $T { my $want = as((^$n).list, $T); ('Range' => alike(as(^$n, $T), $want), 'Seq' => alike(as((^$n).map(* + 0), $T), $want), 'words' => alike(as((^$n).join(' ').words, $T), as((^$n).map(~*).List, $T))) };

# To a hash.
law '.hash and .Hash: the keys as they were, with their values', pairs-of(lists-of((1, 2, 3, 'a', 'b', 4.5, True).list, :n(100)), @six), -> $l, $T { my $s = as($l, $T); my $h = $s.hash; my $H = $s.Hash;
    ('hash' => $h ~~ Hash && alike(inside($h), inside($s)), 'Hash' => $H ~~ Hash && alike(inside($H), inside($s)), 'keys' => so($h.keys.map({ $s{$_}:exists }).all) || !$l) };
law 'a list as an element is still a list in .hash', @six, -> $T { $T.new($(<a b>)).hash.keys[0] eqv <a b> && as(($(<a b>),), $T).hash.keys[0] eqv <a b> };
law 'changing the hash does not change what it came from', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); my $h = $s.Hash; $h{99} = 1; alike($s, as($l, $T)) };
law 'the Capture is the Capture of the hash', pairs-of(@weighed, @six), -> $l, $T { my $s = as($l, $T); my %h = $s.pairs; alike($s.Capture, %h.Capture) };
law 'a typed hash does not take the hash of a Set', ('foo', 'bar').list, -> $k { throws-a({ my Int %h := ($k,).Set.Hash }) };
law 'a hash assigned from a Bag or Mix has its counts', pairs-of(@weighed, (Bag, BagHash, Mix, MixHash).list), -> $l, $T { my $s = as($l, $T); my %h = $s; alike(inside(%h), inside($s)) && %h.WHAT === Hash };

# What the types themselves answer.
law 'of is what the values are, keyof what the keys may be', @six, -> $T { my $of = $T === Set || $T === SetHash ?? Bool !! $T === Bag || $T === BagHash ?? UInt !! Real; my $P = $T.^parameterize(Str);
    ('of' => $T.of === $of && $T.new.of === $of, 'keyof' => $T.keyof =:= Mu && $T.new.keyof =:= Mu, 'with a type' => $P.keyof =:= Str && $P.of === $of) };
law 'with a type, the elements are checked as it is made', pairs-of(@full, @six), -> $l, $T { my $I = $T.^parameterize(Int); my $S = $T.^parameterize(Str);
    ('right' => alike($I.new(|$l).keys.sort.List, $l.unique.sort.List) && alike($S.new($l.map(~*)).keys.sort.List, $l.map(~*).unique.sort.List),
     'wrong' => throws-a({ $S.new(|$l) }, X::TypeCheck::Binding) && throws-a({ $I.new($l.map(~*)) }, X::TypeCheck::Binding)) };
law 'my %h is Set[Int], Bag[Int], Mix[Int]: Ints only', (1,), -> $ { my %s is Set[Int] = 1, 2, 3; my %b is Bag[Int] = 1, 2, 3; my %m is Mix[Int] = 1, 2, 3;
    ('keys' => so((%s, %b, %m).map({ .keys.sort.List eqv (1, 2, 3) }).all), 'keyof' => so((%s, %b, %m).map({ .keyof =:= Int }).all),
     'refuse' => throws-a({ my %x is Set[Int] = <a b> }) && throws-a({ my %x is Bag[Int] = <a b> }) && throws-a({ my %x is Mix[Int] = <a b> })) };
law 'the type itself is false, has an empty hash, and counts as one', (Bag, BagHash, Mix, MixHash, Set, SetHash).list, -> $T {
    ('Bool' => $T.Bool === False, 'so' => $T.so === False, 'not' => $T.not === True, 'hash' => alike($T.hash, {}), 'elems' => $T.elems == 1) };
law 'a class that is a Set makes sets, and is no easier to change', pairs-of(@full, (1,)), -> $l, $ { my class Mine is Set { method foo($x) { self{$x} = True; self } }; my $m = Mine.new(|$l);
    ('elems' => equal($m.elems, $l.unique.elems), 'element' => throws-a({ Mine.new.foo('a') }, X::Assignment::RO), 'two arrays' => Mine.new([1, 2], 3).elems == 2) };
law 'a class that does Baggy works like one', @lists, -> $l { my class Mine does Baggy { }; my $b = Mine.new(|$l);
    ('WHICH' => $b.WHICH ne $l.Bag.WHICH, 'SetHash' => alike($b.SetHash, $l.SetHash), 'invert' => alike($b.invert.sort({ .key, .value }).List, $l.Bag.antipairs.sort({ .key, .value }).List)) };
law 'every set operator takes a type as an operand', @six, -> $T { my @ops = &infix:['(elem)'], &infix:['(cont)'], &infix:['(|)'], &infix:['(&)'], &infix:['(-)'], &infix:['(^)'], &infix:['(.)'], &infix:['(+)'], &infix:['(==)'], &infix:['(<=)'], &infix:['(<)'], &infix:['(>=)'], &infix:['(>)'];
    my @bad = @ops.grep(-> &op { !(try { op(1, $T); 1 }) }); !@bad || Mismatch.new(got => @bad.map(*.name).List, want => ()) };
law 'STORE with keys and values is STORE with their pairs', pairs-of(@full, @full), -> $k, $v { my @k = $k.unique; my @v = (^@k).map({ ($v[$_ % $v] // 1).abs });
    ('BagHash' => alike(BagHash.new.STORE(@k, @v), BagHash.new.STORE(@k Z=> @v)), 'MixHash' => alike(MixHash.new.STORE(@k, @v), MixHash.new.STORE(@k Z=> @v)), 'SetHash' => alike(SetHash.new.STORE(@k, @v), SetHash.new.STORE(@k Z=> @v))) };
law 'a union assigned',                   pairs-of(@lists, (-6 .. 6).list), -> $l, $x { my $s = $l.Set; $s (|)= $x; my $e = set(); $e (|)= 5; alike($s, $l.Set (|) set($x)) && alike($e, set(5)) };
law 'Set, Bag and Mix know their mutable kind', (1,), -> $ { Set.Setty === Set && SetHash.Setty === SetHash && Bag.Baggy === Bag && BagHash.Baggy === BagHash && Mix.Mixy === Mix && MixHash.Mixy === MixHash };

# Whether an element that weighs less than nothing is in the Set is not written down anywhere.
table 'weights-below-zero-made-a-set', (-1, -2.5, 3, 0.5).list, -> $w { my $m = (a => $w, b => 1).Mix; ($m.Set, $m.SetHash, $m.MixHash.Set).map(*.keys.sort.join(' ')).join('; ') };

done-laws;
