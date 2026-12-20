# Laws behind roast/S06-advanced/{caller,wrap,stub}.t: caller, which tells of the sub that called, temp with wrap, and
# supersede, which puts another sub in the place of one.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'caller.subname is the name of the sub that called', <a_sub outer x2>, -> $n { my $r = EVAL "my sub b_sub \{ caller.subname }; my sub $n \{ b_sub() }; $n\()"; ?($r.Str ~~ /^ '&'? $n $/) };
law 'caller.line is the line of the call, and caller.file its file', (0 .. 5).list, -> $n { my $p = run $*EXECUTABLE, '-e', "sub where-from \{ (caller.line, caller.file) };\n" ~ "\n" x $n ~ 'my ($line, $file) = where-from(); say $line; say $file eq $?FILE', :out, :err; $p.err.slurp(:close); alike($p.out.slurp(:close).lines.List, (~($n + 2), 'True')) };
law 'temp &f.wrap: the wrapper is off again at the end of the scope', ('yyy', 42), -> $w { my sub f { 'xxx' }; my $inside; { temp &f.wrap({ $w }); $inside = f() }; alike(($inside, f()), ($w, 'xxx')) };
law 'supersede sub takes the place of the sub that is there', (8, 'a text', 0), -> $v { alike(EVAL('use MONKEY-TYPING; my sub hail { 26 }; supersede sub hail { $v }; hail()'), $v) };

done-laws;
