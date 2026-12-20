# Laws behind roast/S32-hash: adverbs.t, delete-adverb.t, delete.t, exists-adverb.t, exists.t, keys_values.t, kv.t, map.t, pairs.t, push.t:
# how many there are, of every kind of hash; that reading leaves a hash as it was; numbers as keys; what push gives.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# ---- how many, filled one by one ----

my @kinds = ('Hash', { my % }), ('Hash[Int]', { my Int % }), ('Hash{Cool}', { my %{Cool} }), ('Hash[Int,Cool]', { my Int %{Cool} }), ('Hash{Any}', { my %{Any} }), ('Hash[Int,Str]', { my Int %{Str} }), ('in a scalar', { $(hash()) });
law 'a hash of any kind filled with n keys has n of everything and 2n of kv, asked as a number, by elems, by method and by sub', (@kinds X (0, 1, 2, 3, 4, 26)).map({ (|.[0], .[1]) }).List, -> $, &made, $n { my \h = made(); my @names = ('a' .. 'z').head($n); my $i = 0; h{$_} = ++$i for @names; my @kv = h.kv; my @kv-sub = kv(h);
    ('elems' => equal(h.elems, $n), '+' => equal(+h, $n), 'keys' => equal(+h.keys, $n) && equal(+keys(h), $n), 'values' => equal(+h.values, $n) && equal(+values(h), $n), 'pairs' => equal(+h.pairs, $n) && equal(+pairs(h), $n), 'kv' => equal(+@kv, 2 * $n) && equal(+@kv-sub, 2 * $n) && equal(+h.kv, 2 * $n), 'Bool' => ?h === ($n > 0), 'sum' => equal(h.values.sum, $n * ($n + 1) div 2)) };

# ---- reading leaves it alone ----

sub foo($any) { }
sub bar($any is copy) { }
my @readings = ('a key', -> \h, $k { h{$k}; 1 }), (':exists', -> \h, $k { h{$k}:exists }), (':!exists', -> \h, $k { h{$k}:!exists }), (':exists:delete of none', -> \h, $k { h{$k ~ '-'}:exists:delete }), ('to a parameter', -> \h, $k { foo(h{$k}); 1 }), ('to a copy', -> \h, $k { bar(h{$k}); 1 }), ('in a capture', -> \h, $k { my $ref = \(h{$k}); 1 }), ('defined', -> \h, $k { h{$k}.defined }), ('a slice', -> \h, $k { h{$k, 'yy'}; 1 }), ('two levels', -> \h, $k { h{$k ~ '-'}<in>:exists }), ('refused', -> \h, $k { my \x = try { h{$k}:exists:v }; x.so; 1 }), ('nothing', -> \h, $k { 1 });
my @contents = (), (('a', 'b'),), (('a', 'b'), ('c', 'd')), (('a', '1'), ('c', ''), ('z', 'x y'));
my @makers = ('hash()', -> @p { my $h = hash(); $h{.[0]} = .[1] for @p; $h }), ('hash(...)', -> @p { my $h = hash(|@p.map({ .[0] => .[1] })); $h }), ('{ }', -> @p { my $h = { }; $h{.[0]} = .[1] for @p; $h }), ('%', -> @p { my %h = @p.map({ .[0] => .[1] }); %h });
law 'each way to read a key, there or not, leaves the hash as it was: its pairs joined, and how many', (@makers X @contents X @readings X <a y z>).map({ (|.[0], .[1], |.[2], .[3]) }).List, -> $, &made, @p, $, &read, $k { my \h = made(@p); my $tabs = @p.map({ "$_[0]\t$_[1]" }).join(','); my $equals = @p.map({ "$_[0]=$_[1]" }).join(',');
    my $first = h.pairs.sort.join(',') eq $tabs && h.pairs.sort.map({ .key ~ '=' ~ .value }).join(',') eq $equals; read(h, $k); ('before' => $first, 'joined' => same-str(h.pairs.sort.join(','), $tabs), 'key and value' => same-str(h.pairs.sort.map({ .key ~ '=' ~ .value }).join(','), $equals), 'elems' => equal(h.elems, +@p)) };

# ---- a number as a key ----

my @words = ('0', -> \h { h<0>:delete }), ('1', -> \h { h<1>:delete }), ('42', -> \h { h<42>:delete }), ('2.5', -> \h { h<2.5>:delete });
law 'a value stored under a number is deleted under the number, its string and its word, and keeps its type', (@words X (3, 2.5, 'x', True)).map({ (|.[0], .[1]) }).List, -> $k, &by-word, $v { my &stored = { my %h = +$k => $v; %h }; my %a = stored(); my %b = stored(); my %c = stored(); my %d = +$k => $v; my $kept = %d{+$k}:delete;
    ('number' => same((%a{+$k}:delete), $v) && equal(+%a, 0), 'string' => same((%b{$k}:delete), $v) && equal(+%b, 0), 'word' => same(by-word(%c), $v) && equal(+%c, 0), 'stored' => same($kept, $v) && same-str($kept.WHAT.gist, $v.WHAT.gist)) };

# ---- Map.gist, push ----

law 'the gist of a Map made of a list of keys and values shows the first hundred by their keys as strings', (0, 1, 2, 99, 100, 101, 102, 1000), -> $n { my @pairs = (^$n).map({ (~(2 * $_ + 1), 2 * $_ + 2) }).sort(*.[0]); my @shown = @pairs.head(100).map({ "$_[0] => $_[1]" }); @shown.push('...') if $n > 100; same-str(Map.new((1 .. 2 * $n).list).gist, 'Map.new((' ~ @shown.join(', ') ~ '))') };
law 'push and append give the hash itself, for a pair alone, several, a list, or a key and its value', (-> \h { h.push: 'a' => 1 }, -> \h { h.push('a' => 1) }, -> \h { h.append: 'a' => 1 }, -> \h { h.push: 'a', 1 }, -> \h { h.push: (a => 1), (b => 2) }, -> \h { h.push: (:a(1), :b(2)) }), -> &push { my %x; my $r = push(%x); my %y = :1a; my $s = push(%y); ('type' => $r.WHAT === Hash && same-str($r.WHAT.gist, '(Hash)'), 'itself' => $r === %x && $s === %y, 'value' => %x<a> === 1, 'again' => alike(%y<a>, [1, 1])) };

done-laws;
