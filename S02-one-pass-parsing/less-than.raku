# Laws behind roast/S02-one-pass-parsing/less-than.t
# (misc.t is one error message of a program that does not compile: no law.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @words = lists-of(words-domain(:n(40)), :n(80), :max(5)).grep(*.elems >= 2).list;
my @pairs = pairs-of((0 .. 20).list, (0 .. 20).list, :n(200));
sub count(*@a) { +@a }
sub five() { 5 }

# Where a term is expected, < starts a list of words.
law 'a prefix operator before <...> applies to the word list', (['a', 'Q', 'ÉCOLE'], |@words).List, -> $w { my $t = $w.join(' ');
    ('~' => str-is(EVAL("~<$t>"), $t), '+' => equal(EVAL("+<$t>"), +$w), '?' => EVAL("?<$t>") === True, '~< >' => str-is(EVAL("~< $t >"), $t),
     '+< >' => equal(EVAL("+< $t >"), +$w), '?< >' => EVAL("?< $t >") === True, '!' => EVAL("!<$t>") === False,
     '~()' => str-is(EVAL("~(< $t >)"), $t), '+()' => equal(EVAL("+(< $t >)"), +$w), '?()' => EVAL("?(< $t >)") === True) };
law 'after a sub name and a space, <...> is its argument',     (['a', 'Q', 'ÉCOLE'], |@words).List, -> $w { equal(EVAL("count <$w.join(' ')>"), +$w) && equal(EVAL("count < $w.join(' ') >"), +$w) };
law 'after an infix operator, <...> is a term',                (['a', 'Q', 'ÉCOLE'], |@words).List, -> $w { my $t = $w.join(' ');
    str-is(EVAL("'x' ~ <$t>"), 'x' ~ $t) && equal(EVAL("1 + <$t>"), 1 + $w) && EVAL("<$t> eqv <$t>") === True };

# Where an operator is expected, < and > compare.
law 'between two numbers < and > compare; < needs a space before it', @pairs, -> $a, $b {
    ('a < b' => EVAL("$a < $b") === ($a < $b), 'a <b' => EVAL("$a <{$b}") === ($a < $b), 'a<b is an error' => !(try EVAL("{$a}<{$b}")).defined, 'a< b is an error' => !(try EVAL("{$a}< $b")).defined,
     'a > b' => EVAL("$a > $b") === ($a > $b), 'a>b' => EVAL("{$a}>{$b}") === ($a > $b), 'a <= b' => EVAL("$a <= $b") === ($a <= $b), 'a>=b' => EVAL("{$a}>={$b}") === ($a >= $b), 'a> b' => EVAL("{$a}> $b") === ($a > $b)) };
law 'between two variables too',                               @pairs, -> $a, $b {
    EVAL('$a < $b') === ($a < $b) && EVAL('$a >$b') === ($a > $b) && EVAL('$a> $b') === ($a > $b) && EVAL('$a>$b') === ($a > $b) && EVAL('$a <$b') === ($a < $b) };
law 'right after a variable, < opens a subscript: $a<$b is an error',  @pairs, -> $a, $b { !(try EVAL('$a<$b')).defined && !(try EVAL('$a< $b')).defined };
law 'after a term that takes no arguments < compares',         (1 .. 60).list, -> $n {
    ('rand' => EVAL("rand < $n") === True, 'rand >=' => EVAL('rand >= 0') === True, 'pi' => EVAL("pi < $n") === (pi < $n), 'e' => EVAL("e < $n") === (e < $n),
     'tau' => EVAL("tau > $n") === (tau > $n), 'time' => EVAL("time > $n") === True, 'now' => EVAL("now > $n") === True, 'Inf' => EVAL("Inf > $n") === True) };
law 'after a call with parentheses < compares',                (0 .. 10).list, -> $n {
    EVAL("five() < $n") === (5 < $n) && EVAL("five() > $n") === (5 > $n) && EVAL("count(1, 2) < $n") === (2 < $n) && EVAL("$n.abs < 5") === ($n < 5) };
law 'after a closing bracket < compares',                      @pairs, -> $a, $b { my @l = $a, $b; my %h = a => $a, b => $b;
    ('()' => EVAL("($a) < ($b)") === ($a < $b), '[]' => EVAL('@l[0] < @l[1]') === ($a < $b), '<>' => EVAL('%h<a> < %h<b>') === ($a < $b),
     '<>>' => EVAL('%h<a> > %h<b>') === ($a > $b), '{}' => EVAL('%h{"a"} < %h{"b"}') === ($a < $b)) };
law 'comparisons chain',                                       triples-of((0 .. 9).list, (0 .. 9).list, (0 .. 9).list, :n(200)), -> $a, $b, $c {
    EVAL("$a < $b < $c") === ($a < $b && $b < $c) && EVAL("$a <= $b > $c") === ($a <= $b && $b > $c) };
law 'a subscript <...> binds to what is before it, a spaced < does not', @words, -> $w { my %h = $w.map({ $_ => .chars });
    equal(EVAL("\%h<$w[0]>"), $w[0].chars) && alike(EVAL("\%h<$w.join(' ')>").List, $w.map(*.chars).List) };

law 'in parentheses too, <...> is a word list, and the prefix before them applies to it', (['a', 'qx'], |@words).List, -> $w { my $t = $w.join(' ');
    same-str(EVAL("~(< $t >)"), $t) && equal(EVAL("+(< $t >)"), +$w) && equal(EVAL("-(<$t>)"), -$w) && EVAL("?(< $t >)") === ?$w.elems && EVAL("!(<$t>)") === !$w.elems && same-str(EVAL("~( «$t» )"), $t) };

table 'angle-after-term', ('3<2', '3<=2', '3< 2', '3 <2', '3 <=2', '3<4>', '3 <4>', '3<=>2', '3 <=>2', 'rand<1', 'pi<4', '(3)<4', '[3]<4', '[3]<4>', 'my $a = 3; $a<4', 'my $a = 3; $a <4',
    'my $a = 3; $a<=4', 'my %h = a => 1; %h<a><2', 'my %h = a => 1; %h<a> <2', '1 <2> 3', '~<a b>', '~ <a b>', 'abs <5>', 'abs<5>', 'say<5>.WHAT'),
    -> $s { EVAL $s };
done-laws;
