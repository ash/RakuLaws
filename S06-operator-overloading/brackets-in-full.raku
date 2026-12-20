# Laws behind roast/S06-operator-overloading/circumfix.t:
# the brackets that file declares
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'brackets of one\'s own, close to what they hold or not, and after an operand', [1], -> $ {
    my @got = EVAL 'sub circumfix:<⌊ ⌋>($e) { $e.floor }; (⌊pi⌋, ⌊ pi ⌋, ⌊-pi⌋, ⌊7⌋)';
    my @post = EVAL 'sub postcircumfix:<⌊ ⌋>($int, $arg) { $int + 1 }; (1⌊1⌋, EVAL(q|1⌊1⌋|))';
    ('around' => alike(@got, [3, 3, -4, 7]), 'after' => alike(@post, [2, 2])) };

done-laws;
