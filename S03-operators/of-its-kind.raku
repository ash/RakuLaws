# Laws behind roast/S03-operators/context-forcers.t, context.t, adverbial-modifiers.t and misc.t: the signs that ask for a number, a string or a Bool, on values with all three
# written beside them, and those that ask for one item, for a list or for a hash.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The value, its number, the opposite of that number, its text, its truth.
my @things = (1, 1, -1, '1', True), (0, 0, 0, '0', False), (-1, -1, 1, '-1', True), (3, 3, -3, '3', True), (4, 4, -4, '4', True), (-100, -100, 100, '-100', True), (0.75, 0.75, -0.75, '0.75', True), (3/4, 0.75, -0.75, '0.75', True), (10.500000, 10.5, -10.5, '10.5', True), (-100.1010, -100.101, 100.101, '-100.101', True),
    (1e0, 1e0, -1e0, '1', True), (3i, 3i, Complex.new(-0e0, -3e0), '0+3i', True), (?0, 0, 0, 'False', False), (?3, 1, -1, 'True', True), ('42', 42, -42, '42', True), ('0', 0, 0, '0', True), ('1', 1, -1, '1', True), (' 7 ', 7, -7, ' 7 ', True), ('2.5', 2.5, -2.5, '2.5', True);
law '+, -, ~, ? and ! make a number, its opposite, a string and a Bool of a value', @things, -> $x, $number, $opposite, $text, $truth { my $v = $x;
    ('+' => +$x == $number && (+$x).WHAT === $number.WHAT && +$v == $number, '-' => -$x == $opposite && (-$x).WHAT === $opposite.WHAT && -$v == $opposite, '~' => same(~$x, $text) && same(~$v, $text) && ~$x ~~ Stringy && same($v.Str, $text) && same(4.Str.WHAT === Str, True),
     '?' => same(?$x, $truth) && same(?$v, $truth), '!' => same(!$x, !$truth) && same(!$v, !$truth), 'twice' => same(?(?$x), $truth) && same(!(!$x), $truth)) };

# One item, or its elements.
my @lists = (1, 2, 3), (0, 100, 280, 33, 400, 5665), (601, 700, 888), <a b c d>, (42,), (7, 7);
law '@$x and @($x) are the elements of what $x holds', pairs-of(@lists, @lists), -> @l, @m { my $x = [|@l]; my $y = [|@m]; my @total = (flat @$x, @$y); my @want = |@l, |@m; my $n = 0; my $h = @l.List; $n++ for @$h; my $one = 0; $one++ for $h; my $*item = list(|@l);
    ('element' => @($x)[0] === @l[0] && (@$x)[*-1] === @l[*-1], 'in a sum' => @l[0] !~~ Int || same(@($x)[0] + 50, @l[0] + 50), 'joined' => alike(@total, @want), 'in a loop' => same($n, +@l) && same($one, 1), 'true' => same(?(@$*item), True) && same(?(@($*item)), True) && same(!(!(@$*item)), True) && same(!(!(@($*item))), True)) };
law 'in brackets an array gives its elements and a hash its pairs; as an item each is one thing', @lists, -> @l { my @a = @l; my %b = x => @l[0]; my $item = [item @a]; my $pair = [item %b];
    ('array' => alike([@a], [|@l]), 'item' => same(+$item, 1) && $item[0] ~~ Array && same(+$item[0], +@l) && alike($item[0].List, @l.List), 'hash' => alike([%b], [x => @l[0]]), 'hash as an item' => same(+$pair, 1) && $pair[0] ~~ Hash && $pair[0]<x> === @l[0]) };
law '%( ) makes a hash of pairs', ((a => 3, b => 5), (x => 1,), (), (k => 'v', l => 'w', m => Any)).List, -> @p { my $x = %(|@p); ('type' => $x ~~ Hash && %() ~~ Hash && +%() == 0, 'count' => same(+$x, +@p), 'values' => so(@p.map({ $x{.key} === .value }).all), 'keys' => same-str($x.keys.sort.join(', '), @p.map(*.key).join(', '))) };
law 'a pair written with a colon is the one made with an arrow', (123, 0, 'a', 2.5, True).List, -> $v { my $bar = $v; my @many = 4, 5; my $l = (:foo[1, 2, 3, @many]);
    ('( )' => alike((:foo($bar)), (foo => $v)) && alike((:foo(0)), (foo => 0)), '[ ]' => alike((:foo[1, $v]), (foo => [1, $v])) && same-str($l.key, 'foo') && alike($l.value, [1, 2, 3, [4, 5]]), '{ }' => do { my $h = (:foo{ a => 1, b => $v }); same-str($h.key, 'foo') && same($h.value.elems, 2) && $h.value<a> === 1 && $h.value<b> === $v }, 'alone' => alike((:foo), (foo => True)) && alike((:!foo), (foo => False))) };

done-laws;
