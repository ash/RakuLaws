# Laws behind roast/S09-hashes/objecthash.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Keys that a plain hash would mix up: an object hash tells them apart by ===.
my @keys   = 1, '1', 1.0, 1e0, True, 'True', 0, '0', 0.0, False, '', 2, 5/2, 2.5e0, <1>, 1+0i;
my @lists  = (^120).map({ (^rnd(9)).map(-> $ { my $k = one-of(@keys); $k => rnd(100) }).List.item }).List;
my @ints   = (^100).map({ (^rnd(9)).map(-> $ { my $k = rnd(11) - 5; $k => rnd(100) }).List.item }).List;

# The model: a list of pairs searched from the end.
sub model-get(@pairs, $k) { for @pairs.reverse { return .value if .key === $k }; Nil }

law 'an object hash is a map from identities to values', @lists, -> $l { my %h{Any}; %h{.key} = .value for $l.list;
    ('elems' => equal(%h.elems, $l.map(*.key).unique.elems), 'values' => so(@keys.map(-> $k { (%h{$k} // Nil) === (model-get($l.list, $k) // Nil) }).all),
     'exists' => so(@keys.map(-> $k { (%h{$k}:exists) === ?$l.first({ .key === $k }) }).all)) };
law 'the keys come back as they went in, types and all', @lists, -> $l { my %h{Any}; %h{.key} = .value for $l.list;
    ('keys' => alike(%h.keys.map(*.WHICH.Str).sort.List, $l.map(*.key).unique.map(*.WHICH.Str).sort.List), 'pairs' => so(%h.pairs.map({ %h{.key} === .value }).all),
     'kv' => so(%h.kv.map(-> $k, $v { %h{$k} === $v }).all), 'values' => alike(%h.values.sort.List, %h.keys.map({ %h{$_} }).sort.List)) };
law 'assigning pairs, a flat list, or one by one gives the same hash', @lists, -> $l { my %a{Any}; %a{.key} = .value for $l.list; my %b{Any} = $l.list; my %c{Any} = $l.map({ |(.key, .value) });
    ('pairs' => equal(%b.elems, %a.elems) && so(%a.kv.map(-> $k, $v { %b{$k} === $v }).all), 'flat' => equal(%c.elems, %a.elems) && so(%a.kv.map(-> $k, $v { %c{$k} === $v }).all)) };
law 'an object is found by itself, not by one like it', (1 .. 10).list, -> $n { my class A { has $.n }; my $a = A.new(:$n); my $b = A.new(:$n); my %h{Any}; %h{$a} = 1;
    ('itself' => %h{$a} == 1, 'another' => !(%h{$b}:exists), 'key' => %h.keys[0] === $a, 'two' => do { %h{$b} = 2; %h.elems == 2 && %h{$a} == 1 }) };
law 'deleting a key removes that key only', pairs-of(@lists, @keys, :n(150)), -> $l, $k { my %h{Any} = $l.list; my $n = %h.elems; my $was = %h{$k}:exists; my $v = %h{$k}; my $gone = %h{$k}:delete;
    ('value' => !$was || $gone === $v, 'gone' => !(%h{$k}:exists), 'elems' => equal(%h.elems, $n - $was)) };

# Typed keys and values.
law 'a key of another type is refused, for reading and for writing', ('a', 1.5, 2e0, Any), -> $k { my %h{Int}; %h{1} = 1;
    ('write' => throws-a({ %h{$k} = 1 }), 'read' => throws-a({ my $x = %h{$k}; $x }), 'bind' => throws-a({ %h{$k} := 1 }), 'push' => throws-a({ %h.push: $k => 1 }), 'unchanged' => equal(%h.elems, 1)) };
law 'a value of another type is refused, and nothing is stored', ('a', 1.5, 2e0), -> $v { my Int %h{Rat}; %h{0.5} = 1;
    ('write' => throws-a({ %h{0.5} = $v }), 'bind' => throws-a({ %h{0.5} := $v }), 'kept' => equal(%h{0.5}, 1), 'elems' => equal(%h.elems, 1)) };
law 'an Int-keyed hash is the plain hash with its keys as Ints', @ints, -> $l { my %h{Int} = $l.list; my %p = $l.list;
    ('elems' => equal(%h.elems, %p.elems), 'types' => so(%h.keys.map({ $_.WHAT === Int }).all), 'values' => so(%h.kv.map(-> $k, $v { %p{$k} === $v }).all), 'sorted' => alike(%h.keys.sort.List, %p.keys.map(*.Int).sort.List)) };
law 'of and keyof are the types it was declared with', [1], -> $ { my Int %h{Rat}; my %g{Date}; ('of' => %h.of === Int, 'keyof' => %h.keyof === Rat && %g.keyof === Date, 'type' => %h ~~ Hash[Int, Rat] && %h ~~ Associative) };
law 'a coercion as the key type turns keys into its type', (-20 .. 20).list, -> $i { my %h{Int(Str)}; %h{~$i} = 7; ('value' => equal(%h{$i}, 7), 'key' => same(%h.keys[0], $i), 'bad' => throws-a({ %h<a> = 1 }, X::Str::Numeric)) };
law 'type objects can be keys of a hash of Any or Mu', [1], -> $ { my %h{Mu}; %h{Mu} = 1; %h{Any} = 2; %h{Int} = 3; %h{Str} = 4; my %g{Any}; %g{Any} = 5; my $mu := Mu;
    ('values' => alike((%h{Mu}, %h{Any}, %h{Int}, %h{Str}), (1, 2, 3, 4)), 'elems' => equal(%h.elems, 4), 'exists' => (%g{Any}:exists) && !(%g{Int}:exists), 'Any refuses Mu' => throws-a({ %g{Mu.new} = 1 })) };

# Copies.
law 'assigned to a plain hash, the keys become strings', @lists, -> $l { my %o{Any} = $l.list; my %h = %o;
    ('type' => %h.WHAT === Hash, 'keys' => alike(%h.keys.sort.List, %o.keys.map(~*).unique.sort.List), 'strings' => so(%h.keys.map({ $_ ~~ Str }).all)) };
law 'clone is an equal hash of the same type, and then a separate one', @ints, -> $l { my %h{Int} = $l.list; my %c := %h.clone; my $n = %h.elems; my $same = %h.elems == %c.elems && so(%h.kv.map(-> $k, $v { %c{$k} === $v }).all); %c{100} = 1;
    ('type' => %c.WHAT === %h.WHAT, 'equal' => $same, 'separate' => equal(%h.elems, $n) && equal(%c.elems, $n + 1)) };
law 'new on an object hash gives an empty one of that type', [1], -> $ { my Int %h{Rat} = 0.5 => 1; my $n := %h.new; $n.WHAT === %h.WHAT && equal($n.elems, 0) && throws-a({ $n<a> = 1 }) };
law 'a list that holds an object hash spreads it in a hash assignment', @ints, -> $l { my %h{Int} = $l.list; my %a = (%h,); my %b = |%h; my %want = %h; ('(%h,)' => alike(%a, %want), 'context' => alike(%(%h,), %want)) };
law '.raku of an object hash evaluates to an equal one', @ints.head(30).List, -> $l { my %h{Int} = $l.list; my $e := EVAL(%h.raku); ('type' => $e.WHAT === %h.WHAT, 'equal' => $e eqv %h) };
law 'eqv of object hashes ignores the order of insertion', @ints, -> $l { my @u = $l.unique(:as(*.key)); my %a{Int} = @u; my %b{Int} = @u.reverse; ?(%a eqv %b) };
law 'an object hash that holds itself can be written out', <Str gist raku>, -> $m { my %h{Any}; %h<a> = %h; %h."$m"() ~~ Str };
law 'push gathers repeated keys', @ints, -> $l { my %h{Int}; %h.push: $_ for $l.list; my %m; %m{.key}.push(.value) for $l.list;
    ('elems' => equal(%h.elems, %m.elems), 'values' => so(%h.kv.map(-> $k, $v { $v.list.List eqv %m{$k}.List }).all)) };

# Several levels.
law ':exists through several levels, with lists of keys', triples-of((1, -9), (2, -9), (3, -9)), -> $a, $b, $c { my %h{Int} = 1 => { 2 => { 3 => 42 } };
    ('one' => (%h{$a; $b; $c}:exists) === ($a == 1 && $b == 2 && $c == 3), 'lists' => alike((%h{1; 2, $b; 3, $c}:exists).List, ((2, $b) X (3, $c)).map(-> ($x, $y) { $x == 2 && $y == 3 }).List)) };

done-laws;
