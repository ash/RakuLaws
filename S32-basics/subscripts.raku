# Laws behind roast/S32-basics/xxPOS.t, xxPOS-native.t and xxKEY.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists.grep(*.elems).list;                  # not empty
my @idx   = pairs-of(@lists, (0 .. 12).list);
my @vals  = (-100 .. 100).list;
my @keys  = <a b c d e k1 k2>;
# Hashes as lists of pairs, built in a fixed order.
my @hashes = (^120).map({ (^rnd(6)).map({ @keys[$_] => rnd(100) }).eager.List.item }).list;

# ---- the methods behind @a[...] ----

law 'AT-POS, EXISTS-POS and elems are what the subscript gives', @idx, -> @l, $i { my @a = @l;
    ('AT-POS' => $i >= @a || same(@a.AT-POS($i), @a[$i]), 'EXISTS-POS' => same(@a.EXISTS-POS($i), $i < @a.elems),
     ':exists' => same(@a.EXISTS-POS($i), @a[$i]:exists), 'past the end' => $i < @a || !@a.AT-POS($i).defined, 'no growth' => @a.elems == @l.elems) };
law 'ASSIGN-POS stores, returns the value, and grows the array to fit', triples-of(@lists, (0 .. 12).list, @vals), -> @l, $i, $v { my @a = @l;
    my $r = @a.ASSIGN-POS($i, $v);
    ('returns' => equal($r, $v), 'stored' => equal(@a.AT-POS($i), $v) && equal(@a[$i], $v), 'elems' => equal(@a.elems, max(@l.elems, $i + 1)),
     'others' => so (^@l).grep(* != $i).map({ @a[$_] === @l[$_] }).all, 'holes' => so (@l.elems ..^ $i).map({ !@a.EXISTS-POS($_) }).all) };
law 'assigning through AT-POS is ASSIGN-POS', triples-of(@lists, (0 .. 12).list, @vals), -> @l, $i, $v { my @a = @l; my @b = @l;
    (@a.AT-POS($i) = $v) == $v && @b.ASSIGN-POS($i, $v) == $v && @a eqv @b };
law 'BIND-POS makes the element the variable itself', triples-of(@lists, (0 .. 12).list, @vals), -> @l, $i, $v { my @a = @l; my $x = $v;
    my $r = @a.BIND-POS($i, $x);
    my @seen = $r, @a.AT-POS($i);
    $x = $v + 1;
    ('bound' => @seen eqv [$v, $v], 'follows' => equal(@a.AT-POS($i), $v + 1) && equal(@a[$i], $v + 1), 'back' => do { @a[$i] = 7; $x == 7 }) };
law 'DELETE-POS returns the element and leaves a hole, or shortens the array at its end', @idx, -> @l, $i { my @a = @l;
    my $r = @a.DELETE-POS($i);
    ('returns' => $i < @l ?? $r === @l[$i] !! !$r.defined, 'gone' => !@a.EXISTS-POS($i),
     'elems' => equal(@a.elems, $i == @l.elems - 1 ?? $i !! @l.elems), 'others' => so (^@a).grep(* != $i).map({ @a[$_] === @l[$_] }).all) };
law 'a typed array has the same five methods, and its holes are its type', triples-of(@lists, (0 .. 12).list, @vals), -> @l, $i, $v { my Int @a = @l;
    ('AT-POS' => $i >= @a ?? @a.AT-POS($i) === Int !! @a.AT-POS($i) === @l[$i], 'ASSIGN-POS' => @a.ASSIGN-POS($i, $v) == $v && @a[$i] == $v,
     'DELETE-POS' => @a.DELETE-POS($i) == $v && !@a.EXISTS-POS($i), 'deleted again' => @a.DELETE-POS($i) === Int) };
law 'the methods work on an undefined scalar, which becomes an array', pairs-of((0 .. 6).list, @vals), -> $i, $v {
    my $a; my @before = $a.EXISTS-POS($i), $a.AT-POS($i).defined, $a.defined;
    my $b; my $r = $b.ASSIGN-POS($i, $v);
    my $c; ($c.AT-POS($i) = $v);
    my $d;
    ('reading' => @before eqv [False, False, False], 'ASSIGN-POS' => $r == $v && $b ~~ Array && $b.AT-POS($i) == $v && $b.EXISTS-POS($i),
     'AT-POS =' => $c ~~ Array && $c[$i] == $v, 'DELETE-POS' => $b.DELETE-POS($i) == $v && !$b.EXISTS-POS($i),
     'DELETE-POS of nothing' => !$d.DELETE-POS($i).defined && !$d.EXISTS-POS($i)) };
law 'EXISTS-POS with several indices is False where any level is missing', triples-of(@lists, (-3 .. 8).list, (-3 .. 8).list), -> @l, $i, $j {
    my @a = [@l.Array], [@l.Array];
    same(@a.EXISTS-POS($i, $j), 0 <= $i < 2 && 0 <= $j < @l.elems) && @a.EXISTS-POS($i, $j, 1) === False };

# ---- native arrays ----

law 'a native array reads, assigns and grows as an array does', triples-of(@lists, (0 .. 12).list, (0 .. 100).list), -> @l, $i, $v {
    so (int, int8, int16, int32, int64, uint, uint8, uint16, uint32, uint64).map(-> \T {
        my @a := array[T].new(@l.map(*.abs));
        my @was = @a.elems, @a.EXISTS-POS($i), ($i < @l ?? @a.AT-POS($i) !! 0);
        my $r = @a.ASSIGN-POS($i, $v);
        @was eqv [@l.elems, $i < @l.elems, ($i < @l ?? @l[$i].abs !! 0)] && $r == $v && @a.AT-POS($i) == $v && @a.elems == max(@l.elems, $i + 1)
            && (^@a).grep({ $_ >= @l && $_ != $i }).map({ @a[$_] == 0 }).all && (@a.AT-POS($i) = $v + 1) == $v + 1 && @a[$i] == $v + 1
    }).all };
law 'a native array cannot be bound to or deleted from', pairs-of(@lists, (0 .. 12).list), -> @l, $i {
    so (int, int8, int32, uint, uint16, uint64).map(-> \T {
        my @a := array[T].new(@l.map(*.abs)); my $x = 5;
        my $b = try @a.BIND-POS($i, $x); my $e1 = $!;
        my $d = try @a.DELETE-POS($i);   my $e2 = $!;
        $e1.defined && $e1.message eq 'Cannot bind to a natively typed array' && $e2.defined && $e2.message eq 'Cannot delete from a natively typed array'
            && @a.elems == @l.elems
    }).all };

# ---- the methods behind %h{...} ----

law 'AT-KEY and EXISTS-KEY are what the subscript gives', pairs-of(@hashes, @keys), -> @p, $k { my %h = @p;
    ('AT-KEY' => same(%h.AT-KEY($k), %h{$k}), 'EXISTS-KEY' => same(%h.EXISTS-KEY($k), so @p.first(*.key eq $k)), ':exists' => same(%h.EXISTS-KEY($k), %h{$k}:exists),
     'missing' => %h.EXISTS-KEY($k) || !%h.AT-KEY($k).defined, 'no growth' => %h.elems == @p.map(*.key).unique.elems) };
law 'ASSIGN-KEY stores and returns the value, and touches no other key', triples-of(@hashes, @keys, @vals), -> @p, $k, $v { my %h = @p; my %was = @p;
    my $r = %h.ASSIGN-KEY($k, $v);
    ('returns' => equal($r, $v), 'stored' => equal(%h.AT-KEY($k), $v) && %h.EXISTS-KEY($k), 'others' => so %was.keys.grep(* ne $k).map({ %h{$_} === %was{$_} }).all,
     'elems' => equal(%h.elems, %was.elems + (%was{$k}:exists ?? 0 !! 1)), 'AT-KEY =' => do { my %g = @p; (%g.AT-KEY($k) = $v) == $v && %g eqv %h }) };
law 'BIND-KEY makes the value the variable itself', triples-of(@hashes, @keys, @vals), -> @p, $k, $v { my %h = @p; my $x = $v;
    my $r = %h.BIND-KEY($k, $x);
    my @seen = $r, %h.AT-KEY($k);
    $x = $v + 1;
    @seen eqv [$v, $v] && %h.AT-KEY($k) == $v + 1 && %h{$k} == $v + 1 };
law 'DELETE-KEY returns the value and removes the key', pairs-of(@hashes, @keys), -> @p, $k { my %h = @p; my %was = @p;
    my $r = %h.DELETE-KEY($k);
    ('returns' => (%was{$k}:exists) ?? $r === %was{$k} !! !$r.defined, 'gone' => !%h.EXISTS-KEY($k),
     'others' => so %was.keys.grep(* ne $k).map({ %h{$_} === %was{$_} }).all, 'elems' => equal(%h.elems, %was.elems - (%was{$k}:exists ?? 1 !! 0)),
     'again' => !%h.DELETE-KEY($k).defined) };
law 'typed and object hashes have the same methods; a missing value is the type', triples-of(@hashes, @keys, @vals), -> @p, $k, $v {
    my Int %t = @p; my Int %o{Any} = @p; my %was = @p;
    so (%t, %o).map(-> %h {
        %h.AT-KEY($k) === (%was{$k} // Int) && %h.EXISTS-KEY($k) == (%was{$k}:exists) && %h.ASSIGN-KEY($k, $v) == $v && %h.AT-KEY($k) == $v
            && %h.DELETE-KEY($k) == $v && !%h.EXISTS-KEY($k) && %h.DELETE-KEY($k) === Int
    }).all };
law 'the methods work on an undefined scalar, which becomes a hash', pairs-of(@keys, @vals), -> $k, $v {
    my $a; my @before = $a.EXISTS-KEY($k), $a.AT-KEY($k).defined, $a.defined;
    my $b; my $r = $b.ASSIGN-KEY($k, $v);
    my $c; ($c.AT-KEY($k) = $v);
    my $d;
    ('reading' => @before eqv [False, False, False], 'ASSIGN-KEY' => $r == $v && $b ~~ Hash && $b.AT-KEY($k) == $v && $b.EXISTS-KEY($k),
     'AT-KEY =' => $c ~~ Hash && $c{$k} == $v, 'DELETE-KEY' => $b.DELETE-KEY($k) == $v && !$b.EXISTS-KEY($k),
     'DELETE-KEY of nothing' => !$d.DELETE-KEY($k).defined && !$d.EXISTS-KEY($k)) };

# ---- sets, bags and mixes ----

my @elems = lists-of(@keys, :max(8));
law 'a Set, Bag or Mix answers AT-KEY and EXISTS-KEY, and cannot be changed', pairs-of(@elems, @keys), -> @l, $k {
    my $n = +@l.grep(* eq $k);
    so ((@l.Set, 'Set', ?$n), (@l.Bag, 'Bag', $n), (@l.Mix, 'Mix', $n)).map(-> ($s, $name, $want) { my $x = 42;
        my $bind = try $s.BIND-KEY($k, $x);     my $e1 = $!;
        my $del  = try $s.DELETE-KEY($k);       my $e2 = $!;
        my $asg  = try $s.ASSIGN-KEY($k, 1);    my $e3 = $!;
        $s.AT-KEY($k) === $want && $s.EXISTS-KEY($k) === ?$n && $e1 ~~ X::Bind && $e1.target eq $name
            && $e2 ~~ X::Assignment::RO && $e2.typename eq $name && $e3 ~~ X::Assignment::RO && $e3.typename eq $name && $s.AT-KEY($k) === $want
    }).all };
law 'a SetHash, BagHash or MixHash can be assigned to and deleted from, not bound', triples-of(@elems, @keys, (1 .. 9).list), -> @l, $k, $v {
    my $n = +@l.grep(* eq $k);
    so ((@l.SetHash, 'SetHash', ?$n, True), (@l.BagHash, 'BagHash', $n, $v), (@l.MixHash, 'MixHash', $n, $v)).map(-> ($s, $name, $want, $new) { my $x = $new;
        my $bind = try $s.BIND-KEY($k, $x); my $e = $!;
        my @was = $s.AT-KEY($k), $s.EXISTS-KEY($k);
        my $del = $s.DELETE-KEY($k);
        my @gone = $s.EXISTS-KEY($k), $s.elems;
        my $asg = $s.ASSIGN-KEY($k, $new);
        $e ~~ X::Bind && $e.target eq $name && @was eqv [$want, ?$n] && $del === $want && @gone eqv [False, @l.unique.elems - ($n ?? 1 !! 0)]
            && $asg === $new && $s.AT-KEY($k) === $new && $s.EXISTS-KEY($k)
    }).all };

law 'BIND-KEY on an undefined scalar makes a hash whose element is the variable itself', pairs-of(@keys, @vals), -> $k, $v { my $a; my $x = $v; my $got = $a.BIND-KEY($k, $x); my $first = $a.AT-KEY($k); my $hash = $a ~~ Hash; $x = 'later'; my $then = $a.AT-KEY($k); $a.AT-KEY($k) = 'back'; my $back = $x; my $gone = $a.DELETE-KEY($k);
    ('returned' => $got === $v, 'element' => $first === $v, 'a Hash' => $hash, 'variable to element' => $then eq 'later', 'element to variable' => $back eq 'back', 'deleted' => $gone eq 'back' && !$a.EXISTS-KEY($k) && $a.elems == 0) };

done-laws;
