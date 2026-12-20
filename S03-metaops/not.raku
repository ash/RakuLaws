# Laws behind roast/S03-metaops/not.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints(:n(50)), small-rats(:n(50)), finite-nums(:n(30));
my @s = strings(:n(60));
my @xx = pairs-of(@x, @x);
my @any = 1, 1.0, 1e0, '1', 'a', Int, Str, True, 2, (1, 2), [1, 2], 'A';

law 'a !op b is !(a op b), for numeric comparisons', @xx, -> $a, $b {
    ('!==' => same($a !== $b, !($a == $b)), '!<' => same($a !< $b, !($a < $b)), '!>' => same($a !> $b, !($a > $b)), '!<=' => same($a !<= $b, !($a <= $b)), '!>=' => same($a !>= $b, !($a >= $b)),
     '!=' => same($a != $b, !($a == $b)), '!before' => same($a !before $b, !($a before $b)), '!after' => same($a !after $b, !($a after $b))) };
law 'a !op b is !(a op b), for string comparisons', pairs-of(@s, @s), -> $a, $b {
    ('!eq' => same($a !eq $b, !($a eq $b)), '!lt' => same($a !lt $b, !($a lt $b)), '!gt' => same($a !gt $b, !($a gt $b)), '!le' => same($a !le $b, !($a le $b)), '!ge' => same($a !ge $b, !($a ge $b)),
     'ne' => same($a ne $b, !($a eq $b)), '!ne' => same($a !ne $b, $a eq $b)) };
law 'a !op b is !(a op b), for identity and matching', pairs-of(@any, @any), -> $a, $b {
    ('!===' => same($a !=== $b, !($a === $b)), '!eqv' => same($a !eqv $b, !($a eqv $b)), '!=:=' => same($a !=:= $b, !($a =:= $b)), '!~~' => same($a !~~ $b, !($a ~~ $b)),
     '!~~ a type' => same($a !~~ Int, !($a ~~ Int))) };
law '!%% is the negation of %%',             pairs-of(ints(:n(60)), ints(:n(60)).grep(* != 0)), -> $a, $b { same($a !%% $b, !($a %% $b)) };
law 'the negated order: !< is >=, !<= is >', @xx, -> $a, $b { same($a !< $b, $a >= $b) && same($a !<= $b, $a > $b) && same($a !> $b, $a <= $b) && same($a !>= $b, $a < $b) };
law 'a negated comparison gives a Bool',     pairs-of(@any, @any), -> $a, $b { ($a !=== $b) ~~ Bool && ($a !eqv $b) ~~ Bool && ($a !~~ $b) ~~ Bool };
law 'negated operators chain like the plain ones', triples-of(@x, @x, @x), -> $a, $b, $c { same($a !== $b !== $c, $a != $b && $b != $c) && same($a !< $b !< $c, $a >= $b && $b >= $c) && same($a < $b !== $c, $a < $b && $b != $c) };
law 'a negated operator has the precedence of the operator', triples-of(@x, @x, @x), -> $a, $b, $c { same($a + $b !== $c + $a, ($a + $b) != ($c + $a)) && same($a !== $b || $b !== $c, ($a != $b) || ($b != $c)) };
law 'negation works on the boolean operators too', pairs-of(@any, @any), -> $a, $b { same($a !&& $b, !($a && $b)) && same($a !|| $b, !($a || $b)) && same($a !^^ $b, !($a ^^ $b)) };
law 'negated set operators',                 pairs-of((1 .. 6).list, lists-of((1 .. 6).list, :n(40), :max(4))), -> $a, @l { same($a !(elem) @l, !($a (elem) @l)) && same(@l !(cont) $a, !(@l (cont) $a)) && same(@l !(<=) (1, 2, 3), !(@l (<=) (1, 2, 3))) };
law 'negation inside other metaoperators',   pairs-of(lists-of((1 .. 4).list, :n(60), :max(5)), lists-of((1 .. 4).list, :n(60), :max(5))), -> @p, @q {
    alike((@p Z!== @q).List, (@p Z @q).map(-> ($a, $b) { $a != $b }).List) && alike((@p X!== @q).List, (@p X @q).map(-> ($a, $b) { $a != $b }).List) && same(([!==] @p), [!=] @p)
    && alike((@p »!==» 2).List, @p.map(* != 2).List) };

# Kept last and inside EVAL: forms that an implementation may not parse.
use MONKEY-SEE-NO-EVAL;
law 'R on a negated operator',               @xx, -> $a, $b { same(EVAL('$a R!< $b'), $b !< $a) && same(EVAL('$a R!== $b'), $b !== $a) };

my %place = 1 => 1, 2 => 2, 3 => 3, 4 => 4, a => 5, b => 6, c => 7;   # the order, written down
law '!before and !after chain like the plain operators', triples-of((flat 1 .. 4, <a b c>), (flat 1 .. 4, <a b c>), (flat 1 .. 4, <a b c>)), -> $a, $b, $c { same(($a !after $b !after $c), !($a after $b) && !($b after $c)) && same(($a !before $b !before $c), !($a before $b) && !($b before $c))
    && same(($a !after $b !after $c), %place{$a} <= %place{$b} <= %place{$c}) && same(($a !before $b !before $c), %place{$a} >= %place{$b} >= %place{$c}) };

done-laws;
