# Laws behind roast/S03-metaops/zip.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = (-9 .. 9).list;
my @l = lists-of(@x, :n(120), :max(6));
my @ll = pairs-of(@l, @l);
my @lll = triples-of(@l, @l, @l);

law 'a Z b pairs the elements up to the shorter list', @ll, -> @p, @q { my $n = min(+@p, +@q); alike((@p Z @q).List, (^$n).map({ (@p[$_], @q[$_]) }).List) && equal((@p Z @q).elems, $n) };
law 'a Zop b is the operator on each pair',  @ll, -> @p, @q { my @i = (^min(+@p, +@q)).list;
    ('Z+' => alike((@p Z+ @q).List, @i.map({ @p[$_] + @q[$_] }).List), 'Z-' => alike((@p Z- @q).List, @i.map({ @p[$_] - @q[$_] }).List), 'Z*' => alike((@p Z* @q).List, @i.map({ @p[$_] * @q[$_] }).List),
     'Z~' => alike((@p Z~ @q).List, @i.map({ @p[$_] ~ @q[$_] }).List), 'Z=>' => alike((@p Z=> @q).List, @i.map({ @p[$_] => @q[$_] }).List), 'Z==' => alike((@p Z== @q).List, @i.map({ @p[$_] == @q[$_] }).List),
     'Z<=>' => alike((@p Z<=> @q).List, @i.map({ @p[$_] <=> @q[$_] }).List), 'Zmin' => alike((@p Zmin @q).List, @i.map({ @p[$_] min @q[$_] }).List), 'Z,' => alike((@p Z, @q).List, (@p Z @q).List)) };
law 'three lists zip into triples',          @lll, -> @p, @q, @r { my @i = (^min(+@p, +@q, +@r)).list;
    alike((@p Z @q Z @r).List, @i.map({ (@p[$_], @q[$_], @r[$_]) }).List) && alike((@p Z+ @q Z+ @r).List, @i.map({ @p[$_] + @q[$_] + @r[$_] }).List) && alike((@p Z- @q Z- @r).List, @i.map({ @p[$_] - @q[$_] - @r[$_] }).List)
    && alike(([Z] @p, @q, @r).List, (@p Z @q Z @r).List) && alike(([Z+] @p, @q, @r).List, (@p Z+ @q Z+ @r).List) };
law 'the zip sub is the operator',           @ll, -> @p, @q { alike(zip(@p, @q).List, (@p Z @q).List) && alike(zip(@p, @q, :with(&[+])).List, (@p Z+ @q).List) && alike(zip(@p, @q, @p).List, (@p Z @q Z @p).List) && (@p Z @q) ~~ Seq };
law 'a zip with an empty list is empty',     @l, -> @p { equal((@p Z ()).elems, 0) && equal((() Z @p).elems, 0) && equal((@p Z+ ()).elems, 0) };
law 'a Z a pairs each element with itself, and a Z- a is all zeros', @l, -> @p { alike((@p Z @p).List, @p.map({ ($_, $_) }).List) && alike((@p Z- @p).List, (0 xx @p).List) && alike((@p Z+ @p).List, @p.map(* * 2).List) };
law 'the dot product is the sum of Z*',      @ll, -> @p, @q { my $s = 0; $s += @p[$_] * @q[$_] for ^min(+@p, +@q); equal(([+] @p Z* @q), $s) && equal((@p Z* @q).sum, (@q Z* @p).sum) };
law 'Z=> makes the hash of keys and values', @ll, -> @p, @q { my @k = @p.unique; my %h = @k Z=> @q; equal(+%h, min(+@k, +@q)) && so all((^min(+@k, +@q)).map({ %h{@k[$_]} == @q[$_] })) };
law 'zipping the keys and values gives the pairs', @l, -> @p { my %h = @p.map({ "k$_" => $_ }); alike((%h.keys Z=> %h.values).List, %h.pairs.List) && alike((@p.keys Z @p.values).List, @p.kv.map(-> $k, $v { ($k, $v) }).List)
    && alike((@p.keys Z=> @p).List, @p.pairs.List) };
law 'a zip with an endless list stops with the finite one', @l, -> @p { alike((@p Z (0 .. *)).List, @p.kv.map(-> $k, $v { ($v, $k) }).List) && alike(((1 .. *) Z+ @p).List, @p.kv.map(-> $k, $v { $v + $k + 1 }).List)
    && alike((@p Z=> 'x' xx *).List, @p.map(* => 'x').List) };
law 'a zip of two endless lists is lazy',    (0 .. 30).list, -> $k { equal(((1 .. *) Z* (1 .. *))[$k], ($k + 1) ** 2) && alike(((0 .. *) Z (5 .. *))[$k], ($k, $k + 5)) };
law '[Z] transposes a matrix, and twice gives it back', pairs-of((2 .. 4).list, (1 .. 4).list), -> $rows, $cols { my @m = (^$rows).map(-> $r { (^$cols).map(-> $c { $r * 10 + $c }).List });
    my @t = ([Z] @m).map(*.List); equal(+@t, $cols) && so all(@t.kv.map(-> $c, @col { @col eqv (^$rows).map({ $_ * 10 + $c }).List })) && ($cols < 2 || alike(([Z] @t).map(*.List).List, @m.List)) };
law 'unzipping a zip gives the lists back',  @ll.grep(-> ($p, $q) { +$p == +$q && +$p > 0 }).list, -> @p, @q { my @z = @p Z @q; alike(@z.map(*[0]).List, @p.List) && alike(@z.map(*[1]).List, @q.List) };
law 'Z with a function, with R, and with a negated operator', @ll, -> @p, @q { my &f = -> $a, $b { $a * 10 + $b }; my @i = (^min(+@p, +@q)).list;
    alike((@p Z[&f] @q).List, @i.map({ f(@p[$_], @q[$_]) }).List) && alike((@p ZR- @q).List, @i.map({ @q[$_] - @p[$_] }).List) && alike((@p Z!== @q).List, @i.map({ @p[$_] != @q[$_] }).List) };
law 'Z with a short-circuit operator',       @ll, -> @p, @q { my @i = (^min(+@p, +@q)).list; alike((@p Z|| @q).List, @i.map({ @p[$_] || @q[$_] }).List) && alike((@p Z&& @q).List, @i.map({ @p[$_] && @q[$_] }).List)
    && alike((@p Z// @q).List, @i.map({ @p[$_] }).List) };
law 'a single value zips as a list of one',  pairs-of(@l.grep(*.elems), @x), -> @p, $v { alike((@p Z $v).List, ((@p[0], $v),)) && alike(($v Z+ @p).List, ($v + @p[0],)) };

done-laws;
