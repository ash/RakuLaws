# Laws behind roast/S03-metaops/hyper.t, eager-hyper.t and infix.t: a hyper operator against a walk along the two sides, where a side that may fit itself starts again when it is at its end.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The plain operators by other means, so that a wrong operator is not its own witness: strings are joined, one is taken away by adding the opposite, times is adding again and again, a power is times again and again.
sub tie($a, $b) { ($a, $b).join }
sub plus($a, $b) { $a - -$b }
sub less($a, $b) { $a + -$b }
sub times($a, $b) { my $s = 0; $s = $s + $a for ^$b.abs; $b < 0 ?? -$s !! $s }
sub power($a, $n) { my $p = 1; $p = times($p, $a) for ^$n.abs; $n < 0 ?? Rat.new(1, $p) !! $p }

# The pairs of values that meet: as many as the left side has, the right one, or the longer of the two. Nothing for a side that would have to be fitted and may not.
sub meet(@p, @q, $way) { my @a = @p; my @b = @q; my @r; my $k = 0;
    loop { last if $way eq '>>' && $k == +@p || $way eq '<<' && $k == +@q || $way eq '<>' && $k >= +@p && $k >= +@q || $way eq '><' && $k == +@p; @a = @p if !@a; @b = @q if !@b; @r.push: (@a.shift, @b.shift); $k++ }; @r }
sub is-list($got, @want) { same-str($got.map(*.raku).join(' '), @want.map(*.raku).join(' ')) }
my @sides = ((1, 2, 3), (2, 4, 6)), ((1, 2, 3), <A B C D E>), ((1, 2, 3, 4), <A B C D E>), ((1, 2, 3, 4, 5), <A B C D>), ((1, 2, 3, 4), <A B C>), ((1, 2, 3), <A B C D>), ((1, 2, 3, 4), <A B>), ((1, 2), <A B C D>), ((1, 2, 3, 4), ('A',)), ((1,), <A B C D>), (<a b c>, ('z',)), ((1, 2), (100, 200)), ((9, 8), (1, 2, 3, 4)), ((9, 8, 10, 12), (1, 2)), ((9, 8), (1, 2)), ((9, 8), (1, 2, 5)), ((1, 2, 3), (1, 2, 3)), ((1, 2, 3, 4), (1, 2, 3, 4)), ((1, 2, 3), (1,)), ((2,), (10, 20, 30)), ((10,), (1, 2, 3, 4));
law 'a hyper operator joins the values that meet, in its ASCII and its Unicode form', @sides, -> @p, @q { my &f = { tie(.[0], .[1]) }; my &g = { less(.[0], .[1]) }; my $numbers = so @q.all ~~ Int; my $one = +@p == +@q;
    my @l = meet(@p, @q, '>>'); my @r = meet(@p, @q, '<<'); my @b = meet(@p, @q, '<>');
    ('>>op>>' => is-list((@p >>~>> @q), @l.map(&f)) && is-list((@p »~» @q), @l.map(&f)), '<<op<<' => is-list((@p <<~<< @q), @r.map(&f)) && is-list((@p «~« @q), @r.map(&f)), '<<op>>' => is-list((@p <<~>> @q), @b.map(&f)) && is-list((@p «~» @q), @b.map(&f)),
     '>>op<<' => $one ?? is-list((@p >>~<< @q), @l.map(&f)) && is-list((@p »~« @q), @l.map(&f)) !! throws-a({ @p >>~<< @q }, X::HyperOp::NonDWIM) && throws-a({ @p »~« @q }, X::HyperOp::NonDWIM),
     'numbers' => !$numbers || is-list((@p >>->> @q), @l.map(&g)) && is-list((@p <<-<< @q), @r.map(&g)) && is-list((@p <<->> @q), @b.map(&g)) && (!$one || is-list((@p >>-<< @q), @l.map(&g))), 'numbers, times' => !$numbers || is-list((@p <<*<< @q), @r.map({ times(.[0], .[1]) })) && is-list((@p <<**<< @q), @r.map({ power(.[0], .[1]) })),
     'a single value' => (+@q > 1 || is-list((@p >>~>> @q[0]), @l.map(&f)) && is-list((@p »~» @q[0]), @l.map(&f))) && (+@p > 1 || is-list((@p[0] <<~<< @q), @r.map(&f)) && is-list((@p[0] «~« @q), @r.map(&f))), 'array' => (my @a = @p) && do { my @s = @a »~» @q; is-list(@s, @l.map(&f)) && same(+@s, +@l) && is-list(@a, @p) && (+@q > 1 || do { my @t = @a »~» @q[0]; is-list(@t, @l.map(&f)) && same(+@t, +@p) }) }) };
law 'a function in brackets may be the operator, in all eight forms', @sides.grep({ +.[0] == +.[1] && so .[1].all ~~ Int }).List, -> @p, @q { my @w = meet(@p, @q, '>>').map({ plus(.[0], .[1]) }); my @got = (@p >>+<< @q), (@p »+« @q), (@p >>+>> @q), (@p »+» @q), (@p <<+>> @q), (@p «+» @q), (@p <<+<< @q), (@p «+« @q);
    my @fun = (@p >>[&infix:<+>]<< @q), (@p »[&infix:<+>]« @q), (@p >>[&infix:<+>]>> @q), (@p »[&infix:<+>]» @q), (@p <<[&infix:<+>]>> @q), (@p «[&infix:<+>]» @q), (@p <<[&infix:<+>]<< @q), (@p «[&infix:<+>]« @q), (@p >>[+]<< @q); my &ok = { is-list($_, @w) && alike($_.List, @w.List) };
    ('eight' => so(@got.map(&ok).all), 'in brackets' => so(@fun.map(&ok).all), 'three lists' => is-list((@p >>+<< @q >>+<< @p), (^@p).map({ plus(plus(@p[$_], @q[$_]), @p[$_]) })) && is-list(([>>+<<] (@p, @q, @p)), (^@p).map({ plus(plus(@p[$_], @q[$_]), @p[$_]) })), 'as text' => same-str(~@got[0], @w.join(' '))) };
law 'a relation between two arrays, or of one value and several, gives a Bool for each', (((0, 0, 0), (0, 0, 0)), ((1, 2, 3), (1, 5, 3)), ((42,), (41,))).List, -> @p, @q { my @a = @p; my @b = @q; my @types = (Array, List, Seq, Hash, Bag, Pair, Int);
    ('!=' => alike(@a >>!=<< @b, [meet(@p, @q, '>>').map({ .[0] !=== .[1] })]) && alike(@a, [@p]), '==' => alike(@a >>==<< @b, [meet(@p, @q, '>>').map({ .[0] === .[1] })]), '~~' => alike((@p[0] «~~« @types).List, @types.map(-> Mu $t { @p[0] ~~ $t }).List)) };
law 'a hyper operator goes down into lists, and its result is new', (([1], [2, 3]), ([5, 6], [7]), ([1], [2])).List, -> @l, @m { my @n = [@l.list], [@m.list]; my @r = @n »*» 0; @r[0][0] = 42; ('shape' => alike(@r[1], [0 xx @m]), 'alone' => alike(@r[0], [42, |(0 xx (@l - 1))]) && alike(@n, [[@l.list], [@m.list]])) };
law '»xx» repeats each, and <<=>>> ties a key to each', ((<1 2>, 2), (<a b c>, 3), ((5,), 1)).List, -> @l, $n { my @t = |@l >>xx>> $n; my $p = (@l[0] => @l.List); ('xx' => same-str(@t.map(*.join('|')).join(' '), @l.map(-> $v { my $s = ''; for ^$n { $s ~= $_ ?? "|$v" !! "$v" }; $s }).join(' ')), '=>' => alike(({ $p }.().map({ .key <<=>>> .value }))[0].List, @l.map(-> $v { @l[0] => $v }).List)) };
law 'powers of a number, tied to names', ((10, <K M G T>), (2, <a b c>), (7, ('x',))).List, -> $base, @k { my %b = @k Z=> ($base <<**<< (1 .. +@k)); my $p = 1; my $ok = True; for @k -> $k { $p = $p * $base; $ok = $ok && same(%b{$k}, $p) }; $ok && same(%b.elems, +@k) };

# Prefixes, postfixes, methods and assignment.
sub deep(Mu $t, &f) { $t ~~ Positional ?? $t.map({ deep($_, &f) }).Array.item !! f($t) }
law 'a hyper prefix, postfix or method does the same to every value', ((1, 2, 3), (3, 2, 1), (1, 4, 9), (0,), (16, 25)).List, -> @l { my @up = @l; @up»++; my @up2 = @l; @up2>>++; my @r; (@r = @l.List)»++; my @d; (@d = @l.List).»++; my @down = @l; @down»--; my @plus = @l.map({ plus($_, 1) }); my &root = -> $r { same($r.elems, +@l) && so (^@l).map({ $r[$_] ~~ Num && near($r[$_] * $r[$_], @l[$_]) }).all };
    ('++' => alike(@up, @plus) && alike(@up2, @plus) && alike(@r, @plus) && alike(@d, @plus), '--' => alike(@down, [@l.map({ less($_, 1) })]), '-' => alike((-« @l).List, @l.map({ 0 - $_ }).List) && alike((-<< @l).List, @l.map({ 0 - $_ }).List) && same-str((-<<(1..3)).join(' '), '-1 -2 -3'),
     'method' => root(@l».sqrt.List) && root(@l>>.sqrt.List), 'chars' => alike(@l.map({ 'x' x $_ })».chars.List, @l.List)) };
law 'a method on strings', (("f", "oo", "bar"), ('', 'abcd'), ('é',)).List, -> @l { alike(@l».chars.List, @l.map({ .comb.elems }).List) && alike(@l>>.uc.List, @l.map({ .uc }).List) };
law 'a hyper prefix goes down to the values in the lists', ([[1, 2], [3, [4, 5]]], [1, [2]], [[[7]]], [3, 4]).List, -> $t { my @r = -« $t.list; alike(@r, deep($t, { 0 - $_ })<>) };
law 'a hyper assignment changes the array and gives it', (((3, 8, 2, 9, 3, 8), (1, 2, 3, 4, 5, 6)), ((3, 8, 2, 9, 3, 8), (1, 2, 3)), ((1, 2), (5, 5)), ((7,), (2,))).List, -> @p, @q { my @a = @p; my @r = @a »*=» @q; my @w = meet(@p, @q, '>>').map({ times(.[0], .[1]) }); my @b = @p; my @s; my $same = +@p == +@q; @s = @b »+=« @q if $same; ('*=' => alike(@r, @w) && alike(@a, @w), '+=' => !$same || alike(@s, [(^@p).map({ plus(@p[$_], @q[$_]) })]) && alike(@b, @s)) };

# Hashes: key by key, over the keys that the operator looks at.
my %a = a => 1, b => 2, c => 3; my %b = a => 5, b => 6, c => 7; my %c = a => 1, b => 2; my %d = a => 5, b => 6; my %e = b => -2, z => 9; my @hashes = %a, %b, %c, %d, %e;
sub kept(%p, %q, $way) { my @k = (|%p.keys, |%q.keys).sort.squish; $way eq '><' ?? @k !! $way eq '<>' ?? @k.grep({ (%p{$_}:exists) && (%q{$_}:exists) }) !! $way eq '>>' ?? @k.grep({ %p{$_}:exists }) !! @k.grep({ %q{$_}:exists }) }
law 'on two hashes: all the keys, those of both, those of the left or those of the right; a value without a partner stays as it is', (@hashes X @hashes).List, -> %p, %q { my &w = -> $way { kept(%p, %q, $way).map(-> $k { $k => (%p{$k}:exists) && (%q{$k}:exists) ?? plus(%p{$k}, %q{$k}) !! (%p{$k} // %q{$k}) }).Hash };
    ('>>+<<' => alike(%p >>+<< %q, w('><')) && alike(%p »+« %q, w('><')), '<<+>>' => alike(%p <<+>> %q, w('<>')) && alike(%p «+» %q, w('<>')), '>>+>>' => alike(%p >>+>> %q, w('>>')) && alike(%p »+» %q, w('>>')), '<<+<<' => alike(%p <<+<< %q, w('<<')) && alike(%p «+« %q, w('<<')), 'how many' => same((%p >>+<< %q).elems, +w('><'))) };
law 'on one hash: every value, the keys stay', @hashes, -> %h { my &w = -> &f { my %r; for %h.kv -> $k, $v { %r{$k} = f($v) }; %r }; my %down = %h; my %got = --<<%down; my %up = %h; my %old = %up>>++; my $two = { power(2, $_) };
    ('-<<' => alike((-<<%h), w({ 0 - $_ })), '--<<' => alike(%got, w({ less($_, 1) })) && alike(%down, w({ less($_, 1) })), '>>++' => alike(%old, %h) && alike(%up, w({ plus($_, 1) })), '>>*>> 4' => alike((%h >>*>> 4), w({ times($_, 4) })), '<<*>> 4' => alike((%h <<*>> 4), w({ times($_, 4) })),
     '2 <<**' => alike((2 <<**<< %h), w($two)) && alike((2 <<**>> %h), w($two)), '>>.abs' => alike((%h>>.abs), w({ $_ < 0 ?? 0 - $_ !! $_ }))) };
law 'a hyper operator binds as the operator in it does', (((1, 2, 3), (10, 20, 30), (2, 3, 4)), ((5, 0), (1, 7), (3, 2))).List, -> @p, @q, @r { my @w = (^@p).map({ plus(@p[$_], times(@q[$_], @r[$_])) }); is-list((@p »+« @q »*« @r), @w) && is-list((@q »*« @r »+« @p), @w) };

done-laws;
