# Laws behind roast/S09-multidim/indexing.t, XX-POS-on-dimensioned.t and XX-POS-on-undimensioned.t
# Not covered: slices of a shaped array with * in some dimension (not yet implemented in Rakudo, todo in Roast)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @dims = (1 .. 4).list;
my @in3  = (0 .. 3).list;

# A shaped array is a map from index tuples to cells. Each run is a shape and a list of operations, tried on both.
my @runs = (|((1, 3, (('store', 0, 0, 1), ('delete', 0, 0, 1), ('at', 0, 2, 60))),), |(^100).map({ my ($r, $c) = 1 + rnd(3), 1 + rnd(3);
    ($r, $c, (^(1 + rnd(12))).map({ (one-of(<store assign at delete bind>), rnd($r), rnd($c), 1 + rnd(99)) }).eager.List) })).List;
law 'a run of writes, deletes and binds leaves the cells a hash would hold', @runs, -> $r, $c, $ops { my @a[$r; $c]; my %m;
    for $ops.list -> ($op, $i, $j, $v) {
        given $op {
            when 'store'  { @a[$i; $j]:delete; @a[$i; $j] = $v; %m{"$i,$j"} = $v }
            when 'assign' { @a.DELETE-POS($i, $j); @a.ASSIGN-POS($i, $j, $v); %m{"$i,$j"} = $v }
            when 'at'     { @a.DELETE-POS($i, $j); @a.AT-POS($i, $j) = $v; %m{"$i,$j"} = $v }
            when 'delete' { @a[$i; $j]:delete; %m{"$i,$j"}:delete }
            when 'bind'   { @a[$i; $j] := $v; %m{"$i,$j"} = $v }
        }
    }
    ('values' => so((^$r X ^$c).map(-> ($i, $j) { (@a[$i; $j] // 0) == (%m{"$i,$j"} // 0) }).all), 'exists' => so((^$r X ^$c).map(-> ($i, $j) { (@a[$i; $j]:exists) === (%m{"$i,$j"}:exists) }).all),
     'shape' => alike(@a.shape, ($r, $c))) };
law 'EXISTS-POS is the :exists of the subscript, also outside and with fewer indices', triples-of(@dims, (0 .. 5).list, (0 .. 5).list, :n(120)), -> $n, $i, $j { my @a[$n; $n]; @a[0; 0] = 1; my int @b[$n; $n];
    ('object' => @a.EXISTS-POS($i, $j) === ($i == 0 && $j == 0) && (@a[$i; $j]:exists) === @a.EXISTS-POS($i, $j), 'native' => @b.EXISTS-POS($i, $j) === ($i < $n && $j < $n), 'row' => @a.EXISTS-POS($i) === ($i < $n) && @b.EXISTS-POS($i) === ($i < $n)) };
law 'reading, writing, deleting and binding outside all throw', triples-of(@dims, (0 .. 5).list, (0 .. 5).list, :n(120)).grep({ $_[1] >= $_[0] || $_[2] >= $_[0] }).List, -> $n, $i, $j { my @a[$n; $n];
    ('AT-POS' => throws-a({ @a.AT-POS($i, $j) }), 'ASSIGN-POS' => throws-a({ @a.ASSIGN-POS($i, $j, 1) }), 'DELETE-POS' => throws-a({ @a.DELETE-POS($i, $j) }), 'BIND-POS' => throws-a({ @a.BIND-POS($i, $j, 1) }),
     'read' => throws-a({ @a[$i; $j] }), 'write' => throws-a({ @a[$i; $j] = 1 }), 'bind' => throws-a({ @a[$i; $j] := 1 })) };
law 'too few indices: the exception says what was tried, and the two numbers of dimensions', pairs-of((2 .. 4).list, (1 .. 3).list, :n(40)).grep({ $_[1] < $_[0] }).List, -> $need, $got { my @a := Array.new(:shape(2 xx $need)); my @i = 0 xx $got;
    my $w = exception-of { @a.ASSIGN-POS(|@i, 1) }; my $d = exception-of { @a.DELETE-POS(|@i) };
    ('types' => $w ~~ X::NotEnoughDimensions && $d ~~ X::NotEnoughDimensions, 'operation' => $w.operation eq 'assign to' && $d.operation eq 'delete from',
     'got' => $w.got-dimensions == $got && $d.got-dimensions == $got, 'needed' => $w.needed-dimensions == $need && $d.needed-dimensions == $need) };
law 'a bound cell is the variable itself, and a bound value cannot be assigned to', pairs-of(@in3, @in3), -> $i, $j { my @a[4; 4]; my $x = 1; @a[$i; $j] := $x; $x = 2; my $seen = @a[$i; $j]; @a[$i; $j] = 3; my $back = $x; @a[$i; $j] := 42;
    ('follows' => equal($seen, 2), 'writes through' => equal($back, 3), 'a value' => throws-a({ @a[$i; $j] = 5 }) && @a[$i; $j] == 42) };
law 'a native array cannot be bound to or deleted from', pairs-of(@in3, @in3), -> $i, $j { my int @a[4; 4]; my num @n[4; 4]; my $x = 1;
    ('int delete' => throws-a({ @a.DELETE-POS($i, $j) }), 'int bind' => throws-a({ @a.BIND-POS($i, $j, $x) }), 'num delete' => throws-a({ @n.DELETE-POS($i, $j) }), 'num bind' => throws-a({ @n.BIND-POS($i, $j, 1e0) }),
     'assign' => do { @a.ASSIGN-POS($i, $j, 7); @n.ASSIGN-POS($i, $j, 7e0); @a.AT-POS($i, $j) == 7 && @n.AT-POS($i, $j) === 7e0 }) };

# Without a shape, many indices dig into arrays of arrays.
my @nests = (^60).map({ (^(1 + rnd(3))).map({ [ (^(1 + rnd(3))).map({ [ (^(1 + rnd(3))).map({ 1 + rnd(99) }) ] }) ] }).eager.List.item }).List;
my @cell  = (^250).map({ (one-of(@nests), rnd(4), rnd(4), rnd(4)) }).List;
# A fresh copy: the operations change what they are given.
sub fresh($n) { [ $n.map({ [ .map({ [ .list ] }) ] }) ] }
sub inside($n, $i, $j, $k) { $i < $n.elems && $j < $n[$i].elems && $k < $n[$i][$j].elems }
law 'AT-POS(i, j, k) is [i][j][k]', @cell, -> $n, $i, $j, $k { my @a := fresh($n); ($i < @a.elems && $j < @a[$i].elems) ?? (@a.AT-POS($i, $j, $k) // 0) == (@a[$i][$j][$k] // 0) && @a.AT-POS($i, $j) === @a[$i][$j] !! !@a.AT-POS($i, $j, $k).defined };
law 'EXISTS-POS(i, j, k) says whether the whole path is there', @cell, -> $n, $i, $j, $k { my @a := fresh($n); ('3' => @a.EXISTS-POS($i, $j, $k) === inside($n, $i, $j, $k), '2' => @a.EXISTS-POS($i, $j) === ($i < $n.elems && $j < $n[$i].elems)) };
law 'ASSIGN-POS(i, j, k, v) is [i][j][k] = v, and returns the value', @cell, -> $n, $i, $j, $k { my @a := fresh($n); my @b := fresh($n); my $r = @a.ASSIGN-POS($i, $j, $k, -1); @b[$i][$j][$k] = -1; ('returned' => equal($r, -1), 'array' => alike(@a, @b)) };
law 'DELETE-POS(i, j, k) is [i][j][k]:delete', @cell.grep({ inside(|$_) }).List, -> $n, $i, $j, $k { my @a := fresh($n); my @b := fresh($n); my $x = @a.DELETE-POS($i, $j, $k); my $y = @b[$i][$j][$k]:delete; ('returned' => equal($x, $y), 'array' => alike(@a, @b)) };
law 'BIND-POS(i, j, k, v) binds', @cell.grep({ inside(|$_) }).List, -> $n, $i, $j, $k { my @a := fresh($n); @a.BIND-POS($i, $j, $k, 42); ('value' => equal(@a[$i][$j][$k], 42), 'bound' => throws-a({ @a.ASSIGN-POS($i, $j, $k, 1) })) };
law 'a negative index in any place fails', pairs-of(@nests, (0, 1, 2), :n(60)), -> $n, $at { my @a := fresh($n); my @i = 0, 0, 0; @i[$at] = -1;
    ('read' => throws-a({ @a.AT-POS(|@i) }), 'write' => throws-a({ @a.ASSIGN-POS(|@i, 1) }), 'exists' => @a.EXISTS-POS(|@i) === False) };
law 'a scalar is a list of one: AT-POS(0) is itself, and can be assigned to', ints(:n(40)), -> $v { my $a = $v; my $r = $a.AT-POS(0); my $w = ($a.AT-POS(0) = 666); ('read' => same($r, $v), 'returned' => equal($w, 666), 'written' => equal($a, 666)) };

my %zero = int => [int, 0, 45], int32 => [int32, 0, 45], uint8 => [uint8, 0, 45], num => [num, 0e0, 4e5];
my @native = (^150).map({ (one-of(%zero.keys.sort.List), 1 + rnd(3), 1 + rnd(3), rnd(5), rnd(5)) }).List;
law 'a native array of two dimensions has every cell from the start and none outside, for each way to ask', @native, -> $t, $r, $c, $i, $j { my ($type, $none, $v) = %zero{$t}.list; my @a := array[$type].new(:shape($r, $c)); my $in = $i < $r && $j < $c; my $e = exception-of { @a.ASSIGN-POS(0, $v) };
    ('EXISTS-POS' => @a.EXISTS-POS($i, $j) === $in && @a.EXISTS-POS($i) === ($i < $r), 'too few' => $e ~~ X::NotEnoughDimensions && $e.operation eq 'assign to' && $e.got-dimensions == 1 && $e.needed-dimensions == 2,
     |($in ?? ('empty' => alike(@a.AT-POS($i, $j), $none), 'ASSIGN-POS' => do { @a.ASSIGN-POS($i, $j, $v); alike(@a.AT-POS($i, $j), $v) && alike(@a[$i; $j], $v) }, 'only there' => equal(@a.values.grep(* eqv $v).elems, 1))
           !! ('AT-POS' => throws-a({ @a.AT-POS($i, $j) }), 'ASSIGN-POS' => throws-a({ @a.ASSIGN-POS($i, $j, $v) }), '[ ] =' => throws-a({ @a[$i; $j] = $v }), '[ ]' => throws-a({ @a[$i; $j] })))) };

done-laws;
