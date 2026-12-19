# Laws behind roast/S32-hash/keys_values.t, kv.t, pairs.t, antipairs.t, invert.t and iterator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Hashes are generated as lists of pairs with different keys, so that a domain value is
# written the same way on every implementation; a law makes its hash from the list.
my @pool = <a b c d e f g ab cd Z>;
sub pair-list($max = 7) { my @k = @pool; my @p; for ^rnd($max + 1) { last unless @k; @p.push: @k.splice(rnd(+@k), 1)[0] => rnd(21) - 10 }; @p.item }
my @hashes = flat [].item, [a => 1].item, [a => 1, b => 2].item, (^150).map({ pair-list });

# The order of a hash is its own business: what is compared here is sorted, or a Set.
sub sorted($pairs) { $pairs.sort({ .key.Str, .value.Str }).List }

# ---- what they hold ----

law 'the keys are the keys that were stored',     @hashes, -> $ps { my %h = @$ps; alike(%h.keys.sort.List, $ps.map(*.key).sort.List) };
law 'the values are the values that were stored', @hashes, -> $ps { my %h = @$ps; alike(%h.values.sort.List, $ps.map(*.value).sort.List) };
law 'the pairs are the pairs that were stored',   @hashes, -> $ps { my %h = @$ps; alike(sorted(%h.pairs), sorted($ps)) };
law 'the counts: keys, values and pairs as many as elems, kv twice as many', @hashes, -> $ps { my %h = @$ps;
    ('elems' => equal(%h.elems, $ps.elems), 'keys' => equal(%h.keys.elems, +%h), 'values' => equal(%h.values.elems, +%h),
     'pairs' => equal(%h.pairs.elems, +%h), 'kv' => equal(%h.kv.elems, 2 * %h), 'antipairs' => equal(%h.antipairs.elems, +%h)) };
law 'a value is found under its key',             @hashes, -> $ps { my %h = @$ps; so all %h.pairs.map({ %h{.key} === .value }) };

# ---- one order for all of them ----

law 'keys, values, kv and pairs go through the hash in one order', @hashes, -> $ps { my %h = @$ps;
    ('pairs' => alike(%h.pairs.List, (%h.keys Z=> %h.values).List), 'kv' => alike(%h.kv.List, (%h.keys Z %h.values).flat.List),
     'slice' => alike(%h{%h.keys}.List, %h.values.List), 'again' => alike(%h.keys.List, %h.keys.List)) };
law 'kv taken two at a time is the pairs',        @hashes, -> $ps { my %h = @$ps; alike(%h.kv.map(-> $k, $v { $k => $v }).List, %h.pairs.List) };
law 'antipairs are the pairs turned round',       @hashes, -> $ps { my %h = @$ps;
    alike(%h.antipairs.List, %h.pairs.map(*.antipair).List) && alike(%h.antipairs.List, (%h.values Z=> %h.keys).List) };
law 'invert of plain values is antipairs',        @hashes, -> $ps { my %h = @$ps; alike(%h.invert.List, %h.antipairs.List) };
law 'the hash as a list is its pairs',            @hashes, -> $ps { my %h = @$ps;
    ('list' => alike(%h.list.List, %h.pairs.List), 'List' => alike(%h.List, %h.pairs.List), 'for' => alike((gather for %h { .take }).List, %h.pairs.List),
     'iterator' => alike(Seq.new(%h.iterator).List, %h.pairs.List)) };

# ---- round trips ----

law 'a hash made from its pairs, or its kv, is the hash again', @hashes, -> $ps { my %h = @$ps;
    my %p = %h.pairs; my %kv = %h.kv; ('pairs' => alike(%p, %h), 'kv' => alike(%kv, %h), 'Hash' => alike(%h.pairs.Hash, %h), 'keys Z=> values' => alike((%h.keys Z=> %h.values).Hash, %h)) };
law 'inverting twice gives the hash back when the values differ', @hashes, -> $ps { my %h = $ps.map({ .key => .key ~ .value });
    my %back = %h.invert.Hash.invert; alike(%back, %h) };
law 'antipairs twice is pairs',                   @hashes, -> $ps { my %h = @$ps; alike(%h.antipairs.map(*.antipair).List, %h.pairs.List) };

# ---- invert and antipairs with lists for values ----

law 'invert gives one pair for each element of a list value, antipairs one for the list', pairs-of(@hashes, (0 .. 4)), -> $ps, $n {
    my %h = $ps.map({ .key => (.value xx $n).List }); my %one = @$ps;
    ('invert elems' => equal(%h.invert.elems, $n * $ps.elems), 'antipairs elems' => equal(%h.antipairs.elems, $ps.elems),
     'invert' => alike(sorted(%h.invert), sorted(%one.invert.map({ |($_ xx $n) }))),
     'antipairs' => so all(%h.antipairs.map({ .key ~~ List && .key.elems == $n })),
     'unchanged' => alike(%h, %( $ps.map({ .key => (.value xx $n).List }) ))) };

# ---- the forms and the types ----

law 'the subs do what the methods do',            @hashes, -> $ps { my %h = @$ps;
    ('keys' => alike(keys(%h).List, %h.keys.List), 'values' => alike(values(%h).List, %h.values.List),
     'kv' => alike(kv(%h).List, %h.kv.List), 'pairs' => alike(pairs(%h).List, %h.pairs.List)) };
law 'they are all Seqs',                          @hashes, -> $ps { my %h = @$ps;
    ('keys' => %h.keys ~~ Seq, 'values' => %h.values ~~ Seq, 'kv' => %h.kv ~~ Seq, 'pairs' => %h.pairs ~~ Seq,
     'antipairs' => %h.antipairs ~~ Seq, 'invert' => %h.invert ~~ Seq) };
law 'a hash in a scalar gives what the hash gives', @hashes, -> $ps { my %h = @$ps; my $ref = %h; my $sub = sub (Hash $x) { $x.kv };
    ('keys' => alike($ref.keys.List, %h.keys.List), 'kv' => alike($ref.kv.List, %h.kv.List), 'pairs' => alike($ref.pairs.List, %h.pairs.List),
     'passed' => alike($sub(%h).List, %h.kv.List), 'deref' => alike(%$ref.values.List, %h.values.List)) };
law 'none of them changes the hash',              @hashes, -> $ps { my %h = @$ps;
    %h.keys.eager; %h.values.eager; %h.kv.eager; %h.pairs.eager; %h.antipairs.eager; %h.invert.eager; alike(%h, %( @$ps )) };
law 'the keys of a hash are strings, whatever was stored', pairs-of((flat (-5 .. 5), 1.5, 'x', True), (1 .. 3)), -> $k, $v { my %h = $k => $v;
    ('Str' => %h.keys[0] ~~ Str, 'eq' => same-str(%h.keys[0], ~$k), 'found' => %h{$k} === $v) };

# ---- the values are the elements themselves ----

law 'the values of pairs can be assigned to',     @hashes, -> $ps { my %h = @$ps; for %h.pairs -> $p { $p.value += 100 };
    alike(%h, %( $ps.map({ .key => .value + 100 }) )) };
law 'the values can be assigned to',              @hashes, -> $ps { my %h = @$ps; for %h.values { $_ *= 2 };
    alike(%h, %( $ps.map({ .key => .value * 2 }) )) };
law 'the values of kv can be assigned to',        @hashes, -> $ps { my %h = @$ps; for %h.kv -> $k, $v is rw { $v = $k ~ $v };
    alike(%h, %( $ps.map({ .key => .key ~ .value }) )) };
law 'the keys cannot change the hash',            @hashes, -> $ps { my %h = @$ps; my @k = %h.keys; $_ ~= 'x' for @k; alike(%h, %( @$ps )) };

# ---- the four kinds of hash ----

law 'an object hash, a typed hash and a typed object hash iterate as a hash does', @hashes, -> $ps {
    my %plain = @$ps; my %obj{Any} = @$ps; my Int %typed = @$ps; my Int %both{Any} = @$ps;
    my @r = (%obj, %typed, %both).map(-> %h {
        alike(sorted(%h.pairs), sorted(%plain.pairs)) && alike(%h.kv.List, %h.pairs.map({ |(.key, .value) }).List)
        && alike(%h.keys.List, %h.pairs.map(*.key).List) && alike(%h.values.List, %h.pairs.map(*.value).List)
        && alike(%h.antipairs.List, %h.pairs.map(*.antipair).List) && alike(%h.invert.List, %h.pairs.map(*.antipair).List)
        && alike(Seq.new(%h.iterator).List, %h.pairs.List) });
    ('object' => @r[0], 'typed' => @r[1], 'typed object' => @r[2]) };
law 'an object hash keeps its keys as they are',  @hashes, -> $ps { my %h{Any} = $ps.map({ .value => .key });
    so all(%h.keys.map(* ~~ Int)) && alike(%h.keys.sort.List, $ps.map(*.value).unique.sort.List) };

# ---- a Pair is a hash of one ----

my @pairs = pairs-of((flat <a b c>, 1, 2.5, Mu, Any), (flat (-3 .. 3), 'v', Mu, Int));
# The same value, also where it is Mu, which === does not take.
sub is-it(Mu $a, Mu $b) { $a.defined || $b.defined ?? $a === $b !! $a.WHAT =:= $b.WHAT }
law 'a Pair has its key, its value and itself',   @pairs, -> Mu $k, Mu $v { my $p = Pair.new($k, $v);
    ('keys' => $p.keys.elems == 1 && is-it($p.keys[0], $k), 'values' => $p.values.elems == 1 && is-it($p.values[0], $v),
     'kv' => $p.kv.elems == 2 && is-it($p.kv[0], $k) && is-it($p.kv[1], $v), 'pairs' => $p.pairs.elems == 1 && $p.pairs[0] === $p,
     'antipair' => is-it($p.antipair.key, $v) && is-it($p.antipair.value, $k)) };
law 'the subs on a Pair do what the methods do',  pairs-of(<a b c>, (-3 .. 3)), -> $k, $v { my $p = $k => $v;
    ('keys' => alike(keys($p).List, ($k,)), 'values' => alike(values($p).List, ($v,)), 'kv' => alike(kv($p).List, ($k, $v)),
     'pairs' => alike(pairs($p).List, ($p,)), 'hash' => alike($p.kv.List, %( $p ).kv.List)) };
law 'the value of a Pair made from a variable is the variable', (-3 .. 3).list, -> $v { my $var = $v; my $p = (a => $var);
    for $p.pairs -> $q { $q.value += 100 }; $var == $v + 100 && $p.value == $v + 100 };
law 'something undefined has no keys and no values', [Any, Int, Str, Hash, Array], -> $t { my $x = $t;
    $x.keys.elems == 0 && $x.values.elems == 0 && $x.kv.elems == 0 && $x.pairs.elems == 0 };

done-laws;
