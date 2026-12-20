# Laws behind roast/S09-hashes/objecthash.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Keys that a plain hash would mix up: an object hash tells them apart by ===.
my @keys   = 1, '1', 1.0, 1e0, True, 'True', 0, '0', 0.0, False, '', 2, 5/2, 2.5e0, <1>, 1+0i;
my @lists  = (^120).map({ (^rnd(9)).map(-> $ { my $k = one-of(@keys); $k => rnd(100) }).eager.List.item }).List;
my @ints   = (^100).map({ (^rnd(9)).map(-> $ { my $k = rnd(11) - 5; $k => rnd(100) }).eager.List.item }).List;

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

# Keys for two to four levels, one key or a list of them at each. A missing key stands only where no list follows:
# whether it then answers once or for each combination is not specified.
my @key-lists = (^120).map({ my $n = 2 + rnd(3); my @l = (^$n).map(-> $i { rnd(2) ?? $i + 1 !! (^(1 + rnd(3))).map({ $i + 1 }).List }); my $last = (^$n).first({ @l[$_] ~~ List && @l[$_].elems > 1 }, :end) // 0; my $at = $last + rnd($n - $last);
    @l[$at] = @l[$at] ~~ List ?? (|@l[$at].list, -9) !! -9 if rnd(2) && ($at > $last || @l[$at] ~~ List); @l.List }).List;
sub as-is($x) { $x ~~ List ?? $x.list !! $x }
sub there(@path) { my $at = { 1 => { 2 => { 3 => 42 } } }; for @path -> $k { return False unless $at ~~ Associative && ($at{$k}:exists); $at = $at{$k} }; True }
sub asked(%a, @l) { given +@l { when 2 { %a{as-is(@l[0]); as-is(@l[1])}:exists }; when 3 { %a{as-is(@l[0]); as-is(@l[1]); as-is(@l[2])}:exists }; when 4 { %a{as-is(@l[0]); as-is(@l[1]); as-is(@l[2]); as-is(@l[3])}:exists } } }
law ':exists with a list at any level answers for every combination, with single keys once', (|((1, 2, 3), (1, 2, 3, 4), (-9, 2, 3), (1, -9, 3), (1, 2, -9), ((1, 1), 2, 3), ((1, -9), 2, 3), (1, (2, -9), 3), ((1, 1), (2, 2), (3, 3)), (1, (1, 2, 3))), |@key-lists).List, -> @levels { my $one = so(@levels.map(* !~~ List).all); my @paths = [X] @levels.map({ as-is($_).List }); my @want = @paths.map({ there(.List) });
    my %p = 1 => { 2 => { 3 => 42 } }; my %o{Any} = 1 => { 2 => { 3 => 42 } }; my $p = asked(%p, @levels); my $o = asked(%o, @levels); $one ?? alike($p, @want[0]) && alike($o, @want[0]) !! ('plain' => alike($p.List, @want.List), 'object hash' => alike($o.List, @want.List)) };
law 'a bound value is stored, and is the variable', pairs-of((1/5, 1/2, 3/4), (3, 8), :n(6)), -> $k, $v { my Int %h{Rat} = 1/2 => 1; my Int $x = $v; %h{$k} := $x; my $n = %h.elems; my $got = %h{$k}; $x = 99; ('stored' => equal($got, $v), 'elems' => equal($n, $k == 1/2 ?? 1 !! 2), 'the variable' => equal(%h{$k}, 99)) };
law 'push into a typed hash checks the key, the value, and the array it would have to make', [1], -> $ { my Int %h{Rat} = 0.5 => 1; my %a{Rat};
    ('a second value' => throws-a({ %h.push: 0.5 => 2 }), 'a new key' => do { %h.push: 0.9 => 3; equal(%h{0.9}, 3) }, 'another key type' => throws-a({ %h.push: 1 => 3 }), 'another value type' => throws-a({ %h.push: 1.1 => 0.2 }), 'kept' => equal(%h{0.5}, 1), 'without a value type' => do { %a.push: 0.5 => 1; %a.push: 0.5 => 2; alike(%a{0.5}.List, (1, 2)) }) };
law 'an empty hash lists as nothing', [1], -> $ { (my %h1).list.elems == 0 && (my %h2{Any}).list.elems == 0 && (my Int %h3).list.elems == 0 && (my Int %h4{Int}).list.elems == 0 && do { my %h{Any} = 1 => 2; %h{1}:delete; %h.list.elems == 0 } };
law '{*} of an object hash is all its values, type objects as keys too', @lists, -> $l { my %h{Mu} = $l.list; %h{Mu} = 1001; %h{Any} = 1002; alike(%h{*}.sort.List, (1001, 1002, |%h.keys.grep(*.defined).map({ %h{$_} })).sort.List) };
law 'the same text with different roles mixed in is a different key each time', strings(:n(20)), -> $s { my $r1 = role { method foo() { 5 } }; my $r2 = role { method foo() { 7 } }; my %h{Any}; %h{$s but $r1} = 9; %h{$s but $r2} = 11; %h{$s} = 1; ('three keys' => equal(%h.elems, 3), 'what they are' => alike(%h.keys.map({ .?foo // 0 }).sort.List, (0, 5, 7)), 'the plain one' => equal(%h{$s}, 1)) };

# The programs of Roast, with their values.
sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }
law 'keys, values, kv and pairs of a hash from Rat to Int', [1], -> $ { my Int %h{Rat}; %h{0.5} = 1; %h{0.3} = 2; my $two = %h.elems; my $keys = %h.keys.sort.join(','); my $values = ~%h.values.sort; my $kv = %h.kv.list[0, 1].map({ .WHAT }).List; my $pair = %h.pairs.list[0]; %h{0.2} := 3;
    ('elems' => equal($two, 2), 'keys' => same-str($keys, '0.3,0.5'), 'values' => same-str($values, '1 2'), 'kv' => $kv eqv (Rat, Int), 'pairs' => $pair.key.WHAT === Rat && $pair.value.WHAT === Int, 'elems after a binding' => equal(%h.elems, 3), 'key' => throws-a({ %h{2} = 3 }) && throws-a({ %h{3} := 3 }) && throws-a({ %h.push: 1 => 3 }), 'value' => throws-a({ %h{0.5} = 0.2 }) && throws-a({ %h{0.2} := 'a' }) && throws-a({ %h{2} = 0.5 })) };
law 'the values of other programs about object hashes', (
    ('class A1 { method Str() { "foo" } }; my $a = A1.new; my %h{Any}; %h{$a} = "blubb"; (%h{$a}, %h{A1.new}.defined, %h.keys.list[0] === $a)', ('blubb', False, True)), ('my %h{Int}; %h{2} = 3; %h{1 + 1}', 3), ('my %h{Any}; %h = 1, 2; %h.keys.list[0] === 1', True), ('my %h{Mu}; %h{Mu} = 2; %h{Any} = 3; (%h{Mu}, %h{Any}, %h{*}.sort.join(","))', (2, 3, '2,3')),
    ('my %h{Any}; %h{Any} = 1; %h{Any}:exists', True), ('my %h = my %x{Date}; %h.elems', 0), ('my %h{Any}; my %i := %h.new; my %j := %h.clone; (%i.WHAT === %h.WHAT, %j.WHAT === %h.WHAT)', (True, True)), ('my %*a{Int}; %*a{5} = 6; (%*a.keys[0].WHAT === Int, %*a{5})', (True, 6)),
    ('my %a{Mu} = :42a, :666b, :137c; my %b := %a.clone; %b<c> = 256; (%a eqv (my %{Mu} = :42a, :666b, :137c), %b eqv (my %{Mu} = :42a, :666b, :256c))', (True, True)), ('my %i = foo => True, bar => True; my %t{Any} = %i; my %c = (%t,); (%c eqv %i, %(%t,) eqv %i)', (True, True))), -> $program, $want { alike(got($program), $want) };
law 'a slice of the keys Mu and Any gives the two values', [1], -> $ { alike(got('my %h{Mu}; %h{Mu} = 2; %h{Any} = 3; %h{ Mu, Any }.join(",")'), '2,3') };
law ':exists of three levels in a plain hash, with the lists of Roast', (('1;2', True), ('1;2;3', True), ('1;2;3;4', False), ('-99;2;3', False), ('1;-99;3', False), ('1;2;-99', False), ('1,1;2;3', (True, True)), ('1;2,2;3', (True, True)), ('1;2;3,3', (True, True)), ('1,-99;2;3', (True, False)), ('1;2,-99;3', (True, False)), ('1;2;3,-99', (True, False)),
    ('1,1;2,2;3', True xx 4), ('1,1;2;3,3', True xx 4), ('1;2,2;3,3', True xx 4), ('1,1;2,2;3,3', True xx 8), ('1;1..3', (False, True, False))).map({ (.[0], .[1] ~~ Bool ?? .[1] !! .[1].List).item }).List, -> $keys, $want { alike(got("my \%a = 1 => \{2 => \{3 => 42}}; \%a\{$keys}:exists"), $want) };

done-laws;
