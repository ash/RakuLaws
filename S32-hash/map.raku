# Laws behind roast/S32-hash/map.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Hashes are generated as lists of pairs with different keys, so that a domain value is
# written the same way on every implementation; a law makes its hash from the list.
my @pool = <a b c d e f g ab cd Z>;
sub pair-list($max = 7) { my @k = @pool; my @p; for ^rnd($max + 1) { last unless @k; @p.push: @k.splice(rnd(+@k), 1)[0] => rnd(21) - 10 }; @p.item }
my @hashes = flat [].item, [a => 1].item, [a => 1, b => 2].item, (^150).map({ pair-list });

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

sub sorted($pairs) { $pairs.sort({ .key.Str }).List }

law 'a Map made from a hash holds its pairs',     @hashes, -> $ps { my %h = @$ps; my $m = %h.Map;
    ('type' => $m.WHAT === Map, 'pairs' => alike(sorted($m.pairs), sorted(%h.pairs)), 'eqv' => alike($m, Map.new(@$ps)), 'elems' => equal($m.elems, +%h)) };
law 'Map.new takes a list of pairs, pairs, or keys and values', @hashes, -> $ps { my $m = Map.new(@$ps);
    ('slip' => alike(Map.new(|@$ps), $m), 'kv' => alike(Map.new($ps.map({ |(.key, .value) })), $m), 'List' => alike(Map.new($ps.List), $m),
     'coerce' => alike($ps.Map, $m)) };
law 'a Map and back is the hash',                 @hashes, -> $ps { my %h = @$ps; my $back = %h.Map.Hash; alike($back, %h) && $back.WHAT === Hash };
law 'the Map of a Map is itself, and so is its clone', @hashes, -> $ps { my $m = Map.new(@$ps); $m.Map === $m && alike($m.clone, $m) };
law 'a Map as a number is how many pairs it has', @hashes, -> $ps { my $m = Map.new(@$ps);
    ('Int' => $m.Int === $ps.elems, '+' => +$m === $ps.elems, 'elems' => $m.elems === $ps.elems, 'Bool' => ?$m === ?$ps.elems) };
law 'a Map reads as the hash reads',              @hashes, -> $ps { my %h = @$ps; my $m = %h.Map; my @k = %h.keys; my @all = flat @k, 'zz';
    ('values' => so all(@k.map({ $m{$_} === %h{$_} })), 'exists' => so all(@all.map({ ($m{$_}:exists) === (%h{$_}:exists) })),
     'slice' => alike($m{@k}.List, %h{@k}.List), 'keys' => alike($m.keys.sort.List, %h.keys.sort.List),
     'kv' => alike($m.kv.List, $m.pairs.map({ |(.key, .value) }).List), 'p' => alike(($m{@all}:p).List, (%h{@all}:p).List),
     'missing' => !$m<zz>.defined) };
law 'a key that is not a string is looked up by its string', (|(-5 .. 5), 42).List, -> $n { my $m = Map.new((~$n => 'found', 'x' => 1));
    $m{$n} === 'found' && $m{$n + 0.0} === 'found' && ($m{$n}:exists) };
law 'a Map cannot be assigned to, at a key that is there or one that is not', @hashes, -> $ps { my $m = Map.new(@$ps, 'here' => 1);
    ('existing' => dies-with(Exception, { $m<here> = 2 }), 'new' => dies-with(Exception, { $m<nowhere> = 2 }),
     'delete' => dies-with(Exception, { $m<here>:delete }), 'unchanged' => alike($m, Map.new(@$ps, 'here' => 1))) };
law 'a Map cannot be bound into',                 @hashes, -> $ps { my $m := Map.new(@$ps, 'here' => 1);
    dies-with(X::Bind, { $m<here> := 10 }) };
law 'a variable declared is Map is a Map and takes no second assignment', @hashes, -> $ps { my %m is Map = @$ps;
    ('type' => %m.WHAT === Map, 'eqv' => alike(%m, Map.new(@$ps)), 'again' => dies-with(Exception, { %m = b => 666 }), 'key' => dies-with(Exception, { %m<a> = 666 })) };
law 'the values of a Map have no containers, those of a Hash have', @hashes.grep(*.elems).list, -> $ps { my %h = @$ps; my $m = %h.Map; my $k = $ps[0].key;
    %h{$k}.VAR.WHAT === Scalar && $m{$k}.VAR.WHAT === Int };
law 'a hash inside a Map can still be changed',   @hashes, -> $ps { my %m is Map = a => %( @$ps ); my $which = %m.WHICH;
    %m<a><new> = 666; %m<a><new> === 666 && %m.WHICH === $which && +%m<a> == $ps.elems + 1 };
law 'an object hash goes into a Map under the strings of its keys', (1 .. 6).list, -> $n { my %h{Any} = (^$n).map({ $_ => $_ * 2 }); my %m is Map = %h, 'a' => 42;
    alike(sorted(%m.pairs), sorted(((^$n).map({ ~$_ => $_ * 2 }), 'a' => 42).flat)) };
law 'Map.new with named arguments only',          [1], -> $ { alike(Map.new(:42a, :666b), Map.new((:42a, :666b))) };
law 'the type objects coerce to type objects',    [1], -> $ { Hash.Map === Map && Map.Hash === Hash && alike(Map.new.Hash, Hash.new) };
law 'map with a type object for the code dies',   @hashes, -> $ps { my %h = @$ps; dies-with(Exception, { %h.map(Hash).eager }) };
law 'the gist of a Map shows its first hundred pairs, sorted', (0, 1, 5, 99, 100, 101, 102, 250).list, -> $n { my $m = Map.new((^$n).map({ $_ => $_ + 1 }));
    same-str($m.gist, 'Map.new((' ~ (flat $m.sort.head(100).map(*.gist), ($n > 100 ?? '...' !! Empty)).join(', ') ~ '))') };
law 'a Map passes its pairs as named arguments',  int-lists(:n(40)), -> $l { my class C { has Int @.a; has @.b }; my %args = a => $l.List, b => [@$l];
    my $c = C.new(|%args.Map); alike($c.a.List, $l.List) && alike($c.b, [@$l]) };

done-laws;
