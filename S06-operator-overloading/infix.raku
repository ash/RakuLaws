# Laws behind roast/S06-operator-overloading/infix.t, imported-subs.t and semicolon.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @two   = pairs-of(@ints, @ints, :n(120));
my @three = triples-of(@ints, @ints, @ints, :n(120));

# One module that exports operators of its own precedence, and one that does not.
my module Ops {
    sub infix:<minus>($a, $b) is equiv(&infix:<+>) is export { $a - $b }
    sub infix:<tw>($a, $b) is tighter(&infix:<+>) is export { 2 * $a + $b }
    our sub twice($a) { 1 minus $a tw $a }
}
import Ops;
law 'an imported operator keeps its precedence and its associativity', @three, -> $a, $b, $c {
    ('tighter' => equal($a minus $b tw $c, $a - (2 * $b + $c)), 'left' => equal($a minus $b minus $c, ($a - $b) - $c), 'as + does' => equal($a + $b minus $c + $a, (($a + $b) - $c) + $a),
     'inside the module' => equal(Ops::twice($a), 1 - 3 * $a)) };

# Operators held in variables and passed about.
my &infix:<v> = { $^a * 2 + $^b };
law 'an operator in a & variable works as infix, as a sub and in metaoperators', @three, -> $a, $b, $c {
    ('infix' => equal($a v $b, 2 * $a + $b), 'sub' => equal(infix:<v>($a, $b), $a v $b) && equal(&infix:<v>($a, $b), $a v $b), 'chain' => equal($a v $b v $c, 2 * (2 * $a + $b) + $c),
     'reduce' => equal(([v] $a, $b, $c), 2 * (2 * $a + $b) + $c), '=' => equal(do { my $x = $a; $x v= $b; $x }, $a v $b)) };

# The names of the builtin operators.
law 'every way to name an operator names the same one', @two, -> $a, $b {
    my $want = $a + $b;
    ('&infix:<+>' => equal(&infix:<+>($a, $b), $want), 'infix:<+>' => equal(infix:<+>($a, $b), $want), '&[+]' => equal(&[+]($a, $b), $want), "infix:['+']" => equal(infix:['+']($a, $b), $want),
     '::()' => equal(&::('infix:<+>')($a, $b), $want)) };
law 'a variable known when compiling may stand in the name', @two, -> $a, $b {
    BEGIN my $plus = '+';
    equal(&infix:<<$plus>>($a, $b), $a + $b) && equal(&infix:«$plus»($a, $b), $a + $b) };
law 'a metaoperator has a name too', pairs-of(int-lists, int-lists, :n(80)), -> @a, @b {
    ('Z+' => alike(infix:['Z+'](@a, @b).List, (@a Z+ @b).List), 'R-' => equal(infix:['R-'](3, 10), 7), '»+«' => alike(infix:['»+«'](@a, @a).List, @a.map(* * 2).List)) };

# New candidates for builtin operators, for types of one's own.
my class Money { has $.cents; method Str { "$!cents c" } }
multi infix:<+>(Money $a, Money $b)  { Money.new(cents => $a.cents + $b.cents) }
multi infix:<*>(Money $a, Int $b)    { Money.new(cents => $a.cents * $b) }
multi infix:<==>(Money $a, Money $b) { $a.cents == $b.cents }
multi infix:<cmp>(Money $a, Money $b) { $a.cents <=> $b.cents }
sub money($c) { Money.new(cents => $c) }
law 'a new candidate serves its own type', @three, -> $a, $b, $c {
    my ($x, $y, $z) = money($a), money($b), money($c);
    ('+' => equal(($x + $y).cents, $a + $b), '*' => equal(($x * 3).cents, 3 * $a), '==' => ($x == $y) === ($a == $b), 'precedence as before' => equal(($x + $y * 2).cents, $a + 2 * $b),
     'three' => equal(($x + $y + $z).cents, $a + $b + $c)) };
law 'and leaves the operator as it was for all others', @two, -> $a, $b {
    ('+' => same($a + $b, infix:<+>($a, $b)) && equal($a + $b - $b, $a), '*' => equal(6 * 7, 42) && equal($a * 2, $a + $a), '==' => ($a == $b) === !($a != $b), 'strings' => equal('3' + '4', 7), 'two and two' => equal(2 + 2, 4), 'no such' => throws-a({ money(1) * money(2) })) };
law 'metaoperators use the new candidate', int-lists.grep(*.elems > 1).list, -> @l {
    my @m = @l.map({ money($_) });
    ('[+]' => equal(([+] @m).cents, @l.sum), '+=' => equal(do { my $s = @m[0]; $s += @m[0]; $s.cents }, 2 * @l[0]), 'Z+' => alike((@m Z+ @m).map(*.cents).List, @l.map(* * 2).List),
     '»+«' => alike((@m »+« @m).map(*.cents).List, @l.map(* * 2).List), '»*»' => alike((@m »*» 3).map(*.cents).List, @l.map(* * 3).List), '[\+]' => alike(([\+] @m).map(*.cents).List, ([\+] @l).List),
     'R+' => equal((@m[0] R+ @m[*-1]).cents, @l[0] + @l[*-1]), 'sort by cmp' => alike(@m.sort(&infix:<cmp>).map(*.cents).List, @l.sort.List)) };

# An operator of a lexical scope.
law 'an operator declared in a block replaces the builtin one in that block only', @two, -> $a, $b {
    my $inside = do { my sub infix:<+>($x, $y) { $x - $y }; $a + $b };
    ('inside' => equal($inside, $a - $b), 'outside' => equal($a + $b, $a - -$b)) };
law 'of two operators that begin alike the longer one is read', @two, -> $a, $b {
    my sub infix:<*+>($x, $y) { $x * $y + 1000 }
    equal($a *+ $b, $a * $b + 1000) && equal($a * +$b, $a * $b) };
law 'an infix:<;> does not change the separator of statements', @ints.head(10), -> $x {
    my $called = 0;
    my sub infix:<;>($a, $b) { $called++; 0 }
    my @a = $x; 2; 3;
    alike(@a, [$x]) && equal($called, 0) };

BEGIN my $sign = '+';
my &by-brackets = &infix:<<$sign>>;
my &by-quotes = &infix:«$sign»;
law 'a variable of the file in the name of an operator', (|@two.head(40), (3, 4)), -> $a, $b { equal(by-brackets($a, $b), $a + $b) && equal(by-quotes($a, $b), $a + $b) };
my class Nothing { }
{
    my multi sub infix:<+>(Nothing $, Nothing $) { -1 }
    law 'a candidate for two objects of a class: theirs is its answer, the sums of the others stay', ((2, 2, 4), (3, 4, 7), ('3', '4', 7), (0.5, 0.25, 0.75), (-1, 1, 0)), -> $a, $b, $sum {
        ('others' => equal($a + $b, $sum), 'theirs' => equal(Nothing.new + Nothing.new, -1) && equal(Nothing + Nothing, -1)) };
}

done-laws;
