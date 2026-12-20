# Laws behind roast/S32-list/reduce.t and produce.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @full  = @lists.grep(*.elems).list;
my @two   = pairs-of(@full, @full);
my @words = lists-of(words-domain(:n(40)).eager.List, :n(120));
my @rats  = lists-of(small-rats(:n(60)).grep(* != 0), :n(100), :max(5)).grep(*.elems).list;
my @powers = lists-of((1 .. 3).list, :n(60), :max(4)).grep(*.elems).list;

sub infix:<leftly>($a, $b, $c)  { $a + $b * $c }
sub infix:<rightly>($a, $b) is assoc<right> { "($a $b)" }
my &leftly = &infix:<leftly>;
my &rightly = &infix:<rightly>;

# reduce as the documentation has it: one element is given back as it is.
sub fold(&f, @l) { @l.elems == 1 ?? @l[0] !! @l.reduce(&f) }
my @many = @full.grep(*.elems > 1).list;

# ---- reduce ----

law 'reduce with + is the sum',                  @lists, -> @a { ('reduce' => equal(@a.reduce(&[+]), @a.sum), '[+]' => equal(([+] @a), @a.sum), 'block' => (@a < 2 || equal(@a.reduce({ $^a + $^b }), @a.sum))) };
law 'reduce with * is the product',              @lists, -> @a { equal(@a.reduce(&[*]), [*] @a) && (@a < 2 || equal(@a.reduce(* * *), [*] @a)) };
law 'reduce with ~ is join',                     @words, -> @a { same-str(@a.reduce(&[~]), @a.join) && same-str(([~] @a), @a.join) };
law 'reduce with min and max',                   @full, -> @a { same(@a.reduce(&[min]), @a.min) && same(@a.reduce(&[max]), @a.max) };
law 'reduce of nothing is the identity of the operator', [1], -> $ {
    ('+' => same(().reduce(&[+]), 0), '*' => same(().reduce(&[*]), 1), '~' => same(().reduce(&[~]), ''),
     'min' => same(().reduce(&[min]), Inf), 'max' => same(().reduce(&[max]), -Inf), '&&' => same(().reduce(&[&&]), True), '||' => same(().reduce(&[||]), False)) };
law 'reduce of one element is that element',     (-9 .. 9).list, -> $x {
    ('list' => same(($x,).reduce(&[+]), $x), 'value' => same($x.reduce(&[-]), $x),
     'sub' => same(reduce(&[+], $x), $x), 'produce' => alike(($x,).produce(&[+]).List, ($x,))) };
law 'reduce of one element does not call a block that needs two', (-9 .. 9).list, -> $x {
    ('block' => same(($x,).reduce({ $^a * $^b }), $x), 'pointy' => same(($x,).reduce(-> $a, $b { $a - $b }), $x), 'sub' => same(reduce({ $^a * $^b }, $x), $x)) };
law 'reduce folds from the left',                @many, -> @a {
    ('-' => equal(@a.reduce(&[-]), @a[0] - @a.skip.sum), 'block' => equal(@a.reduce({ $^a - $^b }), @a[0] - @a.skip.sum),
     'loop' => equal(@a.reduce({ 2 * $^a + $^b }), (do { my $acc = @a[0]; $acc = 2 * $acc + $_ for @a.skip; $acc })),
     'strings' => same-str(@a.reduce({ "($^a $^b)" }), ('(' x @a.end) ~ @a[0] ~ @a.skip.map({ " $_)" }).join)) };
law 'reduce splits at any place for an associative operator', pairs-of(@full, @full), -> @a, @b {
    ('+' => equal((|@a, |@b).reduce(&[+]), @a.reduce(&[+]) + @b.reduce(&[+])), '*' => equal((|@a, |@b).reduce(&[*]), @a.reduce(&[*]) * @b.reduce(&[*])),
     'max' => equal((|@a, |@b).reduce(&[max]), @a.reduce(&[max]) max @b.reduce(&[max]))) };
law 'reduce is one step after the reduce of all but the last', @full.grep(*.elems > 2).list, -> @a {
    equal(@a.reduce(&[-]), @a.head(*-1).reduce(&[-]) - @a.tail) && equal(@a.reduce({ $^a * 2 - $^b }), @a.head(*-1).reduce({ $^a * 2 - $^b }) * 2 - @a.tail) };
law 'the sub and the method agree',              @many, -> @a {
    ('reduce' => same(reduce(&[-], @a), @a.reduce(&[-])), 'block' => same(reduce({ $^a * 2 + $^b }, @a), @a.reduce({ $^a * 2 + $^b })),
     'of a slip' => same(reduce(&[-], |@a), @a.reduce(&[-])), 'produce' => alike(produce(&[-], @a).List, @a.produce(&[-]).List),
     'with a start' => same(reduce(&[+], 100, |@a), 100 + @a.sum)) };
law 'reduce with a right-associative operator folds from the right', ([2, 3, 3, 3], |@powers.grep(*.elems > 1)).list, -> @a {
    # 2 ** 3 ** 3 ** 3 is too large for any number, 3 ** 2 ** 3 ** 3 takes for ever: these are asked with a 1 at the end
    my @p = @a == 4 && @a[1] > 1 && @a[2] ** @a[3] > 9 ?? (|@a.head(3), 1) !! @a;
    ('**' => equal(@p.reduce(&[**]), (do { my $acc = @p[*-1]; $acc = $_ ** $acc for @p.head(*-1).reverse; $acc })), '[**]' => equal(([**] @p), @p.reduce(&[**])),
     'sub' => same-str(@a.reduce(&rightly), @a.head(*-1).map({ "($_ " }).join ~ @a[*-1] ~ (')' x @a.end)), '[sub]' => same-str(([rightly] @a), @a.reduce(&rightly))) };
law 'reduce with a block of three parameters takes two more each time', @full.grep({ .elems % 2 == 1 && .elems > 1 }).list, -> @a {
    my $acc = @a[0]; $acc = $acc + $_[0] * $_[1] for @a.skip.rotor(2);
    equal(@a.reduce(&leftly), $acc) && equal(([leftly] @a), $acc) && equal(@a.reduce({ $^a + $^b * $^c }), $acc) };
law 'reduce with / over rationals',              @rats, -> @a { equal(@a.reduce(&[/]), @a[0] / ([*] @a.skip)) && equal(([/] @a), @a.reduce(&[/])) };
law 'reduce with && and || gives the deciding element', lists-of((0, 1, 2, '', 'a'), :n(100), :max(5)).grep(*.elems).list, -> @a {
    ('&&' => same(@a.reduce(&[&&]), @a.first(!*) // @a[*-1]), '||' => same(@a.reduce(&[||]), @a.first(?*) // @a[*-1])) };
law 'reduce does not change the list',           @full, -> @a { my @b = @a; @b.reduce(&[+]); @b.produce(&[+]).sink; alike(@b.List, @a.List) };
law 'the sum of a concatenation, and the sub',   @two, -> @a, @b { equal((|@a, |@b).sum, @a.sum + @b.sum) && equal(sum(@a), @a.sum) && equal(sum(|@a, |@b), @a.sum + @b.sum) };

# ---- produce ----

law 'produce gives every partial reduce',        @full, -> @a {
    ('+' => alike(@a.produce(&[+]).List, (1 .. @a).map({ @a.head($_).sum }).List), '-' => alike(@a.produce(&[-]).List, (1 .. @a).map({ fold(&[-], @a.head($_)) }).List),
     'block' => alike(@a.produce({ $^a * 2 + $^b }).List, (1 .. @a).map({ fold({ $^a * 2 + $^b }, @a.head($_)) }).List)) };
law 'produce is as long as the list, starts with its head and ends with reduce', @full, -> @a {
    my @p = @a.produce(&[-]); equal(@p.elems, @a.elems) && same(@p[0], @a[0]) && same(@p[*-1], @a.reduce(&[-])) };
law 'produce is the triangle reduce',            @full, -> @a {
    ('+' => alike(@a.produce(&[+]).List, ([\+] @a).List), '*' => alike(@a.produce(&[*]).List, ([\*] @a).List), '-' => alike(@a.produce(&[-]).List, ([\-] @a).List),
     '~' => alike(@a.produce(&[~]).List, ([\~] @a).List), 'max' => alike(@a.produce(&[max]).List, ([\max] @a).List)) };
law 'the differences of the running sums are the list', @full, -> @a { my @p = @a.produce(&[+]);
    alike((@p[0], |@p.rotor(2 => -1).map({ .[1] - .[0] })).List, @a.List) };
law 'the running max never falls, the running min never rises', @full, -> @a { ?([<=] @a.produce(&[max])) && ?([>=] @a.produce(&[min])) };
law 'the running join grows by one element each time', @words.grep(*.elems).list, -> @a {
    my @p = @a.produce(&[~]); so (^@a).map({ @p[$_] eq @a.head($_ + 1).join }).all };
law 'produce of nothing is nothing',             [1], -> $ { alike(().produce(&[+]).List, ()) && alike(([\+] ()).List, ()) };
law 'produce with a right-associative operator works from the right', @powers, -> @a {
    ('**' => alike(@a.produce(&[**]).List, (1 .. @a).map({ fold(&[**], @a.tail($_)) }).List), '[\**]' => alike(([\**] @a).List, @a.produce(&[**]).List),
     'sub' => alike(@a.produce(&rightly).List, (1 .. @a).map({ fold(&rightly, @a.tail($_)) }).List)) };
law 'produce with a block of three parameters',  @full.grep(*.elems % 2 == 1).list, -> @a {
    alike(@a.produce(&leftly).List, (0 .. @a.elems div 2).map({ fold(&leftly, @a.head(2 * $_ + 1)) }).List) && alike(([\leftly] @a).List, @a.produce(&leftly).List) };
law 'produce gives a Seq',                       @full, -> @a { @a.produce(&[+]) ~~ Seq };
law 'produce over a range',                      (1 .. 15).list, -> $n {
    alike((1 .. $n).produce(&[+]).List, (1 .. $n).map({ $_ * ($_ + 1) div 2 }).List) && same((1 .. $n).reduce(&[*]), [*] 1 .. $n) };

# ---- division by zero, three operands from the right, chains, one value ----

law 'produce and reduce with / go on through a division by zero', @full, -> @a { my @want; my $acc; for @a -> \v { $acc = @want ?? $acc / v !! v; @want.push($acc) };
    ('produce' => same-str(@a.produce(&[/]).map(*.raku).join(' '), @want.map(*.raku).join(' ')), 'sub' => same-str(produce(&[/], @a).map(*.raku).join(' '), @want.map(*.raku).join(' ')), '[\/]' => same-str(([\/] @a).map(*.raku).join(' '), @want.map(*.raku).join(' ')), 'reduce' => same-str(@a.reduce(&[/]).raku, @want[*-1].raku)) };
sub infix:<fromright>($a, $b, $c) is assoc<right> { $a + $b * $c }
sub from-right($a, $b, $c) is assoc<right> { "($a $b $c)" }
law 'an operator of three operands that is right associative starts from the last three', @full.grep({ .elems % 2 == 1 && .elems > 1 }).list, -> @a { my $n = @a[*-1]; my $s = ~@a[*-1]; my @n = $n; my @s = $s; loop (my $i = @a - 3; $i >= 0; $i -= 2) { $n = @a[$i] + @a[$i + 1] * $n; $s = "(@a[$i] @a[$i + 1] $s)"; @n.push($n); @s.push($s) };
    ('reduce' => equal(@a.reduce(&infix:<fromright>), $n), '[op]' => equal(([fromright] @a), $n), 'produce' => alike(@a.produce(&infix:<fromright>).List, @n.List), '[\op]' => alike(([\fromright] @a).List, @n.List), 'a plain sub' => same-str(@a.reduce(&from-right).Str, $s), 'a plain sub, produce' => same-str(@a.produce(&from-right).join(' '), @s.join(' '))) };
sub infix:<before-by-one>($a, $b) is assoc<chain> { $a == $b - 1 }
law 'a chaining operator asks about every two neighbours', (|@full, |(1 .. 12).map(-> $n { [(3 .. 3 + $n)] }), |(2 .. 8).map(-> $n { my @r = 1 .. $n; @r[rnd(+@r)] = 99; [@r] })).List, -> @a { my $yes = True; my $up = True; for 1 ..^ @a.elems -> $i { $yes = False if @a[$i - 1] != @a[$i] - 1; $up = False if @a[$i - 1] >= @a[$i] };
    (|('reduce' => ?@a.reduce(&infix:<before-by-one>) === $yes, 'sub' => ?reduce(&infix:<before-by-one>, @a) === $yes, '<' => ?@a.reduce(&[<]) === $up if @a > 1), '[op]' => ([before-by-one] @a) === $yes, '[<]' => ([<] @a) === $up) };
law 'produce of one value that is not a list', (42, 0, 'str', '', 2.5, True), -> $v { ('produce' => alike($v.produce({ $^a + $^b }).List, ($v,)), 'produce with an operator' => alike($v.produce(&[~]).List, ($v,)), 'sub' => alike(produce({ $^a + $^b }, $v).List, ($v,))) };

done-laws;
