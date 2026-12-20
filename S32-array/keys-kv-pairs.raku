# Laws behind roast/S32-array/keys_values.t, kv.t and pairs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = flat int-lists, lists-of(<a b c d>, :n(60)), (1,).item, ('a',).item, <a b c>.Array.item, <a b c d>.Array.item;   # the last are Roast's

law 'keys are 0 .. end',                          @lists, -> $l { my @a = @$l; alike(@a.keys.List, (^@a.elems).List) };
law 'values are the elements, in order',          @lists, -> $l { my @a = @$l; alike(@a.values.List, @a.List) };
law 'kv is the keys and values interleaved',      @lists, -> $l { my @a = @$l; alike(@a.kv.List, (@a.keys Z @a.values).flat.List) };
law 'pairs are key => value',                     @lists, -> $l { my @a = @$l; alike(@a.pairs.List, (@a.keys Z=> @a.values).List) };
law 'antipairs are value => key',                 @lists, -> $l { my @a = @$l; alike(@a.antipairs.List, (@a.values Z=> @a.keys).List) };
law 'the counts: keys, values and pairs as many as elems, kv twice as many', @lists, -> $l { my @a = @$l;
    ('keys' => equal(@a.keys.elems, +@a), 'values' => equal(@a.values.elems, +@a), 'pairs' => equal(@a.pairs.elems, +@a), 'kv' => equal(@a.kv.elems, 2 * @a)) };
law 'pairs and antipairs are each other turned round', @lists, -> $l { my @a = @$l;
    alike(@a.pairs.map(*.antipair).List, @a.antipairs.List) && alike(@a.antipairs.map(*.antipair).List, @a.pairs.List) };
law 'the pairs give back keys and values',        @lists, -> $l { my @a = @$l;
    alike(@a.pairs.map(*.key).List, @a.keys.List) && alike(@a.pairs.map(*.value).List, @a.values.List) };
law 'kv taken two at a time is the pairs',        @lists, -> $l { my @a = @$l; alike(@a.kv.map(-> $k, $v { $k => $v }).List, @a.pairs.List) };
law 'an element is found under its key',          @lists, -> $l { my @a = @$l; so all @a.pairs.map({ @a[.key] === .value }) };
law 'the subs do what the methods do',            @lists, -> $l { my @a = @$l;
    ('keys' => alike(keys(@a).List, @a.keys.List), 'values' => alike(values(@a).List, @a.values.List),
     'kv' => alike(kv(@a).List, @a.kv.List), 'pairs' => alike(pairs(@a).List, @a.pairs.List)) };
law 'a List has the keys, values, kv and pairs of the Array', @lists, -> $l { my @a = @$l; my $list = @a.List;
    ('keys' => alike($list.keys.List, @a.keys.List), 'values' => alike($list.values.List, @a.values.List),
     'kv' => alike($list.kv.List, @a.kv.List), 'pairs' => alike($list.pairs.List, @a.pairs.List)) };
law 'none of them changes the array',             @lists, -> $l { my @a = @$l; @a.keys.eager; @a.values.eager; @a.kv.eager; @a.pairs.eager; @a.antipairs.eager; alike(@a, [@$l]) };
law 'a copy of the values is a separate array',   @lists, -> $l { my @a = @$l; my $v := @a.values.Array; $v.push(1); $v.shift; $v.shift if $v;
    ('array' => alike(@a, [@$l]), 'copy' => alike($v.List, (|@$l, 1).skip(2).List)) };

# The values and the pairs are the elements themselves.
law 'the values of pairs are the elements, and can be assigned to', (|int-lists, [17, 23, 42].item).List, -> $l { my @a = @$l; .value += 100 for @a.pairs; alike(@a, [$l.map(* + 100)]) };
law 'the values are the elements, and can be assigned to',          int-lists, -> $l { my @a = @$l; $_ *= 2 for @a.values; alike(@a, [$l.map(* * 2)]) };
law 'the values of kv are the elements, and can be assigned to',    int-lists, -> $l { my @a = @$l; for @a.kv -> $k, $v is rw { $v = $v + $k };
    alike(@a, [$l.kv.map(-> $k, $v { $v + $k })]) };

# One thing is a list of one.
law 'a scalar has the keys, values, kv and pairs of a one-element list', (flat (-3 .. 3), 'a', 1.5, 42), -> $x {
    ('keys' => alike($x.keys.List, (0,)), 'values' => alike($x.values.List, ($x,)), 'kv' => alike($x.kv.List, (0, $x)), 'pairs' => alike($x.pairs.List, (0 => $x,))) };
law 'a Pair has its own key and value',           pairs-of(<a b c>, (-3 .. 3)), -> $k, $v { my $p = $k => $v;
    ('kv' => alike($p.kv.List, ($k, $v)), 'keys' => alike($p.keys.List, ($k,)), 'values' => alike($p.values.List, ($v,)),
     'pairs' => alike($p.pairs.List, ($p,)), 'sub kv' => alike(kv($p).List, ($k, $v))) };

done-laws;
