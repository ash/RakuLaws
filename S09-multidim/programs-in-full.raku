# Laws behind roast/S09-multidim/: the declarations, assignments and calls of those files, each with what it gives
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub got($program) { my Mu $r; my $e = exception-of({ $r = EVAL $program }); $e.defined ?? "died: $e.^name()" !! $r }
# &value gives what is in a container; &deep every list in it as a List, for comparing.
sub value($x) { $x }
sub deep($x) { $x ~~ Pair ?? (deep($x.key) => deep($x.value)) !! $x ~~ Iterable ?? $x.map({ deep($_).item }).List !! $x }

# ---- declarations with a shape ----

law 'a declaration: its shape, its elems, the places that take a value, and those that do not', (
    ('my @a[5];', (5,), 5, ('0', '4'), ('5',)), ('my @a[3, 3];', (3, 3), 3, <2;1 1;2>, <3;1 1;3 3;3>), ('my $dim = 4; my @a[$dim];', (4,), 4, ('0', '3'), ('4',)), ('my class C { has @.a[3, 3] }; my $c = C.new; my @a := $c.a;', (3, 3), 3, <2;1 1;2>, <3;1 1;3 3;3>),
    ('my int @a[3];', (3,), 3, ('0', '2'), ('3',)), ('my int @a[2;2];', (2, 2), 2, <0;1 1;0>, <2;1 1;2 2;2>), ('my @a := Array.new(:shape(2;2));', (2, 2), 2, <0;0 1;1>, <2;0 0;2>), ('my @a := array[int].new(:shape(2;2));', (2, 2), 2, <0;0 1;1>, <2;0 0;2>)), -> $declare, $shape, $elems, @in, @out {
    ('shape' => alike(got("$declare \@a.shape"), $shape), 'elems' => same(got("$declare \@a.elems"), $elems), 'inside' => so(@in.map({ got("$declare \@a[$_] = 1; \@a[$_]") === 1 }).all), 'outside' => so(@out.map({ got("$declare \@a[$_] = 1; 'lives'").starts-with('died') }).all)) };
law 'without a shape it is one star', ('my @a;', 'my Int @b;', 'my int @c;'), -> $declare { my $s = got("$declare {$declare.comb(/'@' \w/)[0]}.shape"); equal($s.elems, 1) && $s[0] ~~ Whatever };
my $two = 'my @a[2;3] = <a b c>, <d e f>; '; my $numbers = 'my @na[2;3] = (1, 2, 3), (4, 5, 6); ';
law 'a declaration with values: the cells, where the values fit', (
    ('my @x[3] = 1, 2, 3', (1, 2, 3)), ('my @x[3] = 1, 2', (1, 2, Any)), ('my @x[3] = <a b c>', <a b c>), ('my @x[2;2] = <a b>, <c d>', <a b c d>), ('my @x[2;2] = (<a b>,)', ('a', 'b', Any, Any)), ('my @x[2;2] = (<a>,), <c d>', ('a', Any, 'c', 'd')), ($two ~ 'my @x[2;3] = @a', <a b c d e f>),
    ('my int @x[3] = 1, 2, 3', (1, 2, 3)), ('my int @x[3] = 1, 2', (1, 2, 0)), ('my int @x[3] = 42, 43, 44', (42, 43, 44)), ('my int @x[2;2] = (1, 2), (3, 4)', (1, 2, 3, 4)), ('my int @x[2;2] = ((1, 2),)', (1, 2, 0, 0)), ('my int @x[2;2] = (1,), (3, 4)', (1, 0, 3, 4)), ($numbers ~ 'my int @x[2;3] = @na', (1, 2, 3, 4, 5, 6)),
    ('my int @nx[2;2] = (0, 1), (2, 3); my @x[2;2] = @nx', (0, 1, 2, 3)), ('my @y[2;2] = (0, 1), (2, 3); my int @x[2;2] = @y', (0, 1, 2, 3)), ('my Str @x[3;3] = <a b c>, <d e f>, <g h i>', <a b c d e f g h i>), ('my Str @x[2;2] = <a b>, <c d>', <a b c d>)), -> $program, $want {
    my ($cells, $keys) = |got($program ~ '; (@x.keys.map(-> $k { @x.AT-POS(|$k) }).map({ .defined ?? $_ !! Any }).List, @x.keys.elems)'); ('cells' => alike($cells.List, $want), 'how many' => equal($keys, $want.elems)) };
law 'a declaration with values that do not fit, and the exception', (('my @x[3] = 1, 2, 3, 4', Any), ('my @x[2;2] = <a b>, <c d>, <e f>', Any), ('my @x[2;2] = <a b>, <c d e>', Any), ('my @x[2;2] = <a b c d>', 'X::Assignment::ToShaped'), |<2;2 2;4 3;3>.map({ ($two ~ "my \@x[$_] = \@a", 'X::Assignment::ArrayShapeMismatch').item }),
    ('my int @x[3] = 1, 2, 3, 4', Any), ('my int @x[2;2] = (1, 2), (3, 4), (5, 6)', Any), ('my int @x[2;2] = (1, 2), (3, 4, 5)', Any), ('my int @x[2;2] = (1, 2, 3, 4)', 'X::Assignment::ToShaped'), |<2;2 2;4 3;3>.map({ ($numbers ~ "my int \@x[$_] = \@na", 'X::Assignment::ArrayShapeMismatch').item })), -> $program, $type {
    my $e = exception-of({ EVAL $program; 1 }); ('refused' => $e.defined, 'type' => !$type.defined || ($e.defined && same-str($e.^name, $type))) };

my @k = (0, 0), (0, 1), (1, 0), (1, 1);

# ---- one cell after another, by methods and by subscripts ----

law 'BIND-POS on an array of 2 by 2 puts the value itself there; so does := ', [1], -> $ { my @a := Array.new(:shape(2;2)); @a.ASSIGN-POS(1, 0, 'c'); @a.BIND-POS(1, 0, 'x'); my @b := Array.new(:shape(2;2)); @b[0;1] = 'b'; @b[0;1] := 42;
    ('BIND-POS' => same-str(@a.AT-POS(1, 0), 'x') && throws-a({ @a.ASSIGN-POS(1, 0, 'e') }) && same-str(@a[1;0], 'x'), ':=' => same(@b[0;1], 42) && throws-a({ @b[0;1] = 100 }), 'outside' => throws-a({ @b[2;0] := 1 }) && throws-a({ @b[0;2] := 1 }) && throws-a({ @a.BIND-POS(2, 0, 1) })) };
law 'an empty array of 2 by 2 has no cell, then those assigned, and one less after :delete', ('Array', 'int', 'num'), -> $kind { my @a := $kind eq 'Array' ?? Array.new(:shape(2;2)) !! $kind eq 'int' ?? array[int].new(:shape(2;2)) !! array[num].new(:shape(2;2)); my $native = $kind ne 'Array'; my @v = $kind eq 'num' ?? (4e2, 4e3, 4e4, 4e5) !! (42, 43, 44, 45);
    my @cells = (0, 0), (0, 1), (1, 0), (1, 1); sub there { @cells.map({ @a.EXISTS-POS(|$_) }).List }; sub by-subscript { (@a[0;0]:exists, @a[0;1]:exists, @a[1;0]:exists, @a[1;1]:exists) }; my $before = there() eqv ($native xx 4).List && by-subscript() eqv ($native xx 4).List; @a.ASSIGN-POS(|@cells[$_], @v[$_]) for ^4;
    my $read = @cells.map({ value(@a.AT-POS(|$_)) }).eager.List; my $after = there() eqv (True xx 4).List && by-subscript() eqv (True xx 4).List; my $outside = !@a.EXISTS-POS(1, 2) && !@a.EXISTS-POS(2, 1) && !(@a[1;2]:exists) && !(@a[2;1]:exists); my $rows = (@a.EXISTS-POS(0), @a.EXISTS-POS(1), @a.EXISTS-POS(2), @a[0]:exists, @a[1]:exists, @a[2]:exists);
    my $refused = throws-a({ @a.AT-POS(2, 0) }) && throws-a({ @a.AT-POS(0, 2) }) && throws-a({ @a.ASSIGN-POS(2, 0, @v[0]) }) && throws-a({ @a.ASSIGN-POS(0, 2, @v[0]) }) && throws-a({ @a[2;0] }) && throws-a({ @a[0;2] = @v[0] });
    my $delete = $native ?? throws-a({ @a.DELETE-POS(1, 1) }) && throws-a({ @a.BIND-POS(1, 0, 'x') }) !! do { @a.DELETE-POS(1, 1); my $one = there() eqv (True, True, True, False); @a[1;0]:delete; $one && there() eqv (True, True, False, False) && throws-a({ @a.DELETE-POS(2, 0) }) && throws-a({ @a.DELETE-POS(0, 2) }) };
    ('before' => $before, 'values' => alike($read, @v.List), 'after' => $after, 'outside' => $outside, 'rows' => alike($rows, (True, True, False, True, True, False)), 'refused' => $refused, 'delete' => $delete, 'shape' => alike(@a.shape.List, (2, 2))) };
law 'one index for two dimensions, by method and by subscript: the exception and its three values', (('assign to', { @^a.ASSIGN-POS(0, 'e') }), ('assign to', { @^a[0] = 'e' }), ('delete from', { @^a.DELETE-POS(0) }), ('delete from', { @^a[0]:delete })), -> $operation, &does { my @a := Array.new(:shape(2;2)); my $e = exception-of({ does(@a) });
    ('type' => $e ~~ X::NotEnoughDimensions, 'operation' => same-str(~($e.?operation // ''), $operation), 'got' => equal($e.?got-dimensions // 0, 1), 'needed' => equal($e.?needed-dimensions // 0, 2)) };
law 'a star for one dimension: Roast asks that it lives, and marks it todo for Rakudo', [1], -> $ { my @a := Array.new(:shape(2;2)); @a[0;0] = 'a'; @a[0;1] = 'b'; @a[1;0] = 'c'; @a[1;1] = 'd'; alike(@a[*;0].List, ('a', 'c')) };
law 'arrays in an array, by two indices and by three: each method', [1], -> $ { my @a = [1, 2], [3, 4]; my $read = @k.map({ value(@a.AT-POS(|$_)) }).eager.List; my $there = (@a.EXISTS-POS(0, 0), @a.EXISTS-POS(1, 1), @a.EXISTS-POS(2, 0), @a.EXISTS-POS(0, 2), @a.EXISTS-POS(-1, 0), @a.EXISTS-POS(-1, 1), @a.EXISTS-POS(1, -1));
    @a.ASSIGN-POS(|$_) for (0, 0, 5), (0, 1, 6), (1, 0, 7), (1, 1, 8), (1, 2, 9); my $written = @a.map({ .map({ value($_) }).eager.List }).eager.List; @a.DELETE-POS(1, 2); my $deleted = @a.map({ .map({ value($_) }).eager.List }).eager.List; @a.BIND-POS(0, 0, 42);
    my @b = [[1, 2], [3, 4]], [[5, 6], [7, 8]]; my $deep = @k.map({ value(@b.AT-POS(0, |$_)) }).eager.List; @b.ASSIGN-POS(|$_) for (0, 0, 0, 5), (0, 1, 0, 6), (1, 0, 0, 7), (1, 1, 0, 8); my $wrote = @k.map({ value(@b[.[0]][.[1]][0]) }).eager.List; @b.DELETE-POS(1, 1, 0); @b.BIND-POS(0, 0, 0, 42);
    ('AT-POS' => alike($read, (1, 2, 3, 4)), 'EXISTS-POS' => alike($there, (True, True, False, False, False, False, False)), 'ASSIGN-POS' => alike($written, ((5, 6), (7, 8, 9))), 'DELETE-POS' => alike($deleted, ((5, 6), (7, 8))) && !(@a[1][2]:exists), 'BIND-POS' => same(@a.AT-POS(0, 0), 42) && throws-a({ @a.ASSIGN-POS(0, 0, 69) }) && same(@a[0][0], 42),
     'three: AT-POS' => alike($deep, (1, 2, 3, 4)), 'three: ASSIGN-POS' => alike($wrote, (5, 6, 7, 8)), 'three: DELETE-POS' => !(@b[1][1][0]:exists), 'three: BIND-POS' => same(@b.AT-POS(0, 0, 0), 42) && throws-a({ @b.ASSIGN-POS(0, 0, 0, 69) })) };
law 'reading with a negative index gives a Failure and throws nothing yet; assigning throws', ((-1, 0), (-1, 1), (1, -1), (0, -1), (-1, 0, 0), (-1, 1, 0), (1, -1, 0), (1, 1, -1)), -> @i { my @a = [[1, 2], [3, 4]], [[5, 6], [7, 8]]; my $r = @a.AT-POS(|@i); my $is = $r ~~ Failure; $r.so if $is; ('Failure' => $is, 'ASSIGN-POS' => throws-a({ @a.ASSIGN-POS(|@i, 42) }), 'EXISTS-POS' => @a.EXISTS-POS(|@i) === False) };
law 'AT-POS(0) of a scalar is its container', [1], -> $ { my $a = 42; my $read = value($a.AT-POS(0)); my $given = value($a.AT-POS(0) = 666); alike(($read, $given, $a), (42, 666, 666)) };

# ---- the methods and the subs of an array of 2 by 2 ----

for ('Array' => { my @a := Array.new(:shape(2;2)); @a[0;0] = 'a'; @a[0;1] = 'b'; @a[1;0] = 'c'; @a[1;1] = 'd'; @a }, 'array[int]' => { my @a := array[int].new(:shape(2;2)); @a[0;0] = 42; @a[0;1] = 43; @a[1;0] = 44; @a[1;1] = 45; @a }) -> (:key($type), :value(&make)) {
    my $l = $type eq 'Array' ?? <a b c d> !! (42, 43, 44, 45); my &twice = $type eq 'Array' ?? (* x 2) !! (* + 2); my $doubled = $type eq 'Array' ?? <aa bb cc dd> !! (44, 45, 46, 47); my &by = $type eq 'Array' ?? { $_ } !! { -$_ }; my $sorted = $type eq 'Array' ?? $l !! (45, 44, 43, 42);
    my @rows = ('keys', { .keys }, { keys($_) }, @k.List), ('values', { .values }, { values($_) }, $l), ('kv', { .kv }, { kv($_) }, (^4).map({ |(@k[$_], $l[$_]) }).List), ('pairs', { .pairs }, { pairs($_) }, (^4).map({ @k[$_] => $l[$_] }).List), ('antipairs', { .antipairs }, { .antipairs }, (^4).map({ $l[$_] => @k[$_] }).List), ('flat', { .flat }, { flat($_) }, $l), ('join', { .join(',') }, { join(',', $_) }, $l.join(',')),
        ('map', { .map(&twice) }, { map(&twice, $_) }, $doubled), ('sort', { .sort(&by) }, { sort(&by, $_) }, $sorted), ('elems', { .elems }, { elems($_) }, 2), ('Slip', { .Slip }, { .Slip }, $l), ('pick(*)', { .pick(*).sort }, { .pick(*).sort }, $l), ('is-lazy', { .is-lazy }, { .is-lazy }, False), ('rotor', { .rotor(2 => -1) }, { .rotor(2 => -1) }, (($l[0], $l[1]), ($l[1], $l[2]), ($l[2], $l[3]))),
        ('combinations', { .combinations }, { .combinations }, ((), |$l.map({ ($_,) }), ($l[0, 1]), ($l[0, 2]), ($l[0, 3]), ($l[1, 2]), ($l[1, 3]), ($l[2, 3]), ($l[0, 1, 2]), ($l[0, 1, 3]), ($l[0, 2, 3]), ($l[1, 2, 3]), $l)), ('permutations', { .permutations.elems, .permutations[0], .permutations[23] }, { .permutations.elems, .permutations[0], .permutations[23] }, (24, $l, $l.reverse.List));
    law "$type of 2 by 2: each method, and its sub, with the list it gives", @rows, -> $name, &by-method, &by-sub, $want { my $m = by-method(make()); my $s = by-sub(make()); ('method' => alike(deep($m), deep($want)), 'sub' => alike(deep($s), deep($want))) };
    law "$type of 2 by 2: pick and roll, the iterator, eager, sink and the two texts", [1], -> $ { my @a := make(); my $it = @a.iterator; my $walk = (^4).map({ value($it.pull-one) }).eager.List; my $end = $it.pull-one =:= IterationEnd; my $none = !exception-of({ @a.sink; sink @a; 1 }).defined;
        ('pick, roll' => ?($l.first(@a.pick).defined && $l.first(@a.roll).defined), 'iterator' => alike($walk, $l) && $end, 'eager' => @a.eager === @a && (eager @a) === @a, 'sink' => $none,
         'raku' => same-str(@a.raku, $type eq 'Array' ?? 'Array.new(:shape(2, 2), ["a", "b"], ["c", "d"])' !! 'array[int].new(:shape(2, 2), [42, 43], [44, 45])'), 'gist' => same-str(@a.gist, $type eq 'Array' ?? "[[a b]\n [c d]]" !! "[[42 43]\n [44 45]]")) };
}
law 'one dimension of four or five: keys, reverse and rotate, by method and by sub, and assigned back', [1], -> $ { my @a := Array.new(:shape(4)); my $keys = @a.keys.List; my $n := array[int].new(:shape(4)); @a = 1 .. 4; my @b[5] = ^5; @b = @b.rotate; my $rotated = @b.raku; @b = @b.reverse;
    ('keys' => alike($keys, (0, 1, 2, 3)) && alike(keys(@a).List, (0, 1, 2, 3)) && alike($n.keys.List, (0, 1, 2, 3)) && alike(keys($n).List, (0, 1, 2, 3)), 'reverse' => alike(@a.reverse.List, (4, 3, 2, 1)) && alike(reverse(@a).List, (4, 3, 2, 1)), 'rotate' => alike(@a.rotate(-1).List, (4, 1, 2, 3)) && alike(rotate(@a, -1).List, (4, 1, 2, 3)),
     'assigned back' => same-str($rotated, 'Array.new(:shape(5,), [1, 2, 3, 4, 0])') && same-str(@b.raku, 'Array.new(:shape(5,), [0, 4, 3, 2, 1])')) };
law 'a clone has the shape and containers of its own', [1], -> $ { my @a[2;2] = (1, 1), (1, 1); my @b := @a.clone; @a[1;1] = 'X'; alike(@b.shape.List, (2, 2)) && same(@b[1;1], 1) && same-str(@a[1;1], 'X') };

done-laws;
