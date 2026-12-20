# Laws behind roast/S04-statements/leave.t, lazy.t and do.t: what Raku++ has of them. Rakudo has neither leave nor lazy blocks, and
# is skipped in Roast, so the first three laws are broken there.
# Not covered: leave with a block, a routine, a type or a label, leave in a do block, a lazy block whose value is read,
# and next, last and redo in a do block, which neither implementation has.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'leave ends the innermost block with the value it is given', (42, 7), -> $v { (EVAL "my \$b = \{ leave $v; 23 \}; \$b()") == $v && (EVAL "my \$s = sub () \{ my \$b = \{ leave $v; 23 \}; my \$r = \$b(); return 1000 + \$r \}; \$s()") == 1000 + $v };
law 'a variable bound to a lazy block can be bound again, and the block has not run', (23, 'x'), -> $v { my ($n, $got); EVAL 'my $l := lazy { $n++; 42 }; $l := $v; $got = $l'; same($got, $v) && same($n.defined, False) };
law 'the value of a lazy block cannot be assigned to', ('(lazy { 43 }) = 23',), -> $src { throws-a({ EVAL $src }, X::Assignment::RO) };
law 'next, last and redo in a bare block end the program', <next last redo>, -> $w { my $p = run $*EXECUTABLE, '-e', 'my $i = 0; { $i++; print $i; ' ~ $w ~ '; $i--; }; print "after"', :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); same-str($out, '1') && so($err.contains("$w without loop construct")) && $p.exitcode != 0 };

done-laws;
