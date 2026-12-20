# Laws behind roast/S11-modules/{import,import-multi}.t: a module declared in the argument of import, and candidates of
# one name from two modules.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'import (module B { ... }) imports what the module exports, and nothing else', (1, 2, 3), -> $n { my $subs = (1 .. $n).map({ "sub B{$n}foo$_\() is export \{ 'sub B::Bfoo$_' };" }).join(' ');
    alike(EVAL("import (module LawB$n \{ $subs sub Bbar() \{ 'sub B::Bbar' } }); (({ (1 .. $n).map({ "B{$n}foo$_\()" }).join(', ') },), ?(try \{ EVAL q[Bbar()]; 1 }))"), ((1 .. $n).map('sub B::Bfoo' ~ *).List, False)) };
law 'multis of one name from two modules are candidates of one sub', ((7, 'G1 Int'), ('a', 'G2 Str'), (2.5, 'G1 Rat')), -> $v, $want { state $i = 0; $i++; same-str(EVAL("module LawG1$i \{ multi sub Gfoo$i\(Int \$a) is export \{ 'G1 Int' }; multi sub Gfoo$i\(Rat \$a) is export \{ 'G1 Rat' } }; import LawG1$i; module LawG2$i \{ multi sub Gfoo$i\(Str \$a) is export \{ 'G2 Str' } }; import LawG2$i; Gfoo$i\(\$v)"), $want) };

done-laws;
