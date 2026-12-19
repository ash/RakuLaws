# Laws behind roast/S02-types/pair.t and nested_pairs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words  = words-domain(:n(60));
my @values = flat ints(:n(20)), rats(:n(10)), strings(:n(20)), True, False;
my @kv     = pairs-of(@words, @values, :n(300));
my @idents = <a b foo bar-baz x1 key value Ünï>;

law 'a Pair holds its key and its value',      @kv, -> $k, $v { my $p = $k => $v; $p ~~ Pair && same($p.key, $k) && same($p.value, $v) };
law 'Pair.new and => agree',                   @kv, -> $k, $v { alike(Pair.new($k, $v), $k => $v) && alike(Pair.new(key => $k, value => $v), $k => $v) };
law 'kv, keys, values, pairs of a Pair',       @kv, -> $k, $v { my $p = $k => $v;
    ('kv' => alike($p.kv.List, ($k, $v)), 'keys' => alike($p.keys.List, ($k,)), 'values' => alike($p.values.List, ($v,)), 'pairs' => alike($p.pairs.List, ($p,)),
     'elems' => 2 == $p.kv.elems) };
law 'antipair swaps, twice gives the pair back', @kv, -> $k, $v { my $p = $k => $v;
    alike($p.antipair, $v => $k) && alike($p.antipair.antipair, $p) };
law 'invert of a Pair is its antipair in a list', @kv, -> $k, $v { alike(($k => $v).invert.List, ($v => $k,)) };
law 'a Pair is subscripted as a one-key hash', triples-of(@words, @values, @words), -> $k, $v, $other { my $p = $k => $v;
    ('own' => same($p{$k}, $v), 'exists' => ($p{$k}:exists), 'other' => ($k eq $other || !($p{$other}:exists) && !$p{$other}.defined)) };
law 'pairs compare by key, then by value',     pairs-of(@kv, @kv), -> $p, $q { my ($a, $b) = ($p[0] => $p[1]), ($q[0] => $q[1]);
    ($a cmp $b) === (($p[0] cmp $q[0]) || ($p[1] cmp $q[1])) };
law 'pairs of the same parts are eqv; a pair is === itself', @kv, -> $k, $v { my $p = $k => $v; (($k => $v) eqv ($k => $v)) && $p === $p };
law 'pairs with different values differ',      @kv, -> $k, $v { !(($k => $v) eqv ($k => [$v])) && !(($k => $v) eqv ($k ~ 'x' => $v)) };
law 'Pair.raku round trips',                   @kv, -> $k, $v { use MONKEY-SEE-NO-EVAL; alike(EVAL(($k => $v).raku), $k => $v) };
law 'gist and Str of a Pair',                  pairs-of(@words, ints(:n(30))), -> $k, $v {
    same-str(($k => $v).gist, "$k => $v") && same-str(($k => $v).Str, "$k\t$v") };
law 'a Pair is true whatever it holds',         @kv, -> $k, $v { ($k => $v).Bool === True && ?($k => $v) };
law 'the colon forms are pairs',               (0 .. 40).list, -> $n { my $x = $n;
    (':k(v)' => alike((:foo($n)), (foo => $n)), ':k' => alike((:foo), (foo => True)), ':!k' => alike((:!foo), (foo => False)),
     ':$x' => alike((:$x), (x => $n)), ':k<v>' => alike((:foo<bar>), (foo => 'bar')), ':k[..]' => alike((:foo[$n, 1]), (foo => [$n, 1])),
     ':k{..}' => alike((:foo{ a => $n }), (foo => { a => $n })), ':42k' => alike((:42foo), (foo => 42)), '<>' => alike((:foo<a b>), (foo => <a b>))) };
law ':name written out by EVAL is name => True', @idents, -> $id { use MONKEY-SEE-NO-EVAL;
    alike(EVAL(":$id"), $id => True) && alike(EVAL(":!$id"), $id => False) && alike(EVAL(":{$id}(7)"), $id => 7) && alike(EVAL("$id => 7"), $id => 7) };
law 'the left side of => is quoted when an identifier', @idents, -> $id { use MONKEY-SEE-NO-EVAL; same(EVAL("($id => 1).key"), $id) };
law 'a Pair value is a container only when it was given one', (0 .. 20).list, -> $n { my $v = $n; my $p = k => $v; $p.value = $n + 1;
    ('writes through' => equal($v, $n + 1), 'literal is fixed' => !(try { (k => $n).value = 1; 1 }), 'key is fixed' => !(try { $p.key = 'z'; 1 })) };
law 'freeze cuts the value off its variable',  (0 .. 20).list, -> $n { my $v = $n; my $p = k => $v; $p.freeze; $v = 99;
    equal($p.value, $n) && !(try { $p.value = 1; 1 }) };
law '=> is right associative: a => b => c nests', triples-of(@words, @words, @values), -> $a, $b, $c { my $p = $a => $b => $c;
    same($p.key, $a) && alike($p.value, $b => $c) && same($p.value.value, $c) };
law 'a pair as a key is a pair, not a nested one', triples-of(@words, @words, @values), -> $a, $b, $c { my $p = ($a => $b) => $c;
    alike($p.key, $a => $b) && same($p.value, $c) && same($p.key.key, $a) };
law 'a list of pairs makes a hash with those keys', lists-of(@words, :n(60)), -> $l { my %h = $l.map({ $_ => .chars });
    alike(%h.keys.sort.List, $l.unique.sort.List) && so %h.pairs.map({ .value == .key.chars }).all };
law 'a hash gives pairs that make the same hash', lists-of(@words, :n(60)), -> $l { my %h = $l.map({ $_ => .uc }); my %g = %h.pairs; alike(%g, %h) };
law 'a Pair passed in parentheses or quoted is positional, a bare one is named', @kv, -> $k, $v {
    my sub f(*@p, *%n) { (@p.elems, %n.elems) }
    alike(f(($k => $v)), (1, 0)) && alike(f("a" => $v), (1, 0)) && alike(f(a => $v), (0, 1)) && alike(f(|($k => $v)), (0, 1)) && alike(f(:a($v)), (0, 1)) };
law 'Pair.ACCEPTS asks the method named by the key', ints(:n(40)), -> $x { ($x ~~ :defined) && (($x ~~ :so) === ?$x) && (($x ~~ :!so) === !$x) };
law 'Pair.clone is an equal pair',             @kv, -> $k, $v { alike(($k => $v).clone, $k => $v) };
law 'Pair.Hash and .Map and .List',            @kv, -> $k, $v { my $p = $k => $v;
    ('Hash' => alike($p.Hash, %($k => $v)), 'Map' => alike($p.Map, Map.new(($k => $v))), 'elems' => 1 == $p.Hash.elems) };

table 'pair-gist', (1 => 2, 'a' => 'b', (1 => 2) => 3, 1 => 2 => 3, 'k' => Any, 'k' => (1, 2), 'k' => [1, 2], Any => 1, 1.5 => 2e0), -> $p { $p.gist ~ ' | ' ~ $p.raku };

done-laws;
