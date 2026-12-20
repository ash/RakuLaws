# Laws behind roast/S03-operators/numeric-shift.t, bit.t, is-divisible-by.t, arith.t, comparison.t, range-int.t and range.t: the rules, over the numbers, strings and ranges of Roast.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The powers of 15 that Roast shifts.
law 'n +> k is n div 2 ** k for the powers of 15 and their negatives', ((1, 2, 4, 10, 30, 31, 32, 33, 40, 60, 63, 64, 65, 100, 500, 1000) X (1, 3, 4, 10, 15, 50, 75, 100, 500, 751, 1000)).List, -> $p, $n {
    my $x = [*] 15 xx $n; my $two = [*] 2 xx $p; ('negative' => same(-$x +> $p, -$x div $two), 'positive' => same($x +> $p, $x div $two), 'by the powers' => same(-15 ** $n +> $p, -$x div $two)) };

law '%% by zero names the operator',             (1 .. 9).list, -> $n { my $e = exception-of({ $n %% 0 }); same-str($e.using, 'infix:<%%>') && same($e.numerator, $n) };

law '! makes no operator of one that gives a number', <+ - * % div mod>.List, -> $op { throws-a({ EVAL "3 !$op 4" }, X::Syntax::CannotMeta) && throws-a({ EVAL "9 !$op 0" }, X::Syntax::CannotMeta) };

law '! makes no operator of / either',           [1], -> $ { throws-a({ EVAL '3 !/ 4' }, X::Syntax::CannotMeta) };

# Roast's strings of a's, of every length up to ten, and with one other letter at every place.
law 'a longer string of the same letter is more, and one different letter decides wherever it stands', (1 .. 10).List, -> $i {
    my $a = 'a' x $i; my $b = 'a' x $i - 1; my &with = -> $c { ('a' x $i) ~ $c ~ ('a' x 10 - $i) };
    ('longer' => same($a cmp $b, More), 'shorter' => same($b cmp $a, Less), 'the last letter' => same($a ~ 'b' cmp $a ~ 'a', More), 'a later letter' => same(with('b') cmp with('a'), More), 'an earlier sign' => same(with('`') cmp with('a'), Less)) };

# Every range of range-int.t, written out with its ends; the list is made by counting.
my @ends = (-17, <-19 -18 -17 -16 -15 -14 -13 -12 -11 -10 -9 -8 -7 0 Inf>), (-3, <-5 -4 -3 -2 -1 0 1 2 3 4 5 6 7 14 Inf>), (-2, <-4 -3 -2 -1 0 1 2 3 4 5 6 7 8 15 Inf>), (0, <-2 -1 0 1 2 3 4 5 6 7 8 9 10 17 Inf>), (1, <-1 0 1 2 3 4 5 6 7 8 9 10 11 18 Inf>), (2, <0 1 2 3 4 5 6 7 8 9 10 11 12 19 Inf>), (5, <3 4 5 6 7 8 9 10 11 12 13 14 15 22 Inf>), (17, <15 16 17 18 19 20 21 22 23 24 25 26 27 34 Inf>);
my @written = @ends.map(-> ($a, @b) { |@b.map(-> $b { |('..', '^..', '..^', '^..^').map(-> $op { ($a, $op, $b.Str, $b eq 'Inf' ?? "~($a$op$b).list.[^20]" !! "~($a$op$b)") }) }) }).List;
my @strings = EVAL('(' ~ @written.map({ "(try \{ $_[3] \})" }).join(',') ~ ',)').list;
law 'a range between two written numbers lists them in steps of one', (^@written).List, -> $i { my ($a, $op, $b, $) = @written[$i].list;
    my $from = $op.starts-with('^') ?? $a + 1 !! $a; my $to = $b eq 'Inf' ?? $from + 19 !! $op.ends-with('^') ?? $b.Int - 1 !! $b.Int; my @l; loop (my $k = $from; $k <= $to; $k++) { @l.push: $k };
    same(@strings[$i], @l.join(' ')) };

# A prefix before a range takes the first end only, and that is warned of.
my @operators = '..', '^..', '..^', '^..^', ' R..', ' R^..', ' R..^', ' R^..^';
law '| or ~ before a range that is not in parentheses is warned of', (<| ~> X @operators).List, -> $p, $op {
    ('before the range' => throws-a({ EVAL "\{ use fatal; $($p)4$op 5 }" }, X::Worry::Precedence::Range), 'the range in parentheses' => (try { EVAL "\{ use fatal; $p\(4$op 5) }"; 1 }) === 1,
     'the end in parentheses' => (try { EVAL "\{ use fatal; ($($p)4)$op 5 }"; 1 }) === 1) };

# The ways to divide, the numbers divided, and the three ways in which a nought may stand there.
my @by-nought = (<mod div / % %%> X (3, 10, 9, 0, 4, 3.5, -7) X ('%s %s 0', 'my $x = 0; %s %s $x', 'my $x := 0; %s %s $x')).grep({ .[1] ~~ Int || .[0] eq '/' | '%' }).List;
law 'what is divided by nought is refused when it is used, and the exception knows what it was', @by-nought, -> $op, $n, $way { my $program = $way.subst('%s', $n.raku).subst('%s', $op); my $e = exception-of({ EVAL "my \$r = do \{ $program }; \$r.sink; ~\$r" });
    ('type' => $e ~~ X::Numeric::DivideByZero, 'numerator' => $e !~~ X::Numeric::DivideByZero || $op eq '/' | '%' || alike($e.numerator, $n)) };

done-laws;
