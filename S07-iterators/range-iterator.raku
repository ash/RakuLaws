# Laws behind roast/S07-iterators/range-iterator.t (range-iterator.rakudo.moar is its fudged copy)
# S32-list/seq.raku has the general iterator laws
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The model: what a range from $a to $b holds, by counting up.
sub model($a, $b, $xa = False, $xb = False) { my @v; my $x = $xa ?? $a + 1 !! $a; while ($xb ?? $x < $b !! $x <= $b) { @v.push: $x; $x = $x + 1 }; @v.List }
sub range($a, $b, $xa, $xb) { Range.new($a, $b, :excludes-min($xa), :excludes-max($xb)) }
sub pull($it, $n) { my @v; @v.push($it.pull-one) for ^$n; @v.List }
# Everything left in an iterator that is known to be short.
sub drain($it) { my @v; loop { my $x := $it.pull-one; last if $x =:= IterationEnd || @v > 100; @v.push: $x }; @v.List }

my @small  = (-6 .. 6).list;
my @flags  = (False, True);
my @ranges = (^200).map({ my $a = one-of(@small); ($a, $a + rnd(9) - 2, one-of(@flags), one-of(@flags)) }).List;
my @halves = (^120).map({ my $a = (rnd(41) - 20) / 4; ($a, $a + (rnd(25) - 4) / 4, one-of(@flags), one-of(@flags)) }).List;
my @nums   = @halves.map({ ($_[0].Num, $_[1].Num, $_[2], $_[3]) }).List;

law 'the iterator of an Int range counts up, then ends', @ranges, -> $a, $b, $xa, $xb { alike(drain(range($a, $b, $xa, $xb).iterator), model($a, $b, $xa, $xb)) };
law 'of a Rat range',                                    @halves, -> $a, $b, $xa, $xb { alike(drain(range($a, $b, $xa, $xb).iterator), model($a, $b, $xa, $xb)) };
law 'of a Num range',                                    @nums,   -> $a, $b, $xa, $xb { alike(drain(range($a, $b, $xa, $xb).iterator), model($a, $b, $xa, $xb)) };
law 'the iterator and the list of a range agree',        @ranges, -> $a, $b, $xa, $xb { my $r = range($a, $b, $xa, $xb);
    ('list' => alike(drain($r.iterator), $r.List), 'elems' => equal(drain($r.iterator).elems, $r.elems), 'role' => $r.iterator ~~ Iterator) };
law 'an ended iterator stays ended',                     @ranges, -> $a, $b, $xa, $xb { my $it = range($a, $b, $xa, $xb).iterator; drain($it); $it.pull-one =:= IterationEnd && $it.pull-one =:= IterationEnd };
law 'count-only counts what is left and moves nothing',  @ranges, -> $a, $b, $xa, $xb { my $it = range($a, $b, $xa, $xb).iterator; my @m = model($a, $b, $xa, $xb); my $n = @m.elems div 2;
    my $c0 = $it.count-only; pull($it, $n); my $c1 = $it.count-only;
    ('at first' => equal($c0, @m.elems), 'part way' => equal($c1, @m.elems - $n), 'nothing moved' => alike(drain($it), @m[$n .. *].List)) };
law 'ranges of letters',                                 pairs-of(('a' .. 'z').list, ('a' .. 'z').list, :n(100)), -> $a, $b {
    alike(drain(($a .. $b).iterator), ($a.ord .. $b.ord).map(*.chr).List) };
law 'an endless range: lazy, and counts for ever',       pairs-of((-20 .. 20).list, (0 .. 100).list, :n(100)), -> $a, $n { my $it = ($a .. *).iterator; pull($it, $n);
    ('lazy' => $it.is-lazy === True, 'next' => same($it.pull-one, $a + $n), 'Inf' => same(($a .. Inf).iterator.pull-one, $a)) };
law 'an endless range of fractions or letters',          (^60).list, -> $n { my $rat = (-1.5 .. *).iterator; my $num = (-1.5e0 .. *).iterator; my $str = ('d' .. *).iterator; pull($_, $n) for $rat, $num, $str; my $s = 'd'; $s++ for ^$n;
    ('Rat' => same($rat.pull-one, -1.5 + $n), 'Num' => same($num.pull-one, -1.5e0 + $n), 'Str' => same-str($str.pull-one, $s)) };
law 'a range up to a numeric string counts to its number', pairs-of((-3 .. 5).list, (0 .. 20).list, :n(60)), -> $a, $b { alike(drain(($a .. ~$b).iterator), ($a .. $b).List) };
law 'a finite range is not lazy',                        @ranges, -> $a, $b, $xa, $xb { range($a, $b, $xa, $xb).iterator.is-lazy === False };
law 'two iterators of one range do not disturb each other', pairs-of((0 .. 8).list, (0 .. 8).list), -> $i, $j { my $r = (1 .. *); my $x = $r.iterator; my $y = $r.iterator; my @a = pull($x, $i); my @b = pull($y, $j);
    ('first' => alike(@a.List, (1 .. $i).List), 'second' => alike(@b.List, (1 .. $j).List), 'next' => $x.pull-one == $i + 1 && $y.pull-one == $j + 1) };

# Skipping.
law 'skip-one is pull-one without the value',            @ranges, -> $a, $b, $xa, $xb { my $it = range($a, $b, $xa, $xb).iterator; my @m = model($a, $b, $xa, $xb); my $ok = $it.skip-one;
    ('truth' => ?$ok === ?@m, 'rest' => alike(drain($it), @m.skip.List)) };
law 'skip-at-least(n) skips n, or says there were not so many', pairs-of((0 .. 9).list, (0 .. 12).list), -> $size, $n { my $it = (^$size).iterator; my $ok = $it.skip-at-least($n);
    ('truth' => ?$ok === ($n <= $size), 'rest' => alike(drain($it), (^$size).skip($n).List)) };
law 'skip-at-least-pull-one(n) is the element after n',  pairs-of((0 .. 9).list, (0 .. 12).list), -> $size, $n { my $it = (^$size).iterator; my $x := $it.skip-at-least-pull-one($n);
    ('value' => ($n < $size ?? same($x, $n) !! $x =:= IterationEnd), 'rest' => alike(drain($it), (^$size).skip($n + 1).List)) };
law 'push-all, push-exactly and push-at-least take what they say', pairs-of((0 .. 9).list, (0 .. 12).list), -> $size, $n {
    my $x := IterationBuffer.new; my $i = (^$size).iterator; $i.push-exactly($x, $n); my $y := IterationBuffer.new; (^$size).iterator.push-all($y); my $z := IterationBuffer.new; (^$size).iterator.push-at-least($z, $n);
    ('exactly' => alike($x.List, (^$size).head($n).List), 'rest' => alike(drain($i), (^$size).skip($n).List), 'all' => alike($y.List, (^$size).List),
     'at least' => $z.elems >= ($n min $size) && alike($z.List, (^$size).head($z.elems).List)) };
law 'bool-only says whether anything is left, where there is one', @ranges, -> $a, $b, $xa, $xb { my $it = range($a, $b, $xa, $xb).iterator; my @m = model($a, $b, $xa, $xb);
    !$it.can('bool-only') || (?$it.bool-only === ?@m && alike(drain($it), @m.List)) };

table 'range-iterator', @halves.head(40).List, -> $a, $b, $xa, $xb { drain(range($a, $b, $xa, $xb).iterator).raku };

# Roast asks for these too, and skips those of fractions on Rakudo, which has no count-only there.
law 'count-only of a range of letters, or up to a numeric string, counts what is left', (|(^40).map({ my $a = rnd(26); my $n = rnd(26 - $a); (('a'.ord + $a).chr, ('a'.ord + $a + $n).chr, $n + 1) }).eager, |(^20).map({ my $a = rnd(9); my $b = $a + rnd(60); ($a, ~$b, $b - $a + 1) }).eager, (1, '50', 50)).List, -> $a, $b, $n { my $it = ($a .. $b).iterator; my $k = $n div 2; my $c = $it.count-only; pull($it, $k);
    ('at first' => equal($c, $n), 'part way' => equal($it.count-only, $n - $k), 'nothing moved' => equal(drain($it).elems, $n - $k)) };
law 'count-only of a range of fractions counts what is left', (|@halves.head(40), |@nums.head(40), (-1.5, 3.0, False, True), (-1.5e0, 3e0, True, False)).List, -> $a, $b, $xa, $xb { my $it = range($a, $b, $xa, $xb).iterator; my @m = model($a, $b, $xa, $xb); ('count' => equal($it.count-only, @m.elems), 'nothing moved' => alike(drain($it), @m.List)) };

law 'the iterator of every kind of range does Iterator, and gives these values, then says that it has ended', (
    (1 .. 5, (1, 2, 3, 4, 5), True), (-1.5.Num ..^ 3, (-1.5e0, -.5e0, .5e0, 1.5e0, 2.5e0), True), (-1.5 ..^ 3, (-1.5, -.5, .5, 1.5, 2.5), True), (-1.5.Num ^.. 3, (-.5e0, .5e0, 1.5e0, 2.5e0), True), (-1 .. *, (-1, 0, 1, 2, 3, 4, 5), False), (-1.5.Num .. *, (-1.5e0, -.5e0, .5e0, 1.5e0, 2.5e0, 3.5e0, 4.5e0), False),
    (-1.5 .. *, (-1.5, -.5, .5, 1.5, 2.5, 3.5, 4.5), False), (42 .. *, (42, 43, 44, 45, 46, 47, 48), False), ('d' .. 'g', <d e f g>, True), ('d' .. *, <d e f g h i>, False), (0 .. '50', (0, 1, 2, 3, 4, 5, 6, 7), False)).map({ ($_[0].item, $_[1], $_[2]).item }).List, -> $range, $want, $ends { my $it = $range.iterator;
    ('role' => $it ~~ Iterator, 'lazy' => same(?$it.is-lazy, $range.max === Inf), 'values' => alike(pull($it, $want.elems), $want), 'end' => !$ends || $it.pull-one =:= IterationEnd) };
law 'the iterators of two endless ranges read in turns', pairs-of((-5 .. 5).list, (40 .. 45).list, :n(66)), -> $a, $b { my $x = ($a .. *).iterator; my $y = ($b .. *).iterator; my @got = (^7).map({ ($x.pull-one, $y.pull-one).Slip }); alike(@got.List, (^7).map({ ($a + $_, $b + $_).Slip }).List) };
law 'skipping from 1 .. 5 and 1 .. 6: the values between, and what is said at the end', [1], -> $ { my $r = (1 .. 5).iterator; my $s = (1 .. 5).iterator; my $t = (1 .. 6).iterator;
    ('skip-one' => ?$r.skip-one && same($r.pull-one, 2) && ?$r.skip-one && ?$r.skip-one && same($r.pull-one, 5) && !$r.skip-one, 'skip-at-least' => ?$s.skip-at-least(3) && same($s.pull-one, 4) && !$s.skip-at-least(10),
     'skip-at-least-pull-one' => same($t.skip-at-least-pull-one(3), 4) && same($t.pull-one, 5) && $t.skip-at-least-pull-one(10) =:= IterationEnd) };

done-laws;
