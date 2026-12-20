# Laws behind roast/S06-signature/{definite-return,named-parameters}.t: a variable as what the signature returns, and an
# array that collects the values of one name.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @few = (7, 0, 'a text', (1, 2));
law '--> $result: the sub gives what is in that variable at its end, not its last statement', @few, -> $v { alike(EVAL('my sub f(--> $result) { $result = $v; 8 }; f()'), $v) };
law 'it is a variable of the sub, also where one of that name is outside', @few, -> $v { alike(EVAL('my $result = 9; my sub f(--> $result) { $result = $v; 19 }; (f(), $result)'), ($v, 9)) };
law 'a named array parameter gets all the values given under its name, one or more', (1 .. 5).list, -> $n { my $args = (1 .. $n).map({ ":x($_)" }).join(', '); alike(EVAL("my sub named(:\@x) \{ \@x.List }; named($args)"), (1 .. $n).List) };
law 'also when they are given without a value', ((':x', (True,)), (':x, :!x', (True, False)), (':!x, :!x, :x', (False, False, True))), -> $args, $want { alike(EVAL("my sub named(:\@x) \{ \@x.List }; named($args)"), $want) };

done-laws;
