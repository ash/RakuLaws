# Laws behind roast/S09-typed-arrays/arrays.t: the values of a typed array know the type of the array.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law '@a.values of an array of a type is of that type', (('Int', (1, 2, 3)), ('Str', <foo bar baz>), ('Num', (1e0, 2e0)), ('Int', ())), -> $t, @l { my $type = ::($t); (EVAL "my $t \@a = \@l; \@a.values.VAR.of") === $type };

done-laws;
