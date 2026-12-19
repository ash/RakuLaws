# Laws behind roast/S02-types/range.t and range-iterator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ends  = (-12 .. 12).list;
my @two   = pairs-of(@ends, @ends, :n(300));
my @three = triples-of(@ends, @ends, @ends, :n(300));
# Every kind of integer range between two ends: (from, to, excludes-min, excludes-max).
my @kinds = (^300).map({ (one-of(@ends), one-of(@ends), ?rnd(2), ?rnd(2)) }).List;
sub range-of($a, $b, $xa, $xb) { Range.new($a, $b, :excludes-min($xa), :excludes-max($xb)) }
my @rat-ends = small-rats(:n(60));
my @letters = ('a' .. 'j').list;

law 'a .. b has its ends',                    @two,   -> $a, $b { my $r = $a .. $b;
    ('min' => same($r.min, $a), 'max' => same($r.max, $b), 'bounds' => alike($r.bounds, ($a, $b)), 'type' => $r ~~ Range,
     'excludes' => !$r.excludes-min && !$r.excludes-max) };
law 'the four forms exclude what they say',   @two,   -> $a, $b {
    ('..^' => alike($a ..^ $b, range-of($a, $b, False, True)), '^..' => alike($a ^.. $b, range-of($a, $b, True, False)),
     '^..^' => alike($a ^..^ $b, range-of($a, $b, True, True)), '..' => alike($a .. $b, range-of($a, $b, False, False))) };
law '^n is 0 ..^ n',                          @ends,  -> $n { alike(^$n, 0 ..^ $n) && equal((^$n).elems, max(0, $n)) };
law 'the list of an integer range is every integer it accepts', @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb);
    alike($r.list, (-13 .. 13).grep({ $_ ~~ $r }).List) };
law 'elems of an integer range',              @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb);
    equal($r.elems, max(0, $b - $a + 1 - $xa - $xb)) && equal($r.elems, $r.list.elems) && equal(+$r, $r.elems) };
law 'membership is comparison with the ends', triples-of(@ends, @ends, @rat-ends), -> $a, $b, $x {
    ('..' => ($x ~~ $a .. $b) === ($a <= $x <= $b), '..^' => ($x ~~ $a ..^ $b) === ($a <= $x < $b),
     '^..' => ($x ~~ $a ^.. $b) === ($a < $x <= $b), '^..^' => ($x ~~ $a ^..^ $b) === ($a < $x < $b)) };
law 'in-range agrees with smartmatch',        @three, -> $a, $b, $x { (try { $x.&{ ($a .. $b).in-range($_) } } // False).so === ($x ~~ $a .. $b) };
law 'a range with an element is true',        @kinds.grep({ range-of(|$_).elems }).list, -> $a, $b, $xa, $xb { range-of($a, $b, $xa, $xb).Bool === True };
law 'reverse of a range is its list reversed', @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb);
    alike($r.reverse.List, $r.list.reverse.List) && alike($r.reverse.reverse.List, $r.list) };
law 'min, max, minmax, sum of a non-empty range agree with its list', @kinds.grep({ range-of(|$_).elems }).list, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb);
    ('sum' => equal($r.sum, $r.list.sum), 'first' => equal($r[0], $r.list.min), 'last' => equal($r[*-1], $r.list.max),
     'head' => equal($r.head, $r.list.head), 'tail' => equal($r.tail, $r.list.tail)) };
law 'sum of a .. b is Gauss\'s',              @two,   -> $a, $b { equal(($a .. $b).sum, $b < $a ?? 0 !! ($a + $b) * ($b - $a + 1) div 2) };
law 'sum of a huge range does not need the list', pairs-of(positives(:n(40)), positives(:n(40))), -> $a, $n {
    equal(($a .. $a + $n).sum, ($n + 1) * (2 * $a + $n) div 2) };
law 'subscripts and slices agree with the list', triples-of(@ends, @ends, (0 .. 6).list), -> $a, $b, $i { my $r = $a .. $b;
    same($r[$i], $r.list[$i]) && alike($r[0 .. $i], $r.list[0 .. $i]) && alike($r[$i .. *], $r.list[$i .. *]) };
law 'a range plus or times a number moves both ends', @three, -> $a, $b, $k {
    ('+' => alike(($a .. $b) + $k, ($a + $k) .. ($b + $k)), 'left +' => alike($k + ($a .. $b), ($a + $k) .. ($b + $k)),
     '-' => alike(($a .. $b) - $k, ($a - $k) .. ($b - $k)), '*' => ($k <= 0 || alike(($a .. $b) * $k, ($a * $k) .. ($b * $k)))) };
law 'a shifted range keeps what it excludes', @three, -> $a, $b, $k { alike(($a ^..^ $b) + $k, ($a + $k) ^..^ ($b + $k)) };
law 'Range.raku round trips',                 @kinds, -> $a, $b, $xa, $xb { use MONKEY-SEE-NO-EVAL; my $r = range-of($a, $b, $xa, $xb); alike(EVAL($r.raku), $r) };
law 'gist and Str of a range',                @two,   -> $a, $b { same-str(($a .. $b).gist, "$a..$b") && same-str(($a ..^ $b).gist, $a == 0 ?? "^$b" !! "$a..^$b") && same-str(($a ^..^ $b).gist, "$a^..^$b") };
law 'two ranges are eqv iff ends and excludes agree', pairs-of(@kinds, @kinds), -> $p, $q {
    (range-of(|$p) eqv range-of(|$q)) === ($p eqv $q) && (range-of(|$p) === range-of(|$q)) === ($p eqv $q) };
law 'a range inside a range: ~~ is containment', pairs-of(@two, @two), -> $p, $q { my ($r, $s) = ($p[0] .. $p[1]), ($q[0] .. $q[1]);
    ($r ~~ $s) === ($q[0] <= $p[0] && $p[1] <= $q[1]) };
law 'pick and roll stay inside; pick(*) is a permutation', @two.grep({ .[0] <= .[1] }).list, -> $a, $b { my $r = $a .. $b;
    ('pick' => $r.pick ~~ $r, 'roll' => so($r.roll(5).all ~~ $r), 'pick*' => alike($r.pick(*).sort.List, $r.list), 'pick n' => equal($r.pick(3).unique.elems, min(3, $r.elems))) };
law 'an infinite range: no elems, a prefix is safe', @ends, -> $a { my $r = $a .. *;
    ('elems' => !(try $r.elems).defined, 'lazy' => $r.is-lazy, 'head' => alike($r.head(5).List, ($a .. $a + 4).list), 'index' => equal($r[1000], $a + 1000),
     'infinite' => $r.infinite, 'max' => $r.max == Inf, 'member' => ($a + 10**30) ~~ $r) };
law '* .. b and * .. * accept what is below',  @two,  -> $b, $x { (($x ~~ * .. $b) === ($x <= $b)) && ($x ~~ * .. *) && (* .. $b).min == -Inf };
law 'the iterator of a range gives its list, also in a for loop', @kinds, -> $a, $b, $xa, $xb { my $r = range-of($a, $b, $xa, $xb);
    my @seen; @seen.push($_) for $r.list; my @it; my $i = $r.iterator; until (my $v := $i.pull-one) =:= IterationEnd { @it.push($v) };
    alike(@seen.List, $r.list) && alike(@it.List, $r.list) && alike($r.map(* + 0).List, $r.list) };
law 'a range of Rats steps by one from its start', pairs-of(@rat-ends, (0 .. 6).list), -> $a, $n {
    alike(($a .. $a + $n).list, (0 .. $n).map($a + *).List) && equal(($a .. $a + $n + 0.5).elems, $n + 1) };
law 'a range of Nums: membership and list',    pairs-of(tame-nums(:n(40)).grep(* < 1000), (0 .. 5).list), -> $a, $n { my $r = $a .. $a + $n;
    equal($r.elems, $n + 1) && ($a + $n / 2) ~~ $r && same($r[0], $a) };
law 'a range of letters lists them in order',  pairs-of(@letters, @letters), -> $a, $b { my @l = ($a .. $b).list;
    ('list' => alike(@l.List, @letters.grep({ $a le $_ le $b }).List), 'elems' => equal(($a .. $b).elems, @l.elems),
     'member' => so(@l.all ~~ $a .. $b), 'exclusive' => alike(($a ^..^ $b).list, @letters.grep({ $a lt $_ lt $b }).List)) };
law 'string membership is string comparison',  triples-of(@letters, @letters, words-domain(:n(40))), -> $a, $b, $w { ($w ~~ $a .. $b) === ($a le $w le $b) };
law 'Range.new of numeric strings is a numeric range; .. keeps strings', @two, -> $a, $b {
    alike(((~$a) .. (~$b)).min, ~$a) && equal(($a .. ~$b).elems, max(0, $b - $a + 1)) };
law 'min and max of ranges: Range.minmax, int-bounds', @two.grep({ .[0] <= .[1] }).list, -> $a, $b {
    ('minmax' => alike(($a .. $b).minmax, ($a, $b)), 'int-bounds' => alike(($a ^..^ $b + 2).int-bounds, ($a + 1, $b + 1)),
     'is-int' => ($a .. $b).is-int && !($a + 0.5 .. $b).is-int) };
law 'a range flattens into its elements in a list or slurpy', @two, -> $a, $b { my @x = $a .. $b; my sub count(*@p) { +@p }
    equal(@x.elems, ($a .. $b).elems) && equal(count($a .. $b), ($a .. $b).elems) && equal(($a .. $b, 99).elems, 2) && equal(flat($a .. $b, 99).elems, ($a .. $b).elems + 1) };
law 'a Range cannot be changed',               @two,  -> $a, $b { my $r = $a .. $b; !(try { $r.push(1); 1 }) && !(try { $r.pop; 1 }) && !(try { $r[0] = 1; 1 }) };
law 'rand of a range lies inside it',          @two.grep({ .[0] < .[1] }).list, -> $a, $b { my $x = ($a .. $b).rand; $a <= $x <= $b };

table 'range-edge', ((1 .. 0), (1 ..^ 1), (1 ^..^ 2), (0.5 .. 3), ('a' .. 'e'), ('aa' .. 'ad'), (1 .. Inf), (-Inf .. 0), ('a' .. *), (1e0 .. 3e0), (1 .. 3.5), ('09' .. '12'), ('y' .. 'ab')),
    -> $r { ($r.elems, $r.head(4).List, $r.raku).gist };

done-laws;
