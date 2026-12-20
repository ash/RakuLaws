# Laws behind roast/S05-modifier/{my,pos}.t: a variable declared with :our in a pattern, seen from outside, and s:g:p.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law ':our $x in a token of a grammar is a variable of the grammar', ('zho', 'a', '42', 'two words'), -> $v { state $i = 0; my $g = "LawsOur{$i++}"; alike(EVAL("grammar $g \{ token TOP \{ :our \$our = \$v; d \$our } }; my \$m = {$g}.parse(\"d\$v\"); (~\$m, \$$g\::our)"), ("d$v", $v)) };
law 's:global:pos replaces the matches that follow on one another, from the position on', ((0 .. 4) X (0 .. 3)).map(*.List).List, -> $n, $m { my $s = 'foo' x $n ~ ' ' ~ 'foo' x $m; alike(EVAL('$_ = $s; my $/; my $ok = ?(s:global:pos/foo/FOO/); ($ok, $_)'), ($n > 0, 'FOO' x $n ~ ' ' ~ 'foo' x $m)) };

done-laws;
