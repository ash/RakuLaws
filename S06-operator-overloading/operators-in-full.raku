# Laws behind roast/S06-operator-overloading/infix.t, prefix.t, circumfix.t and sub.t: the operators
# those files declare, with their symbols and their operands
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- a prefix over an array ----

law 'a sum as a prefix, of an array written behind it', [1], -> $ { my sub prefix:<Σ>(@x) { [+] @x }; equal((Σ [1..10]), 55) };

# ---- operators in & variables, and assignment made of them ----

{
    my &infix:<plus>;
    BEGIN { &infix:<plus> := { $^a + $^b } }
    law 'an operator bound to its variable while compiling', ((3, 5), (-4, 100)), -> $x, $y { equal($x plus $y, $x + $y) };
}
my &infix:<times>;
BEGIN { &::("infix:<times>") = { $^a * $^b } }
my &infix:<z> := { $^a + $^b };
sub infix:<foo>($a, $b) { $a + $b }
multi sub infix:<fooz>($a, $b) { $a + $b }
multi sub infix:<fooz>() { 0 }
our sub infix:<bar>($a, $b) { $a + $b }
law 'an operator bound to a variable, assigned by name, declared multi or our', ((3, 5), (2, 3), (0, 6), (-4, 100)), -> $x, $y {
    ('assigned by its name' => equal($x times $y, $x * $y), 'bound' => equal(&infix:<z>($x, $y), $x + $y),
     'foo=' => equal(do { my $v = $x; $v foo=$y; $v }, $x + $y), 'bar=' => equal(do { my $v = $x; $v bar=$y; $v }, $x + $y),
     'from nothing' => equal(do { my $v fooz=$y; $v }, $y)) };
law 'a metaoperator by its & name', ((<a b>, <c d>), (<x>.List, <y>.List)), -> @a, @b {
    ('»+«' => same-str(~(&infix:<»+«>([1, 2, 3], [4, 5, 6])), '5 7 9'), 'Z~' => alike(infix:['Z~'](@a, @b).List, (^@a).map({ @a[$_] ~ @b[$_] }).List)) };
law 'a variable known when compiling names the operator in brackets', ((3, 4), (-1, 1)), -> $x, $y { BEGIN my $plus = '+'; equal(&infix:[$plus]($x, $y), $x + $y) };

# ---- infix Z ----

law 'an infix Z of one\'s own groups as its trait says', (('left', '$a ** $b', '2 Z 1 Z 2', 4), ('right', '$a ** $b', '2 Z 1 Z 2', 2), ('chain', '$a eq $b', '1 Z 1 Z 1', True), ('chain', '$a eq $b', '1 Z 1 Z 2', False)), -> $how, $body, $use, $want {
    alike((try EVAL "my sub infix:<Z>(\$a, \$b) is assoc('$how') \{ $body \}; ($use)"), $want) };
law 'and to the left without a trait', [1], -> $ { alike((try EVAL 'my sub infix:<Z>($a, $b) { $a ** $b }; (2 Z 1 Z 2)'), 4) };

done-laws;
