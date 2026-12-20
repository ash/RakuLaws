# Laws behind roast/S12-meta/exporthow.t: the declarators of a module with EXPORTHOW, used in a text given to EVAL.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("laws-S12-meta-one-$*PID"); mkdir $dir; END { clear($dir) }
sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
$dir.add('LawEvalSup.rakumod').spurt(q[my package EXPORTHOW { class SUPERSEDE::class is Metamodel::ClassHOW { method tryit($) { 'pony' } } }]);
$dir.add('LawEvalDecl.rakumod').spurt(q[role Controller is export { }; my package EXPORTHOW { class DECLARE::controller is Metamodel::ClassHOW { method compose(Mu $type) { self.add_role($type, Controller); callsame } } }]);
sub program($text) { my $p = run $*EXECUTABLE, '-I', $dir.Str, '-e', $text, :out, :err; $p.err.slurp(:close); $p.out.slurp(:close) }
law 'the class of an EVAL is declared as the module around it says', ('use LawEvalSup; EVAL q[class ActEval { }; print ActEval.^tryit]', '{ use LawEvalSup; EVAL q[class ActEval { }; print ActEval.^tryit] }'), -> $t { same-str(program("use MONKEY-SEE-NO-EVAL; $t"), 'pony') };
law 'a new declarator is known there', ('TestEval', 'Other'), -> $n { same-str(program("use MONKEY-SEE-NO-EVAL; use LawEvalDecl; EVAL q[controller $n \{ method m \{ 5 } }; print $n ~~ Controller, $n.m]"), 'True5') };

done-laws;
