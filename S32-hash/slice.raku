# Laws behind roast/S32-hash/slice.t and adverbs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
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

my @absent = <x y zz A>;
my @one  = (^300).map({ my $ps = one-of(@hashes); ($ps, ($ps.elems && rnd(2) ?? one-of($ps).key !! one-of(@absent))) });
# Keys in a slice may repeat.
my @many = (^300).map({ my $ps = one-of(@hashes); ($ps, [ (^rnd(6)).map({ $ps.elems && rnd(3) ?? one-of($ps).key !! one-of(@absent) }) ]) });
sub has($ps, $k) { so $ps.first({ .key eq $k }) }

# ---- slices ----

law 'a slice is the values of its keys, in the order asked, repeats and all', @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks;
    ('values' => alike(%h{@k}.List, @k.map({ %h{$_} }).List), 'elems' => equal(%h{@k}.elems, +@k)) };
law 'the keys of a slice may come as a list, an array, a Seq or written out', @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks; my $want = @k.map({ %h{$_} }).List;
    ('List' => alike(%h{@k.List}.List, $want), 'Seq' => alike(%h{@k.map({ $_ })}.List, $want), 'slip' => alike(%h{|@k}.List, +@k == 1 ?? (%h{@k[0]},) !! $want),
     'slice of a slice' => alike(%h{@k[^+@k]}.List, $want), '<>' => alike(%h<a b a zz>.List, (%h<a>, %h<b>, %h<a>, %h<zz>))) };
law 'a slice of every key is the values',         @hashes, -> $ps { my %h = @$ps;
    ('keys' => alike(%h{%h.keys}.List, %h.values.List), '*' => alike(%h{*}.List, %h.values.List), 'zen' => %h{} === %h) };
law 'a slice of a hash literal',                  @many, -> $ps, $ks { my @k = @$ks; my %h = @$ps; alike(%( @$ps ){@k}.List, %h{@k}.List) };
law 'a slice does not create the keys it reads',  @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks; %h{@k}.List; %h{@k}:k; %h{@k}:!kv; %h{@k}:!p; alike(%h, %( @$ps )) };
law 'assigning to a slice assigns to each key',   @many, -> $ps, $ks { my %a = @$ps; my %b = @$ps; my @k = $ks.unique;
    %a{@k} = 100 .. *; %b{@k[$_]} = 100 + $_ for ^@k; alike(%a, %b) };
law 'assigning too few values leaves the rest undefined, too many are dropped', @many, -> $ps, $ks { my %a = @$ps; my %b = @$ps; my @k = $ks.unique;
    %a{@k} = (1,); %b{@k} = 1 .. 20;
    ('few' => !@k || (%a{@k[0]} === 1 && so all(@k[1 .. *].map({ !%a{$_}.defined && (%a{$_}:exists) }))),
     'many' => alike(%b{@k}.List, (1 .. +@k).List) && equal(+%b, $ps.elems + @k.grep({ !has($ps, $_) }))) };
law 'a slice assignment returns the slice',       @many, -> $ps, $ks { my %h = @$ps; my @k = $ks.unique; my @got = (%h{@k} = 100 .. *);
    alike(@got, [ (100 .. *)[^@k] ]) };
law 'a hash made by slice assignment is the hash made from pairs', @hashes, -> $ps { my %a; %a{$ps.map(*.key)} = $ps.map(*.value); alike(%a, %( @$ps )) };
law 'a bound slice is the elements themselves',   @many, -> $ps, $ks { my %h = @$ps; my @k = $ks.unique.grep({ has($ps, $_) });
    my @slice := %h{@k}; $_ = 'new' for @slice; so all(@k.map({ %h{$_} eq 'new' })) && +%h == $ps.elems };
law 'two slices swap',                            @hashes.grep(*.elems >= 2).list, -> $ps { my %h = @$ps; my ($x, $y) = $ps[0].key, $ps[1].key;
    %h{$x, $y} = %h{$y, $x}; %h{$x} === $ps[1].value && %h{$y} === $ps[0].value };

# ---- the adverbs on one key ----

law 'the adverbs on a key that exists or not',    @one, -> $ps, $k { my %h = @$ps; my $e = has($ps, $k); my $v = %h{$k};
    ('k'  => alike(%h{$k}:k,  $e ?? $k !! ()),         '!k'  => alike(%h{$k}:!k,  $k),
     'v'  => alike(%h{$k}:v,  $e ?? $v !! ()),         '!v'  => alike(%h{$k}:!v,  $v),
     'kv' => alike(%h{$k}:kv, $e ?? ($k, $v) !! ()),   '!kv' => alike(%h{$k}:!kv, ($k, $v)),
     'p'  => alike(%h{$k}:p,  $e ?? ($k => $v) !! ()), '!p'  => alike(%h{$k}:!p,  ($k => $v))) };
law 'an adverb takes its truth as an argument',   @one, -> $ps, $k { my %h = @$ps; my $ok = True; my $no = False;
    ('k'  => alike(%h{$k}:k($ok),  %h{$k}:k)  && alike(%h{$k}:k($no),  %h{$k}:!k),
     'v'  => alike(%h{$k}:v($ok),  %h{$k}:v)  && alike(%h{$k}:v($no),  %h{$k}:!v),
     'kv' => alike(%h{$k}:kv($ok), %h{$k}:kv) && alike(%h{$k}:kv($no), %h{$k}:!kv),
     'p'  => alike(%h{$k}:p($ok),  %h{$k}:p)  && alike(%h{$k}:p($no),  %h{$k}:!p)) };
law 'the <> form takes the adverbs as the {} form does', <a b zz>, -> $k { my %h = a => 1, b => 2;
    my @got = $k eq 'a' ?? (%h<a>:k, %h<a>:!kv, %h<a>:p, %h<a>:v) !! $k eq 'b' ?? (%h<b>:k, %h<b>:!kv, %h<b>:p, %h<b>:v) !! (%h<zz>:k, %h<zz>:!kv, %h<zz>:p, %h<zz>:v);
    alike(@got, [%h{$k}:k, %h{$k}:!kv, %h{$k}:p, %h{$k}:v]) };

# ---- the adverbs on slices ----

law 'a slice with an adverb keeps the keys that exist', @many, -> $ps, $ks { my %h = @$ps; my @i = @$ks; my @e = @i.grep({ has($ps, $_) });
    ('k'  => alike((%h{@i}:k).List,  @e.List),
     'v'  => alike((%h{@i}:v).List,  @e.map({ %h{$_} }).List),
     'kv' => alike((%h{@i}:kv).List, @e.map({ |($_, %h{$_}) }).List),
     'p'  => alike((%h{@i}:p).List,  @e.map({ $_ => %h{$_} }).List)) };
law 'a slice with a negated adverb keeps every key', @many, -> $ps, $ks { my %h = @$ps; my @i = @$ks;
    ('!k'  => alike((%h{@i}:!k).List,  @i.List),
     '!v'  => alike((%h{@i}:!v).List,  @i.map({ %h{$_} }).List),
     '!kv' => alike((%h{@i}:!kv).List, @i.map({ |($_, %h{$_}) }).List),
     '!p'  => alike((%h{@i}:!p).List,  @i.map({ $_ => %h{$_} }).List)) };
law 'a one-key slice is a list, also where the key is not', @one, -> $ps, $k { my %h = @$ps; my @i = $k,; my $e = has($ps, $k);
    ('k' => alike((%h{@i}:k).List, $e ?? ($k,) !! ()), 'kv' => alike((%h{@i}:kv).List, $e ?? ($k, %h{$k}) !! ()),
     'p' => alike((%h{@i}:p).List, $e ?? ($k => %h{$k},) !! ()), 'v' => alike((%h{@i}:v).List, $e ?? (%h{$k},) !! ())) };
law 'the whole hash: {*} and the zen slice with adverbs', @hashes, -> $ps { my %h = @$ps;
    ('*:k' => alike((%h{*}:k).List, %h.keys.List), '*:v' => alike((%h{*}:v).List, %h.values.List), '*:kv' => alike((%h{*}:kv).List, %h.kv.List),
     '*:p' => alike((%h{*}:p).List, %h.pairs.List), 'zen:k' => alike((%h{}:k).List, %h.keys.List), 'zen:kv' => alike((%h{}:kv).List, %h.kv.List),
     'zen:p' => alike((%h{}:p).List, %h.pairs.List), 'zen:v' => alike((%h{}:v).List, %h.values.List)) };
law 'a hash made from a slice with :p is the part of the hash with those keys', @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks;
    my %part = %h{@k}:p; alike(%part, %( $ps.grep({ .key ∈ @k }) )) };
law 'a typed hash gives its type where the key is not', @one, -> $ps, $k { my Int %h = @$ps; my $e = has($ps, $k); my $v = $e ?? %h{$k} !! Int;
    ('!v' => alike(%h{$k}:!v, $v), '!kv' => alike(%h{$k}:!kv, ($k, $v)), '!p' => alike(%h{$k}:!p, ($k => $v)),
     'k' => alike(%h{$k}:k, $e ?? $k !! ()), 'v' => alike(%h{$k}:v, $e ?? $v !! ())) };

# ---- adverbs that do not go together ----

my @kinds = <k v kv p>;
my @clashes = (@kinds X @kinds).grep(-> ($x, $y) { $x ne $y }).map(-> ($x, $y) { "$x:$y" }).list;
law 'two of :k, :v, :kv and :p together throw X::Adverb', @clashes, -> $pair { my %h = a => 1, b => 2;
    ('element' => dies-with(X::Adverb, { EVAL "\%h<a>:$pair" }), 'slice' => dies-with(X::Adverb, { EVAL "\%h<a b>:$pair" })) };
law 'an unknown adverb throws',                   <zorp kabam zip>, -> $name { my %h = a => 1, b => 2;
    ('element' => dies-with(Exception, { EVAL "\%h<a>:$name" }), 'slice' => dies-with(Exception, { EVAL "\%h<a b>:$name" })) };

done-laws;
