# Laws behind roast/S14-roles/basic.t: a role with the name of a class of the language.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'a role may take the name of a class of the language for its own scope', <List Int Str Match Array Hash Cool>, -> $n {
    my ($role, $does, $value, $isnt) = |EVAL "my role $n \{ method foo \{ 67768 \} \}; my class C does $n \{ \}; ($n.HOW ~~ Metamodel::ParametricRoleGroupHOW, C ~~ $n, C.new.foo, ((1, 2), 1, 'a', [1]).map(\{ \$_ ~~ $n \}).any.so)";
    ('a role' => $role, 'a class does it' => $does, 'its method' => equal($value, 67768), 'the values of the class do not' => !$isnt, 'outside nothing has changed' => ::($n) === CORE::{$n}) };
law 'what stands behind ;; in the parameters of a role is no part of its type', (('type1', 'name1'), ('foo', 'bar'), ('foo', 'grtz')), -> $t, $n { my role Both[Str $type;; Str $name] { has $.type = $type; has $.name = $name }; my $d = 0; $d does Both[$t, $n];
    ('the role' => $d ~~ Both && $d.^does(Both), 'with its type' => $d ~~ Both[$t], 'with both' => !$d.^does(Both[$t, $n]) && !$d.HOW.does($d, Both[$t, $n]), 'has them' => alike(($d.type, $d.name), ($t, $n))) };
law 'a class can do a role of the program that has the name of a class of the language', <List Int Hash>, -> $name { alike(EVAL("module LawM$name \{ our role $name \{ method foo \{ 67768 } }; our class C does OUR::$name \{ } }; (LawM{$name}::C.new.foo, LawM{$name}::C.^does(LawM{$name}::$name))"), (67768, True)) };

done-laws;
