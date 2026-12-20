# Laws behind roast/S03-operators/range.t, range-basic.t, range-int.t and context-forcers.t: what a range lists, what is in it and what it adds up to,
# read off a row that is written out. No two values are compared to find it out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub is(Mu $got, $want) { same($got, ?$want) }
# The four kinds of range: the dots, and whether the start and the end are left out.
sub made($a, $b, $no-start, $no-end) { $no-start ?? ($no-end ?? ($a ^..^ $b) !! ($a ^.. $b)) !! $no-end ?? ($a ..^ $b) !! ($a .. $b) }
my @kinds = (False, False), (True, False), (False, True), (True, True);
# The part of a row from one place to another, taken by walking along it. Nothing when the end is passed before the start.
sub stretch(@row, $i, $j, $no-start, $no-end) { my @r; my $on = False; for @row.kv -> $k, $v { if "$k" eq "$i" { $on = True; @r.push($v) unless $no-start || ($no-end && "$i" eq "$j") } elsif $on && !("$k" eq "$j" && $no-end) { @r.push($v) }; return @r if "$k" eq "$j" && $on; return [] if "$k" eq "$j" }; @r }

my @rows = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12), (-19, -18, -17, -16, -15, -14, -13, -12, -11), (-2, -1, 0, 1, 2), ('a' .. 'z').eager.List, <A B C D E F G H I J K L M N O P Q R S T U V W X Y Z>, <a b c d e f g h i j k l m n o p q r s t u v w x y z>;
my @ends = @rows.map(-> @row { |(@row.elems > 14 ?? ((0, 2), (0, 0), (1, 0), (0, 25), (25, 0), (0, 1), (1, 6), (3, 24), (25, 25)) !! (^@row X ^@row)).map(-> ($i, $j) { (@row, $i, $j) }) });
law 'a range lists the row from its start to its end', (@ends X @kinds).map({ (|.[0], |.[1]) }).List, -> @row, $i, $j, $s, $e { my @w = stretch(@row, $i, $j, $s, $e).map({ $_ ~~ Numeric ?? $_ !! ~$_ }); my $a = @row[$i] ~~ Numeric ?? @row[$i] !! ~@row[$i]; my $b = @row[$j] ~~ Numeric ?? @row[$j] !! ~@row[$j]; my $r = made($a, $b, $s, $e); my @a = $r<>;
    ('in brackets' => alike([|$r], @w), 'assigned' => alike(@a, @w), 'as a string' => same-str(~$r, @w.join(' ')), 'joined' => same-str($r.list.join('|'), @w.join('|')), 'elems' => same($r.elems, +@w)) };
law 'the ends may be sums, worked out before the dots', ((3, 9, 3), (5, 9, 5), (2, 6, 1), (2, 6, 5), (4, 4, 0), (0, 5, 2)).List, -> $a, $b, $n { my $row = (0 .. 12).eager.List; my $down = ''; my $up = ''; my $k = -20; loop { last if $k > 20; $down ~= "$k " if $k + $n <= $b && $k >= $a; $up ~= "$k " if $k <= $b && $k - $n >= $a; $k++ };
    ('end' => same-str(~($a..$b-$n), $down.trim-trailing), 'start' => same-str(~($a+$n..$b), $up.trim-trailing)) };
law '^n counts so many from nought', (0, 1, 2, 5, 10, -1, -3).List, -> $n { my @w; my $k = 0; loop { last if $k >= $n; @w.push: $k; $k++ }; ('list' => alike([|^$n], @w) && same-str(~(^$n), @w.join(' ')), 'elems' => same((^$n).elems, +@w), 'type' => (^$n).WHAT === Range) };
law 'a range moved, or stretched by a factor, lists from the new start to the new end', (((0, 3), 2), ((0, 3), -2), ((2, 4), 2), ((2, 4), 3), ((1, 5), 0), ((-3, 1), 4)).List, -> ($a, $b), $n { my &from = -> $x, $y { my @r; my $k = $x; loop { last if $k > $y; @r.push: $k; $k++ }; @r }; my $r = $a .. $b; my $h = $a ..^ $b + 1;
    ('+' => alike([do $_ for $r + $n], from($a + $n, $b + $n)), '-' => alike([do $_ for $r - $n], from($a - $n, $b - $n)), '*' => alike([do $_ for $r * $n], from($a * $n, $b * $n)), '^' => alike([do $_ for $h + $n], from($a + $n, $b + $n)) && alike([do $_ for $h - $n], from($a - $n, $b - $n))) };
law 'an endless range goes on as far as it is asked', (1, 0, -17, 42).List, -> $a { my @w; my $k = $a; loop { last if +@w == 5; @w.push: $k; $k++ }; ('*' => same-str(($a .. *).[^5].join('|'), @w.join('|')), 'Inf' => same-str(($a .. Inf).list.[^5].join('|'), @w.join('|')), 'exclusive' => same-str(($a ^.. *).[^4].join('|'), @w.skip.join('|'))) };
law 'an end that is a string of digits counts as its number', ((1, 10), (3, 5), (0, 0), (7, 12)).List, -> $a, $b { my $n = 0; my $k = $a; loop { last if $k > $b; $n++; $k++ }; my $r = $a .. "$b"; ('+' => same(+$r, $n), 'grep' => same(+$r.grep(Numeric), $n), 'last' => same($r.list.tail, $b)) };
law 'the values of a range may be changed on the way by a method', <a b c>.List, -> $c { alike(("a" .. $c).map({ .trans("" => "") }).List, (|<a b c>.map(~*)).head($c.ord - 96).List) };

# What is in it. The row is walked past the start and past the end.
sub inside(@row, $start, $end) { my $where = 'before'; my @r; for @row -> @same { my $at-start = so @same.grep({ $_ === $start }); my $at-end = so @same.grep({ $_ === $end }); my $here = $at-start && $at-end ?? 'both' !! $at-start ?? 'start' !! $at-end ?? 'end' !! $where; @r.push: ($_, $here) for @same; $where = $at-end ?? 'after' !! $at-start ?? 'between' !! $where }; @r }
my @places = ((0, 0.0), (0.001, 1e-3), (0.5,), (0.999, 0.999e0), (1, 1.0, 1.0e0), (1.5,), (2, 2.0), (2.5, 2.5e0), (3, 3e0), (5, 5.0, 5.0e0), (5.001, 5.001e0), (6, 6.0), (9, 9.0), (9.9, 9.9e0), (10, 10.0), (11,), (21, 21e0), (50,), (77,));
my @letters = ('a' .. 'i').map({ (~$_,) }).List;
my @in = (|((1, 5), (5, 21), (3, 50), (11, 50), (0, 10), (1, 2), (3, 3), (9, 10)).map(-> ($a, $b) { |inside(@places, $a, $b).map(-> ($x, $w) { ($x, $a, $b, $w) }) }), |(('b', 'g'), ('a', 'c'), ('d', 'd')).map(-> ($a, $b) { |inside(@letters, $a, $b).map(-> ($x, $w) { ($x, $a, $b, $w) }) })).List;
law 'a value is in a range when it stands in the row between the ends, or on one that is not left out', @in, -> $x, $a, $b, $where { my &w = -> $s, $e { $where eq 'between' || $where eq 'start' && !$s || $where eq 'end' && !$e || $where eq 'both' && !$s && !$e }; my $n = $a ~~ Int && $a == 0 ?? ^$b !! Nil;
    ('..' => is($x ~~ $a .. $b, w(False, False)), '^..' => is($x ~~ $a ^.. $b, w(True, False)), '..^' => is($x ~~ $a ..^ $b, w(False, True)), '^..^' => is($x ~~ $a ^..^ $b, w(True, True)), '^n' => !$n.defined || is($x ~~ $n, w(False, True))) };

# What it adds up to: one value after the other.
law 'the sum of a range is that of its values', (((1, 10), (10, 0), (10, 10), (3, 7), (0, 3), (-4, 4), (1, 50)) X @kinds).map({ (|.[0], |.[1]) }).List, -> $a, $b, $s, $e { my $w = 0; my $k = $a; $k++ if $s; loop { last if $k > $b || $e && $k == $b; $w += $k; $k++ }; my $r = made($a, $b, $s, $e); my $q = made($a.Rat, $b.Rat, $s, $e); my $f = made($a.Num, $b.Num, $s, $e);
    ('method' => $r.sum == $w && $q.sum == $w && $f.sum == $w, 'sub' => sum($r) == $w && sum($q) == $w && sum($f) == $w, 'a little over' => $s || $e || $a > $b || made($a.Rat, $b + 0.1, $s, $e).sum == $w && sum(made($a.Rat, $b + 0.1, $s, True)) == $w && made($a.Num, $b.Rat, $s, $e).sum == $w && sum(made($a.Rat, $b.Num, $s, $e)) == $w) };
law 'of a great range it is found at once', (1, 2, 3, 100).List, -> $n { my $z = '0' x ($n - 1); my $w = '5' ~ $z ~ '5' ~ $z; my $r = 1 .. ('1' ~ '0' x $n).Int; ('method' => same-str(~$r.sum, $n == 1 ?? '55' !! $w), 'sub' => same-str(~sum($r), $n == 1 ?? '55' !! $w)) };

done-laws;
