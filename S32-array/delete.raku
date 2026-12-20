# Laws behind roast/S32-array/delete.t, delete-adverb.t, delete-adverb-native.t and exists-adverb.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists.grep(*.elems).list;

# An array and an index inside it; an array and a few indices (repeats allowed), in no order.
my @one  = (^300).map({ my $l = one-of(@lists); ($l, rnd($l.elems)) });
my @many = (^300).map({ my $l = one-of(@lists); ($l, [ (^rnd($l.elems + 2)).map({ rnd($l.elems) }) ]) });
# An index that may be past the end.
my @any  = (^300).map({ my $l = one-of(@lists); ($l, rnd($l.elems + 4)) });

# The length an array has after the indices in @gone were deleted: holes at the end are dropped.
sub length-after(@l, @gone) { my $left = (^@l.elems).grep({ $_ ∉ @gone }).max; $left ~~ Int ?? $left + 1 !! 0 }

# ---- :exists ----

law ':exists is true for exactly the indices below elems',  @any, -> $l, $i { my @a = @$l;
    ('exists' => (@a[$i]:exists) === ($i < @a.elems), '!exists' => (@a[$i]:!exists) === ($i >= @a.elems)) };
law ':exists of a slice is :exists of each index',          @many, -> $l, $idx { my @a = @$l; my @i = flat @$idx, @a.elems, @a.elems + 2;
    ('exists' => alike((@a[@i]:exists).List, @i.map({ @a[$_]:exists }).List), '!exists' => alike((@a[@i]:!exists).List, @i.map({ !(@a[$_]:exists) }).List)) };
law ':exists counts from the end with *-k',                 @one, -> $l, $i { my @a = @$l; my $k = @a.elems - $i;
    (@a[*-$k]:exists) === True && (@a[*-(@a.elems + 1)]:exists) === False };
law ':exists does not create the element',                  @any, -> $l, $i { my @a = @$l; @a[$i + @a.elems]:exists; @a[$i]:exists; alike(@a, [@$l]) };
law ':exists with :kv and :p gives the index with the answer', @any, -> $l, $i { my @a = @$l; my $e = $i < @a.elems;
    ('kv' => alike(@a[$i]:exists:kv, $e ?? ($i, True) !! ()), 'p' => alike(@a[$i]:exists:p, $e ?? ($i => True) !! ()),
     '!kv' => alike(@a[$i]:exists:!kv, ($i, $e)), '!p' => alike(@a[$i]:exists:!p, ($i => $e))) };
law 'an element assigned past the end exists, the gap does not', @any, -> $l, $i { my @a = @$l; my $at = @a.elems + $i + 1; @a[$at] = 0;
    ('elems' => equal(+@a, $at + 1), 'set' => (@a[$at]:exists) === True, 'gap' => (@a[$at - 1]:exists) === False,
     'gap value' => @a[$at - 1] === Any) };

# ---- :delete of one element ----

law ':delete returns the element',                          @one, -> $l, $i { my @a = @$l; (@a[$i]:delete) === $l[$i] };
law 'a deleted element no longer exists and reads as Any',  @one, -> $l, $i { my @a = @$l; @a[$i]:delete;
    ('exists' => (@a[$i]:exists) === False, 'value' => @a[$i] === Any) };
law 'deleting the last element shortens the array, any other leaves a hole', @one, -> $l, $i { my @a = @$l; @a[$i]:delete;
    equal(+@a, $i == $l.end ?? $l.elems - 1 !! $l.elems) };
law 'the other elements stay where they were',              @one, -> $l, $i { my @a = @$l; @a[$i]:delete;
    so all (^@a.elems).grep(* != $i).map({ @a[$_] === $l[$_] && (@a[$_]:exists) }) };
law 'deleting past the end returns Any and changes nothing', @any, -> $l, $i { my @a = @$l; my $got = @a[@a.elems + $i]:delete;
    ('value' => $got === Any, 'array' => alike(@a, [@$l])) };
law 'deleting twice returns the element, then Any',         @one, -> $l, $i { my @a = @$l; my $x = @a[$i]:delete; my $y = @a[$i]:delete;
    $x === $l[$i] && $y === Any };
law 'assigning to a hole fills it',                         @one, -> $l, $i { my @a = @$l; my $v = @a[$i]:delete; @a[$i] = $v; alike(@a, [@$l]) };
law ':delete counts from the end with *-k',                 @one, -> $l, $i { my @a = @$l; my @b = @$l; my $k = @a.elems - $i;
    my $x = @a[*-$k]:delete; my $y = @b[$i]:delete; $x === $y && alike(@a, @b) };
law ':!delete and :delete(False) only read',                @one, -> $l, $i { my @a = @$l; my $no = False;
    ('!delete' => (@a[$i]:!delete) === $l[$i], 'False' => (@a[$i]:delete(False)) === $l[$i], 'variable' => (@a[$i]:delete($no)) === $l[$i],
     'zero' => (@a[$i]:delete(0)) === $l[$i], 'array' => alike(@a, [@$l])) };
law ':delete(True) and :delete(1) delete',                  @one, -> $l, $i { my @a = @$l; my @b = @$l; my @c = @$l; my $yes = True;
    my $x = @a[$i]:delete(1); my $y = @b[$i]:delete($yes); my $z = @c[$i]:delete;
    $x === $z && $y === $z && alike(@a, @c) && alike(@b, @c) };

# ---- :delete of several ----

law 'a slice :delete returns the elements, a repeated index gives Any', @many, -> $l, $idx { my @a = @$l; my @got = @a[@$idx]:delete;
    my %seen; alike(@got, [ $idx.map({ %seen{$_}++ ?? Any !! $l[$_] }) ]) };
law 'after deleting some indices: the length, the holes and the rest', @many, -> $l, $idx { my @a = @$l; @a[@$idx]:delete;
    ('elems' => equal(+@a, length-after($l, $idx)),
     'holes' => so all((^@a.elems).map({ (@a[$_]:exists) === ($_ ∉ @$idx) })),
     'rest'  => so all((^@a.elems).grep({ $_ ∉ @$idx }).map({ @a[$_] === $l[$_] }))) };
law 'a slice :delete is the single deletions in turn',      @many, -> $l, $idx { my @a = @$l; my @b = @$l;
    my @x = @a[@$idx]:delete; my @y = $idx.map({ @b[$_]:delete }); alike(@x, @y) && alike(@a, @b) };
law 'deleting every element empties the array',             @lists, -> $l { my @a = @$l; @a[^@a.elems]:delete; +@a == 0 && alike(@a, []) };
law 'deleting a range leaves the same as deleting its indices', @many, -> $l, $idx { my @a = @$l; my @b = @$l;
    my ($from, $to) = ($idx.min, $idx.max).map({ $_ ~~ Int ?? $_ !! 0 });
    my @x = @a[$from .. $to]:delete; my @y = @b[($from .. $to).list]:delete; alike(@x, @y) && alike(@a, @b) };
law 'a lone element past a gap is deleted with the gap',    @any, -> $l, $i { my @a; @a[$i] = 'x'; @a[$i]:delete; +@a == 0 };

# ---- :delete with the other adverbs ----

law ':delete:exists says whether there was something to delete', @any, -> $l, $i { my @a = @$l; my @b = @$l; my $e = $i < $l.elems;
    my $got = @a[$i]:delete:exists; @b[$i]:delete;
    ('answer' => $got === $e, 'deleted' => alike(@a, @b), 'again' => (@a[$i]:delete:exists) === False, '!exists' => (@b[$i]:delete:!exists) === True) };
law ':delete with :k, :v, :kv and :p gives what they give without it', @any, -> $l, $i {
    my @k = @$l; my @v = @$l; my @kv = @$l; my @p = @$l; my @gone = @$l; my @a = @$l; @gone[$i]:delete;
    ('k' => alike(@k[$i]:delete:k, @a[$i]:k), 'v' => alike(@v[$i]:delete:v, @a[$i]:v), 'kv' => alike(@kv[$i]:delete:kv, @a[$i]:kv),
     'p' => alike(@p[$i]:delete:p, @a[$i]:p), 'all deleted' => alike(@k, @gone) && alike(@v, @gone) && alike(@kv, @gone) && alike(@p, @gone)) };
law ':delete with the negated adverbs gives the index also for nothing', @any, -> $l, $i { my @k = @$l; my @kv = @$l; my @p = @$l; my $v = $l[$i];
    ('!k' => alike(@k[$i]:delete:!k, $i), '!kv' => alike(@kv[$i]:delete:!kv, ($i, $v)), '!p' => alike(@p[$i]:delete:!p, ($i => $v))) };
law 'a slice :delete with :k, :v, :kv and :p',              @many, -> $l, $idx { my @i = $idx.unique;
    my @k = @$l; my @v = @$l; my @kv = @$l; my @p = @$l; my @a = @$l;
    ('k' => alike((@k[@i]:delete:k).List, (@a[@i]:k).List), 'v' => alike((@v[@i]:delete:v).List, (@a[@i]:v).List),
     'kv' => alike((@kv[@i]:delete:kv).List, (@a[@i]:kv).List), 'p' => alike((@p[@i]:delete:p).List, (@a[@i]:p).List)) };
law 'a slice :delete:exists answers for each index',        @many, -> $l, $idx { my @a = @$l; my @i = flat $idx.unique, $l.elems + 1;
    alike((@a[@i]:delete:exists).List, @i.map(* < $l.elems).List) };

# ---- typed and native arrays ----

law 'a hole in a typed array reads as the type',            @one, -> $l, $i { my Int @a = @$l; my $got = @a[$i]:delete;
    ('returned' => $got === $l[$i], 'hole' => @a[$i] === Int, 'exists' => (@a[$i]:exists) === False,
     'elems' => equal(+@a, $i == $l.end ?? $l.elems - 1 !! $l.elems)) };
law 'a native int index deletes as an Int index',           @one, -> $l, $i { my @a = @$l; my @b = @$l; my int $n = $i;
    my $x = @a[$n]:delete; my $y = @b[$i]:delete;
    ('value' => $x === $y, 'array' => alike(@a, @b), 'exists' => (@a[$n]:exists) === False, 'p' => alike(@a[$n]:delete:!p, ($i => Any))) };
law 'a native int index with the adverbs',                  @any, -> $l, $i { my @a = @$l; my int $n = $i;
    ('exists' => (@a[$n]:exists) === (@a[$i]:exists), 'k' => alike(@a[$n]:k, @a[$i]:k), 'kv' => alike(@a[$n]:kv, @a[$i]:kv),
     'p' => alike(@a[$n]:p, @a[$i]:p), 'v' => alike(@a[$n]:v, @a[$i]:v)) };

# Roast's arrays, each with the indices that go one after the other. A range goes as one.
law 'elements deleted one after the other: what each gives, the holes and the length', ((<a b c d>, (2, 3)), (<a b c d e f>, (2 .. 4,)), (<a b c d e f>, (2 ^.. 4,)), (<a b c d e f>, (5, 3, 4)), ((1 .. 10).List, (3, 9, 8))).List, -> $l, $gone { my @a = $l.list; my @b = $l.list; my @seen; my @got = $gone.map({ $_ ~~ Range ?? (@a[$_.list]:delete) !! (@a[$_]:delete) });
    my @at = $gone.map({ |$_.list }); @b[*-(@b - $_)]:delete for @at; my $want = (^length-after($l, @at)).map({ $_ (elem) @at ?? 'Any()' !! $l[$_] }).join(' ');
    ('gives' => same-str(~@got, ~$l[@at]), 'left' => same-str(@a.map({ $_ // 'Any()' }).join(' '), $want), 'from the end' => same-str(@b.map({ $_ // 'Any()' }).join(' '), $want), 'length' => equal(+@a, length-after($l, @at))) };

done-laws;
