# Laws behind roast/S32-array/multislice-6e.t
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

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

# ---- all of it together ----

# The answer that a multislice with adverbs should give: one entry for each path its levels name, in order.
# A level is one index, a list of them, a range without an end, a block that gives a list, or * for all there are. Nothing is there below what is not there.
my @said = |(('', ':!delete', ':delete', ':delete(True)', ':delete(False)') X~ ('', ':k', ':v', ':kv', ':p', ':exists', ':exists:kv', ':exists:p')), ':!exists';
my %code = EVAL 'use v6.e.PREVIEW; Map.new(' ~ @said.map({ "'$_' => -> \\a, \\x, \\y, \\z \{ a[x<>;y<>;z<>]$_ \}" }).join(",\n") ~ ')';
# Some elements are arrays of one number.
sub mixed-cube($r, $c, $d) { my @a = cube($r, $c, $d); for ^$r X ^$c X ^$d -> ($i, $j, $k) { my $n = @a[$i][$j][$k]; @a[$i][$j][$k] = [$n,] if $n %% 3 }; @a }
my %level = one => { $_ }, list => { ($_, $_ + 1) }, more => { (0, 2) }, endless => { $_ ^.. * }, all => { * }, block => { my $n = $_; -> $ { (0, $n + 1) } };
sub named($level, $i, $size) { given $level { when 'one' { ($i,) }; when 'list' { ($i, $i + 1) }; when 'more' { (0, 2) }; when 'endless' { ($i + 1 ..^ $size).List }; when 'all' { (^$size).List }; default { (0, $i + 1) } } }
sub holds($r, $c, $d, $i, $j, $k, $l, $text) { my @a = mixed-cube($r, $c, $d); my @m = mixed-cube($r, $c, $d); my ($x, $y, $z) = $l.words; my $one = $l eq 'one one one';
    my @paths = named($x, $i, $r).map(-> $a { |named($y, $j, $a < $r ?? $c !! 0).map(-> $b { |named($z, $k, $a < $r && $b < $c ?? $d !! 0).map(-> $e { ($a, $b, $e) }) }) }).eager.List; my &in = -> $p { $p[0] < $r && $p[1] < $c && $p[2] < $d };
    my $exists = $text.contains('!exists') ?? False !! $text.contains('exists') ?? True !! Any; my $form = $text.comb(/ ':' <( kv | k | v | p )> » /)[0] // ''; my $delete = so $text ~~ / ':delete' [ <!before '('> | '(T' ] /;
    my @want = @paths.map(-> $p { my $has = in($p); my $v = $has ?? @m[$p[0]][$p[1]][$p[2]] !! Any; $v = $v.List if ($delete || $form) && $v ~~ Array; my $s = $exists.defined ?? $has === $exists !! $v;
        $form eq '' ?? ($s<>,) !! !$has ?? () !! $form eq 'k' ?? ($p,) !! $form eq 'v' ?? ($s<>,) !! $form eq 'kv' ?? ($p, $s<>) !! (Pair.new($p, $s<>),) }).map(*.item).eager.List;
    if $delete { for @paths -> ($a, $b, $e) { @m[$a][$b][$e]:delete if in(($a, $b, $e)) } };
    my Mu $got := %code{$text}(@a, %level{$x}($i), %level{$y}($j), %level{$z}($k)); my Mu $seen := $one ?? $got !! $got.List.eager; my $left = alike(@a, @m); if $delete && !$exists.defined && $form eq '' { $seen := $seen.grep(*.defined).List if !$one; @want = @want.grep(*.[0].defined) };
    $one ?? ('answer' => ($form eq 'kv' ?? alike($got.List, @want[0].List) !! @want && @want[0].elems ?? alike($got<>, @want[0][0]) !! !$got.defined), 'left' => $left)
         !! ('answer' => alike($seen.map({ ($_ // Any)<> }).List, @want.map({ |$_ }).map({ ($_ // Any)<> }).List), 'left' => $left) }
# The endless range comes first only and with elements there for every index after it, a * only below what is there, and a block beside another level with more than one.
my @first = %level.keys.sort; my @other = @first.grep(* ne 'endless').List;
sub levels($r, $c, $d, $i, $j, $k) { my @l = rnd(3) ?? one-of(@first) !! 'one', |(^2).map({ rnd(3) ?? one-of(@other) !! 'one' }).eager; my &sure = -> $w, $in { $w eq 'all' | 'endless' || $w eq 'one' && $in };
    if @l[0] eq 'endless' { if $j < $c && $k < $d { @l[1, 2] = @l[1, 2].map({ $_ eq 'one' ?? 'one' !! 'all' }) } else { @l[0] = 'all' } };
    @l[1] = 'one' if @l[1] eq 'all' && !sure(@l[0], $i < $r); @l[2] = 'list' if @l[2] eq 'all' && !(sure(@l[0], $i < $r) && sure(@l[1], $j < $c)); @l.grep('block') && !@l.grep('list' | 'more' | 'endless' | 'all') ?? 'one one one' !! @l.join(' ') }
law 'every adverb, with one index, a list, an endless range, a block or a * at every level', (@said X (^12)).map({ my @s := one-of(@at); (|@s, levels(|@s), .[0]) }).List, &holds;
# A * comes before the lists only, where it stands for what is there.
law 'a list assigned to a multislice fills the paths in order, and :delete gives it back', (^160).map({ my $stars = rnd(5) - 1; (|one-of(@shapes), |(^3).map({ $_ < $stars ?? * !! (^4).grep({ rnd(2) }).eager.List || (3,) }).eager) }).List, -> $r, $c, $d, $x, $y, $z { my @a = cube($r, $c, $d); my @m = cube($r, $c, $d); my @p = (($x ~~ Whatever ?? ^$r !! $x.list) X ($y ~~ Whatever ?? ^$c !! $y.list) X ($z ~~ Whatever ?? ^$d !! $z.list)); my @v = 101 .. 100 + @p;
    my @got = (@a[$x<>;$y<>;$z<>] = @v).List; for @p Z @v -> (($i, $j, $k), $v) { @m[$i][$j][$k] = $v }; my $filled = alike(@a, @m); my $levels := ($x<>, $y<>, $z<>); my $path = alike(@a[||$levels].List, @v.List);
    my @g = cube($r, $c, $d); @g[||$levels] = @v; my $same = alike(@g, @m); my @back = (@a[$x<>;$y<>;$z<>]:delete).List; @g[||$levels]:delete; for @p -> ($i, $j, $k) { @m[$i][$j][$k]:delete };
    ('returned' => alike(@got.List, @v.List), 'filled' => $filled, '|| reads' => $path, '|| fills' => $same, 'given back' => alike(@back.List, @v.List), 'left' => alike(@a, @m), '|| left' => alike(@g, @m)) };

done-laws;
