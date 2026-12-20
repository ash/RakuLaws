# Laws behind roast/S05-metasyntax/angle-brackets.t: what may stand in <...> besides a rule: a sub of the program with
# arguments, a sub that gives the pattern, the beginning of a pattern, and the pattern of another group again.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law '<test(...)> calls the sub test with the arguments', (('<test()>', ()), ('<test(2)>', (2,)), ('<test(2, "x")>', (2, 'x')), ('<test: 3, 5>', (3, 5))), -> $call, $args { alike(EVAL('my @seen; my sub test(*@a) { @seen.push(@a.List); "" }; my $ok = ?("3.14" ~~ /3 ' ~ $call ~ '/); ($ok, @seen.List)'), (True, ($args,))) };
law 'behind a space the rest is a pattern, and the sub gets it as a Regex', ("hat", "complicated . regex '<goes here>'"), -> $rx { alike(EVAL('my $is = 0; my sub test($a) { $is++ if $a ~~ Regex; "" }; my $ok = ?("whatever" ~~ /w <test ' ~ $rx ~ '>/); ($ok, $is)'), (True, 1)) };
law '<&foo()> matches what the text that foo gives would match', ('<alpha>', 'c', 'b.', '\w+', '<[d..f]>+', 'zz'), -> $t { alike(EVAL('my sub foo { $t }; ("abcdef" ~~ /<&foo()>/) ?? (~$/, $/.from) !! Nil'), EVAL('("abcdef" ~~ /' ~ $t ~ '/) ?? (~$/, $/.from) !! Nil')) };
my @starts = flat '', 'x', 'xz', 'xy', 'xyx', 'xyz', 'yzx', 'xyzz';
law '<*xyz> matches as many characters of xyz as there are', @starts, -> $s { my $n = (0 .. 3).grep({ $s.starts-with('xyz'.substr(0, $_)) }).max; my $m = $s ~~ EVAL 'rx/^ <*xyz>/'; $m.defined && same-str($m, 'xyz'.substr(0, $n)) };
law 'the same with quantifiers: <*ab+c>, and with a quoted piece: <*"ab"+c>', ('abc', 'abbbc', 'ab', 'abbb', 'a', 'abab', 'ababc', 'abac', '', 'b'), -> $s { my $one = $s ~~ /^ a [b+ c?]? | ^/; my $two = $s ~~ /^ [ab]+ [c | a]? | ^ a | ^/;
    ('ab+c' => same-str(($s ~~ EVAL 'rx/^ <*ab+c>/'), $one), "'ab'+c" => same-str(($s ~~ EVAL q[rx/^ <*'ab'+c>/]), $two)) };
law '<~~0> is the pattern of the first group again', ((<foo bar x> X <foo bar x>).map(*.List).List), -> $a, $b { my $m = "{$a}d{$b}" ~~ EVAL 'rx/^ (foo|bar) d <~~0> $/'; ?$m === ($a ne 'x' && $b ne 'x') };

done-laws;
