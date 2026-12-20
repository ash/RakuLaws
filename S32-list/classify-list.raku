# Laws behind roast/S32-list/categorize-list.t, classify-list.t, classify.t and categorize.t:
# the same classification asked for in every way there is, worked out here by hand.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Items are numbers from 0 to 5; a mapping is a list of six answers, one for each of them.
my @runs  = (|(^6).map({ ($_, $_) }), (1, 3), (0, 5), |(^30).map({ my $a = rnd(6); ($a, $a + rnd(6 - $a)) })).map({ (.[0] .. .[1]).list }).List;
my @loose = lists-of(^6, :n(40), :max(9)).map(*.List).List;
my @items = |@runs, |@loose;
sub mappings($n, &answer) { (^$n).map({ (^6).map({ answer() }).List.item }).List }
my @names  = mappings(25, { one-of(<a b c>) });
my @levels = mappings(25, { (one-of(<a b>), one-of(<x y>)) });
my @deep   = mappings(15, { (one-of(<a b>), one-of(<x y>), one-of(<p q>)) });
my @many   = mappings(25, { (one-of(<a b c d>) xx rnd(4)).eager.List });              # none at times, and repeats
my @paths  = mappings(25, { ((one-of(<a b>), one-of(<x y>)), |(rnd(2) ?? ((one-of(<a b>), one-of(<x y>)),) !! ())).eager.List });

# The same mapping as a block, a hash, a list and an array.
sub forms(@m) { '&' => { @m[$_] }, 'sub' => sub ($n) { @m[$n] }, '%' => %((^@m).map({ $_ => @m[$_] })), 'List' => @m.List, 'Array' => [@m] }
# The same items as an array, as arguments, as a Range where they are one, and as a Seq.
sub ways(@i) {
    'Array' => { \([@i]) }, 'commas' => { \(|@i) }, 'List' => { \(@i.List) },
    |(@i && @i eqv (@i[0] .. @i[*-1]).List ?? ('Range' => { \(@i[0] .. @i[*-1]) }, 'sequence' => { \((@i[0] ... @i[*-1])) }) !! ())
}
# Every item pushed under every path its answer names.
sub filled(%h, @i, &paths, &as = { $_ }) {
    sub put(%at, @p, $v) { @p == 1 ?? %at{@p[0]}.push($v) !! put((%at{@p[0]} //= {}), @p.skip.List, $v) }
    for @i -> $i { put(%h, $_, as($i)) for paths($i) }
    %h
}
sub fits(@parts) { my @bad = @parts.grep(!*.value); @bad ?? @bad.head(3).List !! True }
my &as = { "val $_" };

# Roast's own items and mappers, the answers for the items 0, 1, 2 ...
my $one-to-three = (1, 2, 3);
my $cats = <none cat1 cat2 cat2 cat1 cat2>;
my $subs = (<no way>, <cat1 sub1>, <cat2 sub2>, <cat2 sub2>, <cat1 sub1>, <cat2 sub2>);
my $pairs = (<no way>, <cat1 cat3>, <cat2 cat4>, <cat2 cat4>, (), ());
my $mixed = ('none', 'cat1', <cat2 cat3>, <cat2 cat3>, (), ());
my $nones = ((), 'cat2', 'cat2', 'cat2', (), ());
my $ways = ((<no way>,), (<cat1 cat3>,), (<cat2 cat4>,), (<cat1 cat3>, <cat2 cat4>), (), ());
law 'classify-list: a key for each item, whatever the mapper and the list are', (|(($one-to-three, $cats), ($one-to-three, $cats)), |pairs-of(@items, @names, :n(60))).List, -> @i, @m {
    my &p = -> $i { ((@m[$i],),) }; my %want = filled({}, @i, &p); my %more = filled({ :42z }, @i, &p); my %as = filled({}, @i, &p, &as);
    fits (flat forms(@m).map(-> $f { ways(@i).map(-> $w { my $n = "{$f.key}, {$w.key}"; my &l = $w.value;
        "$n" => alike(%().classify-list($f.value, |l()), %want), "$n, onto" => alike(%(:42z).classify-list($f.value, |l()), %more), "$n, :as" => alike(%().classify-list(:&as, $f.value, |l()), %as) }) })) };
law 'classify-list: a list of keys is one path of levels', (|(($one-to-three, $subs), ((0, 1, 2, 3).List, $subs)), |pairs-of(@items, (|@levels, |@deep), :n(60))).List, -> @i, @m {
    my &p = -> $i { (@m[$i],) }; my %want = filled({}, @i, &p); my %more = filled({ :42z }, @i, &p); my %as = filled({}, @i, &p, &as); my %both = filled({ :42z }, @i, &p, &as);
    fits (flat forms(@m).map(-> $f { ways(@i).map(-> $w { my $n = "{$f.key}, {$w.key}"; my &l = $w.value;
        "$n" => alike(%().classify-list($f.value, |l()), %want), "$n, onto" => alike(%(:42z).classify-list($f.value, |l()), %more), "$n, :as" => alike(%().classify-list(:&as, $f.value, |l()), %as),
        "$n, onto, :as" => alike(%(:42z).classify-list(:&as, $f.value, |l()), %both) }) })) };
law 'categorize-list: the item goes under every key given, and under none when there are none', (|(($one-to-three, $cats), ($one-to-three, $pairs), ((0, 1, 2).List, $nones)), |pairs-of(@items, (|@names, |@many), :n(60))).List, -> @i, @m {
    my &p = -> $i { @m[$i].list.map({ ($_,) }) }; my %want = filled({}, @i, &p); my %more = filled({ :42z }, @i, &p); my %as = filled({}, @i, &p, &as); my %both = filled({ :42z }, @i, &p, &as);
    fits (flat forms(@m).map(-> $f { ways(@i).map(-> $w { my $n = "{$f.key}, {$w.key}"; my &l = $w.value;
        "$n" => alike(%().categorize-list($f.value, |l()), %want), "$n, onto" => alike(%(:42z).categorize-list($f.value, |l()), %more), "$n, :as" => alike(%().categorize-list(:&as, $f.value, |l()), %as),
        "$n, onto, :as" => alike(%(:42z).categorize-list(:&as, $f.value, |l()), %both) }) })) };
law 'categorize-list: a list of lists is a path of levels for each', (|(($one-to-three, $ways), ((0, 1, 2, 3).List, $ways)), |pairs-of(@items, @paths, :n(60))).List, -> @i, @m {
    my &p = -> $i { @m[$i].list }; my %want = filled({}, @i, &p); my %more = filled({ :42z }, @i, &p); my %as = filled({}, @i, &p, &as); my %both = filled({ :42z }, @i, &p, &as);
    fits (flat forms(@m).map(-> $f { ways(@i).map(-> $w { my $n = "{$f.key}, {$w.key}"; my &l = $w.value;
        "$n" => alike(%().categorize-list($f.value, |l()), %want), "$n, onto" => alike(%(:42z).categorize-list($f.value, |l()), %more), "$n, :as" => alike(%().categorize-list(:&as, $f.value, |l()), %as),
        "$n, onto, :as" => alike(%(:42z).categorize-list(:&as, $f.value, |l()), %both) }) })) };

# On a BagHash or a MixHash the keys are counted.
my @onto = (BagHash, MixHash) X (<a z>, ());
law 'classify-list and categorize-list on a BagHash or MixHash count the keys', (|(|@onto.map({ |(($one-to-three, $cats, $_), ($one-to-three, $mixed, $_), ((0, 1, 2).List, $nones, $_)) })), |triples-of(@items, (|@names, |@many), @onto, :n(80))).List, -> @i, @m, ($T, $had) {
    my $want = $T.new(|$had, |@i.map({ |@m[$_] })); my $one = so @m.all ~~ Str;
    fits (flat forms(@m).map(-> $f { ways(@i).map(-> $w { my $n = "{$f.key}, {$w.key}"; my &l = $w.value;
        "categorize $n" => alike($T.new(|$had).categorize-list($f.value, |l()), $want), |($one ?? ("classify $n" => alike($T.new(|$had).classify-list($f.value, |l()), $want),) !! ()) }) })) };

law 'the items may come from a Seq that is not read yet', pairs-of(@items, @names, :n(60)), -> @i, @m {
    fits (flat ({ %() }, { BagHash.new }, { MixHash.new }).map(-> &new { <classify-list categorize-list>.map(-> $how { forms(@m).map(-> $f { my $n = "{new().^name} $how {$f.key}";
        "$n map" => alike(new()."$how"($f.value, @i.map(*.self)), new()."$how"($f.value, @i)), "$n grep" => alike(new()."$how"($f.value, @i.grep({ True })), new()."$how"($f.value, @i)) }) }) })) };

# Nothing to share out.
my @targets = { %() }, { %(:42a) }, { BagHash.new }, { BagHash.new(<a b>) }, { MixHash.new }, { MixHash.new(<a b>) };
law 'with no items at all nothing changes', (|(|@targets.map({ ($_, $cats) }), |@targets.map({ ($_, $subs) })), |pairs-of(@targets, (|@names, |@levels), :n(60))).List, -> &new, @m {
    fits (flat forms(@m).map(-> $f { my $n = $f.key; "classify $n" => alike(new().classify-list($f.value), new()), "categorize $n" => alike(new().categorize-list($f.value), new()),
        |(new() ~~ Hash && new() !~~ Baggy ?? ("classify $n :as" => alike(new().classify-list(:&as, $f.value), new()), "categorize $n :as" => alike(new().categorize-list(:&as, $f.value), new())) !! ()) })) };
law 'a path of no keys drops the item',   (|(({ %() }, (0, 1, 2).List), ({ %(:42a) }, (0, 1, 2).List)), |pairs-of(({ %() }, { %(:42a) }), @items, :n(40))).List, -> &new, @i { my @m = ((),) xx 6;
    fits (flat forms(@m).map(-> $f { $f.key => alike(new().categorize-list($f.value, @i), new()), "{$f.key} :as" => alike(new().categorize-list(:&as, $f.value, @i), new()) })) };

# What is refused.
my @mappers = ('&' => {;}, '%' => %(), '@' => @()).List;
my @endless = ((-Inf ... Inf), (1 .. *), (1, 2 ... *), (gather { take $++ xx 3 }).lazy).List;
law 'a lazy list is refused',             pairs-of(@targets, (^4).list, :n(60)), -> &new, $k {
    fits (flat @mappers.map(-> $m { <classify-list categorize-list>.map(-> $how { "$how {$m.key}" => throws-a({ new()."$how"($m.value, @endless[$k]) }, X::Cannot::Lazy),
        |(new() ~~ Baggy ?? () !! ("$how {$m.key} :as" => throws-a({ new()."$how"(:&as, $m.value, @endless[$k]) }, X::Cannot::Lazy),)) }) })) };
sub mixed(&code) { my $e = exception-of(&code); $e ~~ X::Invalid::ComputedValue && ?($e.message ~~ /:i 'mixed-level'/) || Mismatch.new(got => ($e ?? $e.^name !! Nil), want => X::Invalid::ComputedValue) }
law 'one answer with levels and one without are refused, in either order', (|(((<cat1 cat1 cat1>).List, (<cat2 cat3>, <cat2 cat3>, <cat2 cat3>).List), ((<cat2 cat2 cat2>).List, (<cat1 cat3>, <cat1 cat3>, <cat1 cat3>).List)), |pairs-of(@names, @levels, :n(40))).List, -> @flat, @deep {
    my @m = |@flat.head(3), |@deep.head(3); my @c = |@flat.head(3).map({ ($_, 'd') }), |@deep.head(3).map({ ($_,) });
    fits (flat ((1, 4, 2), (4, 1, 2)).map(-> @i { (|forms(@m).map(-> $f { "classify {$f.key}" => mixed({ %().classify-list($f.value, @i) }), "classify {$f.key} :as" => mixed({ %().classify-list(:&as, $f.value, @i) }) }),
        |forms(@c).map(-> $f { "categorize {$f.key}" => mixed({ %().categorize-list($f.value, @i) }), "categorize {$f.key} :as" => mixed({ %().categorize-list(:&as, $f.value, @i) }) })) })) };
law 'a BagHash or MixHash has no levels', (|((BagHash, $subs, (<a b>,) xx 6), (MixHash, $subs, (<a b>,) xx 6)), |triples-of((BagHash, MixHash).list, @levels, @paths, :n(40))).List, -> $T, @l, @p {
    sub no(&code, $word) { my $e = exception-of(&code); $e ~~ X::Invalid::ComputedValue && $e.message.contains("multi-level $word") || Mismatch.new(got => ($e ?? $e.^name !! Nil), want => X::Invalid::ComputedValue) }
    fits (|forms(@l).map(-> $f { "classify {$f.key}" => no({ $T.new.classify-list($f.value, 1, 2, 3) }, 'classification') }), |forms(@p).map(-> $f { "categorize {$f.key}" => no({ $T.new.categorize-list($f.value, 1, 2, 3) }, 'categorization') })) };
law 'a Bag or a Mix cannot be added to',  pairs-of((Bag, Mix).list, ((), <a b>).list, :n(8)), -> $T, $had {
    fits (flat @mappers.map(-> $m { <classify-list categorize-list>.map(-> $how { "$how {$m.key}" => throws-a({ $T.new(|$had)."$how"($m.value, ^2) }, X::Immutable) }) })) };

law 'the mapper runs once for each item', @items, -> @i { my $n = 0; my $seen = ''; my &m = { $n++; $seen ~= $_; $_ }; my $all = @i.join;
    my @ran = (|(Hash, BagHash, MixHash).map(-> $T { |('classify-list', 'categorize-list').map(-> $how { -> { $T.new."$how"(&m, @i) } }) }), { @i.classify(&m) }, { @i.categorize(&m) }, { classify(&m, @i) }, { categorize(&m, @i) });
    fits @ran.kv.map(-> $k, &run { $n = 0; $seen = ''; run(); "call $k" => equal($n, @i.elems) && same-str($seen, $all) }).List };
law 'a mapper that answers by what it saw before shares out by that', words-domain(:n(60)), -> $w { my @c = $w.comb; my $sofar = ''; my $n = 0;
    alike(@c.classify({ ~($sofar ~= $_) }), filled(:{}, (^@c).list, -> $i { ((@c.head($i + 1).join,),) }, { @c[$_] })) };

# classify and categorize themselves give, and take, a hash whose keys keep their type.
sub typed(@i, &keys, :&as = { $_ }, :%from = :{}) { my %h := :{}; %h{.key} = [.value.list] for %from.pairs; for @i -> $i { for keys($i) -> $k { (%h{$k} //= []).push: as($i) } }; %h }
my @answers = (mappings(20, { one-of((5, 10, -1, 0)) }), mappings(10, { one-of(('odd', 'even')) }), mappings(10, { one-of((True, False)) }), mappings(10, { one-of((0.5, 1e0, 'x', 2)) })).map(|*).List;
law 'classify and categorize, sub or method, :into a hash of any keys, empty or not', (|(((1, 2, 3, 4).List, <huh odd even odd even>.List), ((1, 2, 3, 4).List, (0, 5, 10, 15, 20).List), ((29, 7, 12, 9, 18, 23, 3, 7).List, (|(0 xx 10), |(10 xx 10), |(20 xx 10)).List)), |pairs-of(@items, @answers, :n(80))).List, -> @i, @m { my &k = { (@m[$_],) };
    my %want := typed(@i, &k); my %twice := typed((|@i, |@i), &k); my %third := typed(@i, &k, :as(* * 2), :from(%twice));
    fits (flat forms(@m).map(-> $f { my $map = $f.value; my $n = $f.key;
        classify($map, @i, :into(my %a := :{})); my $a1 = alike(%a, %want); classify($map, @i, :into(%a)); my $a2 = alike(%a, %twice); classify($map, @i, :into(%a), :as(* * 2)); my $a3 = alike(%a, %third);
        @i.classify($map, :into(my %b := :{})); my $b1 = alike(%b, %want); @i.classify($map, :into(%b)); my $b2 = alike(%b, %twice); @i.classify($map, :into(%b), :as(* * 2)); my $b3 = alike(%b, %third);
        categorize($map, @i, :into(my %c := :{})); my $c1 = alike(%c, %want); categorize($map, @i, :into(%c)); my $c2 = alike(%c, %twice); categorize($map, @i, :into(%c), :as(* * 2)); my $c3 = alike(%c, %third);
        @i.categorize($map, :into(my %d := :{})); my $d1 = alike(%d, %want); @i.categorize($map, :into(%d)); my $d2 = alike(%d, %twice); @i.categorize($map, :into(%d), :as(* * 2)); my $d3 = alike(%d, %third);
        "$n classify" => alike(@i.classify($map), %want), "$n classify sub" => alike(classify($map, @i), %want), "$n categorize" => alike(@i.categorize($map), %want), "$n categorize sub" => alike(categorize($map, @i), %want),
        "$n sub into" => $a1 && $a2 && $a3, "$n method into" => $b1 && $b2 && $b3, "$n categorize sub into" => $c1 && $c2 && $c3, "$n categorize into" => $d1 && $d2 && $d3 })) };
law 'classify and categorize :into a BagHash or MixHash count the keys', (|(|(BagHash, MixHash).map({ ((1, 2, 3, 4).List, <huh odd even odd even>.List, $_) })), |triples-of(@items, @answers, (BagHash, MixHash).list, :n(60))).List, -> @i, @m, $T { my $want = $T.new(|@i.map({ @m[$_] }));
    fits (flat forms(@m).map(-> $f { classify($f.value, @i, :into(my $a = $T.new)); @i.classify($f.value, :into(my $b = $T.new)); categorize($f.value, @i, :into(my $c = $T.new)); @i.categorize($f.value, :into(my $d = $T.new));
        "{$f.key} sub" => alike($a, $want), "{$f.key} method" => alike($b, $want), "{$f.key} categorize sub" => alike($c, $want), "{$f.key} categorize" => alike($d, $want), "{$f.key} keys" => equal(+$a.keys, +@i.map({ @m[$_] }).unique) })) };
law 'one value that is not a list is shared out as a list of one', pairs-of((42, 'A', 1.5, True, '').list, (-> $x { $x }, -> $x { $x.Str }, -> $x { 'all' }).list, :n(40)), -> $v, &m {
    my %want := :{}; %want{m($v)} = [$v]; ('classify' => alike($v.classify(&m), %want), 'categorize' => alike($v.categorize(&m), %want), 'sub' => alike(classify(&m, $v), %want)) };

# Levels, in the hashes classify and categorize make themselves: each level keeps the type of its keys too.
sub at-path(%h, @p) { my $at = %h; for @p { $at = $at ~~ Associative && ($at{$_}:exists) ?? $at{$_} !! return () }; $at }
law 'classify by the digits of a number: a level for each', pairs-of((100 .. 140).list, (0 .. 25).list, :n(40)), -> $from, $n { my @all = |($from .. $from + $n), $from, $from + $n; my %c := classify({ .comb }, @all);
    my &leaves = -> $h, $d { $d ?? $h.values.map({ |leaves($_, $d - 1) }) !! $h.list };
    ('each' => so(@all.unique.map(-> $x { alike(at-path(%c, $x.comb).List, @all.grep($x).List) }).all), 'no more' => equal(leaves(%c, 3).elems, @all.elems), 'keys' => alike(%c.keys.sort.List, @all.map(*.substr(0, 1)).unique.sort.List)) };
law 'categorize by paths: the item once for every path it has', lists-of((100 .. 130).list, :n(60)), -> @all { my %c := categorize({ map { [$_ + 0, $_ + 10] }, .comb }, @all); my @digits = @all.map({ |.comb }).unique.map(+*);
    ('keys' => alike(%c.keys.sort.List, @digits.sort.List), 'second level' => so(@digits.map({ alike(%c{$_}.keys.List, ($_ + 10,)) }).all) || !@digits,
     'items' => so(@digits.map(-> $d { alike(%c{$d}{$d + 10}.List, @all.map({ |($_ xx .comb.grep($d)) }).List) }).all) || !@digits) };

# A junction is a key like any other.
law 'a mapper that gives a junction: the junction is the key', lists-of(<abc axz abcdef axyf cbd xyz f a>, :n(80)), -> @l { my $m := @l.classify: *.contains: any 'a', 'f'; my $s := classify *.contains(any 'a', 'f'), @l;
    sub same-words($v, Mu $j, $n) { my @want = @l.grep({ .contains('a') + .contains('f') == $n }).sort; @want ?? alike($v{$j}.sort.List, @want.List) !! !$v{$j}.defined }
    ('neither' => same-words($m, any(False, False), 0), 'neither, sub' => same-words($s, any(False, False), 0), 'both' => same-words($m, any(True, True), 2), 'both, sub' => same-words($s, any(True, True), 2)) };
law 'a mapper that gives a junction: which side is true does not matter', lists-of(<abc axz ayz cbd xyz a>, :n(60)), -> @l { my $m := @l.classify: *.contains: any 'a', 'f'; my $s := classify *.contains(any 'a', 'f'), @l; my @want = @l.grep(*.contains('a')).sort;
    !@want || ('method' => alike($m{any(True, False)}.sort.List, @want.List), 'sub' => alike($s{any(True, False)}.sort.List, @want.List)) };
law 'an array made in a block from an itemized one gives its elements, as an array of its own does', @items.grep(*.elems > 1).head(30).List, -> $i { my @a = |$i;
    my sub made(@x) { 'array' => { [@x] }, 'list' => { @x.List } }; my sub count(*@x) { +@x };
    (|made($(@a)).map({ "itemized, {.key}" => equal(count(.value.()), +@a) }), |made(@a).map({ "plain, {.key}" => equal(count(.value.()), +@a) }),
     |made($(@a)).map({ "classified, {.key}" => alike(%().classify-list({ $_ %% 2 }, .value.()), %().classify-list({ $_ %% 2 }, |$i)) })) };

done-laws;
