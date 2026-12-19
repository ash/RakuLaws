# Laws behind roast/S02-types/hash.t, hash_ref.t, autovivification.t and catch_type_cast_mismatch.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @keys  = words-domain(:n(40));
my @klist = lists-of(@keys, :n(120));
my @with  = pairs-of(@klist, @keys, :n(300));
my @two   = pairs-of(@klist, @klist, :n(250));
sub hash-of($l) { my %h; %h{$l[$_]} = $_ for ^$l.elems; %h }

law 'a hash holds the last value given to each key', @klist, -> $l { my %h = hash-of($l);
    ('elems' => equal(%h.elems, $l.unique.elems), 'keys' => alike(%h.keys.sort.List, $l.unique.sort.List),
     'last' => so($l.unique.map({ my $k = $_; %h{$k} == $l.grep(* eq $k, :k).tail }).all)) };
law 'a list of pairs, a flat list and a hash of hashes give the same hash', @klist, -> $l { my @p = $l.kv.map(-> $i, $k { $k => $i });
    my %a = @p; my %b = @p.map({ |(.key, .value) }); my %c = %a; my %d = hash(@p); my $e = %(@p);
    alike(%b, %a) && alike(%c, %a) && alike(%d, %a) && alike($e, %a) && alike(%a, hash-of($l)) };
law 'an odd number of elements cannot make a hash', (0 .. 4).list, -> $n { !(try { my %h = (flat (^$n).map({ "k$_", $_ }), 'odd'); 1 }) };
law 'keys, values, kv and pairs go together',     @klist, -> $l { my %h = hash-of($l);
    ('kv' => alike(%h.kv.List, (%h.keys Z %h.values).flat.List), 'pairs' => alike(%h.pairs.List, (%h.keys Z=> %h.values).List),
     'elems' => equal(%h.keys.elems, %h.elems) && equal(%h.values.elems, %h.elems) && equal(+%h, %h.elems), 'Bool' => ?%h === (%h.elems > 0),
     'antipairs' => alike(%h.antipairs.map(*.antipair).List, %h.pairs.List), 'sub forms' => alike(keys(%h).List, %h.keys.List) && alike(values(%h).List, %h.values.List)) };
law 'h{k}, h<k> and :exists',                     @with,  -> $l, $k { my %h = hash-of($l); my $in = ?$l.grep(* eq $k);
    ('exists' => (%h{$k}:exists) === $in, '!exists' => (%h{$k}:!exists) === !$in, 'value' => ($in ?? %h{$k} ~~ Int:D !! %h{$k} === Any),
     'not vivified' => equal(%h.elems, $l.unique.elems), 'EXISTS-KEY' => %h.EXISTS-KEY($k) === $in, 'AT-KEY' => same(%h.AT-KEY($k), %h{$k})) };
law 'delete gives the value and removes the key', @with,  -> $l, $k { my %h = hash-of($l); my $was = %h{$k}; my $got = %h{$k}:delete;
    same($got, $was) && !(%h{$k}:exists) && equal(%h.elems, $l.unique.elems - ?$l.grep(* eq $k)) };
law 'a slice is the values at those keys; a deleted slice is gone', @two, -> $l, $ks { my %h = hash-of($l);
    my @want = $ks.map({ %h{$_} }); my @got = %h{$ks.list}; my @gone = %h{$ks.list}:delete;
    alike(@got.List, @want.List) && so($ks.map({ !(%h{$_}:exists) }).all) && equal(@gone.elems, $ks.elems) };
law ':k, :v, :kv and :p on a slice keep the keys that exist', @two, -> $l, $ks { my %h = hash-of($l); my @in = $ks.grep({ %h{$_}:exists });
    (':k' => alike((%h{$ks.list}:k).List, @in.List), ':v' => alike((%h{$ks.list}:v).List, @in.map({ %h{$_} }).List),
     ':p' => alike((%h{$ks.list}:p).List, @in.map({ $_ => %h{$_} }).List), ':kv' => equal((%h{$ks.list}:kv).elems, 2 * @in.elems),
     ':exists' => alike((%h{$ks.list}:exists).List, $ks.map({ %h{$_}:exists }).List)) };
law 'h{} and h{*} are all the values',            @klist, -> $l { my %h = hash-of($l); alike(%h{*}.List, %h.values.List) && alike(%h<>, %h) };
law 'keys are strings: a number and its string are one key', ints(:n(60)), -> $n { my %h; %h{$n} = 1; %h{~$n} = 2;
    %h.elems == 1 && %h{$n} == 2 && %h.keys[0] ~~ Str && same-str(%h.keys[0], ~$n) };
law 'an object hash tells keys apart by identity', (-20 .. 20).list, -> $n { my %h{Any}; %h{$n} = 1; %h{~$n} = 2; %h{$n + 0.0} = 3;
    %h.elems == 3 && %h{$n} == 1 && %h{~$n} == 2 && %h.keys.grep(Int).elems == 1 && :{ $n => 1 }.keys[0] ~~ Int };
law 'assignment copies, binding aliases',         @klist, -> $l { my %h = hash-of($l); my %copy = %h; my %alias := %h; %h<zzzz> = 1;
    !(%copy<zzzz>:exists) && (%alias<zzzz>:exists) && %alias =:= %h };
law 'a hash in a scalar is shared; {…} of it is a copy', @klist, -> $l { my %h = hash-of($l); my $ref = %h; $ref<zzzz> = 1; my $copy = { %h }; $copy<yyyy> = 2;
    (%h<zzzz>:exists) && !(%h<yyyy>:exists) && $ref ~~ Hash && equal($copy.elems, %h.elems + 1) };
law 'push to a hash gathers repeated keys in an array', @klist, -> $l { my %h; %h.push($_ => 1) for $l.list;
    so($l.unique.map({ my $k = $_; my $n = $l.grep(* eq $k).elems; $n == 1 ?? %h{$k} === 1 !! %h{$k} ~~ Array && %h{$k}.elems == $n }).all) };
law 'append to a hash does the same for lists of values', @klist, -> $l { my %h; %h.append($_ => (1, 2)) for $l.list;
    so($l.unique.map({ my $k = $_; %h{$k}.elems == 2 * $l.grep(* eq $k).elems }).all) };
law 'invert swaps keys and values; twice gives the hash back when values are distinct', @klist, -> $l { my %h = hash-of($l); my %i = %h.invert; my %back = %i.invert;
    equal(%i.elems, %h.elems) && alike(%back.keys.sort.List, %h.keys.sort.List) && so(%h.keys.map({ %back{$_} == %h{$_} }).all) };
law 'Hash.raku round trips; gist lists every key', @klist, -> $l { use MONKEY-SEE-NO-EVAL; my %h = hash-of($l);
    alike(EVAL(%h.raku), %h) && so(%h.keys.map({ %h.gist.contains($_) }).all) };
law 'eqv does not depend on insertion order',     @klist, -> $l { alike(hash-of($l.unique.reverse.List).keys.sort.List, hash-of($l.unique.List).keys.sort.List)
    && (%($l.unique.map({ $_ => 1 })) eqv %($l.unique.reverse.map({ $_ => 1 }))) };
law 'sort of a hash sorts its pairs by key',      @klist, -> $l { my %h = hash-of($l); alike(%h.sort.map(*.key).List, %h.keys.sort.List) && so(%h.sort.all ~~ Pair) };
law 'iterating a hash visits every pair once',    @klist, -> $l { my %h = hash-of($l); my @seen; for %h { @seen.push(.key) }; my @kv; for %h.kv -> $k, $v { @kv.push($k) };
    alike(@seen.sort.List, %h.keys.sort.List) && alike(@kv.sort.List, %h.keys.sort.List) && equal(%h.map({ 1 }).elems, %h.elems) };
law 'a value is a container: ++ and changes through values and pairs', @klist.grep(*.elems).list, -> $l { my %h = hash-of($l); my $sum = %h.values.sum;
    %h{$l[0]}++; $_++ for %h.values; .value++ for %h.pairs; equal(%h.values.sum, $sum + 1 + 2 * %h.elems) };
law 'a Map cannot be changed; a Hash made from it can', @klist.grep(*.elems).list, -> $l { my $m = Map.new(hash-of($l).pairs); my %h = $m; %h<zzzz> = 1;
    !(try { $m<zzzz> = 1; 1 }) && !(try { $m{$l[0]}:delete; 1 }) && alike($m.keys.sort.List, $l.unique.sort.List) && $m ~~ Map && $m !~~ Hash && %h ~~ Hash };
law 'grep, map, first and classify-style counting on pairs', @klist, -> $l { my %h = hash-of($l);
    equal(%h.grep(*.value %% 2).elems, %h.values.grep(* %% 2).elems) && alike(%h.map(*.key).sort.List, %h.keys.sort.List) && equal(%h.pairs.grep(*.value > 2).elems + %h.pairs.grep(*.value <= 2).elems, %h.elems) };
law 'a typed hash takes only its type',           @keys,  -> $k { my Int %h; %h{$k} = 1; my Str %s{Int};
    ('ok' => %h{$k} === 1, 'refuses' => !(try { %h{$k} = 'x'; 1 }), 'of' => %h.of === Int && %h{'none'} === Int, 'keyof' => %s.keyof === Int && !(try { %s{$k} = 'v'; 1 }),
     'plain' => (my %p).of === Mu && %p.keyof === Str(Any)) };
law 'a hash with a default gives it for a missing key, and after a delete', @keys, -> $k { my %h is default(42); my $seen = %h{$k}; %h{$k} = 1; my $set = %h{$k}; %h{$k}:delete;
    equal($seen, 42) && $set == 1 && %h.elems == 0 && equal(%h{$k}, 42) };

# Autovivification.
law 'writing through missing keys creates them; reading does not', pairs-of(@keys, @keys), -> $a, $b { my %h; my $r = %h{$a}{$b}; my $e = %h{$a}{$b}:exists;
    my $empty = %h.elems; %h{$a}{$b} = 1; my %g; %g{$a}[2] = 1; my %p; %p{$a}.push(3); my $s; $s{$a} = 1;
    ('read' => $empty == 0 && !$r.defined && !$e, 'write' => %h{$a} ~~ Hash && %h{$a}{$b} == 1 && %h.elems == 1, 'array' => %g{$a} ~~ Array && %g{$a}.elems == 3,
     'push' => %p{$a} ~~ Array && %p{$a}[0] == 3, 'scalar' => $s ~~ Hash && $s{$a} == 1) };
law 'binding to a missing key, and ++ on one, creates it', @keys, -> $k { my %h; %h{$k}++; %h{$k ~ 'x'} += 5; %h{$k ~ 'y'} ~= 'ab'; my %b; %b{$k} := my $v; $v = 7;
    %h{$k} == 1 && %h{$k ~ 'x'} == 5 && %h{$k ~ 'y'} eq 'ab' && %b{$k} == 7 };
law 'a hash item is not Positional, an array item not Associative', @keys, -> $k { my $h = { $k => 1 }; my $a = [1];
    $h !~~ Positional && $h[0] === $h && $a !~~ Associative && !(try $a{$k}).defined && !(try $h[1]).defined };

table 'hash-gist', (^5).map({ (^$_).map({ "k$_" }).List }), -> $l { my %h = hash-of($l); %h.sort.gist ~ ' | ' ~ %h.elems };

done-laws;
