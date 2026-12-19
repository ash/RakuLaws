# Laws behind roast/S03-metaops/cross.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = (-9 .. 9).list;
my @l = lists-of(@x, :n(120), :max(5));
my @ll = pairs-of(@l, @l);
my @lll = triples-of(@l.grep(*.elems < 4), @l.grep(*.elems < 4), @l.grep(*.elems < 4));
my @w = lists-of(<a b c d>, :n(60), :max(4));

law 'a X b is every pair, the right side running fastest', @ll, -> @p, @q { my @r; for @p -> $a { for @q -> $b { @r.push: ($a, $b) } }; alike((@p X @q).List, @r.List) };
law 'a X b has |a| * |b| elements',          @ll, -> @p, @q { equal((@p X @q).elems, @p * @q) && equal((@p X+ @q).elems, @p * @q) };
law 'a Xop b is the operator on every pair', @ll, -> @p, @q { my @pairs = (@p X @q).list;
    ('X+' => alike((@p X+ @q).List, @pairs.map(-> ($a, $b) { $a + $b }).List), 'X*' => alike((@p X* @q).List, @pairs.map(-> ($a, $b) { $a * $b }).List),
     'X-' => alike((@p X- @q).List, @pairs.map(-> ($a, $b) { $a - $b }).List), 'X~' => alike((@p X~ @q).List, @pairs.map(-> ($a, $b) { $a ~ $b }).List),
     'X<=>' => alike((@p X<=> @q).List, @pairs.map(-> ($a, $b) { $a <=> $b }).List), 'X==' => alike((@p X== @q).List, @pairs.map(-> ($a, $b) { $a == $b }).List),
     'X=>' => alike((@p X=> @q).List, @pairs.map(-> ($a, $b) { $a => $b }).List), 'Xmax' => alike((@p Xmax @q).List, @pairs.map(-> ($a, $b) { $a max $b }).List),
     'X,' => alike((@p X, @q).List, @pairs.List)) };
law 'three lists: every triple, the last running fastest', @lll, -> @p, @q, @r { my @t; for @p -> $a { for @q -> $b { for @r -> $c { @t.push: ($a, $b, $c) } } };
    alike((@p X @q X @r).List, @t.List) && alike((@p X+ @q X+ @r).List, @t.map(*.sum).List) && equal((@p X @q X @r).elems, @p * @q * @r) && alike(([X] @p, @q, @r).List, @t.List) };
law 'a cross with an empty list is empty',   @l, -> @p { equal((@p X ()).elems, 0) && equal((() X @p).elems, 0) && equal((@p X+ ()).elems, 0) };
law 'a cross with a single value pairs it with each', pairs-of(@l, @x), -> @p, $v { alike((@p X $v).List, @p.map({ ($_, $v) }).List) && alike(($v X @p).List, @p.map({ ($v, $_) }).List)
    && alike((@p X+ $v).List, @p.map(* + $v).List) && alike(($v X- @p).List, @p.map($v - *).List) };
law 'the cross of sums: the sum of a X* b is the product of the sums', @ll, -> @p, @q { equal((@p X* @q).sum, @p.sum * @q.sum) && equal((@p X+ @q).sum, @p.sum * @q + @q.sum * @p) };
law 'cross and X, give Lists, in a Seq',     @ll, -> @p, @q { (@p X @q) ~~ Seq && so (@p X @q).all ~~ List && alike(cross(@p, @q).List, (@p X @q).List) && alike(cross(@p, @q, :with(&[+])).List, (@p X+ @q).List) };
law 'X~ on words joins every pair',          pairs-of(@w, @w), -> @p, @q { alike((@p X~ @q).List, @p.map(-> $a { |@q.map(-> $b { $a ~ $b }) }).List) && alike((@p X~ @q X~ @p).List, ((@p X~ @q) X~ @p).List) };
law 'Xop with a non-commutative operator keeps the sides', @ll, -> @p, @q { alike((@p X- @q).List, (@q X- @p).map(-*).List.sort.List) || alike((@p X- @q).sort.List, (@q X- @p).map(-*).sort.List) };
law 'X with a function, with R, and with a negated operator', @ll, -> @p, @q { my &f = -> $a, $b { $a * 10 + $b };
    alike((@p X[&f] @q).List, (@p X @q).map(-> ($a, $b) { f($a, $b) }).List) && alike((@p XR- @q).List, (@p X @q).map(-> ($a, $b) { $b - $a }).List) && alike((@p X!== @q).List, (@p X @q).map(-> ($a, $b) { $a != $b }).List) };
law 'the cross of a lazy list is lazy, and can be indexed', pairs-of((1 .. 5).list, (0 .. 20).list), -> $n, $k { my @q = ^$n; alike(((1 .. *) X @q)[$k], ($k div $n + 1, $k % $n)) && equal(((1 .. *) X* @q)[$k], ($k div $n + 1) * ($k % $n)) };
law 'X takes ranges and items as they are',  pairs-of((0 .. 4).list, (0 .. 4).list), -> $m, $n { equal(((1 .. $m) X (1 .. $n)).elems, $m * $n) && equal(($(1, 2) X (1 .. $n)).elems, $n) && equal((1 .. $m X+ 1 .. $n).elems, $m * $n) };

done-laws;
