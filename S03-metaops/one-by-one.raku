# Laws behind roast/S03-metaops/cross.t, zip.t, hyper.t, reduce.t, reverse.t, misc.t and infix.t: what a metaoperator makes of an operator,
# against loops that apply the plain operator to one pair of values after the other.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The plain operators by other means, so that a wrong operator is not its own witness: strings are joined, one is taken away by adding the opposite, times is adding again and again, a power is times again and again.
sub tie($a, $b) { ($a, $b).join }
sub plus($a, $b) { $a - -$b }
sub less($a, $b) { $a + -$b }
sub times($a, $b) { my $s = 0; $s = $s + $a for ^$b.abs; $b < 0 ?? -$s !! $s }
sub power($a, $n) { my $p = 1; $p = times($p, $a) for ^$n.abs; $n < 0 ?? Rat.new(1, $p) !! $p }

sub lists(Mu $s) { $s.map(*.List).List }

# X and Z.
my @two = (<a b>, <c d>), (<a b>, <1 2>), (<a b>, <c d e>), (<a b c>, (1, 2)), ((1, 2), (3, 4)), ((1, 2, 3), (2, 4)), ((1, 2), (3, 2, 0)), ((1,), (3, 4)), ((1, 2), (3,)), ((1,), (3,)), ((1, 2, 3), ('a', 'b')), ((1, 2, 3), <A B>), ((1, 2), ()), ((), (1, 2)), ((2, 10), (3, 4, 5)), (<< a b >>, ('ax', 'bx'));
sub every(@p, @q, &f) { my @r; for @p -> \a { for @q -> \b { @r.push: f(a, b) } }; @r.List }
sub each-place(@p, @q, &f) { my @r; my @b = @q; for @p -> \a { last if !@b; @r.push: f(a, @b.shift) }; @r.List }
sub text($v) { $v.map({ $_ ~~ List ?? "({ .map(*.raku).join(', ') })" !! .raku }).join('; ') }
law 'X takes every value on the left with every one on the right, Z the values at the same place', @two, -> @p, @q { my &pair = -> \a, \b { (a, b) }; my $x = every(@p, @q, &pair); my $z = each-place(@p, @q, &pair); my &is = -> $got, $want { $got ~~ Seq && same-str(text($got), text($want)) };
    ('X' => is((@p X @q), $x), 'X,' => is((@p X, @q), $x), 'cross' => same-str(text(cross(@p, @q)), text($x)), 'Z' => is((@p Z @q), $z), 'Z,' => is((@p Z, @q), $z), 'zip' => same-str(text(zip(@p, @q)), text($z)), 'X~' => is((@p X~ @q), every(@p, @q, -> \a, \b { tie(a, b) })), 'Z~' => is((@p Z~ @q), each-place(@p, @q, -> \a, \b { tie(a, b) })),
     'flat' => same-str((@p X @q).flat.join(' '), $x.map(*.Slip).join(' ')) && same-str((@p Z @q).flat.join(' '), $z.map(*.Slip).join(' ')), 'lists of lists' => so((@p X @q).map({ .WHAT === List }).all) && so((@p Z @q).map({ .WHAT === List }).all),
     'for' => do { my @l; for @p X @q -> ($a, $b) { @l.push: "$a|$b" }; my @m; for (@p X @q) -> $ab { @m.push: $ab.join('|') }; my @w = every(@p, @q, -> \a, \b { (a, b).join('|') }); same-str(~@l, ~@w) && same-str(~@m, ~@w) }) };
my @by = '+' => &plus, '-' => &less, '*' => &times, '**' => &power, 'cmp' => { $^a == $^b ?? Same !! $a < $b ?? Less !! More }, '<' => { ($^a cmp $^b) === Less }, 'max' => { $^a < $^b ?? $b !! $a }, '=>' => { Pair.new($^a, $^b) };
my %cross = @by.map({ .key => EVAL "-> \@a, \@b \{ \@a X{.key} \@b }" }); my %zip = @by.map({ .key => EVAL "-> \@a, \@b \{ \@a Z{.key} \@b }" });
law 'X and Z with an operator give what it makes of each pair', (@by X @two.grep({ so .[0].all ~~ Int && so .[1].all ~~ Int })).List, -> $op, ($p, $q) { my &f = $op.value; ('X' => same-str(text(%cross{$op.key}($p, $q)), text(every($p, $q, &f))), 'Z' => same-str(text(%zip{$op.key}($p, $q)), text(each-place($p, $q, &f))), 'the sum of X**' => $op.key ne '**' || same(([+] $p.list X** $q.list), do { my $s = 0; $s = plus($s, $_) for every($p, $q, &f); $s }), 'type' => %cross{$op.key}($p, $q) ~~ Seq && %zip{$op.key}($p, $q) ~~ Seq) };
law 'three lists and more', ((<a b>, <c d>, <e f>), ((1, 2), (20, 10), (100, 200)), ((1,), (1,), (1,)), ((1, 2, 3), (4, 5, 6), (7, 8, 9)), ((1, 2), (<a x>, <b x>), ('y',))).List, -> $p, $q, $r { my @w; for $p.list -> \a { for $q.list -> \b { for $r.list -> \c { @w.push: (a, b, c) } } }; my @z = (^3).map({ last if $_ >= any(+$p, +$q, +$r); ($p[$_], $q[$_], $r[$_]) });
    ('X' => alike(lists($p.list X $q.list X $r.list), @w.List), '[X]' => alike(lists([X] $p.list, $q.list, $r.list), @w.List), 'joined' => same-str(($p.list X $q.list X $r.list).flat.join(','), @w.map(*.flat.Slip).join(',')), 'Z' => alike(lists($p.list Z $q.list Z $r.list), @z.List), '[Z]' => alike(lists([Z] $p.list, $q.list, $r.list), @z.List),
     'four' => alike(lists($p[0] X $q[0] X $r[0] X 1), ($p[0] ~~ List || $q[0] ~~ List || $r[0] ~~ List) ?? lists($p[0] X $q[0] X $r[0] X 1) !! (($p[0], $q[0], $r[0], 1),)), '[Z+]' => $p[0] !~~ Int || $q[0] !~~ Int || $r[0] !~~ Int || alike(([Z+] $p.list, $q.list, $r.list).List, @z.map({ plus(plus(.[0], .[1]), .[2]) }).List)) };
law 'lists in lists keep their depth: [Z] turns rows into columns', (((1, 2, 3), (4, 5, 6), (7, 8, 9)), ((1, 2), (3, 4)), (<a b c>, <d e f>)).List, -> \rows { my @w = rows[0].keys.map(-> $i { rows.map(*[$i]).List }); my \endless = (1 .. *), (4 .. 6), (7 .. *); ('[Z]' => alike(lists([Z] |rows), @w.List) && alike(lists([Z](rows<>)), @w.List), 'with endless rows' => alike(lists([Z](endless)), ((1, 4, 7), (2, 5, 8), (3, 6, 9))) && alike(([Z<](endless)).List, (True, True, True))) };
law 'a value in an item is one value', (((1, 2), <a b c>), ((1, 2), <a b>), (('x',), ('y', 'z')), ((), (5,))).List, -> @i, @q { my $item = @i.List; my $t = ~$item; ('X~ left' => alike(($item X~ @q).List, @q.map({ tie($t, $_) }).List), 'X~ right' => alike((@q X~ $item).List, @q.map({ tie($_, $t) }).List), 'X left' => same-str(($item X @q).map({ "{.[0].elems} {.[1]}" }).join(','), @q.map({ "{+@i} $_" }).join(',')) && so(($item X @q).map(*[0] eqv $item).all),
    'X right' => so((@q X $item).map(*[1] eqv $item).all) && same((@q X $item).elems, +@q), 'Z' => same(($item Z @q).elems, @q ?? 1 !! 0)) };
law 'an endless side is read only as far as it is asked', ((1, 3), (2, 5), (4, 2)).List, -> $a, $n { my @up = (^$n).map({ $a + $_ }); my $b = $a + 1;
    ('X' => alike(($a X (1 .. *))[0], ($a, 1)) && alike(($a X* 1 .. *)[^$n].List, (^$n).map({ times($a, 1 + $_) }).List), 'lazy left' => alike(([lazy $a .. $a + 5] X $a .. $b)[^2].List, (($a, $a), ($a, $b))), 'Z**' => alike(($a .. * Z** 1 .. *).[^$n].List, (^$n).map({ my $x = @up[$_]; my $p = 1; $p = $p * $x for ^($_ + 1); $p }).List),
     'Z+ of one up and one down' => alike(($a .. * Z+ ($n, $n - 1 ... *)).[^$n].List, (($a + $n) xx $n).List), 'a * at the end repeats the last' => alike(($a, $b, * Z* 3, 4, 5, *).[^5].List, (times($a, 3), times($b, 4), times($b, 5), times($b, 5), times($b, 5)))) };
law 'X= and Z= change the array on the left', (((1, 2, 3), 10), ((0, 0, 0), 1), ((5,), 7)).List, -> @l, $n { my @a = @l; @a X*= $n; my @b = @l; @b X= $n; my @c = @l; @c X+= $n; ('X*=' => alike(@a, [@l.map({ times($_, $n) })]), 'X=' => alike(@b, [@l.map({ $n })]), 'X+=' => alike(@c, [@l.map({ plus($_, $n) })])) };

# R.
my @turn = (4, 5), (4.3, 5), (4.3, 5e0), (4.3i, 5e0), (1, 5), (3, 9), (3, 2), (7, 7), (2, 10);
my @turned = <cmp + - * / ** == != eq lt gt ~ x min max>; my %r = @turned.map({ $_ => EVAL "-> \\a, \\b \{ a R$_ b }" }); my %op = @turned.map({ $_ => EVAL "\&[$_]" }); %r<less> = -> \a, \b { a R< b }; %op<less> = &[<]; %r<more> = -> \a, \b { a R> b }; %op<more> = &[>]; %r<div> = -> \a, \b { a Rdiv b }; %op<div> = &[div]; %r<%> = -> \a, \b { a R% b }; %op<%> = &[%]; %op<+> = &plus; %op{'-'} = &less; %op<~> = &tie; %op<!=> = { !($^a == $^b) }; %op<max> = { ($^a cmp $^b) === Less ?? $b !! $a };
law 'a R op b is b op a, of the same type', ((|@turned, 'less', 'more', 'div', '%') X @turn).grep({ .[0] !~~ 'less' | 'more' | 'div' | '%' | 'x' | '/' || .[1].all ~~ Int }).List, -> $n, ($a, $b) { same-str(%r{$n}($a, $b).raku, %op{$n}($b, $a).raku) && %r{$n}($a, $b).WHAT === %op{$n}($b, $a).WHAT };
law 'R in an assignment, and in a row of commas', ((1, 5, 'foo', 'bar'), (3, 2, 'a', 'b'), (7, 8, '', 'x')).List, -> $a, $b, $s, $t { my $x; $a R= $x; my $y = $b; my $r = ($y [R/]= $a); my $z = $s; $z [R~]= $t; my $got; my sub with-named(:$value) { $got = $value }; with-named(:value($a R- $b));
    ('R=' => same($x, $a), '[R/]=' => same($r, Rat.new($a, $b)) && same($y, $r), '[R~]=' => same($z, tie($t, $s)), 'R,' => alike(($a R, $b R, $s R, $t).List, ($t, $s, $b, $a)), 'as a named value' => same($got, less($b, $a))) };

# Reductions, from the left one after the other, or from the right.
sub from-left(@l, &f) { my Mu @r; my Mu $v; for @l.kv -> $i, Mu $x { $v = $i ?? f($v, $x) !! $x; @r.push: $v }; @r }
my @sums = (13, 7, 4), <5 -3 7 0 1 -9>.map(*.Int).List, (1, 2, 3), (12, 4, 3), (1 .. 10).List, (1 .. 9).List, (1, 42), (41,), (42,), (9, 9, 4), (2, 3, 5, 7);
my %left = '+' => (&plus, -> **@l { [+] @l[0].list }, -> **@l { [\+] @l[0].list }), '-' => (&less, -> **@l { [-] @l[0].list }, -> **@l { [\-] @l[0].list }), '*' => (&times, -> **@l { [*] @l[0].list }, -> **@l { [\*] @l[0].list }), '/' => ({ $^a * Rat.new(1, $^b) }, -> **@l { [/] @l[0].list }, -> **@l { [\/] @l[0].list }), '~' => (&tie, -> **@l { [~] @l[0].list }, -> **@l { [\~] @l[0].list });
%left<div> = (-> $a, $b { ($a * Rat.new(1, $b)).floor }, -> **@l { [div] @l[0].list }, -> **@l { [\div] @l[0].list }); my &rest = -> $a, $b { less($a, times($b, ($a * Rat.new(1, $b)).floor)) };
%left<%> = (&rest, -> **@l { [%] @l[0].list }, -> **@l { [\%] @l[0].list }); %left<mod> = (&rest, -> **@l { [mod] @l[0].list }, -> **@l { [\mod] @l[0].list });
my sub total { [+] @_ }
law 'a reduction works through the list from the left, the triangle keeps every step', (%left.keys.sort X @sums).grep({ !(.[0] eq 'div' | '%' | 'mod' && +.[1] == 1) && (.[0] eq '+' | '-' | '*' | '~' || !.[1].skip.grep(0)) }).List, -> $op, $l { my (&f, &all, &steps) := %left{$op}.list; my @w = from-left($l.list, &f); ('all' => same-str(all($l).raku, (+$l == 1 && $op eq '~' ?? @w[0].Str !! @w.tail).raku), 'steps' => same-str(steps($l).map(*.raku).join(' '), @w.map(*.raku).join(' ')), 'the arguments of a sub' => $op ne '+' || same(total(|$l), @w.tail)) };
law 'of words, of a flat list and of a list in a list', (<a b c d>, ('towel',), ('washcloth',), (1, 2, 5), ('a', 'a', 'a'), <b b b b>).List, -> @l { my $w = ''; my @s; for @l -> $x { $w = tie($w, $x); @s.push: $w }; my class A { method m { return [~] gather for @l { take $_ } } }; my sub total { [~] @_ };
    ('[~]' => same-str(([~] @l), $w), '[\~]' => alike(([\~] @l).map(~*).List, @s.List), 'a gather, in a class' => same-str(A.new.m, $w), 'the arguments of a sub' => same-str(total(|@l), $w), 'an array counts as its number of elements' => same(([+] 0, [@l.list]), +@l), '[,]' => alike(([,] @l), @l.List)) };
law '[**] and [\**] work from the right', ((2, 2, 3), (1, 2, 3), (3, 2, 0), (2, 3), (5,), (2, 1, 4)).List, -> @l { my @w; my $v; for @l.reverse -> $x { $v = $v.defined ?? power($x, $v) !! $x; @w.push: $v }; ('[**]' => same(([**] @l), @w.tail), '[\**]' => alike(([\**] @l).List, @w.List)) };
law 'a reduced relation holds while every two neighbours keep it', (((1, 2, 3, 4), (1, 3, 2, 4), (4, 3, 2, 1), (4, 2, 3, 1), (4, 4, 4), (4, 5, 4), (4, 5, 6), (4, 5, 5), (42,), (1, 1, 2)), (<a a b a>, <a a a a>, <a b c a>, <a a b c>, <a b c e>, <a a c e>, ('z',))).map({ |.map({ $_ }) }).List, -> @l { my &links = -> &f { my @w = True; my $ok = True; my $last = @l[0]; for @l.skip -> $x { $ok = $ok && f($last, $x); @w.push: $ok; $last = $x }; @w.List };
    my &two = -> $got, $steps, &f { my $w = links(&f); same($got, $w.tail) && alike($steps.List, $w) };
    @l[0] ~~ Int ?? ('<' => two(([<] @l), ([\<] @l), { ($^a cmp $^b) === Less }), '>' => two(([>] @l), ([\>] @l), { ($^a cmp $^b) === More }), '==' => two(([==] @l), ([\==] @l), { $^a === $^b }), '!=' => two(([!=] @l), ([\!=] @l), { $^a !=== $^b }), '<=' => two(([<=] @l), ([\<=] @l), { ($^a cmp $^b) !=== More }))
                 !! ('eq' => two(([eq] @l), ([\eq] @l), { $^a === $^b }), 'ne' => two(([ne] @l), ([\ne] @l), { $^a !=== $^b }), 'lt' => two(([lt] @l), ([\lt] @l), { ($^a cmp $^b) === Less }), 'gt' => two(([gt] @l), ([\gt] @l), { ($^a cmp $^b) === More })) };
law '[//], [||] and [&&] give the first value that decides', ((Mu, Mu, 3, Mu, 5), (Mu, Mu, 0, 3, Mu, 5), (2, 3, 4), (0, 1), (Mu, 7), (5,)).List, -> \l { my Mu @a = l; my Mu ($d, $o, $n); $d := @a.first(*.defined) // @a[*-1]; my $i = @a.first({ so $_ }, :k); $o := @a[$i // *-1]; my $j = @a.first({ not $_ }, :k); $n := @a[$j // *-1]; my &the = -> Mu $g, Mu $w { $g.WHICH eq $w.WHICH };
    ('[//]' => the(([//] @a), $d), '[||]' => the(([||] @a), $o), '[&&]' => the(([&&] @a), $n)) };
law '[=>] ties from the right, and a reduction may be called with nothing or one', ((1, 2, 3), (5, 'a', 'b')).List, -> $a, $b, $c { my $p = [=>] $a, $b, $c; ('=>' => $p.key === $a && $p.value.key === $b && $p.value.value === $c, '[*]()' => same([*](), 1) && same([+](), 0), 'one' => same(([*] $a), $a) && alike(([\*] $a).List, ($a,)) && same(([<] $a), True) && alike(([\<] $a).List, (True,))) };
law 'the steps of an endless list come as they are asked for', (10, 5, 1, 12).List, -> $n { my @w; my $f = 1; my $k = 0; loop { last if $k >= $n; $k++; $f = times($f, $k); @w.push: $f }; alike(([\*] 1 .. *).[^$n].List, @w.List) };

done-laws;
