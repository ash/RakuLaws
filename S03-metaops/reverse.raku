# Laws behind roast/S03-metaops/reverse.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints(:n(60)), small-rats(:n(60));
my @nz = @x.grep(* != 0).grep(*.abs < 2 ** 60).list;
my @s = strings(:n(60));
my @xx = pairs-of(@x, @x);

law 'a Rop b is b op a, for arithmetic',     pairs-of(@x.grep(*.abs < 2 ** 60), @nz), -> $a, $b {
    ('R-' => same($b R- $a, $a - $b), 'R/' => same($b R/ $a, $a / $b), 'R+' => same($a R+ $b, $b + $a), 'R*' => same($a R* $b, $b * $a), 'R%' => same($b R% $a, $a % $b),
     'Rmin' => same($a Rmin $b, $b min $a), 'Rmax' => same($a Rmax $b, $b max $a)) };
law 'a Rop b is b op a, for integers',       pairs-of(ints(:n(60)), ints(:n(60)).grep(* != 0)), -> $a, $b {
    ('Rdiv' => same($b Rdiv $a, $a div $b), 'Rmod' => same($b Rmod $a, $a mod $b), 'R+&' => same($a R+& $b, $b +& $a), 'R+<' => same(3 R+< $a, $a +< 3), 'R%%' => same($b R%% $a, $a %% $b),
     'Rgcd' => same($a Rgcd $b, $b gcd $a), 'R**' => same(3 R** $b, $b ** 3)) };
law 'a Rop b is b op a, for strings',        pairs-of(@s, @s), -> $a, $b {
    ('R~' => same($a R~ $b, $b ~ $a), 'Rx' => same(3 Rx $a, $a x 3), 'Rxx' => alike((2 Rxx $a).List, ($a xx 2).List), 'Rleg' => same($a Rleg $b, $b leg $a), 'Rlt' => same($a Rlt $b, $b lt $a),
     'Req' => same($a Req $b, $b eq $a), 'Rcmp' => same($a Rcmp $b, $b cmp $a)) };
law 'a Rop b is b op a, for comparisons',    @xx, -> $a, $b {
    ('R<' => same($a R< $b, $b < $a), 'R<=' => same($a R<= $b, $b <= $a), 'R==' => same($a R== $b, $b == $a), 'R<=>' => same($a R<=> $b, $b <=> $a), 'Rcmp' => same($a Rcmp $b, $b cmp $a),
     'R===' => same($a R=== $b, $b === $a), 'Reqv' => same($a Reqv $b, $b eqv $a), 'Rbefore' => same($a Rbefore $b, $b before $a)) };
law 'R<=> and Rcmp are the reverse order',   @xx, -> $a, $b { same(($a R<=> $b).value, -($a <=> $b).value) && same(($a Rcmp $b).value, -($a cmp $b).value) };
law 'a Rop b is b op a, for the short-circuit and list operators', pairs-of((0, 1, 2, '', 'a', Int, 5.5), (0, 1, 2, '', 'a', Int, 5.5)), -> $a, $b {
    ('R||' => ($a R|| $b) === ($b || $a), 'R&&' => ($a R&& $b) === ($b && $a), 'R//' => ($a R// $b) === ($b // $a), 'R,' => alike(($a R, $b), ($b, $a)), 'R=>' => alike(($a R=> $b), ($b => $a)),
     'R..' => alike((5 R.. 2), 2 .. 5), 'Rxx' => equal((3 Rxx $a).elems, 3)) };
law 'for a commutative operator R changes nothing', @xx, -> $a, $b { same($a R+ $b, $a + $b) && same($a R* $b, $a * $b) && same($a R== $b, $a == $b) };
law 'a chain of R, reverses the list',       triples-of(@x, @x, @x), -> $a, $b, $c { alike(($a R, $b R, $c), ($c, $b, $a)) };
law 'a chain of R- subtracts from the last', triples-of(@x, @x, @x), -> $a, $b, $c { same($a R- $b R- $c, $c - $b - $a) && same(([R-] $a, $b, $c), $c - $b - $a) };
law 'R keeps the precedence of the operator', triples-of(@x, @x, @x), -> $a, $b, $c { same($a R- $b * $c, ($b * $c) - $a) && same($a + $b R* $c, $a + ($c * $b)) && same(($a R- $b) == ($b - $a), True) };
law 'R with assignment: a R= b assigns to b', @xx, -> $a, $b { my $p = $b; $a R= $p; my $q = $b; $a R+= $q; my $r = $b; $a R-= $r; same($p, $a) && same($q, $b + $a) && same($r, $b - $a) };
law 'sorting with Rcmp or R<=> is the reverse of sorting', lists-of(@x, :n(80)), -> @l { alike(@l.sort({ $^a Rcmp $^b }).map(*.FatRat).List, @l.sort.reverse.map(*.FatRat).List) && alike(@l.sort({ $^a R<=> $^b }).map(*.FatRat).List, @l.sort.reverse.map(*.FatRat).List) };
law 'R works on a function used as an operator', @xx, -> $a, $b { my &f = -> $p, $q { $p - 2 * $q }; same($a R[&f] $b, f($b, $a)) };
law 'R inside other metaoperators',          pairs-of(lists-of((1 .. 9).list, :n(50), :max(4)).grep(*.elems == 3), (1 .. 9).list), -> @l, $k {
    alike((@l »R-» $k).List, @l.map($k - *).List) && alike((@l ZR- @l.reverse).List, (@l.reverse Z- @l).List) && alike((@l XR~ <a>).List, (<a> X~ @l).List) };

# Kept last and inside EVAL: forms that an implementation may not parse.
use MONKEY-SEE-NO-EVAL;
law 'RR is the operator itself',             @xx, -> $a, $b { same(EVAL('$a RR- $b'), $a - $b) && same(EVAL('$a RRR- $b'), $b - $a) && same(EVAL('$a RRcmp $b'), $a cmp $b) };

done-laws;
