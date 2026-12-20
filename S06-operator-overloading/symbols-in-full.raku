# Laws behind roast/S06-operator-overloading/infix.t, prefix.t, circumfix.t and sub.t:
# the new symbols those files declare
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- new symbols ----

law 'a new infix: letters, Latin-1, brackets and marks', (
    ('sub infix:<×>($a, $b) { $a + $b }; 5 × 3', 8), ('sub infix:<C>($a, $b) { "$a copyright $b" }; "x" C "y"', 'x copyright y'), ('sub infix:<©>($a, $b) { "$a Copyright $b" }; "x" © "y"', 'x Copyright y'),
    ('sub infix:<(C)>($a, $b) { "$a CopyRight $b" }; "x" (C) "y"', 'x CopyRight y'), ('sub infix:["@"] ($a, $b) { 42 }; 5@5', 42), ('sub infix:<\\o/>($a, $b) { $a * $b }; 21 \\o/ 2', 42)), -> $program, $want {
    same((try EVAL $program) // $!.^name, $want) };

done-laws;
