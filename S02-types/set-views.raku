# Laws behind roast/S02-types/set.t, sethash.t, bag.t, baghash.t, mix.t and mixhash.t:
# reading them in every way there is, writing them out, matching them, and picking by weight.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(100));
my @full  = @lists.grep(*.elems).List;
my @keys  = (-6 .. 6).list;
my @six   = Set, SetHash, Bag, BagHash, Mix, MixHash;
my @sets  = Set, SetHash;
my @bags  = Bag, BagHash, Mix, MixHash;
my @mixes = Mix, MixHash;
my @words = lists-of(<foo bar baz qux a b>, :n(80));
# Weights that are whole, broken, and below zero; each name once.
my @weights = (^80).map({ <a b c d e>.grep({ rnd(2) }).map({ $_ => one-of((1, 2, 3, 1.5, 0.25, 4.4, -1, -2.5, -20)) }).eager.List }).List;

sub as($v, $T) { $v."{$T.^name}"() }
sub is-set($T) { $T === Set || $T === SetHash }
# How often x is in the list, as the type says it.
sub value-of($l, $x, $T) { my $n = $l.grep({ $_ === $x }).elems; is-set($T) ?? ?$n !! $n }
sub wanted($l, $T) { $l.unique.map({ $_ => value-of($l, $_, $T) }).sort.List }

# Reading one element, or several.
law 's{x} is True or False in a Set, a number in a Bag or Mix, there or not', triples-of(@lists, @keys, @six), -> $l, $x, $T { my $s = as($l, $T);
    ('value' => same($s{$x}, value-of($l, $x, $T)), ':exists' => ($s{$x}:exists) === ?$l.grep($x), 'same as the default' => ?$l.grep($x) || same($s{$x}, $s.default)) };
law 'the default is False or 0',          @six, -> $T { same($T.new.default, is-set($T) ?? False !! 0) && same(as(<a b>, $T).default, is-set($T) ?? False !! 0) };
law 'several at once are each in turn',   triples-of(@lists, lists-of(@keys, :n(60)), @six), -> $l, $k, $T { my $s = as($l, $T); my @k = $k.list;
    ('values' => alike($s{@k}.List, @k.map({ $s{$_} }).List), ':exists' => alike($s{@k}:exists.List, @k.map({ $s{$_}:exists }).List)) };
law 'through a hash bound to it, the same', triples-of(@lists, @keys, @six), -> $l, $x, $T { my $s = as($l, $T); my %h := $s;
    ('type' => %h ~~ $T, 'one' => same(%h{$x}, $s{$x}), 'several' => alike(%h{0, $x, 1}.List, $s{0, $x, 1}.List), 'elems' => equal(%h.elems, $s.elems), 'keys' => alike(%h.keys.sort.List, $l.unique.sort.List)) };

# The whole of it.
law 'elems counts the keys; total and + the weights', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); my $n = $l.unique.elems; my $all = is-set($T) ?? $n !! $l.elems;
    ('elems' => equal($s.elems, $n), 'total' => equal($s.total, $all), '+' => equal(+$s, $all), 'values' => equal($s.values.elems, $n), 'keys' => equal($s.keys.elems, $n), 'sum' => equal($s.values.map(+*).sum, $all)) };
law 'total with weights below zero',      pairs-of(@weights, @mixes), -> $l, $T { my $m = as($l, $T);
    ('total' => equal($m.total, $l.map(*.value).sum), '+' => equal(+$m, $l.map(*.value).sum), 'elems' => equal($m.elems, $l.elems), 'values' => alike($m.values.sort.List, $l.map(*.value).sort.List)) };
law 'it is true when there is an element in it, even one that weighs less than nothing', pairs-of(@weights, @six), -> $l, $T { my $s = as($l, $T); (?$s) === ?$s.elems && $s.so === !$s.not && ($T ~~ Bag | BagHash || (?$s) === ?$l.elems) };
law 'pairs, list, keys, values, kv, antipairs and invert tell the same', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); my $want = wanted($l, $T);
    ('pairs' => alike($s.pairs.sort.List, $want), 'list' => alike($s.list.sort.List, $want), 'keys' => alike($s.keys.sort.List, $want.map(*.key).List), 'values' => alike($s.values.sort.List, $want.map(*.value).sort.List),
     'kv' => alike($s.kv.map({ $^k => $^v }).sort.List, $want), 'antipairs' => alike($s.antipairs.map({ .value => .key }).sort.List, $want), 'invert' => alike($s.invert.map({ .value => .key }).sort.List, $want)) };
law 'with weights, too',                  pairs-of(@weights, @mixes), -> $l, $T { my $s = as($l, $T); my $want = $l.sort(*.key).List;
    ('pairs' => alike($s.pairs.sort(*.key).List, $want), 'list' => alike($s.list.sort(*.key).List, $want), 'kv' => alike($s.kv.map({ $^k => $^v }).sort(*.key).List, $want), 'antipairs' => alike($s.antipairs.map({ .value => .key }).sort(*.key).List, $want)) };
law 'a loop over each view sees every entry once', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); my (@k, @v, %p, %kv, %a);
    @k.push($_) for $s.keys; @v.push($_) for $s.values; %p{.key} = .value for $s.pairs; for $s.kv -> \k, \v { %kv{k} = v }; %a{.value} = .key for $s.antipairs; my %want = wanted($l, $T);
    ('keys' => alike(@k.sort.List, $l.unique.sort.List), 'values' => alike(@v.sort.List, %want.values.sort.List), 'pairs' => alike(%p, %want), 'kv' => alike(%kv, %want), 'antipairs' => alike(%a, %want)) };
law 'kv goes key, value, key, value, in the order of keys and of values', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); alike($s.kv.List, ($s.keys.List Z $s.values.List).flat.List) };
law 'kxxv gives each key as often as it counts', pairs-of(@lists, (Bag, BagHash).list), -> $l, $T { my @seen; @seen.push($_) for as($l, $T).kxxv; alike(@seen.sort.List, $l.sort.List) };
law 'the keys can be crossed as any list can', pairs-of(@lists, @lists), -> $a, $b { alike(($a.Bag.keys X $b.Bag.keys).map(*.List).sort.List, ($a.unique.sort X $b.unique.sort).map(*.List).sort.List) && alike(($a.Set.keys X~ <x y>).sort.List, ($a.unique X~ <x y>).sort.List) };
law 'minpairs and maxpairs are all the pairs of the least and the greatest value', pairs-of(@lists, @six), -> $l, $T { my $s = as($l, $T); my @p = wanted($l, $T); my ($min, $max) = @p.map(*.value).min, @p.map(*.value).max;
    ('min' => alike($s.minpairs.sort.List, @p.grep(*.value == $min).List), 'max' => alike($s.maxpairs.sort.List, @p.grep(*.value == $max).List)) };
law 'minpairs and maxpairs with weights', pairs-of(@weights, @mixes), -> $l, $T { my $s = as($l, $T); my @v = $l.map(*.value);
    ('min' => alike($s.minpairs.sort.List, $l.grep({ .value == @v.min }).sort.List), 'max' => alike($s.maxpairs.sort.List, $l.grep({ .value == @v.max }).sort.List)) };
law 'of the empty one, every view is empty', @six, -> $T { my $e = $T.new;
    ('views' => so(($e.keys, $e.values, $e.pairs, $e.kv, $e.antipairs, $e.list, $e.minpairs, $e.maxpairs).map({ .elems == 0 }).all), 'total' => $e.total == 0 && +$e == 0, 'fmt' => $e.fmt('foo %s') eq '' && $e.fmt('%s', ',') eq '' && $e.fmt('%s foo %s') eq '', 'Str' => ~$e eq '', 'Bool' => !$e) };
law 'a sequence of the same items and a Set match', @words, -> $l { ($l.map(*.self) ~~ $l.Set) && ($l.map(*.self) ~~ $l.SetHash) && !((|$l, 'zz').map(*.self) ~~ $l.Set) };
law 'item puts any of them in a container', pairs-of(@lists, @six), -> $l, $T { as($l, $T).item.VAR.^name eq 'Scalar' && alike(as($l, $T).item, as($l, $T)) };

# Written out.
law 'Str is the keys, each with its count unless that is one', pairs-of(@words, @six), -> $l, $T { my $n = { value-of($l, $_, $T) };
    same-str(as($l, $T).Str.words.sort.join(' '), $l.unique.map({ is-set($T) || $n($_) == 1 ?? $_ !! "{$_}({$n($_)})" }).sort.join(' ')) };
law 'Str of weights that are broken or below zero', pairs-of(@weights, @mixes), -> $l, $T { same-str(as($l, $T).Str.words.sort.join(' '), $l.map({ .value == 1 ?? .key !! "{.key}({.value})" }).sort.join(' ')) };
law 'gist is the name of the type and the same words', pairs-of(@words, @six), -> $l, $T { my $s = as($l, $T); my $g = $s.gist;
    ('a Str' => $g ~~ Str, 'the keys' => so($l.map({ $g.contains($_) }).all) || !$l, 'the type' => !$l || $g.starts-with($T.^name), 'words' => !$l || same-str(($g ~~ /'(' (.*) ')' $/)[0].words.sort.join(' '), $s.Str.words.sort.join(' '))) };
law 'a large count is written as a number, not element by element', pairs-of((10 ** 10, 10 ** 15).list, @bags), -> $n, $T { my $b = as({ foo => $n, bar => 17, baz => 42 }, $T);
    ('gist' => $b.gist.chars < 1000 && $b.gist.contains(~$n), 'raku' => $b.raku.chars < 1000 && $b.raku.contains(~$n), 'Str' => $b.Str.chars < 1000) };
law 'fmt writes each key, or key and value, and joins them', pairs-of(@words, @six), -> $l, $T { my $s = as($l, $T); my @k = $l.unique; my @kv = @k.map({ $_, value-of($l, $_, $T) });
    ('%s' => alike($s.fmt('foo %s').lines.sort.List, @k.map({ "foo $_" }).sort.List), '%s and separator' => alike($s.fmt('%s', ',').split(',', :skip-empty).sort.List, @k.sort.List),
     '%s %s' => alike($s.fmt('%s foo %s').lines.sort.List, @kv.map({ "$_[0] foo $_[1]" }).sort.List), 'both and separator' => alike($s.fmt('%s,%s', ':').split(':', :skip-empty).sort.List, @kv.map({ "$_[0],$_[1]" }).sort.List),
     'nothing said' => alike($s.fmt.lines.sort.List, @kv.map({ "$_[0]\t$_[1]" }).sort.List)) };
law 'fmt of weights',                     pairs-of(@weights, @mixes), -> $l, $T { alike(as($l, $T).fmt('%s foo %s').lines.sort.List, $l.map({ "{.key} foo {.value}" }).sort.List) };
law 'raku can be read back',              pairs-of(lists-of((1, 2, 'a', 'b c', '"', 1.5, True).list, :n(60)), @six), -> $l, $T { use MONKEY-SEE-NO-EVAL; my $s = as($l, $T); my $back = EVAL($s.raku); $s.raku ~~ Str && $back.WHAT === $T && alike($back, $s) };
law 'raku of weights can be read back',   pairs-of(@weights, @mixes, :n(80)), -> $l, $T { use MONKEY-SEE-NO-EVAL; my $s = as($l, $T); my $back = EVAL($s.raku); $back.WHAT === $T && alike($back, $s) };

# Matching.
law 'two of the same type match when their elements and counts are the same', triples-of(@words, @words, @six), -> $a, $b, $T { my ($s, $t) = as($a, $T), as($b, $T);
    ('match' => ($s ~~ $t) === (wanted($a, $T) eqv wanted($b, $T)), 'itself' => $s ~~ as($a.reverse.List, $T), 'ACCEPTS' => $t.ACCEPTS($s) === ($s ~~ $t)) };
law 'one element more, or one time more, and they do not match', pairs-of(@words, @six), -> $l, $T { my $s = as($l, $T); my $more = as((|$l, 'zz'), $T); my $again = as((|$l, $l[0] // 'zz'), $T);
    ('more' => !($s ~~ $more) && !($more ~~ $s), 'again' => (is-set($T) && ?$l) || (!($s ~~ $again) && !($again ~~ $s)), 'less' => !$l || !(as($l.grep(* ne $l[0]).List, $T) ~~ $s)) };
law 'an element does not match what it is in', pairs-of(@words.grep(*.elems).List, @six), -> $l, $T { !($l[0] ~~ as((|$l, 'zz'), $T)) };
law 'the empty one matches only the empty one', pairs-of(@words, @six), -> $l, $T { my $s = as($l, $T); ('empty ~~ s' => ($T.new ~~ $s) === !$l, 's ~~ empty' => ($s ~~ $T.new) === !$l, 'ACCEPTS' => $s.ACCEPTS($T.new) === !$l) };
law 'a Set matches a Bag or Mix when every count is one', pairs-of(@words, @bags), -> $l, $T { ($l.Set ~~ as($l, $T)) === ($l.unique.elems == $l.elems) && ($l.Set ~~ as($l.unique.List, $T)) };
law 'a Bag or Mix matches a Set of the same keys, whatever the counts', triples-of(@words, @bags, @sets), -> $l, $T, $S { my $s = as($l, $S);
    ('same keys' => as($l, $T) ~~ $s, 'more' => !(as((|$l, 'zz'), $T) ~~ $s), 'less' => !$l || !(as($l.grep(* ne $l[0]).List, $T) ~~ $s)) };
law 'a Set and a SetHash match by their elements', pairs-of(@words, @words), -> $a, $b { my $same = $a.Set eqv $b.Set; ($a.Set ~~ $b.SetHash) === $same && ($a.SetHash ~~ $b.Set) === $same && ($a.SetHash ~~ $a.Set) && ($a.Set ~~ $a.SetHash) };
law 'each matches its own type and none of the other five', triples-of(@lists, @six, @six), -> $l, $T, $U { (as($l, $T) ~~ $U) === ($T === $U) };
law 'WHICH is the same for equal ones and different for others', triples-of(@words, @words, (Set, Bag, Mix).list), -> $a, $b, $T { my ($s, $t) = as($a, $T), as($b, $T); (($s.WHICH eq $t.WHICH) === ($s eqv $t)) && ($s === $t) === ($s eqv $t) };
law 'WHICH cannot be fooled by what is in a string', (('a Str|b Str|c',), <a b c>, ('a', 'b Str|c'), ('a Str|b', 'c'), ('a b', 'c'), ('a', 'b c'), ('1',), (1,), ('a(2)',), ('a', 'a')).combinations(2).map(*.List).List, -> $a, $b {
    so (Set, Bag, Mix).map({ as($a, $_).WHICH ne as($b, $_).WHICH }).all };

# A union keeps weights below zero: the greater of two, where a key that is missing has no say.
law 'the union of mixes keeps weights below zero', pairs-of(@weights, @weights), -> $a, $b { my (%a, %b) := (my % = $a.list), (my % = $b.list); my %want = (|%a.keys, |%b.keys).unique.map({ $_ => (%a{$_}:exists) && (%b{$_}:exists) ?? max(%a{$_}, %b{$_}) !! (%a{$_} // %b{$_}) });
    so @mixes.map(-> $T { my $u = as($a, $T) (|) as($b, $T); $u.keys.sort.List eqv %want.keys.sort.List && so(%want.map({ $u{.key} == .value }).all) || !%want }).all };

# Hyper operators over one of these change the values and keep the keys.
law 'a hyper operator keeps the keys of a Set', pairs-of(@lists, @sets), -> $l, $T { my $s = as($l, $T); my $r = $s>>.&{ 1 }; alike($r.keys.sort.List, $l.unique.sort.List) && alike($s, as($l, $T)) && $r ~~ $T };
law 'a hyper operator with a number works on the counts', pairs-of(@lists, @bags), -> $l, $T { my $s = as($l, $T); my $r = $s »+» 6;
    alike($r.pairs.sort.List, $l.unique.map({ $_ => $l.grep($_).elems + 6 }).sort.List) && alike($s, as($l, $T)) };

# Picking.
law 'roll(n): n elements, each from it; roll(0) and less: none', triples-of(@full, (0, 1, 2, 5, 100, -1).list, @six), -> $l, $n, $T { my $s = as($l, $T); my $r = $s.roll($n); my @r = $r.list;
    ('Iterable' => $r ~~ Iterable, 'how many' => equal(@r.elems, max(0, $n)), 'from it' => so(@r.map({ $s{$_}:exists }).all) || !@r, 'one' => ($s.roll (elem) $l)) };
law 'pick(n): min(n, total), and none more often than it is there', triples-of(@full, (0, 1, 2, 5, 100, -1, -2.5).list, (Set, SetHash, Bag, BagHash).list), -> $l, $n, $T { my $s = as($l, $T); my @p = $s.pick($n).list;
    ('how many' => equal(@p.elems, max(0, min($n, $s.total))), 'within' => ?(@p.Bag (<=) $s.Bag), 'one' => ($s.pick (elem) $l), 'all' => alike($s.pick(*).sort.List, $s.Bag.kxxv.sort.List)) };
law 'pickpairs: whole pairs, each once',  triples-of(@full, (0, 1, 2, 5, 100, -1, -2.5).list, @six), -> $l, $n, $T { my $s = as($l, $T); my @p = $s.pickpairs($n).list; my $one = $s.pickpairs;
    ('how many' => equal(@p.elems, max(0, min($n, $s.elems))), 'pairs' => so(@p.all ~~ Pair) || !@p, 'values' => so(@p.map({ .value eqv $s{.key} }).all) || !@p, 'each once' => @p.map(*.key).unique == @p, 'one' => $one ~~ Pair && $one.value eqv $s{$one.key}, 'all' => alike($s.pickpairs(*).sort.List, $s.pairs.sort.List)) };
law 'from the empty one: one is Nil, and any number an empty Seq', pairs-of((0, 1, 5, *, Inf, -1, * - 1).list, @six), -> $n, $T { my $e = $T.new;
    ('roll' => !$e.roll.defined && alike($e.roll($n), ().Seq), 'pick' => $T ~~ Mix | MixHash || !$e.pick.defined && alike($e.pick($n), ().Seq), 'pickpairs' => alike($e.pickpairs($n).List, ())) };
law 'from the empty Set, a number below them all gives an empty Seq too', @sets, -> $T { alike($T.new.roll(-Inf), ().Seq) && alike($T.new.pick(-Inf), ().Seq) };
law 'pickpairs of one from the empty one is nothing defined', @six, -> $T { !$T.new.pickpairs.defined };
# By weight, over 20000 rolls: with a share of p, further from p than 0.03 is eight deviations.
law 'roll goes by weight',                (Bag, BagHash, Mix, MixHash).list, -> $T { my $s = as((a => 1, b => 2, c => 5), $T); my %n = $s.roll(20000).Bag.hash; my @lazy = $s.roll(*)[^20000]; my %m = @lazy.Bag.hash;
    so (%n, %m).map({ ($_<a> / 20000 - 1/8).abs < 0.03 && ($_<b> / 20000 - 2/8).abs < 0.03 && ($_<c> / 20000 - 5/8).abs < 0.03 }).all };
law 'roll goes by broken weights, and never to one below zero', @mixes, -> $T { my $s = as((a => 0.5, b => 1.5, c => -40), $T); my %n = $s.roll(20000).Bag.hash;
    (%n<a> / 20000 - 1/4).abs < 0.03 && !(%n<c>:exists) && as((a => 0.1,), $T).roll eq 'a' };
law 'pick goes by count',                 (Bag, BagHash).list, -> $T { my $s = as((a => 1, b => 3), $T); my $n = (^8000).map({ $s.pick }).grep('a').elems; ($n / 8000 - 1/4).abs < 0.05 };
law 'a Set rolls all its elements alike', @sets, -> $T { my %n = as(<a b c d>, $T).roll(20000).Bag.hash; %n.elems == 4 && so(%n.values.map({ ($_ / 20000 - 1/4).abs < 0.03 }).all) };
law 'a Mix with huge weights, one of them below zero, rolls at once', @mixes, -> $T { my $m = as((a => 10 ** 11, b => 1, c => -10 ** 11), $T); my @r = $m.roll(1000);
    ('total' => $m.total == 1, 'elems' => $m.elems == 3, 'rolls' => @r == 1000 && @r.grep('b') < 3 && !@r.grep('c'), 'unchanged' => $m.total == 1 && $m.elems == 3) };

done-laws;
