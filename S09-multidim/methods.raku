# Laws behind roast/S09-multidim/methods.t and subs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A shape with values for every cell. The model of most methods is the plain list of the cells.
my @filled = |((1, 2, (0, 5)),), |(^60).map({ my ($r, $c) = 1 + rnd(3), 1 + rnd(3); ($r, $c, (^($r * $c)).map({ rnd(9) }).eager.List) }).List;
my @one    = (^60).map({ (^(1 + rnd(7))).map({ rnd(9) }).eager.List.item }).List;
sub shaped($r, $c, $v) { my @a := Array.new(:shape($r, $c)); @a[$_ div $c; $_ mod $c] = $v[$_] for ^($r * $c); @a }
sub native($r, $c, $v) { my @a := array[int].new(:shape($r, $c)); @a[$_ div $c; $_ mod $c] = $v[$_] for ^($r * $c); @a }

# What an array with a fixed shape refuses to do, each with its argument if it takes one.
my @forbidden = ('push', 1), ('append', 1), ('unshift', 1), ('prepend', 1), ('splice', 1), ('rotate', 1), ('pop', Any), ('shift', Any), ('reverse', Any);

for ('Array' => &shaped, 'array[int]' => &native) -> (:key($type), :value(&make)) {
    law "$type: list methods run over the cells", @filled, -> $r, $c, $v { my @a := make($r, $c, $v);
        ('map' => alike(@a.map(* + 1).List, $v.map(* + 1).List), 'grep' => alike(@a.grep(* > 4).List, $v.grep(* > 4).List), 'sort' => alike(@a.sort.List, $v.sort.List), 'sort by' => alike(@a.sort(-*).List, [$v.list].sort(-*).List),
         'join' => same-str(@a.join(','), $v.join(',')), 'flat' => alike(@a.flat.List, $v), 'Slip' => alike(@a.Slip.List, $v), 'reduce' => equal(@a.reduce(&[+]), $v.sum), 'pick(*)' => alike(@a.pick(*).sort.List, $v.sort.List)) };
    # (above, the list is sorted in a copy: this law is the one about changing what is sorted)
    law "$type: sorting leaves what is sorted as it was, the array and the list", @filled, -> $r, $c, $v { my @a := make($r, $c, $v); my $was = $v.map(* + 0).eager.List; my $l = $v.map(* + 0).eager.List;
        @a.sort.eager; my $one = @a.values.List; @a.sort(-*).eager; my $two = @a.values.List; $l.sort.eager; my $three = $l.join(','); $l.sort(-*).eager;
        ('array, sort' => alike($one, $was), 'array, sort by' => alike($two, $was), 'list, sort' => same-str($three, $was.join(',')), 'list, sort by' => same-str($l.join(','), $was.join(','))) };
    law "$type: the sub forms as well", @filled, -> $r, $c, $v { my @a := make($r, $c, $v);
        ('map' => alike(map(* + 1, @a).List, $v.map(* + 1).List), 'sort' => alike(sort(@a).List, $v.sort.List), 'join' => same-str(join(',', @a), $v.join(',')), 'flat' => alike(flat(@a).List, $v), 'elems' => equal(elems(@a), $r),
         'keys' => alike(keys(@a).List, @a.keys.List), 'values' => alike(values(@a).List, $v), 'pairs' => alike(pairs(@a).List, @a.pairs.List), 'kv' => alike(kv(@a).List, @a.kv.List)) };
    law "$type: rotor, combinations and permutations of the cells", @filled.grep({ $_[0] * $_[1] <= 4 }).List, -> $r, $c, $v { my @a := make($r, $c, $v);
        ('rotor' => alike(@a.rotor(2 => -1).List, $v.rotor(2 => -1).List), 'combinations' => alike(@a.combinations.List, $v.combinations.List), 'permutations' => alike(@a.permutations.List, $v.permutations.List)) };
    law "$type: pick and roll give a cell", @filled, -> $r, $c, $v { my @a := make($r, $c, $v); ?$v.first(@a.pick) .defined && $v.first(@a.roll).defined };
    law "$type: keys, kv, pairs and antipairs name the cells by their indices", @filled, -> $r, $c, $v { my @a := make($r, $c, $v); my @k = (^$r X ^$c).map(*.List);
        ('keys' => alike(@a.keys.map(*.List).List, @k.List), 'pairs' => alike(@a.pairs.map({ (.key.List, .value) }).List, (^@k).map({ (@k[$_], $v[$_]) }).List), 'kv' => alike(@a.kv.map(-> $k, $x { ($k.List, $x) }).List, (^@k).map({ (@k[$_], $v[$_]) }).List),
         'antipairs' => alike(@a.antipairs.map({ (.key, .value.List) }).List, (^@k).map({ ($v[$_], @k[$_]) }).List)) };
    law "$type: the iterator walks the cells and ends", @filled, -> $r, $c, $v { my $it = make($r, $c, $v).iterator; my @got; loop { my $x := $it.pull-one; last if $x =:= IterationEnd; @got.push: $x }; alike(@got.List, $v) };
    law "$type: what would change the shape is refused, by name", @forbidden, -> $m, $arg { my @a := make(2, 2, (1, 2, 3, 4));
        my $e = exception-of { $arg.defined ?? @a."$m"($arg) !! @a."$m"() }; my &f = &::($m); my $s = exception-of { $arg.defined ?? f(@a, $arg) !! f(@a) };
        ('method' => $e ~~ X::IllegalOnFixedDimensionArray, 'operation' => $e.?operation eq $m, 'sub' => $s ~~ X::IllegalOnFixedDimensionArray && $s.?operation eq $m, 'unchanged' => alike(@a.values.List, (1, 2, 3, 4))) };
    law "$type: eager gives the array itself, and it is never lazy", @filled, -> $r, $c, $v { my @a := make($r, $c, $v); @a.eager === @a && (eager @a) === @a && @a.is-lazy === False };
    law "$type: .raku evaluates to an equal array", @filled.head(20).List, -> $r, $c, $v { my @a := make($r, $c, $v); my \b = EVAL(@a.raku); ('shape' => alike(b.shape, @a.shape), 'cells' => alike(b.values.List, $v), 'type' => b.WHAT === @a.WHAT || b.^name eq @a.^name) };
    law "$type: gist shows the rows", @filled, -> $r, $c, $v { make($r, $c, $v).gist.comb(/\d+/).List eqv $v.map(~*).List };
    law "$type: a clone has the shape and the cells, and its own containers", @filled, -> $r, $c, $v { my @a := make($r, $c, $v); my @b := @a.clone; my $same = @b.values.List eqv $v; @b[0; 0] = 99;
        ('shape' => alike(@b.shape, @a.shape), 'cells' => $same, 'separate' => equal(@a[0; 0], $v[0]) && equal(@b[0; 0], 99)) };
}

# One dimension can be turned round.
law 'reverse and rotate of one dimension are those of the list, and can be assigned back', pairs-of(@one, (-5 .. 5).list, :n(100)), -> $v, $n { my @a := Array.new(:shape($v.elems)); @a = $v.list; my $rev = @a.reverse.List; my $rot = @a.rotate($n).List; my $same = @a.List eqv $v.List;
    @a = @a.rotate($n); my $back = @a.List eqv $v.rotate($n).List; @a = @a.reverse; ('reverse' => alike($rev, $v.reverse.List), 'rotate' => alike($rot, $v.rotate($n).List), 'unchanged' => $same, 'assigned back' => $back && alike(@a.List, $v.rotate($n).reverse.List), 'shape' => alike(@a.shape, ($v.elems,))) };
law 'a clone of one dimension can be assigned a list', @one, -> $v { my @a := Array.new(:shape($v.elems)); @a = $v.list; my @b := @a.clone; @b = $v.reverse; alike(@b.List, $v.reverse.List) && alike(@a.List, $v.List) };
law 'the keys of one dimension are plain numbers', @one, -> $v { my @a := Array.new(:shape($v.elems)); @a = $v.list; alike(@a.keys.List, (^$v.elems).List) && alike(@a.kv.List, $v.kv.List) && alike(@a.pairs.List, $v.pairs.List) };

law 'keys of a native array of one dimension are plain numbers, as a method and as a sub', @one, -> $v { my @a := array[int].new(:shape($v.elems), $v.list); my @e := array[int].new(:shape($v.elems)); alike(@a.keys.List, (^$v.elems).List) && alike(keys(@a).List, (^$v.elems).List) && alike(@e.keys.List, (^$v.elems).List) && alike(keys(@e).List, (^$v.elems).List) };
law 'the subs reverse and rotate do as the methods', pairs-of(@one, (-5 .. 5).list, :n(100)), -> $v, $n { my @a := Array.new(:shape($v.elems)); @a = $v.list; my $k = $n % $v.elems; ('reverse' => alike(reverse(@a).List, (^$v.elems).map({ $v[$v.elems - 1 - $_] }).List), 'rotate' => alike(rotate(@a, $n).List, (|$v.skip($k), |$v.head($k)).List), 'unchanged' => alike(@a.List, $v.List)) };
law 'sink leaves a shaped array as it was', @filled, -> $r, $c, $v { my @a := shaped($r, $c, $v); my @n := native($r, $c, $v); @a.sink; sink @a; @n.sink; sink @n; alike(@a.values.List, $v) && alike(@n.values.List, $v) };

law 'what would change the shape is refused when the method or the sub is written out', (<Array array[int]> X @forbidden).map(-> ($type, $f) { ($type, $f[0], $f[1].defined ?? '1' !! '') }).List, -> $type, $m, $arg {
    my $make = "my \@a := {$type}.new(:shape(2;2)); ";
    my $method = exception-of({ EVAL "$make\@a.$m\($arg); 1" });
    my $sub = exception-of({ EVAL "$make$m \@a{ $arg ?? ", $arg" !! '' }; 1" });
    ('method' => $method ~~ X::IllegalOnFixedDimensionArray && same-str($method.operation, $m), 'sub' => $sub ~~ X::IllegalOnFixedDimensionArray && same-str($sub.operation, $m)) };

for ('Array' => &shaped, 'array[int]' => &native) -> (:key($type), :value(&make)) {
    law "$type: what would change the shape is refused, by the name of the method and of most subs", @forbidden, -> $m, $arg { my @a := make(2, 2, (1, 2, 3, 4));
        my $e = exception-of { $arg.defined ?? @a."$m"($arg) !! @a."$m"() }; my &f = &::($m); my $s = $m eq 'pop' | 'shift' ?? $e !! $m eq 'reverse' ?? exception-of({ reverse(@a) }) !! exception-of { $arg.defined ?? f(@a, $arg) !! f(@a) };
        ('method' => $e ~~ X::IllegalOnFixedDimensionArray && $e.operation eq $m, 'sub' => $s ~~ X::IllegalOnFixedDimensionArray && $s.operation eq $m, 'unchanged' => alike(@a.values.List, (1, 2, 3, 4))) };
}

done-laws;
