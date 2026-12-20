# Laws behind roast/S05-mass/recursive.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my regex ab-nested  { 'a' <ab-nested>? 'b' }
my regex palindrome { (.) <palindrome> $0 || . || <?> }
my regex lexical    { (.) <&lexical> $0 || . || <?> }
my @ab = (^200).map({ (^rnd(9)).map({ <a b>[rnd(2)] }).join }).eager;

law 'a pattern inside itself matches a…ab…b', pairs-of((0 .. 9).list, (0 .. 9).list, :n(60)), -> $n, $k {
    alike(so('a' x $n ~ 'b' x $k ~~ / ^ <ab-nested> $ /), $n == $k && $n > 0) };
law 'each level is a capture in the one above', (1 .. 12).list, -> $n {
    my $m = ('a' x $n ~ 'b' x $n ~~ / ^ <ab-nested> $ /)<ab-nested>;
    my $depth = 0;
    while $m { $depth++; $m = $m<ab-nested> }
    equal($depth, $n) };
law 'a pattern finds the strings that read the same both ways', (|@ab, |@ab.head(60).map({ $_ ~ .flip }), |@ab.head(60).map({ $_ ~ 'c' ~ .flip })), -> $s {
    ('<name>' => alike(so($s ~~ / ^ <palindrome> $ /), $s eq $s.flip), '<&name>' => alike(so($s ~~ / ^ <&lexical> $ /), $s eq $s.flip)) };

# An expression in prefix form, against the same expression worked out while it was written.
my regex prefix { <[+*]> <&prefix> <&prefix> | \d }
sub written($depth) {
    return (my $d = rnd(10)).Str unless $depth && rnd(4);
    ('+', '*')[rnd(2)] ~ written($depth - 1) ~ written($depth - 1)
}
my @expressions = (^60).map({ written(4) }).eager;
law 'a prefix expression is matched to its end, and not if a character is missing', @expressions, -> $s {
    ('all of it' => so($s ~~ / ^ <&prefix> $ /), 'less' => !($s.chop ~~ / ^ <&prefix> $ /), 'more' => !($s ~ '1' ~~ / ^ <&prefix> $ /)) };

# A rule that may be nothing, or itself and one more: it calls itself before it has matched anything.
my regex leftmost { <?> | <&leftmost> x }
law 'a rule that starts by calling itself matches any number', (0 .. 8).list, -> $n { my $m = 'x' x $n ~~ / <&leftmost>$ /; ('text' => $m && same-str(~$m, 'x' x $n), 'from' => equal($m.from, 0), 'to' => equal($m.to, $n)) };

done-laws;
