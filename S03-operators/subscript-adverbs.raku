# Laws behind roast/S03-operators/subscript-adverbs.t, adverbial-modifiers.t and autovivification.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(100));
my @idx = (0 .. 9).list;
my @keys = <a b c d e f>;
my @hashes = lists-of(@keys, :n(100), :max(5));       # lists of keys; the hash maps each to its position

law '@a[i]:exists iff i is inside',          pairs-of(@lists, @idx), -> @a, $i { same(@a[$i]:exists, $i < @a) && same(@a[$i]:!exists, $i >= @a) };
law 'array adverbs on one index',            pairs-of(@lists, @idx), -> @a, $i { my $in = $i < @a;
    (':k' => alike((@a[$i]:k).List, $in ?? ($i,) !! ()), ':v' => alike((@a[$i]:v).List, $in ?? (@a[$i],) !! ()), ':kv' => alike((@a[$i]:kv).List, $in ?? ($i, @a[$i]) !! ()),
     ':p' => alike((@a[$i]:p).List, $in ?? ($i => @a[$i],) !! ()), ':!kv' => alike((@a[$i]:!kv).List, ($i, @a[$i])), ':!p' => alike(@a[$i]:!p, $i => @a[$i]), ':!k' => alike(@a[$i]:!k, $i)) };
law 'array adverbs on a slice keep what exists', pairs-of(@lists, lists-of(@idx, :n(40), :max(4))), -> @a, @i { my @in = @i.grep(* < @a);
    (':exists' => alike((@a[@i]:exists).List, @i.map(* < @a).List), ':k' => alike((@a[@i]:k).List, @in.List), ':v' => alike((@a[@i]:v).List, @a[@in].List),
     ':kv' => alike((@a[@i]:kv).List, @in.map({ |($_, @a[$_]) }).List), ':p' => alike((@a[@i]:p).List, @in.map({ $_ => @a[$_] }).List),
     ':!exists' => alike((@a[@i]:!exists).List, @i.map(* >= @a).List)) };
law 'the whole-array adverbs are the methods', @lists, -> @a { alike((@a[]:kv).List, @a.kv.List) && alike((@a[]:p).List, @a.pairs.List) && alike((@a[]:k).List, @a.keys.List) && alike((@a[*]:v).List, @a.List) };
law '@a[i]:delete gives the element; the last one shortens the array', pairs-of(@lists.grep(*.elems), @idx), -> @src, $i { my @a = @src.list; my $v = @a[$i]:delete;
    $i >= @src ?? (!$v.defined && equal(+@a, +@src)) !! (same($v, @src[$i]) && ($i == @src.end ?? +@a < @src !! (equal(+@a, +@src) && !(@a[$i]:exists) && !@a[$i].defined))) };

law '%h{k}:exists iff the key was stored',   pairs-of(@hashes, @keys), -> @ks, $k { my %h = @ks.kv.map(-> $i, $key { $key => $i }); my $in = so $k eq @ks.any;
    same(%h{$k}:exists, $in) && same(%h{$k}:!exists, !$in) && same(%h{$k}.defined, $in) };
law 'hash adverbs on one key',               pairs-of(@hashes, @keys), -> @ks, $k { my %h = @ks.kv.map(-> $i, $key { $key => $i }); my $in = %h{$k}:exists;
    (':k' => alike((%h{$k}:k).List, $in ?? ($k,) !! ()), ':v' => alike((%h{$k}:v).List, $in ?? (%h{$k},) !! ()), ':kv' => alike((%h{$k}:kv).List, $in ?? ($k, %h{$k}) !! ()),
     ':p' => alike((%h{$k}:p).List, $in ?? ($k => %h{$k},) !! ()), ':!kv' => alike((%h{$k}:!kv).List, ($k, %h{$k})), ':!p' => alike(%h{$k}:!p, $k => %h{$k})) };
law 'hash adverbs on a slice keep what exists', pairs-of(@hashes, lists-of(@keys, :n(40), :max(4))), -> @ks, @sl { my %h = @ks.kv.map(-> $i, $key { $key => $i }); my @in = @sl.grep({ %h{$_}:exists });
    (':exists' => alike((%h{@sl}:exists).List, @sl.map({ %h{$_}:exists }).List), ':k' => alike((%h{@sl}:k).List, @in.List), ':v' => alike((%h{@sl}:v).List, %h{@in}.List),
     ':kv' => alike((%h{@sl}:kv).List, @in.map({ |($_, %h{$_}) }).List), ':p' => alike((%h{@sl}:p).List, @in.map({ $_ => %h{$_} }).List)) };
law 'the whole-hash adverbs are the methods', @hashes, -> @ks { my %h = @ks.kv.map(-> $i, $key { $key => $i });
    alike((%h{}:k).sort.List, %h.keys.sort.List) && alike((%h{*}:v).sort.List, %h.values.sort.List) && alike((%h{}:p).sort.List, %h.pairs.sort.List) && equal((%h{}:kv).elems, 2 * %h) };
law '%h{k}:delete gives the value and removes the key', pairs-of(@hashes, @keys), -> @ks, $k { my %h = @ks.kv.map(-> $i, $key { $key => $i }); my $had = %h{$k}:exists; my $old = %h{$k}; my $n = +%h;
    my $v = %h{$k}:delete; !(%h{$k}:exists) && equal(+%h, $n - ($had ?? 1 !! 0)) && ($had ?? same($v, $old) !! !$v.defined) };
law 'deleting a slice gives the values in order', pairs-of(@hashes, lists-of(@keys, :n(40), :max(4)).map(*.unique.Array.item)), -> @ks, @sl { my %h = @ks.kv.map(-> $i, $key { $key => $i }); my %copy = %h;
    my @v = %h{@sl}:delete; equal(+@v, +@sl) && so all(@sl.kv.map(-> $i, $k { (%copy{$k}:exists) ?? @v[$i] === %copy{$k} !! !@v[$i].defined })) && so none(@sl.map({ %h{$_}:exists })) };
law ':delete with :kv, :p, :k and :exists says what was there', pairs-of(@hashes, @keys), -> @ks, $k { my %src = @ks.kv.map(-> $i, $key { $key => $i }); my $in = %src{$k}:exists;
    my %a = %src; my %b = %src; my %c = %src; my %d = %src;
    alike((%a{$k}:delete:kv).List, $in ?? ($k, %src{$k}) !! ()) && alike((%b{$k}:delete:p).List, $in ?? ($k => %src{$k},) !! ()) && alike((%c{$k}:delete:k).List, $in ?? ($k,) !! ())
    && same(%d{$k}:delete:exists, $in) && !(%a{$k}:exists) && !(%d{$k}:exists) };

# Reading does not create; writing does.
law 'reading a nested element creates nothing', pairs-of(@keys, @idx), -> $k, $i { my %h; my @a;
    my $r1 = %h{$k}{$k}; my $r2 = %h{$k}[$i]; my $r3 = @a[$i][$i]; my $r4 = %h{$k}{$k}:exists; my $r5 = @a[$i]{$k}:exists; my $r6 = %h{$k}{$k}.defined;
    !$r1.defined && !$r2.defined && !$r3.defined && !$r4 && !$r5 && !$r6 && equal(+%h, 0) && equal(+@a, 0) };
law 'writing a nested element creates the way to it', triples-of(@keys, @keys, @idx), -> $j, $k, $i { my %h; %h{$j}{$k}[$i] = 1; my @a; @a[$i]{$k} = 2; my $s; $s{$j}[$i] = 3;
    %h{$j} ~~ Hash && %h{$j}{$k} ~~ Array && equal(+%h{$j}{$k}, $i + 1) && equal(%h{$j}{$k}[$i], 1) && equal(+@a, $i + 1) && @a[$i] ~~ Hash && equal(@a[$i]{$k}, 2)
    && $s ~~ Hash && $s{$j} ~~ Array && equal($s{$j}[$i], 3) };
law 'push, ++ and ~= on a missing element create it', pairs-of(@keys, @idx), -> $k, $i { my %h; %h{$k}.push: $i; %h<count>{$k}++; %h<str>[$i] ~= 'x'; my %g; %g{$k}{$k} //= $i; my %b; %b{$k} := my $bound;
    alike(%h{$k}, [$i]) && equal(%h<count>{$k}, 1) && %h<str>[$i] eq 'x' && equal(%g{$k}{$k}, $i) && (%b{$k}:exists) };
law 'binding or a loop over a missing element does not create it', @keys, -> $k { my %h; for %h{$k}.list { }; my @none = %h{$k}{$k}.keys; my $n = %h{$k}.elems;
    equal(+%h, 0) && equal(+@none, 0) };

done-laws;
