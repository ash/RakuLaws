# Laws behind roast/S03-metaops/cross.t, zip.t, reverse.t, misc.t and eager-hyper.t:
# X and Z with lazy sides, with sides grouped or in an item, and over containers; metaoperators that assign; and gathers.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @x = (1 .. 9).list;
my @l = lists-of(@x, :n(60), :max(4)).grep(*.elems).List;

# Lazy or not.
my @sides = ('1 .. *', '5 .. 9', '42', '(1, 2, 3)', '0 xx *', '1 ... *').map({ ($_, .contains('*')).item }).List;       # source, and whether it is lazy
my @shapes = <X X* X+ Z Z* Z+>.map(-> $m { slip(|(@sides X @sides).map(-> @s { ($m, |@s).item }), |(^16).map({ ($m, one-of(@sides), one-of(@sides), one-of(@sides)).item })) }).List;
my @lazies = EVAL '(' ~ @shapes.map(-> @s { '((' ~ @s.skip.map({ '(' ~ .[0] ~ ')' }).join(" @s[0] ") ~ ').is-lazy)' }).join(', ') ~ ')';
law 'X is lazy when any side is, Z only when every side is', (^@shapes).list, -> $i { my @s = @shapes[$i].list; my @is = @s.skip.map(*.[1]); same(@lazies[$i], @s[0].starts-with('X') ?? @is.first(?*).defined !! !@is.first(!*).defined) };
law 'X and Z take what map gives as they take a List', (|((<a b>, (1, 2)),), |pairs-of(@l, @l)).List, -> $p, $q { my ($a, $b) = $p.List, $q.List;
    ('right' => alike(($a.List X $b.map({ $_ })).List, ($p.list X $q.list).List), 'left' => alike(($a.map({ $_ }) X $b.List).List, ($p.list X $q.list).List), 'both' => alike(($a.map({ $_ }) X $b.map({ $_ })).List, ($p.list X $q.list).List), 'Z' => alike(($a.map({ $_ }) Z $b.map({ $_ })).List, ($p.list Z $q.list).List)) };

# Grouping.
law 'a chain of X or Z is one operator with many sides; parentheses make a side of their own', (|((<a b>, (1, 2), <x y>), ((1, 2), <a b>, ('x',)), (<1 2>, <1 2>, <1 2>), ((1, 2, 3), (4, 5, 6), (7, 8, 9))), |triples-of(@l, @l, @l)).List, -> $p, $q, $r { my ($a, $b, $c) = $p.List, $q.List, $r.List; my $n = min(+$p, +$q, +$r); my @triples = $p.map(-> $x { |$q.map(-> $y { |$r.map(-> $z { ($x, $y, $z) }) }) });
    ('X,' => alike((@$a X, @$b X, @$c).List, @triples.List), 'X' => alike((@$a X @$b X @$c).List, @triples.List), 'elements' => equal((@$a X, @$b X, @$c).elems, $p * $q * $r), 'Z,' => alike((@$a Z, @$b Z, @$c).List, (^$n).map({ ($p[$_], $q[$_], $r[$_]) }).List),
     'in parentheses' => alike((@$a X (@$b X @$c)).List, $p.map(-> $x { |$q.map(-> $y { |$r.map(-> $z { ($x, ($y, $z)) }) }) }).List), 'X* in parentheses' => !(so (|$p, |$q, |$r).all ~~ Numeric) || alike((@$a X* (@$b X* @$c)).List, @triples.map({ [*] |$_ }).List)) };
law 'a list in an item is one element of X and Z', (|((<a b c>, (1, 2)),), |pairs-of(@l, @l)).List, -> $p, $q { my $l = $p.List; my $i = $q.List; my @l := $p.List;
    ('Z' => alike((@l Z $i).List, ((@l[0], $q.List),)) && alike(($i Z @l).List, (($q.List, @l[0]),)), 'Z~' => alike((@l Z~ $i).List, ((@l[0], $i.Str).join,)) && alike(($i Z~ @l).List, (($i.Str, @l[0]).join,)), 'X' => alike(($i X @l).List, @l.map({ ($q.List, $_) }).List),
     'Z=>' => alike((('a', 'b') Z=> ([],)).List, (a => [],))) };
law 'a comparison under X, seen by all, any and one, is asked of every pair', (|(((1, 2), (2, 3, 4)), ((1, 2), (0, 3)), ((1, 2), (2, 3)), ((1, 2), (2, 1, 4))), |pairs-of(@l, @l)).List, -> $p, $q { my @p = $p.list; my @q = $q.list; my &times = -> &f { @p.map(-> $a { |@q.grep(-> $b { f($a, $b) }) }).elems };
    ('all' => same(?(all @p X<= @q), times({ ($^a cmp $^b) !=== More }) == @p * @q) && same(?(all @p X< @q), times({ ($^a cmp $^b) === Less }) == @p * @q), '[|]' => same(?([|] @p X<= @q), times({ ($^a cmp $^b) !=== More }) > 0), 'one' => same(?(one @p X== @q), times({ ($^a cmp $^b) === Same }) == 1), 'none' => same(?(none @p X== @q), times({ ($^a cmp $^b) === Same }) == 0)) };
law 'X=:= and X!=:= compare the containers', (^16).list, -> $bits { my ($a, $b, $c, $d); $c := $a if $bits +& 1; $c := $b if $bits +& 2; $d := $a if $bits +& 4; my $shared = ?($bits +& 7);
    same(?(all $a, $b X!=:= $c, $d), !$shared) && ?(all $a, $a X!=:= my $x, my $y) && !(all $a, $b X!=:= $c, $b) && same((($a, $b) X=:= ($c, $d)).grep(*.so).elems, ($bits +& 3 ?? 1 !! 0) + ($bits +& 4 ?? 1 !! 0)) };
law '[Z<] asks of each column whether it rises', triples-of(@l, @l, @l), -> $p, $q, $r { my $n = min(+$p, +$q, +$r); my \lol = ($p.List, $q.List, $r.List); my $want = (^$n).map({ $p[$_] < $q[$_] < $r[$_] }).List; alike(([Z<] lol).List, $want) && alike([Z<](lol).List, $want)
    && alike([Z<](1, 2, 3; 4, 5, 6; 7, 8, 9).List, (True, True, True)) && alike([Z](1, 2, 3; 4, 5, 6; 7, 8, 9).map(*.List).List, ((1, 4, 7), (2, 5, 8), (3, 6, 9))) };

# Assigning.
law 'X= and Z= and their forms with an operator write into the containers on the left', (|(((1, 2, 3), (3, 2, 1)), ((0, 0, 0), (1, 2, 3))), |pairs-of(@l, @l)).List, -> $p, $q { my $n = min(+$p, +$q); my $v = $q[0]; my (@a, @b, @c, @d); @a = $p.list; @b = $p.list; @c = $p.list; @d = $p.list; @a X*= $v; @b X= $v; @c Z+= $q.list; @d Z= $q.list;
    ('X*=' => alike(@a, [$p.map(* * $v)]), 'X=' => alike(@b, [$v xx $p]), 'Z+=' => alike(@c, [$p.kv.map(-> $i, $x { $i < $n ?? $x - -$q[$i] !! $x })]), 'Z=' => alike(@d, [$p.kv.map(-> $i, $x { $i < $n ?? $q[$i] !! $x })])) };
law '[=] gives the last value to every variable', @x, -> $x { my ($a, $b, $c); [=] $a, $b, $c, $x; alike([$a, $b, $c], [$x xx 3]) };
law 'an assignment by a reduction form: to a variable with no value, and to one with', (|(('bar', 'foo'),), |pairs-of(words-domain(:n(40)), words-domain(:n(40)))).List, -> $s, $t { my $a; my $r1 = ($a [R~]= $s); my $first = $a; my $r2 = ($a [R~]= $t); same($r1, $s) && same($first, $s) && same($r2, ($t, $s).join) && same($a, ($t, $s).join) };
law 'assignments nest: R+= of [R-]= of a variable, //= of that, += of that', triples-of(@x, @x, @x), -> $x, $y, $z { my $a = $x; ((10 R+= ($a [R-]= $y)) //= 100) += $z; my $b; 10 R+= ($b ||= $x); my $once = $b; 10 R+= ($b ||= $y); my @a = 20; (@a ||= 42) += 10; 
    ('three deep' => same($a, $y - $x + 10 + $z), 'R+= ||=' => same($once, $x + 10) && same($b, $x + 20), 'an array' => alike(@a, [11])) };
law 'an assignment operator on what is not a variable is refused', ('my $a := 42; ($a //= 42) += 10', 'my $a := 42; ($a ||= 42) R+= 10', 'my $a = 42; ($a ||= 42) R+= 10', 'my $a = 42; 1000 += ((10 R+= ($a [R-]= 42)) //= 100)', '42.abs += 42', '("a" R~ "b") = 1', '(1 R- 2) = 1', '"a".uc ~= "b"'), -> $code { throws-a({ EVAL $code }, X::Assignment::RO) };
law 'a hash element of a method result, or an array of one, can be assigned to', [1], -> $ { my class Holder { has @.a is rw; has %.h is rw }; my $o := Holder.new: :h{:42foo}; alike(($o.a += <a b c>), [3]) && alike(($o.h ,= :100bar), {:42foo, :100bar}) };

# R and the list operators.
law 'R... is ... from the other end',        pairs-of(@x, (1 .. 5).list), -> $n, $d { alike((($n * $d + 1) R... 1, 1 + $d).List, (0 .. $n).map({ 1 + $_ * $d }).List) };

# Gathers: how much is done, and when.
law 'indexing a gather runs it only as far as needed; elems runs it to the end', pairs-of((1 .. 12).list, (0 .. 11).list), -> $n, $k { my $runs = 0; my $s := gather { for 1 .. $n { $runs++; take $_ } }; my $i = $k % $n; my $at = $s[$i]; my $ran = $runs; my $all = 0; my $t := gather { for 1 .. $n { $all++; take $_ } };
    ('value' => same($at, $i + 1), 'ran' => equal($ran, $i + 1), 'elems' => equal($t.elems, $n) && equal($all, $n)) };
law 'hyper of a gather gives every value once, in some order', (1 .. 12).list, -> $n { my $runs = 0; my $s := hyper gather { for 1 .. $n { $runs++; take $_ } }; alike($s.sort.List, (1 .. $n).List) && equal($runs, $n) };

done-laws;
