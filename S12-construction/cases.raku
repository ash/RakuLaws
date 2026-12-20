# Laws behind the single cases of roast/S12-construction: BUILD.t, TWEAK.t, autopairs.t, construction.t and new.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
sub text($v) { $v ~~ Positional ?? $v.map({ text($_) }).join(' ') !! $v.defined ?? ~$v !! $v.^name }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my $got = try { text(EVAL($program)) }; same-str($got // "died with {$!.^name}", $want) } }

gives 'new with a colon pair of a variable, with and without a space, on a class and on a role', ((' ', '') X (' ', '') X <class role>).map(-> ($a, $b, $k) { my $n = "T{$k}{$a.chars}{$b.chars}"; ("my \$a = 42; $k $n \{ has \$.a \}; my $n \$c .= new($a:\$a$b); \$c.a", '42') }).List;

done-laws;
