# Laws behind roast/S32-array/multislice-6e.t
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Arrays of arrays of arrays: 1 .. 3 rows, 1 .. 3 columns, 1 .. 3 deep, every leaf a different number.
my @shapes = (^60).map({ (1 + rnd(3), 1 + rnd(3), 1 + rnd(3)) });
sub cube($rows, $cols, $deep) { my $n = 0; my @c = (^$rows).map({ [ (^$cols).map({ [ (^$deep).map({ ++$n }) ] }) ] }); @c }
# A shape and three indices, each inside or just past its dimension.
my @at = (^300).map({ my ($r, $c, $d) = |one-of(@shapes); ($r, $c, $d, rnd($r + 1), rnd($c + 1), rnd($d + 1)) });
my @inside = @at.grep(-> ($r, $c, $d, $i, $j, $k) { $i < $r && $j < $c && $k < $d }).list;

law '@a[i;j;k] is @a[i][j][k]',                  @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    ('three' => @a[$i;$j;$k] === @a[$i][$j][$k], 'two' => @a[$i;$j] === @a[$i][$j]) };
law 'an index outside gives Any and creates nothing', @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my $in = $i < $r && $j < $c && $k < $d;
    my $got = @a[$i;$j;$k]; ('value' => $in || $got === Any, 'unchanged' => alike(@a, cube($r, $c, $d))) };
law 'indices count from the end with *-n',       @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    @a[*-($r - $i); *-($c - $j); *-($d - $k)] === @a[$i][$j][$k] };
law 'indices may be strings and fractions',      @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    @a[~$i; $j.Num; $k + 0.0] === @a[$i][$j][$k] };
law 'assigning to @a[i;j;k] assigns to @a[i][j][k]', @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my @b = cube($r, $c, $d);
    my $got = (@a[$i;$j;$k] = 999); @b[$i][$j][$k] = 999; ('returned' => $got === 999, 'array' => alike(@a, @b)) };
law 'assigning outside makes the element, as the nested form does', @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my @b = cube($r, $c, $d);
    @a[$i;$j;$k] = 999; @b[$i][$j][$k] = 999; alike(@a, @b) };

# Whatever and lists of indices.
law 'a * runs over a whole dimension',           @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    ('last' => alike(@a[$i;$j;*].List, @a[$i][$j].List), 'middle' => alike(@a[$i;*;$k].List, (^$c).map({ @a[$i][$_][$k] }).List),
     'first' => alike(@a[*;$j;$k].List, (^$r).map({ @a[$_][$j][$k] }).List),
     'all' => alike(@a[*;*;*].List, (1 .. $r * $c * $d).List)) };
law 'lists of indices give every combination, the last index fastest', @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    my @i = 0, $i; my @j = $j, 0; my @k = $k, 0, $k;
    alike(@a[@i;@j;@k].List, (@i X @j X @k).map(-> ($x, $y, $z) { @a[$x][$y][$z] }).List) };
law 'a multislice with one result is still a list when an index is a list', @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    alike(@a[$i;($j,);$k].List, (@a[$i][$j][$k],)) };

# The adverbs.
law ':exists says whether the whole path is there', @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my $in = $i < $r && $j < $c && $k < $d;
    ('exists' => (@a[$i;$j;$k]:exists) === $in, '!exists' => (@a[$i;$j;$k]:!exists) === !$in, 'unchanged' => alike(@a, cube($r, $c, $d))) };
law ':k, :kv and :p name an element by all its indices', @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my $in = $i < $r && $j < $c && $k < $d;
    my $v = $in ?? @a[$i][$j][$k] !! Nil;
    ('k' => $in ?? alike(@a[$i;$j;$k]:k, ($i, $j, $k)) !! !(@a[$i;$j;$k]:k).defined,
     'kv' => alike(@a[$i;$j;$k]:kv, $in ?? (($i, $j, $k), $v) !! ()),
     'p' => $in ?? alike(@a[$i;$j;$k]:p, Pair.new(($i, $j, $k), $v)) !! !(@a[$i;$j;$k]:p).defined,
     'v' => $in ?? (@a[$i;$j;$k]:v) === $v !! !(@a[$i;$j;$k]:v).defined) };
law ':exists with :kv and :p',                   @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my $in = $i < $r && $j < $c && $k < $d;
    ('kv' => alike(@a[$i;$j;$k]:exists:kv, $in ?? (($i, $j, $k), True) !! ()),
     'p' => $in ?? alike(@a[$i;$j;$k]:exists:p, Pair.new(($i, $j, $k), True)) !! !(@a[$i;$j;$k]:exists:p).defined) };
law ':delete returns the element and deletes as the nested form does', @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my @b = cube($r, $c, $d);
    my $in = $i < $r && $j < $c && $k < $d; my $want = $in ?? @b[$i][$j][$k] !! Nil;
    my $got = @a[$i;$j;$k]:delete; @b[$i][$j][$k]:delete if $in;
    ('returned' => $in ?? $got === $want !! !$got.defined, 'array' => alike(@a, @b)) };
law ':delete:exists and :delete:k',              @at, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d); my @b = cube($r, $c, $d); my @c = cube($r, $c, $d);
    my $in = $i < $r && $j < $c && $k < $d; my $e = @a[$i;$j;$k]:delete:exists; my $key = @b[$i;$j;$k]:delete:k; @c[$i;$j;$k]:delete;
    ('exists' => $e === $in, 'k' => $in ?? alike($key, ($i, $j, $k)) !! !$key.defined, 'deleted' => alike(@a, @c) && alike(@b, @c)) };
law 'adverbs over a * give one entry for each element', @inside, -> $r, $c, $d, $i, $j, $k { my @a = cube($r, $c, $d);
    ('k' => alike((@a[$i;*;$k]:k).List, (^$c).map({ ($i, $_, $k) }).List),
     'v' => alike((@a[$i;*;$k]:v).List, (^$c).map({ @a[$i][$_][$k] }).List),
     'kv' => alike((@a[$i;*;$k]:kv).List, (^$c).map({ |(($i, $_, $k), @a[$i][$_][$k]) }).List),
     'p' => alike((@a[$i;*;$k]:p).List, (^$c).map({ Pair.new(($i, $_, $k), @a[$i][$_][$k]) }).List),
     'exists' => alike((@a[$i;*;$k]:exists).List, (True xx $c).List)) };

done-laws;
