# Laws behind roast/S32-hash/exists.t, delete.t, exists-adverb.t and delete-adverb.t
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

my @absent = <x y zz A>;
# A hash with a key that is in it, or is not, half the time each; and with a few such keys.
my @one  = (^300).map({ my $ps = one-of(@hashes); ($ps, ($ps.elems && rnd(2) ?? one-of($ps).key !! one-of(@absent))) });
my @many = (^300).map({ my $ps = one-of(@hashes); ($ps, [ (^rnd(6)).map({ $ps.elems && rnd(3) ?? one-of($ps).key !! one-of(@absent) }).unique ]) });
sub has($ps, $k) { so $ps.first({ .key eq $k }) }
sub value-of($ps, $k) { my $p = $ps.first({ .key eq $k }); $p ?? $p.value !! Any }

# ---- :exists ----

law ':exists is true for exactly the keys that were stored', @one, -> $ps, $k { my %h = @$ps;
    ('exists' => (%h{$k}:exists) === has($ps, $k), '!exists' => (%h{$k}:!exists) === !has($ps, $k), 'in keys' => (%h{$k}:exists) === ($k ∈ %h.keys)) };
law ':exists agrees with the method',             @one, -> $ps, $k { my %h = @$ps; (%h{$k}:exists) === %h.EXISTS-KEY($k) };
law 'every key of the hash exists',               @hashes, -> $ps { my %h = @$ps; so all(%h.keys.map({ %h{$_}:exists })) };
law ':exists of a slice is :exists of each key',  @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks;
    ('exists' => alike((%h{@k}:exists).List, @k.map({ %h{$_}:exists }).List), '!exists' => alike((%h{@k}:!exists).List, @k.map({ !(%h{$_}:exists) }).List)) };
law ':exists takes its truth as an argument',     @one, -> $ps, $k { my %h = @$ps; my $yes = True; my $no = False;
    (%h{$k}:exists($yes)) === (%h{$k}:exists) && (%h{$k}:exists($no)) === (%h{$k}:!exists) && (%h{$k}:exists(1)) === (%h{$k}:exists) && (%h{$k}:exists(0)) === (%h{$k}:!exists) };
law ':exists with :kv and :p gives the key with the answer, where the key is', @one, -> $ps, $k { my %h = @$ps; my $e = has($ps, $k);
    ('kv' => alike(%h{$k}:exists:kv, $e ?? ($k, True) !! ()), 'p' => alike(%h{$k}:exists:p, $e ?? ($k => True) !! ())) };
law ':exists with :!kv and :!p gives the key with the answer, always', @one, -> $ps, $k { my %h = @$ps; my $e = has($ps, $k);
    ('!kv' => alike(%h{$k}:exists:!kv, ($k, $e)), '!p' => alike(%h{$k}:exists:!p, ($k => $e)),
     '!exists:!kv' => alike(%h{$k}:!exists:!kv, ($k, !$e)), '!exists:!p' => alike(%h{$k}:!exists:!p, ($k => !$e))) };
law 'a slice :exists with :kv and :p',            @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks; my @e = @k.grep({ has($ps, $_) });
    ('kv' => alike((%h{@k}:exists:kv).List, @e.map({ |($_, True) }).List), 'p' => alike((%h{@k}:exists:p).List, @e.map({ $_ => True }).List),
     '!kv' => alike((%h{@k}:exists:!kv).List, @k.map({ |($_, has($ps, $_)) }).List), '!p' => alike((%h{@k}:exists:!p).List, @k.map({ $_ => has($ps, $_) }).List),
     '!exists:!p' => alike((%h{@k}:!exists:!p).List, @k.map({ $_ => !has($ps, $_) }).List)) };
law 'a key with an undefined value exists',       @one, -> $ps, $k { my %h = @$ps; %h{$k} = Any;
    (%h{$k}:exists) === True && !%h{$k}.defined };
law 'reading a key does not create it',           @one, -> $ps, $k { my %h = @$ps; sub read($x) { $x }; sub copy($x is copy) { $x };
    %h{$k}; %h{$k}:exists; read(%h{$k}); copy(%h{$k}); my $r = \(%h{$k}); %h{$k}.defined; alike(%h, %( @$ps )) };
law 'reading a key that is not there gives Any',  @one, -> $ps, $k { my %h = @$ps; has($ps, $k) || %h{$k} === Any };

# ---- :delete of one key ----

law ':delete returns the value, or Any when the key is not there', @one, -> $ps, $k { my %h = @$ps; (%h{$k}:delete) === value-of($ps, $k) };
law 'after :delete the key is gone and the others stay', @one, -> $ps, $k { my %h = @$ps; %h{$k}:delete;
    ('gone' => (%h{$k}:exists) === False, 'value' => %h{$k} === Any, 'elems' => equal(+%h, $ps.elems - has($ps, $k)),
     'others' => alike(%h, %( $ps.grep({ .key ne $k }) ))) };
law 'deleting twice returns the value, then Any', @one, -> $ps, $k { my %h = @$ps; my $x = %h{$k}:delete; my $y = %h{$k}:delete;
    $x === value-of($ps, $k) && $y === Any };
law 'storing the deleted value again restores the hash', @one.grep(-> ($ps, $k) { has($ps, $k) }).list, -> $ps, $k { my %h = @$ps; my $v = %h{$k}:delete; %h{$k} = $v; alike(%h, %( @$ps )) };
law ':!delete and :delete(False) only read',      @one, -> $ps, $k { my %h = @$ps; my $no = False; my $v = value-of($ps, $k);
    ('!delete' => (%h{$k}:!delete) === $v, 'False' => (%h{$k}:delete(False)) === $v, 'variable' => (%h{$k}:delete($no)) === $v,
     'zero' => (%h{$k}:delete(0)) === $v, 'hash' => alike(%h, %( @$ps ))) };
law ':delete(True) and :delete(1) delete',        @one, -> $ps, $k { my %a = @$ps; my %b = @$ps; my %c = @$ps; my $yes = True;
    my $x = %a{$k}:delete(1); my $y = %b{$k}:delete($yes); my $z = %c{$k}:delete; $x === $z && $y === $z && alike(%a, %c) && alike(%b, %c) };
law 'the method does what the adverb does',       @one, -> $ps, $k { my %a = @$ps; my %b = @$ps;
    my $x = %a.DELETE-KEY($k); my $y = %b{$k}:delete; $x === $y && alike(%a, %b) };
law 'the deleted value has its own type',         @one, -> $ps, $k { my %h = $ps.map({ .key => .value.Str }); my $got = %h{$k}:delete;
    $got.WHAT === (has($ps, $k) ?? Str !! Any) };

# ---- :delete of several ----

law 'a slice :delete returns the values in the order asked', @many, -> $ps, $ks { my %h = @$ps; my @k = @$ks; my @got = %h{@k}:delete;
    ('returned' => alike(@got, [ @k.map({ value-of($ps, $_) }) ]), 'left' => alike(%h, %( $ps.grep({ .key ∉ @k }) ))) };
law 'a slice :delete is the single deletions in turn', @many, -> $ps, $ks { my %a = @$ps; my %b = @$ps; my @k = @$ks;
    my @x = %a{@k}:delete; my @y = @k.map({ %b{$_}:delete }); alike(@x, @y) && alike(%a, %b) };
law 'deleting every key empties the hash',        @hashes, -> $ps { my %a = @$ps; my %b = @$ps; my %c = @$ps;
    my @x = %a{*}:delete; my @y = %b{}:delete; %c{%c.keys}:delete;
    ('*' => +%a == 0 && alike(@x.sort.List, $ps.map(*.value).sort.List), 'zen' => +%b == 0 && alike(@y.sort.List, $ps.map(*.value).sort.List), 'keys' => +%c == 0) };

# ---- :delete with the other adverbs ----

law ':delete:exists says whether there was something to delete', @one, -> $ps, $k { my %a = @$ps; my %b = @$ps; my %c = @$ps; my $e = has($ps, $k);
    my $got = %a{$k}:delete:exists; %b{$k}:delete; my $not = %c{$k}:delete:!exists;
    ('answer' => $got === $e, 'deleted' => alike(%a, %b), 'again' => (%a{$k}:delete:exists) === False, '!exists' => $not === !$e && alike(%c, %b)) };
law ':delete with :k, :v, :kv and :p gives what they give without it', @one, -> $ps, $k {
    my %k = @$ps; my %v = @$ps; my %kv = @$ps; my %p = @$ps; my %gone = @$ps; my %h = @$ps; %gone{$k}:delete;
    ('k' => alike(%k{$k}:delete:k, %h{$k}:k), 'v' => alike(%v{$k}:delete:v, %h{$k}:v), 'kv' => alike(%kv{$k}:delete:kv, %h{$k}:kv),
     'p' => alike(%p{$k}:delete:p, %h{$k}:p), 'all deleted' => alike(%k, %gone) && alike(%v, %gone) && alike(%kv, %gone) && alike(%p, %gone)) };
law ':delete with the negated adverbs gives the key also for nothing', @one, -> $ps, $k { my %k = @$ps; my %kv = @$ps; my %p = @$ps; my %v = @$ps; my $v = value-of($ps, $k);
    ('!k' => alike(%k{$k}:delete:!k, $k), '!kv' => alike(%kv{$k}:delete:!kv, ($k, $v)), '!p' => alike(%p{$k}:delete:!p, ($k => $v)), '!v' => (%v{$k}:delete:!v) === $v) };
law ':delete:exists with :kv and :p',             @one, -> $ps, $k { my %kv = @$ps; my %p = @$ps; my %nkv = @$ps; my %np = @$ps; my $e = has($ps, $k);
    ('kv' => alike(%kv{$k}:delete:exists:kv, $e ?? ($k, True) !! ()), 'p' => alike(%p{$k}:delete:exists:p, $e ?? ($k => True) !! ()),
     '!kv' => alike(%nkv{$k}:delete:exists:!kv, ($k, $e)), '!p' => alike(%np{$k}:delete:exists:!p, ($k => $e))) };
law 'a slice :delete with :k, :v, :kv and :p',    @many, -> $ps, $ks { my @i = @$ks;
    my %k = @$ps; my %v = @$ps; my %kv = @$ps; my %p = @$ps; my %h = @$ps; my %gone = $ps.grep({ .key ∉ @i });
    ('k' => alike((%k{@i}:delete:k).List, (%h{@i}:k).List), 'v' => alike((%v{@i}:delete:v).List, (%h{@i}:v).List),
     'kv' => alike((%kv{@i}:delete:kv).List, (%h{@i}:kv).List), 'p' => alike((%p{@i}:delete:p).List, (%h{@i}:p).List),
     'all deleted' => alike(%k, %gone) && alike(%v, %gone) && alike(%kv, %gone) && alike(%p, %gone)) };
law 'a slice :delete with the negated adverbs',   @many, -> $ps, $ks { my @i = @$ks; my %k = @$ps; my %kv = @$ps; my %p = @$ps; my %h = @$ps;
    ('!k' => alike((%k{@i}:delete:!k).List, @i.List), '!kv' => alike((%kv{@i}:delete:!kv).List, (%h{@i}:!kv).List),
     '!p' => alike((%p{@i}:delete:!p).List, (%h{@i}:!p).List)) };
law 'a slice :delete:exists answers for each key', @many, -> $ps, $ks { my %h = @$ps; my @i = @$ks;
    alike((%h{@i}:delete:exists).List, @i.map({ has($ps, $_) }).List) && alike(%h, %( $ps.grep({ .key ∉ @i }) )) };

# ---- what cannot be deleted from, and the type object ----

law ':delete of a key of the Hash type gives Nil', [1], -> $ {
    ('one' => (Hash<z>:delete) === Nil, 'slice' => alike((Hash<a b>:delete).List, (Nil, Nil))) };
law 'a scalar has nothing to :delete',            [1], -> $ { use MONKEY-SEE-NO-EVAL; dies-with(Exception, { EVAL 'my $a = 1; $a:delete' }) };

# ---- typed and object hashes ----

law 'a key deleted from a typed hash reads as the type', @one, -> $ps, $k { my Int %h = @$ps; my $got = %h{$k}:delete;
    ('returned' => $got === (has($ps, $k) ?? value-of($ps, $k) !! Int), 'after' => %h{$k} === Int, 'exists' => (%h{$k}:exists) === False) };
law 'an object hash tells 1 from "1"',            (-5 .. 5).list, -> $n { my %h{Any} = $n => 'int', ~$n => 'str';
    ('elems' => +%h == 2, 'exists' => (%h{$n}:exists) && (%h{~$n}:exists) && !(%h{$n + 0.0}:exists),
     'delete' => (%h{$n}:delete) eq 'int' && +%h == 1 && (%h{~$n}:exists) && !(%h{$n}:exists)) };

done-laws;
