# Laws behind roast/S32-hash/iterator.t, kv.t, map.t, pairs.t, perl.t, slice.t and adverbs.t
# (reading a hash in every way, binding to a slice, typed and object hashes)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Hashes are generated as lists of pairs with different keys, so that a domain value is
# written the same way on every implementation; a law makes its hash from the list.
my @names = <a b c d e f g ab cd Z>;
my @hashes = [a => 1].item, [a => 1, b => 2].item, |(^40).map({ my @k = @names.grep({ rnd(2) }) || ('q',); [@k.map({ $_ => rnd(21) - 10 })].item }), ['a' .. 'z' Z=> 1 .. 26].item;

# ---- every way to read an iterator to its end ----

sub all-ways(&it, $k) { my sub until-end(&step) { my @g; my $n = 0; Nil until step(@g) =:= IterationEnd || $n++ > 99; @g.List };
    my @one; { my $i = it(); loop { my \v = $i.pull-one; last if v =:= IterationEnd || @one > 99; @one.push(v) } }; my $n = +@one; 
    my $count = { my $i = it(); my $c = 0; $c++ while $i.skip-one && $c < 99; $c }(); my $left = { my $i = it(); $i.skip-at-least($n - 1); my \v = $i.pull-one; v eqv @one[$n - 1] && $i.pull-one =:= IterationEnd }();
    'pull-one' => @one.List, 'push-exactly' => { my $i = it(); until-end(-> @g { $i.push-exactly(@g, $k) }) }(), 'push-at-least' => { my $i = it(); until-end(-> @g { $i.push-at-least(@g, $k) }) }(), 'push-all' => { my $i = it(); my @g; $i.push-all(@g); @g.List }(),
    'push-until-lazy' => { my $i = it(); my @g; $i.push-until-lazy(@g); @g.List }(), 'count' => ($count == $n ?? @one.List !! $count), 'last' => ($left ?? @one.List !! False), 'sink-all' => (it().sink-all =:= IterationEnd ?? @one.List !! False) }
my %made = 'Hash' => { my % = @$_ }, 'Hash{Any}' => { my %{Any} = @$_ }, 'Hash[Int]' => { my Int % = @$_ }, 'Hash[Int,Any]' => { my Int %{Any} = @$_ }, 'Map' => { Map.new(@$_) };
my %read = self => (*.self, { $_ }), pairs => (*.pairs, { $_ }), kv => (*.kv, { |(.key, .value) }), keys => (*.keys, { .key }), values => (*.values, { .value }), antipairs => (*.antipairs, { .value => .key }), invert => (*.invert, { .value => .key });
law 'a hash and its keys, values, kv, pairs, antipairs and invert give the same things by every method of their iterators', (%made.keys.sort X %read.keys.sort).map({ |(^3).map(-> $ { (.[0], .[1], one-of(@hashes), one-of((1, 2, 3, 5, 30).List)) }) }).List, -> $kind, $what, $ps, $k { my \h = %made{$kind}($ps); my &ask = %read{$what}[0]; my &shape = %read{$what}[1];
    my %in = @$ps; my @order = h.keys.List; my @e = @order.map(-> $x { $x => %in{$x} }).map(&shape); my @bad = all-ways({ ask(h).iterator }, $k).grep({ !(.value eqv @e.List) }); my $whole = alike(@order.sort.List, $ps.map(*.key).sort.List);
    ('each once' => $whole, 'every way' => !@bad || Mismatch.new(got => @bad[0], want => @e.List)) };
law 'an iterator that has gone past one thing goes on with the next', (%made.keys.sort X %read.keys.sort X (False, True)).map({ (.[0], .[1], .[2], one-of(@hashes)) }).List, -> $kind, $what, $skip, $ps { my \h = %made{$kind}($ps); my &ask = %read{$what}[0]; my @e = ask(h).List; my $i = ask(h).iterator; $skip ?? $i.skip-one !! $i.pull-one; my @rest; $i.push-all(@rest); alike(@rest.List, @e.skip.List) };

# ---- the elements themselves ----

my @three = |(^40).map({ (<a b c d e f g>.sort({ rnd(1000) }).head(1 + rnd(4)).eager.List, rnd(6)) });
law 'a slice bound to values: each key to its value, a key without one undefined', @three, -> @k, $n { my %h = <a b c d e f g> Z=> 1 .. 7; my @v = (101 ..^ 101 + $n).List; try { %h{@k} := @v.List }; my %in = <a b c d e f g> Z=> 1 .. 7;
    ('bound' => !(^@k).grep(-> $i { $i < $n ?? %h{@k[$i]} !=== @v[$i] !! %h{@k[$i]}.defined }), 'others' => !<a b c d e f g>.grep(-> $x { !@k.grep($x) && %h{$x} !=== %in{$x} })) };
law 'a slice bound to variables: a key and its variable are one', ((^6) X (^6)).grep({ .[0] != .[1] }).map({ (<a b c d e f>[.[0]], <a b c d e f>[.[1]]) }).List, -> $p, $q { my %h = :1a, :2b, :3c; my $x = 'X'; my $y = 'Y'; %h{$p, $q} := ($x, $y); my $read = %h{$p} eq 'X' && %h{$q} eq 'Y'; $x = 'XX'; $y = 'YY'; my $out = %h{$p} eq 'XX' && %h{$q} eq 'YY'; %h{$p} = 'P'; %h{$q} = 'Q';
    ('read' => $read, 'variable to key' => $out, 'key to variable' => $x eq 'P' && $y eq 'Q') };
law 'kv gives the elements of an array, the value of a Pair and the values of a hash to assign to', (@hashes X (1, 100)).map({ (.[0], .[1]) }).List, -> $ps, $add { my @v = $ps.map(*.value); my @a = @v; my %h = @$ps; my $p = Pair.new('k', my $ = @v[0]);
    for @a.kv -> $i, $x is rw { $x += $add }; for %h.kv -> $k, $x is rw { $x += $add }; for $p.kv -> $k, $x is rw { $x += $add }; ('array' => alike(@a, [@v.map({ $_ + $add })]), 'hash' => alike(%h, %( $ps.map({ .key => .value + $add }) )), 'pair' => $p.value === @v[0] + $add) };

# ---- keys and values of other types ----

my @lists = $(1, 2, 3), $(1, 2), $(1,), $(), $('a', 'b'), $((1, 2), 3), $('1 2 3',);
law 'a list in a scalar is one key of an object hash', pairs-of(@lists, @lists, :n(60)), -> $k, $other { my %h{Any}; my $key = $k; %h{$key} = 42; my @seen = %h.elems, %h{$key}, %h{$key}:exists; my $same = $k.raku eq $other.raku || $k === $other; my $alias = $k; my $there = %h{$alias}:exists; my $gone = %h{$key}:delete;
    ('one element' => alike(@seen, [1, 42, True]), 'same list' => $there, 'deleted' => $gone === 42 && %h.elems == 0) };
law 'a Map made from a hash of objects and pairs has them all, its keys strings', (@hashes X (True, False)).map({ (.[0], .[1]) }).List, -> $ps, $first { my %h{Any} = $ps.map({ .value => .key }); my %m is Map = |($first ?? ((a => 42), %h) !! (%h, a => 42)); my %e; %e{~.key} = .value for $ps.map({ .value => .key }); %e<a> = 42;
    ('pairs' => alike(%m.sort(*.key).List, %e.sort(*.key).List), 'Map' => %m ~~ Map && %m !~~ Hash, 'keys' => so %m.keys.all ~~ Str) };
my @wrong = 'b', 1.5, 2e0, [1], Str, (1 => 2);
law 'a hash of Int refuses another value when made, assigned and bound, and keeps what it had', @wrong.map({ [$_] }).List, -> $box { my $v := $box[0]; my %h := Hash[Int].new; %h<k> = 1; my $m = exception-of({ Hash[Int].new('a', $v) }); my $a = exception-of({ %h<a> = $v }); my $o = exception-of({ %h<k> = $v }); my $b = exception-of({ %h<a> := $v });
    ('made' => $m ~~ X::TypeCheck, 'assigned' => $a ~~ X::TypeCheck, 'over' => $o ~~ X::TypeCheck, 'bound' => $b.defined, 'kept' => %h.elems == 1 && %h<k> === 1) };

# ---- pairs ----

law 'a Pair as a string is its key, a tab, and its value', (('a', '', 'b c', 0, 1.5, True) X ('b', '', 42, -1, 2.5, False, 'x y')).List, -> $k, $v { my $p = $k => $v; my $q = Pair.new($k, $v); my $want = $k.Str ~ chr(9) ~ $v.Str; ('~' => same-str(~$p, $want), 'Str' => same-str($q.Str, $want), 'join' => same-str(($p, $q).join(','), $want ~ ',' ~ $want)) };
my @drawn = (^80).map({ (^(1 + rnd(8))).map({ Pair.new(one-of(<a b c>), rnd(4)) }).eager.List });
law 'pairs sort by key and then by value', @drawn, -> $ps { my @all = (<a b c> X (^4)).map({ .[0] => .[1] }); my @want = @all.map(-> $p { |($p xx +$ps.grep({ .key eq $p.key && .value == $p.value })) }); ('sort' => alike($ps.sort.List, @want.List), 'array' => alike([@$ps].sort.List, @want.List), 'with cmp' => alike($ps.sort({ $^a cmp $^b }).List, @want.List)) };
law 'the subs pairs, keys, values, kv and antipairs do of an array and a hash what the methods do', @hashes, -> $ps { my @v = $ps.map(*.value); my %h = @$ps; my @i = ^@v;
    ('pairs' => alike(pairs(@v).List, @i.map({ $_ => @v[$_] }).List) && alike(@v.pairs.List, @i.map({ $_ => @v[$_] }).List), 'keys' => alike(keys(@v).List, @i.List), 'values' => alike(values(@v).List, @v.List), 'kv' => alike(kv(@v).List, @i.map({ |($_, @v[$_]) }).List),
     'hash' => alike(pairs(%h).sort(*.key).List, $ps.sort(*.key).List) && alike(keys(%h).sort.List, $ps.map(*.key).sort.List) && alike(kv(%h).List, %h.keys.map({ |($_, %h{$_}) }).List)) };
law '.raku of a hash is its pairs by key, with its types before them if it has any', @hashes.grep(*.elems < 12).List, -> $ps { my %h = @$ps; my Int %i = @$ps; my Int %s{Str} = @$ps; my %a{Any} = @$ps; my $in = $ps.sort(*.key).map({ ":{.key}({.value})" }).join(', ');
    ('plain' => same-str(%h.raku, '{' ~ $in ~ '}'), 'typed' => same-str(%i.raku, "(my Int % = $in)"), 'keys too' => same-str(%s.raku, '(my Int %{Str} = ' ~ $in ~ ')'), 'any key' => same-str(%a.raku, '(my Any %{Any} = ' ~ $in ~ ')')) };

done-laws;
