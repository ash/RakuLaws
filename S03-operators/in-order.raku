# Laws behind roast/S03-operators/comparison.t, comparison-simple.t, cmp.t, spaceship.t, spaceship-and-containers.t, relational.t, equality.t, minmax.t, misc.t, buf.t and S03-metaops/not.t:
# values written down from the least to the greatest. What every relation must say of two of them is read off their places in the list, and nothing is compared to find it out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Every two of a list as it is written: the earlier one first is Less, turned round it is More. An element that is itself an array holds values that are the same in the order.
sub in-order(@list) { my @r; my @before;
    for @list -> $now { my @now = $now ~~ Array ?? $now.list !! ($now,);
        for @before -> $old { for @now -> $new { @r.push: ($old, $new, Less); @r.push: ($new, $old, More) } }
        for @now -> $p { for @now -> $q { @r.push: ($p, $q, Same) } }
        @before.push: $_ for @now }
    @r.List }
sub is(Mu $got, $want) { same($got, ?$want) }
my %is = Less => { :lt, :le, :ne }, Same => { :le, :ge, :eq }, More => { :gt, :ge, :ne };

my @numbers = -Inf, -18446744071562067968, -2147483648, -7, -5, -1, -1/2, 0, 0.001, 1/4, [1/2, 0.5e0], 3/4, [1, 1.0, 1e0], 2, 2.4, 3, 4, 4.3, [5, 5.0, 5e0], 6, 7, 8, 10, 11, 23, 42, 77, 2 ** 53, 2 ** 64, Inf;
law 'numbers in the order they are written: what the relations say', in-order(@numbers), -> $a, $b, $o { my $w = %is{$o}; my $p = $a; my $q = $b; my @l = $a, $b; my %h = a => $a, b => $b;
    ('<=>' => same($a <=> $b, $o), 'cmp' => same($a cmp $b, $o), '<' => is($a < $b, $w<lt>), '<=' => is($a <= $b, $w<le>), '>' => is($a > $b, $w<gt>), '>=' => is($a >= $b, $w<ge>), '==' => is($a == $b, $w<eq>), '!=' => is($a != $b, $w<ne>),
     '≤ ≥ ≠' => is($a ≤ $b, $w<le>) && is($a ≥ $b, $w<ge>) && is($a ≠ $b, $w<ne>), 'before, after' => is($a before $b, $w<lt>) && is($a after $b, $w<gt>),
     '!< !<= !> !>=' => is($a !< $b, !$w<lt>) && is($a !<= $b, !$w<le>) && is($a !> $b, !$w<gt>) && is($a !>= $b, !$w<ge>), '!==' => is($a !== $b, $w<ne>), '!before, !after' => is($a !before $b, !$w<lt>) && is($a !after $b, !$w<gt>),
     'variables' => same($p <=> $q, $o) && is($p == $q, $w<eq>) && is($p < $q, $w<lt>), 'array elements' => same(@l[0] <=> @l[1], $o) && is(@l[0] < @l[1], $w<lt>) && is(@l[0] <= @l[1], $w<le>),
     'hash elements' => same(%h{"a"} <=> %h{"b"}, $o) && is(%h{"a"} < %h{"b"}, $w<lt>) && is(%h{"a"} <= %h{"b"}, $w<le>), 'R' => same($b R<=> $a, $o) && is($b R< $a, $w<lt>)) };
law 'a whole number that steps past another', in-order((8, 9, 10, 11, 12)), -> $a, $b, $o { my Int $p = $a; my Int $q = $b; my $was = $p cmp $q; $p = $b; my $now = $p cmp $q; --$p; my $less = $p cmp $q; same($was, $o) && same($now, Same) && same($less, Less) };

my @words = '', "\0", '0', '1', '3', '4', '5', 'ABC', 'FOO', 'Z', 'a', 'a ', 'aaa', 'ab', 'abc', 'ace', 'alpha', 'b', 'bat', 'bbb', 'beta', 'c', 'cat', 'ccc', 'd', 'e', 'f', 'foo', 'foobar', 'j', 'xc', 'é', '日';
law 'strings in the order they are written: what the relations say', in-order(@words), -> $a, $b, $o { my $w = %is{$o}; my Str $p = $a; my Str $q = $b; my @n = ($b.Int if $b ~~ /^ \d+ $/);
    ('leg' => same($a leg $b, $o), 'cmp' => same($a cmp $b, $o), 'lt' => is($a lt $b, $w<lt>), 'le' => is($a le $b, $w<le>), 'gt' => is($a gt $b, $w<gt>), 'ge' => is($a ge $b, $w<ge>), 'eq' => is($a eq $b, $w<eq>), 'ne' => is($a ne $b, $w<ne>),
     'before, after' => is($a before $b, $w<lt>) && is($a after $b, $w<gt>), '!lt !le !gt !ge !eq' => is($a !lt $b, !$w<lt>) && is($a !le $b, !$w<le>) && is($a !gt $b, !$w<gt>) && is($a !ge $b, !$w<ge>) && is($a !eq $b, $w<ne>), '![!eq]' => is($a ![!eq] $b, $w<eq>),
     '!before, !after' => is($a !before $b, !$w<lt>) && is($a !after $b, !$w<gt>), 'leg takes a number for its digits' => !@n || same($a leg @n[0], $o) && is($a lt @n[0], $w<lt>), 'variables' => same($p cmp $q, $o) && do { $p = $b; same($p cmp $q, Same) }) };
law 'equal strings may be put together in other ways', @words, -> $s { my @c = $s.comb; my $t = ''; $t = $t ~ $_ for @c; ('eq' => is($s eq $t, True), 'ne' => is($s ne $t, False), 'leg' => same($s leg $t, Same), '===' => is($s === $t, True), 'a longer one' => is($s eq $s ~ 'b', False) && is($s lt $s ~ ' ', True)) };

# Three in a chain: every link must hold, and each link is read off the list.
my %link = '<' => 'lt', '<=' => 'le', '>' => 'gt', '>=' => 'ge', '==' => 'eq';
law 'a chain of relations of numbers holds when each of its links does', ([X] (-5, 1, 2, 3, 4, 5, 10) xx 3).map(*.List).List, -> $a, $b, $c { state %o = in-order((-5, 1, 2, 3, 4, 5, 10)).map(-> ($x, $y, $o) { "$x $y" => %is{$o} }); my $l = %o{"$a $b"}; my $r = %o{"$b $c"};
    ('> >' => is($a > $b > $c, $l<gt> && $r<gt>), '< <' => is($a < $b < $c, $l<lt> && $r<lt>), '== >' => is($a == $b > $c, $l<eq> && $r<gt>), '> <' => is($a > $b < $c, $l<gt> && $r<lt>), '<= >' => is($a <= $b > $c, $l<le> && $r<gt>), '< >=' => is($a < $b >= $c, $l<lt> && $r<ge>),
     'min, max' => int-between($a, $b, $c, $l, $r)) };
sub int-between($a, $b, $c, $l, $r) { my $low = $l<le> ?? ($a, $c) !! ($b, $c); my $high = $l<ge> ?? ($a, $c) !! ($b, $c); state %o = in-order((-5, 1, 2, 3, 4, 5, 10)).map(-> ($x, $y, $o) { "$x $y" => %is{$o} });
    same($a min $b min $c, %o{~$low}<le> ?? $low[0] !! $c) && same($a max $b max $c, %o{~$high}<ge> ?? $high[0] !! $c) }
law 'and one of strings', ([X] <0 3 4 5 a c d e j> xx 3).map({ .map(~*).List }).List, -> $a, $b, $c { state %o = in-order(<0 3 4 5 a c d e j>.map(~*)).map(-> ($x, $y, $o) { "$x $y" => %is{$o} }); my $l = %o{"$a $b"}; my $r = %o{"$b $c"};
    ('gt gt' => is($a gt $b gt $c, $l<gt> && $r<gt>), 'lt lt' => is($a lt $b lt $c, $l<lt> && $r<lt>), 'eq gt' => is($a eq $b gt $c, $l<eq> && $r<gt>), 'gt lt' => is($a gt $b lt $c, $l<gt> && $r<lt>), 'le gt' => is($a le $b gt $c, $l<le> && $r<gt>), 'lt ge' => is($a lt $b ge $c, $l<lt> && $r<ge>)) };

# The lesser and the greater.
law 'min gives the one written earlier, max the later', (|in-order(@numbers.map({ $_ ~~ Array ?? .[0] !! $_ })), |in-order(@words)), -> $a, $b, $o { my ($lo, $hi) = $o === More ?? ($b, $a) !! ($a, $b); ('min' => same($a min $b, $lo), 'max' => same($a max $b, $hi), 'sub' => same(min($a, $b), $lo) && same(max($a, $b), $hi)) };

# NaN, pairs, lists, buffers, sums.
law 'NaN holds no relation but !=, and cmp puts it last', (1, 0, -1, 7, 2.5, 1e0, Inf, -Inf, NaN).List, -> $x { ('NaN first' => is(NaN == $x, False) && is(NaN < $x, False) && is(NaN <= $x, False) && is(NaN > $x, False) && is(NaN >= $x, False) && is(NaN != $x, True),
    'NaN second' => is($x == NaN, False) && is($x < NaN, False) && is($x <= NaN, False) && is($x > NaN, False) && is($x >= NaN, False) && is($x != NaN, True), 'cmp' => same(NaN cmp $x, $x eq 'NaN' ?? Same !! More) && same($x cmp NaN, $x eq 'NaN' ?? Same !! Less)) };
law 'pairs go by their keys, then by their values', in-order((:a(1), [:a(5), :a<5>], :a<6>, [:b(5), :b<5>], :b<6>, :q<4>, :q<5>)), -> $p, $other, $o { my $made = do given $p.key { when "q" { my $c = { :$^q cmp $other }; $c($p.value) }; default { $o } }; same($p cmp $other, $o) && same($made, $o) };
law 'lists go by their first difference, then by their length', in-order(((), (-1, 10), (0,), (1, 9), (1, 9, 19), (1, 10), (1, 10, 0), (1, 10, 19), (2, 1), (21, 10), (102, 10))), -> $a, $b, $o {
    ('lists' => same($a cmp $b, $o), 'arrays' => same([|$a] cmp [|$b], $o), 'before, after' => is([|$a] before [|$b], %is{$o}<lt>) && is([|$a] after [|$b], %is{$o}<gt>)) };
my @bufs = in-order(((1,), (1, 2), (1, 2, 3), (1, 2, 3, 4))), in-order(((1, 2, 3), (1, 2, 4), (1, 2, 5), (1, 3, 0), (255, 0, 0)));
law 'buffers of one length go by their first difference, and the beginning of another comes before it', (|@bufs[0], |@bufs[1]).List, -> $x, $y, $o { my $w = %is{$o}; my $a = Buf.new($x.list); my $b = Buf.new($y.list);
    ('cmp' => same($a cmp $b, $o), 'lt' => is($a lt $b, $w<lt>), 'le' => is($a le $b, $w<le>), 'gt' => is($a gt $b, $w<gt>), 'ge' => is($a ge $b, $w<ge>), 'eq' => is($a eq $b, $w<eq>), 'ne' => is($a ne $b, $w<ne>), 'eqv' => is($a eqv $b, $w<eq>)) };
law 'sums over slices of a hash are compared as any numbers', in-order((1, 2, 3, 4)), -> $m, $n, $o { my %ball = map {; $_ => 1 }, 1 .. 12; my $one = (%ball{12}) <=> (%ball{11}); my $many = ([+] %ball{|(13 - $m .. 12)}) <=> ([+] %ball{|(1 .. $n)}); %ball{12} = 0.5; my $light = %ball{12} <=> %ball{11};
    same($one, Same) && same($many, $o) && same($light, Less) && same(%ball{11} <=> %ball{12}, More) };
law 'Less, Same and More are -1, 0 and 1', ((Less, -1), (Same, 0), (More, 1)).List, -> $o, $n { same(+$o, $n) && same($o.value, $n) };
law 'cmp with a complex number looks at the real parts, then at the imaginary ones', ((5e0, 4.3i, More), (0e0, 4.3i, Less), (5, 5+1i, Less), (5, 5+0i, Same), (-1, 4.3i, Less), (5, 7-2i, Less)).List, -> $a, $c, $o { my %turned = Less => More, More => Less, Same => Same; same(($a cmp $c), $o) && same(($c cmp $a), %turned{$o.key}) };

done-laws;
