# Laws behind roast/S06-traits/precedence.t and is-assoc.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Operators that write down how they were called, so that the text shows the grouping.
# Every declared operator costs a compilation, so one EVAL tries several expressions.
law 'assoc says how a chain of one operator is grouped', <left right list none>, -> $how {
    my $decl = $how eq 'list' ?? 'sub infix:<op>(*@a) is assoc<list>' !! 'sub infix:<op>($a, $b)' ~ ($how eq 'none' ?? '' !! " is assoc<$how>");
    my @got = |EVAL $decl ~ ' { "(" ~ ' ~ ($how eq 'list' ?? '@a.join("|")' !! '"$a|$b"') ~ ' ~ ")" }; (' ~ (2 .. 5).map({ (1 .. $_).join(' op ') }).join(', ') ~ ')';
    my @want = (2 .. 5).map(-> $n { $how eq 'list' ?? '(' ~ (1 .. $n).join('|') ~ ')' !! $how eq 'right' ?? (1 .. $n).reverse.reduce({ "($^b|$^a)" }) !! (1 .. $n).reduce({ "($^a|$^b)" }) });
    same-str(@got.join(' '), @want.join(' ')) };
law 'assoc<non> allows two operands and no more', ((2, '$a, $b', '<non>'), (3, '$a, $b', '<non>'), (2, '$a, $b', "('non')"), (3, '$a, $b', "('non')"), (3, '*@a', '<non>')), -> $n, $signature, $non {
    my &run = { EVAL "sub infix:<op>($signature) is assoc$non \{ '(' ~ ({ $signature.trans('*' => '') }).join('|') ~ ')' }; " ~ (1 .. $n).join(' op ') };
    $n == 2 ?? same-str(run(), '(1|2)') !! throws-a(&run, X::Syntax::NonAssociative) };
sub infix:<below>($a, $b) is assoc<chain> { $a == $b - 1 }
law 'assoc<chain> asks of every neighbour', int-lists.grep(*.elems > 3).list, -> @l {
    my ($a, $b, $c, $d) = @l;
    ?($a below $b below $c below $d) === ($a == $b - 1 && $b == $c - 1 && $c == $d - 1) && ?($a below $a + 1 below $a + 2) };

# Precedence relative to a builtin operator, in both orders of writing.
my @levels = (('**', 'tighter'), ('+', 'tighter'), ('==', 'tighter'), ('**', 'looser'), ('+', 'looser'), ('~', 'looser'));
law 'tighter binds before the operator named, looser after it', @levels, -> $op, $how {
    my @got = |EVAL 'sub infix:<op>($a, $b) is ' ~ $how ~ '(&infix:<' ~ $op ~ '>) { "7" }; (2 ' ~ $op ~ ' 3 op 4, 2 op 3 ' ~ $op ~ ' 4)';
    my &b = &::("infix:<$op>");
    my @want = $how eq 'tighter' ?? (b(2, '7'), b('7', 4)) !! ('7', '7');
    same-str(@got.join(' '), @want.join(' ')) };
law 'equiv gives the level of the operator: with it from left to right', triples-of((1 .. 9).list, (1 .. 9).list, (1 .. 9).list, :n(30)), -> $a, $b, $c {
    my sub infix:<over>($x, $y) is equiv(&infix:<*>) { $x / $y }
    ('over *' => equal($a over $b * $c, ($a / $b) * $c), '* over' => equal($a * $b over $c, ($a * $b) / $c), '+ over' => equal($a + $b over $c, $a + $b / $c)) };
law 'the operator may be named by its sub or by its symbol', (('tighter', '*', 2 * 7), ('looser', '+', 5 * 4), ('equiv', '*', 24)), -> $how, $op, $want {
    my $body = ' { $a ' ~ ($how eq 'tighter' ?? '+' !! '*') ~ ' $b }; ';
    my ($by-sub, $by-symbol) = EVAL "sub infix:<o1>(\$a, \$b) is {$how}(\&infix:<$op>)$body sub infix:<o2>(\$a, \$b) is {$how}<$op>$body (2 $op 3 o1 4, 2 $op 3 o2 4)";
    ('by the sub' => equal($by-sub, $want), 'by the symbol' => equal($by-symbol, $want)) };

# Prefix and postfix.
sub prefix:<dbl>($x)  is looser(&infix:<+>)   { 2 * $x }
sub prefix:<tri>($x)  is tighter(&infix:<**>) { 3 * $x }
sub postfix:<inc>($x) is tighter(&prefix:<tri>) { $x + 1 }
law 'a loose prefix takes the whole sum, a tight one the next value only', pairs-of((-9 .. 9).list, (0 .. 5).list, :n(80)), -> $a, $b {
    ('looser than +' => equal((dbl $a + $b), 2 * ($a + $b)), 'tighter than **' => equal((tri $a ** $b), (3 * $a) ** $b), 'postfix tighter than prefix' => equal((tri ($a)inc), 3 * ($a + 1))) };
law 'a backslash may stand between a term and its postfix', [3], -> $ { equal(EVAL('my $a = 3; $a\inc'), 4) };

done-laws;
