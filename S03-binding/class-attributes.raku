# Laws behind roast/S03-binding/attributes.t: an attribute of the class itself, our $.x, and what is bound to it.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'what is bound to our $.x is read by Class.x, also after a change, and assigned to through it', pairs-of((42, 19, 0, -3), (23, 42, 7)), -> $a, $b { alike(EVAL('my $var = $a; my class Klass3 { our $.x is rw; method bind { $!x := $var } }; Klass3.bind(); my $one = Klass3.x; $var = $b; my $two = Klass3.x; Klass3.x = 19; ($one, $two, $var)'), ($a, $b, 19)) };

done-laws;
