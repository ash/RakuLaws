# Laws behind roast/S03-metaops/reduce.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x  = flat ints(:n(60)), small-rats(:n(60));
my @xl = lists-of(@x, :n(120), :max(7));
my @il = lists-of((-9 .. 9).list, :n(150), :max(7));
my @sl = lists-of(strings(:n(40)), :n(100), :max(6));
my @ne = @xl.grep(*.elems).list;                       # not empty

law '[+] is the sum and [*] the product, folded from the left', @xl, -> @l { my ($s, $p) = 0, 1; for @l { $s = $s + $_; $p = $p * $_ };
    ('[+]' => equal(([+] @l), $s), '[*]' => equal(([*] @l), $p), 'sum' => equal(@l.sum, $s), 'reduce' => equal(@l.reduce(&[+]) // 0, $s), 'sub form' => equal([+](@l), $s)) };
law '[~] joins',                              @sl, -> @l { same-str(([~] @l), @l.join) };
law '[-] and [/] fold from the left',         @ne, -> @l { my $d = @l[0]; $d = $d - $_ for @l.skip; my @nz = @l.grep(* != 0); my $q = @nz[0] // 1; $q = $q / $_ for @nz.skip;
    equal(([-] @l), $d) && (!@nz || equal(([/] @nz), $q)) };
law '[**] folds from the right',              triples-of((-4 .. 4).list, (0 .. 3).list, (0 .. 3).list), -> $a, $b, $c { same(([**] $a, $b, $c), $a ** ($b ** $c)) && same(([**] $a, $b), $a ** $b) };
law '[min] and [max] are the least and the greatest', @ne, -> @l { equal(([min] @l), @l.sort.head) && equal(([max] @l), @l.sort.tail) };
law '[,] makes the list',                     @xl, -> @l { alike(([,] @l), @l.List) && equal(([,] @l).elems, +@l) };
law '[=>] nests pairs to the right',          triples-of(@x, @x, @x), -> $a, $b, $c { alike(([=>] $a, $b, $c), $a => ($b => $c)) };
law 'a chaining operator reduces to all neighbours in order', @il, -> @l { my @n = (^(@l - 1)).list;
    ('[<]' => same(([<] @l), so @n.map({ @l[$_] < @l[$_ + 1] }).all), '[<=]' => same(([<=] @l), so @n.map({ @l[$_] <= @l[$_ + 1] }).all),
     '[==]' => same(([==] @l), so @n.map({ @l[$_] == @l[$_ + 1] }).all), '[!=]' => same(([!=] @l), so @n.map({ @l[$_] != @l[$_ + 1] }).all),
     '[>]' => same(([>] @l), so @n.map({ @l[$_] > @l[$_ + 1] }).all), '[eq]' => same(([eq] @l), so @n.map({ @l[$_] eq @l[$_ + 1] }).all),
     '[<] iff sorted and unique' => same(([<] @l), @l.List eqv @l.sort.squish.List && @l.elems == @l.unique.elems), '[<=] iff sorted' => same(([<=] @l), @l.List eqv @l.sort.List)) };
law '[&&] [||] [//] [^^] are the chains',     lists-of((0, 1, 2, '', 'a', Int, Any, 0.0), :n(150), :max(5)).grep(*.elems).list, -> @l { my @t = @l.grep(?*);
    ('[&&]' => ([&&] @l) === (@l.first(!*) // (@l.first(!*, :k).defined ?? @l.first(!*) !! @l[*-1])), '[||]' => ([||] @l) === (@t ?? @t[0] !! @l[*-1]),
     '[//]' => ([//] @l) === (@l.first(*.defined) // @l[*-1]), '[^^]' => ([^^] @l) === (@t == 1 ?? @t[0] !! @t > 1 ?? Nil !! @l[*-1])) };
law 'bitwise reductions',                     lists-of(ints(:n(40)), :n(80), :max(5)), -> @l { my ($a, $o, $x) = -1, 0, 0; for @l { $a = $a +& $_; $o = $o +| $_; $x = $x +^ $_ };
    same(([+&] @l), $a) && same(([+|] @l), $o) && same(([+^] @l), $x) };
law 'the sum of 1..n and the product of 1..n', (0 .. 60).list, -> $n { equal(([+] 1 .. $n), $n * ($n + 1) div 2) && equal(([*] 1 .. $n), (1, |[\*] 1 .. $n)[$n]) && equal(([*] 1 .. $n), $n ?? $n * [*] 1 .. $n - 1 !! 1) };
law '[op] of a concatenation is [op] of the parts, for associative operators', pairs-of(@xl, @xl), -> @p, @q { my @all = flat @p.list, @q.list;
    equal(([+] @all), ([+] @p) + ([+] @q)) && equal(([*] @all), ([*] @p) * ([*] @q)) && equal(([max] @all), ([max] @p) max ([max] @q)) && same-str(([~] @all), ([~] @p) ~ ([~] @q)) };
law 'a reduction takes its arguments as they are: two arrays are two operands', pairs-of(@il, @il), -> @p, @q { equal(([+] @p, @q), @p + @q) && equal(([+] |@p, |@q), @p.sum + @q.sum) && equal(([,] @p, @q).elems, 2) };
law 'a reduction of one array reduces its elements', @il, -> @l { equal(([+] @l), @l.sum) && equal([+](@l), @l.sum) && equal(([+] @l.List), @l.sum) && equal(([+] @l.map(* * 2)), 2 * @l.sum) };

# Triangular reductions.
law '[\+] gives the running sums',            @xl, -> @l { my $s = 0; my @run = @l.map({ $s = $s + $_ }); my @t = [\+] @l; alike(@t.List, @run.List) && equal(+@t, +@l) && (!@l || equal(@t[*-1], [+] @l)) };
law '[\op] has as many elements as the list, and ends with [op]', @ne, -> @l {
    ('+' => equal(([\+] @l).elems, +@l), '*' => equal(([\*] @l).tail, [*] @l), 'max' => equal(([\max] @l).tail, [max] @l), 'min' => so all(([\min] @l).List Z== (^@l).map({ @l[0 .. $_].min }).List),
     '~' => alike(([\~] @l).map(~*).List, (^@l).map({ @l[0 .. $_].join }).List), ',' => alike(([\,] @l).List, (^@l).map({ @l[0 .. $_].List }).List), '-' => alike(([\-] @l).List, (^@l).map({ [-] @l[0 .. $_] }).List)) };
law 'the k-th element of [\op] is [op] of the first k', pairs-of(@ne, (0 .. 6).list), -> @l, $k { $k >= @l || equal(([\+] @l)[$k], [+] @l[0 .. $k]) && equal(([\*] @l)[$k], [*] @l[0 .. $k]) };
law 'a triangular reduction of a right-associative operator runs from the right', triples-of((-4 .. 4).list, (0 .. 3).list, (0 .. 3).list), -> $a, $b, $c {
    alike(([\**] $a, $b, $c).List, ($c, $b ** $c, $a ** ($b ** $c))) };
law 'a triangular chaining reduction says how far the chain holds', @il.grep(*.elems).list, -> @l { alike(([\<] @l).List, (^@l).map({ [<] @l[0 .. $_] }).List) && alike(([\==] @l).List, (^@l).map({ [==] @l[0 .. $_] }).List) };
law 'a triangular reduction is lazy enough for an endless list', (1 .. 30).list, -> $n { equal(([\+] 1 .. *)[$n - 1], $n * ($n + 1) div 2) && equal(([\*] 1 .. *)[$n - 1], [*] 1 .. $n) };
law 'triangular reductions of nothing and of one', @x, -> $a { equal(([\+] ()).elems, 0) && alike(([\+] $a,).List, ($a,)) && alike(([\*] $a,).List, ($a,)) };

# Reducing with a function of one's own.
sub avg($a, $b) { ($a + $b) / 2 }
law '[[&f]] folds a function from the left',  @ne.grep(*.elems > 1).list, -> @l { my $r = @l[0]; $r = avg($r, $_) for @l.skip; equal(([[&avg]] @l), $r) && equal(@l.reduce(&avg), $r) && alike(([\[&avg]] @l).tail, $r) };
law 'reduce the method and reduce the sub agree with [op]', @ne.grep(*.elems > 1).list, -> @l { equal(@l.reduce(&[+]), [+] @l) && equal(reduce(&[*], @l), [*] @l) && equal(@l.reduce(&[max]), [max] @l) && equal(@l.reduce({ $^a - $^b }), [-] @l) };
law 'reduce respects right associativity',    triples-of((-4 .. 4).list, (0 .. 3).list, (0 .. 3).list), -> $a, $b, $c { same(($a, $b, $c).reduce(&[**]), $a ** ($b ** $c)) };
law 'reduction with a metaoperator inside',   @ne, -> @l { equal(([R-] @l), [-] @l.reverse) && alike(([R,] @l).List, @l.reverse.List) && same(([!==] @l), [!=] @l)
    && alike(([Z+] @l.List, @l.List).List, @l.map(* * 2).List) };

# Kept last and inside EVAL: forms that an implementation may not parse.
use MONKEY-SEE-NO-EVAL;
law 'a triangular [\=>] runs from the right',  triples-of(@x, @x, @x), -> $a, $b, $c { alike(EVAL('([\\=>] $a, $b, $c).List'), ($c, $b => $c, $a => ($b => $c))) };

done-laws;
