# Laws behind roast/S02-types/whatever.t and hyperwhatever.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x   = (flat small-ints(:max(20)), small-rats(:n(40)));
my @nz  = @x.grep(* != 0).list;
my @two = pairs-of(@x, @nz, :n(300));
my @three = triples-of(@x, @nz, @nz, :n(300));
my @words = words-domain(:n(60));
my @lists = int-lists(:n(80));

# A star in an expression makes the block that has a parameter in its place.
law 'one star, one operator: the same as the block', @two, -> $a, $b {
    ('+' => same((* + $b)($a), { $_ + $b }($a)), '-' => same((* - $b)($a), $a - $b), '*' => same((* * $b)($a), $a * $b), '/' => same((* / $b)($a), $a / $b),
     '**' => same((* ** 2)($a), $a ** 2), '%' => same((* % $b)($a), $a % $b), 'left' => same(($b - *)($a), $b - $a), 'left /' => same(($a / *)($b), $a / $b),
     'prefix' => same((-*)($a), -$a), 'chain' => same((* + $b - 1)($a), $a + $b - 1), 'paren' => same((($b + 1) * *)($a), ($b + 1) * $a)) };
law 'comparisons and string operators curry too',   @two, -> $a, $b {
    ('<' => (* < $b)($a) === ($a < $b), '==' => (* == $b)($a) === ($a == $b), '>=' => (* >= $b)($a) === ($a >= $b), '!=' => (* != $b)($a) === ($a != $b),
     '~' => same-str((* ~ 'x')($a), $a ~ 'x'), 'x' => same-str(('ab' x *)(3), 'ababab'), 'eq' => (* eq ~$b)($b) === True, '<=>' => (* <=> $b)($a) === ($a <=> $b),
     '!' => (!*)($a) === !$a, '?' => (?*)($a) === ?$a, '+' => same((+*)(~$a), +~$a), '~*' => same-str((~*)($a), ~$a), '%%' => (* %% 2)(4) && !(* %% 2)(3)) };
law 'two stars take two arguments, three take three, in order', @three, -> $a, $b, $c { my $two = * + *; my $three = * + * + *; my $one = * + 1;
    ('2' => same((* - *)($a, $b), $a - $b), '2 /' => same((* / *)($a, $b), $a / $b), '3' => same((* - * / *)($a, $b, $c), $a - $b / $c), '3 *' => same((* * * + *)($a, $b, $c), $a * $b + $c),
     'arity' => ($two.arity == 2 && $three.arity == 3 && $one.arity == 1 && $two.count == 2), 'nested' => same(((* - *) - *)($a, $b, $c), $a - $b - $c)) };
law 'the result is a WhateverCode, a bare star is a Whatever', [1], -> $ { (* + 1) ~~ WhateverCode && (* + 1) ~~ Code && * ~~ Whatever && (*) ~~ Whatever:D && Whatever ~~ Whatever:U
    && (*.abs) ~~ WhateverCode && (* + *) ~~ Callable && (my $w = *) ~~ Whatever && !($w ~~ Code) };
law 'a star with a method call is the block that calls it', @words, -> $w {
    ('uc' => same-str(*.uc()($w), $w.uc), 'chain' => same-str((*.uc.flip)($w), $w.uc.flip), 'args' => same-str((*.substr(0, 1))($w), $w.substr(0, 1)),
     'op after' => equal((*.chars + 1)($w), $w.chars + 1), 'both' => same-str((*.uc ~ *.lc)($w, $w), $w.uc ~ $w.lc), 'map' => alike(($w, $w).map(*.chars).List, ($w.chars, $w.chars)),
     'postfix' => equal((*.chars)($w), $w.chars), '.&' => same-str((*.&uc)($w), $w.uc)) };
law 'map, grep, first and sort take a starred expression as they take a block', @lists, -> $l {
    ('map' => alike($l.map(* * 2).List, $l.map({ $_ * 2 }).List), 'grep' => alike($l.grep(* > 0).List, $l.grep({ $_ > 0 }).List), 'first' => same($l.first(* < 0), $l.first({ $_ < 0 })),
     'sort' => alike($l.sort(-*).List, $l.sort({ -$_ }).List), 'sort 2' => alike($l.sort(* <=> *).List, $l.sort.List), 'grep not' => alike($l.grep(!(* % 2)).List, $l.grep({ !($_ % 2) }).List),
     'reduce' => ($l.elems < 2 || same($l.reduce(* + *), $l.sum)), 'classify' => equal($l.classify(* %% 2).values.map(*.elems).sum, $l.elems)) };
law 'a star in a subscript is the number of elements', @lists.grep(*.elems).list, -> $l {
    ('*-1' => same($l[*-1], $l[$l.elems - 1]), '* div 2' => same($l[* div 2], $l[$l.elems div 2]), '0..*-1' => alike($l[0 .. *-1].List, $l.List), '*-1..*' => alike($l[*-1 .. *].List, ($l[*-1],)),
     '0..*' => alike($l[0 .. *].List, $l.List), '^*' => alike($l[^*].List, $l.List), '* - *' => same($l[*-1 - 0], $l[*-1])) };
law 'a range to a bare star is an infinite range, not a block', (-10 .. 10).list, -> $a { ($a .. *) ~~ Range && ($a .. *).max == Inf && (* .. $a).min == -Inf && ($a .. *)[3] == $a + 3 && ($a, $a + 2 ... *)[4] == $a + 8 };
law 'a range with a starred expression at its end is a block that makes a range', pairs-of((0 .. 9).list, (10 .. 20).list), -> $a, $b { my $r = $a .. * - 1; my $x = 0 ..^ * + 1;
    $r ~~ WhateverCode && alike($r($b), $a .. $b - 1) && alike($x($b), 0 ..^ $b + 1) && (* .. $b) ~~ Range };
law 'operators that do not curry: assignment, smartmatch against a star, and the comma', @x, -> $a { my $v = *; my @l = (*, $a);
    $v ~~ Whatever && @l[0] ~~ Whatever && ($a ~~ *) === True && (1, *).elems == 2 && True };
law 'a star smart-matched: * ~~ Type is a block, and so is x ~~ *', @x, -> $a { (* ~~ Int)($a) === ($a ~~ Int) && (* !~~ Int)($a) === ($a !~~ Int) && ($a ~~ *) ~~ WhateverCode };
law 'a starred expression closes over variables and sees their later values', @two, -> $a, $b { my $n = $b; my &f = * + $n; my $first = f($a); $n = $b + 1; my $second = f($a);
    same($first, $a + $b) && same($second, $a + $b + 1) };
law 'assuming fixes the first star',                @two, -> $a, $b { my $minus = * - *; my $plus = * + *; same($minus.assuming($a)($b), $a - $b) && same($plus.assuming($a).assuming($b)(), $a + $b) };
law 'chained comparisons curry as a whole',         @x, -> $a { ((-3 < * < 5)($a)) === (-3 < $a < 5) && ((1 < * + 1 < 5)($a)) === (1 < $a + 1 < 5) && ((* < * < *)($a, $a + 1, $a + 2)) === True };
law 'user-defined operators curry',                 @two, -> $a, $b { my sub infix:<plus>($x, $y) { $x + $y }; my sub postfix:<!!>($x) { $x * 2 }; my sub prefix:<neg>($x) { -$x };
    same((* plus $b)($a), $a + $b) && same((* plus *)($a, $b), $a + $b) && same((*!!)($a), $a * 2) };
law 'metaoperators curry: R, X, Z and hyper',       pairs-of(@lists, (-5 .. 5).list), -> $l, $k {
    same((* R- $k)(1), $k - 1) && alike((* X+ (1, 2))($l.list).List, ($l.list X+ (1, 2)).List) && alike((* Z* $l.list)($l.list).List, $l.map(* ** 2).List) && alike((* »+» $k)($l.list).List, $l.map(* + $k).List) };
law 'xx with a star repeats for ever, lazily; a star as a count or a bound means no limit', pairs-of(@x, (0 .. 9).list), -> $a, $n {
    alike(($a xx *)[^$n].List, ($a xx $n).List) && ($a xx *).is-lazy && equal(('ab' x 2).chars, 4) && alike((1 .. 20).pick(*).sort.List, (1 .. 20).List) && alike(($a xx 5).head(*).List, ($a xx 5).List)
    && alike('a,b,c'.split(',', *).List, <a b c>) };

# HyperWhatever.
law 'a starred expression before a method call curries the call too', @x, -> $a { my $v = (* + 1).abs; $v ~~ WhateverCode && same($v($a), ($a + 1).abs) };
law '** with an operator maps over every argument', @lists, -> $l { my $h = ** + 1; alike($h(|$l).List, $l.map(* + 1).List) };
law '** is a HyperWhatever, * is not',              @lists, -> $l {
    (**) ~~ HyperWhatever:D && !((*) ~~ HyperWhatever) && HyperWhatever ~~ HyperWhatever:U && !(42 ~~ HyperWhatever) && !(try { HyperWhatever.new; 1 }) && !(try { Whatever.new.sink; 0 }) };

table 'whatever-arity', ('* + 1', '* + *', '* * * - *', '*.abs', '*.abs + *', '-*', '* < 5', '1 < * < 5', '* ~~ Int', '*[0]', '*.[0]', '*<a>', '* .. 5', '* xx 3', '* => 1', '*, 1', '(*)', '* // 1', '* && 1', '* max 2', '* ?? 1 !! 2', '*.&abs', '* (elem) (1, 2)', '* x 2', '!*', '* andthen 1', '* = 1', '[+] *, 1'),
    -> $src { use MONKEY-SEE-NO-EVAL; my $v = EVAL($src); $v.^name ~ ($v ~~ Code ?? ' ' ~ $v.arity !! '') };

law 'a call in a starred expression is made each time the expression is called, and not before', (^12).list, -> $n { my $calls = 0; my sub another { ++$calls }; my &f = * + another(); my $before = $calls; my @got = (^$n).map(&f).eager;
    my $k = 0; my sub step { ++$k }; ('not before' => $before == 0, 'each time' => alike(@got.List, (^$n).map({ 2 * $_ + 1 }).List), 'the call first' => alike((^$n).map(step() + *).eager.List, (^$n).map({ 2 * $_ + 1 }).List), 'as many calls' => $calls == $n && $k == $n) };
done-laws;
