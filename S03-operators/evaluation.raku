# Laws behind roast/S03-operators/short-circuit.t, andthen.t, orelse.t, notandthen.t, ternary.t, brainos.t, context-forcers.t, repeat.t and flip-flop.t: which operands are worked out, how often, and what is said when that cannot be.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Which operands are worked out, and how often a value is asked whether it is defined.
my %operands = '1' => 1, '0' => 0, 'x' => Any;
my @chains = ('||', '00101', 'abc'), ('or', '00101', 'abc'), ('&&', '11101', 'abcd'), ('and', '11101', 'abcd'), ('//', 'xx01x', 'abc'), ('//', 'x10', 'ab'), ('orelse', 'xx01x', 'abc'), ('orelse', 'x10', 'ab'), ('^^', '00100100', 'abcdef'), ('xor', '00100100', 'abcdef');
law 'a chain stops at the operand that settles it', @chains, -> $op, $values, $asked { my $accum = ''; my sub f($name, $v) { $accum ~= $name; %operands{$v} };
    my $r = EVAL ($values.comb Z ('a' .. 'h')).map(-> ($v, $n) { "f('$n', '$v')" }).join(" $op "); same($accum, $asked) };

law 'only the first of two is asked whether it is defined', (('andthen', True), ('andthen', False), ('orelse', False), ('notandthen', False)).List, -> $op, $says { my $calls = 0; my class Foo { method defined { $calls++; $says } }; my sub meow { $^a };
    my $r = EVAL "Foo $op meow \$_"; my $named = $calls; $calls = 0; $r = EVAL "Foo $op .&meow"; ('a call with $_' => same($named, 1), 'a method call' => same($calls, 1)) };

law 'the conditional operator takes no metaoperator, and the exception says so', <Z R X S>.List, -> $op { my $e = exception-of({ EVAL "1 $op?? 2 !! 3" }); ('type' => $e ~~ X::Syntax::CannotMeta, 'operator' => same(?$e.operator.contains('??'), True)) };

law 'the Perl matching operators are answered with the Raku ones', (('=~', '~~'), ('!~', '!~~')).List, -> $old, $new { my $e = exception-of({ EVAL "my \$str = 'foo'; \$str $old m/bar/" }); same($e.message.contains($new), True) };

law '+ on what is no number is a Failure, not yet an exception', ('2 foo', 'foo 2').List, -> $s { my $f = +$s; my $is = $f ~~ Failure; $f.so; same($is, True) && $f.exception ~~ X::Str::Numeric };

# Sinking a list that repeats a plain value costs nothing, however long it is: each of these would otherwise never end.
law 'a very long repetition of a plain value can be thrown away', ('2⁹⁹⁹⁹⁹', '9999999999', '2 ** 62', '∞', 'Inf', '*').List, -> $n { my $it = (EVAL "42 xx $n").iterator; my \all = $it.sink-all; same(all =:= IterationEnd, True) };

law 'the sides of ff and fff are asked as often as Roast counts', [1], -> $ { my ($l, $r, $p, $q) = 0 xx 4; for <A B A B A> { my $x = (do { $l++; so /B/ } ff do { $r++; so /B/ }); my $y = (do { $p++; so /B/ } fff do { $q++; so /B/ }) };
    ('ff' => alike(($l, $r).map(+*).List, (5, 2)), 'fff' => alike(($p, $q).map(+*).List, (3, 2))) };

done-laws;
