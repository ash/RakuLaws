# Laws behind roast/S05-mass/rx.t: the double colon, a promise not to go back over it into the alternatives before it.
# Where nothing goes back over it, it is nothing; where a match has to go back, the group has failed. The triple colon gives
# up the whole rule, <commit> the whole match. Also behind S05-metasyntax/longest-alternative.t, and :s() and <name> of rx.t.
# In the laws the alternative with the cut is the longest, so it is tried first whichever way | chooses; rx.t has a shorter
# one first in two of its tests, as the language did before the longest one won.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub found($rx, $s) { $s ~~ $rx ?? ($/.from, $/.to, $/.list.map({ (.from, .to) }).List) !! Nil }
my @texts = flat 'xyabghij', 'verify', 'abcd', 'ghij', '', (^40).map({ (^rnd(9)).map({ <a b c d g h>[rnd(6)] }).join }).eager;
law ':: between two pieces that can match in one way only is nothing', (('ab::cd | gh::ij', 'abcd | ghij'), ('[ab::cd | gh::ij]', '[abcd | ghij]'), ('[ if :: not | ify ] | verify', '[ if not | ify ] | verify'), ('a::b', 'ab'), ('(a)::(<[bc]>)', '(a)(<[bc]>)'), ('[a::b]+', '[ab]+')), -> $with, $without {
    my ($r, $q) = EVAL("rx/$with/"), EVAL("rx/$without/"); so @texts.map({ found($r, $_) eqv found($q, $_) }).all };
law ':: after an adverb at the start only ends the adverb', ((":s::foo '-'? bar", ":s foo '-'? bar"), (":s::(\\w+) ':=' (\\S+)", ":s (\\w+) ':=' (\\S+)"), (':i::foo', ':i foo'), (':i::(b)ar', ':i (b)ar')), -> $with, $without {
    my ($r, $q) = EVAL("rx/$with/"), EVAL("rx/$without/"); so ('foo - bar', 'dog := spot', 'foo bar', 'foobar', 'FOO', 'a  :=  b', 'x').map({ found($r, $_) eqv found($q, $_) }).all };
my @cuts = (('if', 'not', 'i'), ('when', 'ever', 'wh'), ('ab', 'cd', 'a'), ('gh', 'ij', 'g'), ('foo', 'bar', 'fo')).List;
law 'when the piece behind :: does not match, the alternatives of the group are gone', @cuts, -> $a, $b, $c { my $text = $a ~ 'zz'; ('without' => ?($text ~~ EVAL "rx/[ $a$b | $c ]/"), 'with' => !($text ~~ EVAL "rx/[ $a :: $b | $c ]/"), 'alone' => !($text ~~ EVAL "rx/$a :: $b | $c/")) };
law 'but not those of the group around it, nor the next place in the text', @cuts, -> $a, $b, $c { ('around' => ?("{$a}zz" ~~ EVAL "rx/[ $a :: $b | $c ] | {$a}z/"), 'next place' => ?("$a$a$b" ~~ EVAL "rx/[ $a :: $b | $c ]/")) };
law '::: gives up the rule, and with it the match, wherever it could go on', @cuts, -> $a, $b, $c { ('group' => !("{$a}zz" ~~ EVAL "rx/[ $a ::: $b ] | {$a}z/"), 'top' => !("{$a}zz" ~~ EVAL "rx/$a ::: $b | $c/"), 'further on' => !("{$a}zz$a$b" ~~ EVAL "rx/$a ::: $b/"), 'matches' => ?("xx$a$b" ~~ EVAL "rx/$a ::: $b/")) };
law 'so it does where the other alternative matches later in the text, and :: does not', (('ab', 'cd', 'gh', 'ij'), ('foo', 'bar', 'when', 'ever')), -> $a, $b, $c, $d { my $text = "xy$a$c$d"; my sub found-by($cut, $form) { my $rx = EVAL "rx/{ $form.subst('CUT', $cut, :g).subst('A', $a).subst('B', $b).subst('C', $c).subst('D', $d) }/"; ?($text ~~ $rx) };
    so ('A CUT B | C CUT D', '[ A CUT B | C CUT D ]').map({ found-by('::', $_) && !found-by(':::', $_) }).all };
law '<commit> gives up the match', @cuts, -> $a, $b, $c { ('group' => !("{$a}zz" ~~ EVAL "rx/[ $a <commit> $b ] | {$a}z/"), 'further on' => !("{$a}zz$a$b" ~~ EVAL "rx/$a <commit> $b/"), 'matches' => ?("xx$a$b" ~~ EVAL "rx/$a <commit> $b/")) };
law 'for the choice of the longest a token ends at its ::', ((1 .. 4) X (1 .. 3)).map(*.List).List, -> $n, $m { my $m1 = ('a' x $n ~ 'b' x $m ~ '---') ~~ EVAL 'my token foo1 { a+ :: .+ }; my token foo2 { \w+ }; rx/<foo1> | <foo2>/'; ('foo2' => $m1<foo2>.defined && same-str($m1<foo2>, 'a' x $n ~ 'b' x $m), 'not foo1' => !$m1<foo1>.defined) };
law ':s() turns the significant space off', ("foo '-'? bar", 'foo bar', 'a b'), -> $rx { my @t = 'foo - bar', 'foo-bar', 'foo bar', 'foobar', 'ab', 'a b'; my ($off, $none) = EVAL("rx/:s()$rx/"), EVAL("rx/$rx/"); so @t.map({ ?($_ ~~ $off) === ?($_ ~~ $none) }).all };
my @names = flat 'ab', 'ab::cd', 'ab::cd::x3', (^20).map({ (^(1 + rnd(4))).map({ <a x3 foo Bar b_c é>[rnd(6)] }).join('::') }).eager;
law '<name> is a name with its packages, and <.name> matches the same without a capture', @names, -> $n { my $m = "$n\::42 " ~~ EVAL 'rx/<name>/'; my $d = "$n\::42 " ~~ EVAL 'rx/<.name>/'; ('name' => $m.defined && same-str($m<name>, $n), '.name' => $d.defined && same-str($d, $n) && !$d<name>) };

done-laws;
