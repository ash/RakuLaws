# Laws behind roast/S09-typed-arrays/native-shape1-int.t, native-shape1-num.t and native-shape1-str.t
# Not covered: that a shaped native array is Positional[T] (todo for Rakudo); S09-multidim has the laws about more dimensions
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# For each element type: how to make a value of it from a small number, and what an element not given holds.
my %kind = int => [int, { $_ - 5 }, 0], int8 => [int8, { $_ - 5 }, 0], int16 => [int16, { $_ - 5 }, 0], int32 => [int32, { $_ - 5 }, 0], uint8 => [uint8, { $_ + 0 }, 0], uint32 => [uint32, { $_ + 0 }, 0], uint => [uint, { $_ + 0 }, 0],
    num => [num, { ($_ - 5) / 4e0 }, 0e0], num32 => [num32, { ($_ - 5) / 4e0 }, 0e0], str => [str, { ('', 'a' .. 'z').flat[$_] }, ''];
my @types = %kind.keys.sort.List;
my @given = (^250).map({ my $t = @types[$_ % @types]; my $n = 1 + rnd(7); ($t, $n, (^rnd($n + 1)).map({ %kind{$t}[1](rnd(11)) }).List) }).List;
my @full  = @given.map({ ($_[0], (^$_[1]).map(-> $ { %kind{$_[0]}[1](rnd(11)) }).List) }).List;
sub empty($t, $n) { array[%kind{$t}[0]].new(:shape($n)) }
sub filled($t, $l) { array[%kind{$t}[0]].new(:shape($l.elems), |$l) }

law 'a shape is a number of elements, all zero at first', @given, -> $t, $n, $ { my @a := empty($t, $n);
    ('elems' => equal(@a.elems, $n) && equal(+@a, $n) && equal(@a.end, $n - 1), 'shape' => alike(@a.shape, ($n,)), 'of' => @a.of === %kind{$t}[0], 'values' => so(@a.map({ $_ === %kind{$t}[2] }).all), 'Positional' => @a ~~ Positional, 'lazy' => @a.is-lazy === False) };
law 'an assignment fills from the front and clears the rest', @given, -> $t, $n, $l { my @a := empty($t, $n); my @b := filled($t, (%kind{$t}[1](7) xx $n).List); @a = $l.list; @b = $l.list; my @want = |$l, |(%kind{$t}[2] xx $n - $l.elems);
    ('fresh' => alike(@a.List, @want.List), 'over others' => alike(@b.List, @want.List)) };
law 'the constructor takes the values', @full, -> $t, $l { alike(filled($t, $l).List, $l) };
law 'too many values are refused', @full, -> $t, $l { my @a := empty($t, $l.elems); throws-a({ @a = |$l, $l[0]; 1 }) };
law 'an index outside throws, and does not grow the array', @full, -> $t, $l { my @a := filled($t, $l); my $n = $l.elems; ('read' => throws-a({ @a[$n] }), 'write' => throws-a({ @a[$n] = $l[0] }), 'elems' => equal(@a.elems, $n), 'exists' => !(@a[$n]:exists) && (@a[$n - 1]:exists)) };
law 'list methods give what they give on the list', @full, -> $t, $l { my @a := filled($t, $l); my $x = $l[0];
    ('map' => alike(@a.map({ ($_, 1) }).List, $l.map({ ($_, 1) }).List), 'grep' => alike(@a.grep($x).List, $l.grep($x).List), 'grep :kv' => alike(@a.grep($x, :kv).List, $l.grep($x, :kv).List), 'first :p' => alike(@a.first($x, :p), $l.first($x, :p)),
     'sort' => alike(@a.sort.List, $l.sort.List), 'unique' => alike(@a.unique.List, $l.unique.List), 'squish' => alike(@a.squish.List, $l.squish.List), 'join' => same-str(@a.join(':'), $l.join(':')), 'kv' => alike(@a.kv.List, $l.kv.List), 'pairs' => alike(@a.pairs.List, $l.pairs.List),
     'antipairs' => alike(@a.antipairs.List, $l.antipairs.List), 'flat' => alike(@a.flat.List, $l), 'Str' => same-str(@a.Str, $l.join(' ')), 'gist' => same-str(@a.gist, '[' ~ $l.join(' ') ~ ']'), 'ends' => alike(@a[*-1, 0].List, ($l[*-1], $l[0]))) };
law 'a loop and a map change the elements', @full.grep({ $_[0] ne 'str' }).List, -> $t, $l { my @a := filled($t, $l); $_++ for @a; my $one = @a.map(* + 0).eager.List; @a.map({ $_ += 1 }).sink; alike($one, $l.map(* + 1).List) && alike(@a.List, $l.map(* + 2).List) };
law 'nothing that would change the size is allowed', @full, -> $t, $l { my @a := filled($t, $l); my $x = $l[0];
    ('pop' => throws-a({ @a.pop }), 'shift' => throws-a({ @a.shift }), 'push' => throws-a({ @a.push($x) }), 'unshift' => throws-a({ @a.unshift($x) }), 'append' => throws-a({ @a.append($x) }), 'prepend' => throws-a({ @a.prepend($x) }), 'splice' => throws-a({ @a.splice }),
     'bind' => throws-a({ @a[0] := $x }), 'delete' => throws-a({ @a[0]:delete }), 'unchanged' => alike(@a.List, $l)) };
law 'to a plain array and back', @full, -> $t, $l { my @a := filled($t, $l); my @p = @a; my @b := empty($t, $l.elems); @b = @p; ('plain' => alike(@p.List, $l) && @p.WHAT === Array, 'back' => alike(@b.List, $l), 'matches' => ?(@a ~~ @b)) };
law 'a value of another type is refused', @types, -> $t { my @a := empty($t, 3); my $x = $t eq 'str' ?? 1 !! 'a'; throws-a({ @a[0] = $x }) && throws-a({ @a = $x, $x; 1 }) };
law '.raku names the type, the shape and the values', @full, -> $t, $l { same-str(filled($t, $l).raku, "array[$t].new(:shape({$l.elems},), [" ~ $l.map(*.raku).join(', ') ~ '])') };

done-laws;
