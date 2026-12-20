# Laws behind roast/S05-metachars/tilde.t and closure.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my regex nested { '(' ~ ')' [ a || <&nested> ]* }
my regex one    { '(' ~ ')' <&other> }
my regex other  { [ a || <&one> ]* }
my regex plain  { '(' [ a || <&plain> ]* ')' }

# Strings of brackets: some balanced by construction, some with a character changed, some random.
sub balanced($depth) { '(' ~ (^rnd(3)).map({ rnd(2) && $depth ?? balanced($depth - 1) !! 'a' x rnd(3) }).join ~ ')' }
my @brackets = flat '', '(', ')', '()', '(a)', '(()', '())', (^60).map({ balanced(3) }),
    (^60).map({ my $s = balanced(2); my $at = rnd($s.chars); $s.substr(0, $at) ~ '()a'.comb[rnd(3)] ~ $s.substr($at + 1) }),
    (^60).map({ (^rnd(8)).map({ '()a'.comb[rnd(3)] }).join });

# One pair of brackets around everything, by counting.
sub one-group($s) {
    return False unless $s.starts-with('(');
    my $open = 0;
    for $s.comb.kv -> $i, $c {
        $open++ if $c eq '('; $open-- if $c eq ')';
        return $i == $s.chars - 1 if $open == 0;
    }
    False
}

law 'a pattern that calls itself accepts the balanced strings', @brackets, -> $s { alike(so($s ~~ / ^ <&nested> $ /), one-group($s)) };
law 'two patterns that call each other do the same',            @brackets, -> $s { alike(so($s ~~ / ^ <&one> $ /), one-group($s)) };
law "'(' ~ ')' X is '(' X ')'",                                 @brackets, -> $s {
    my $a = $s ~~ / <&nested> /; my $b = $s ~~ / <&plain> /;
    $a && $b ?? alike(($a.from, $a.to), ($b.from, $b.to)) !! alike(so($a), so($b)) };
law '~ keeps the numbers in the order they are written',       triples-of(words-domain(:n(20)), words-domain(:n(20)), words-domain(:n(20)), :n(100)), -> $a, $b, $c {
    my $m = "$a-$b-$c" ~~ / ^ (<-[-]>+) '-' ~ [ '-' (<-[-]>+) ] (<-[-]>+) $ /;
    ('first' => same-str(~$m[0], $a), 'the closing one is written before' => same-str(~$m[1], $c), 'the inner one after' => same-str(~$m[2], $b)) };
law 'after ~ the goal, one atom is inside',                     pairs-of((0 .. 4).list, (0 .. 4).list), -> $n, $k {
    alike(so('(' ~ 'a' x $n ~ ')' ~ 'b' x $k ~~ / ^ '(' ~ ')' a* b* $ /), True) };
my regex even { a ~ a <&even>? }
law 'the goal of ~ is found by backtracking',                   (0 .. 12).list, -> $n { alike(so('a' x $n ~~ / ^ <&even> $ /), $n > 0 && $n %% 2) };

# Blocks in a pattern.
law 'a block runs each time the match comes to it',             (0 .. 9).list, -> $n {
    my $seen = 0;
    'a' x $n ~~ / ^ [ a { $seen++ } ]* $ /;
    equal($seen, $n) };
law 'a block runs again after backtracking',                    (1 .. 8).list, -> $n {
    my $seen = 0;
    'a' x $n ~~ / ^ a+ { $seen++ } <!> /;
    equal($seen, $n) };
law 'a block neither takes text nor fails',                     strings(:n(60)), -> $s {
    my $m = $s ~~ / ^ { 0 } .* { False } $ /;
    $m && same-str(~$m, $s) };
law 'a block reads and writes the variables around it',         pairs-of(words-domain(:n(30)), words-domain(:n(30)), :n(60)), -> $a, $b {
    my $caught = 'nothing';
    "$a-$b" ~~ / '-' (.+) { $caught = $0.uc } /;
    same-str($caught, $b.uc) };

law 'a quantifier on ~ itself is refused', pairs-of(<? * +>, ("'[' ~Q ']'", "‘[’ ~Q ‘]’", "'(' ~Q ')' a", 'a ~Q b c'), :n(12)), -> $q, $p { use MONKEY-SEE-NO-EVAL; throws-a({ EVAL "/ { $p.subst('Q', $q) } /" }, X::Syntax::Regex::SolitaryQuantifier) };

done-laws;
