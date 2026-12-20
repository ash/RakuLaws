# A law behind roast/S26-documentation/block-leading-user-format.t: --doc keeps the lines of a comment before a
# declaration as they were written when the environment has RAKUDO_POD_DECL_BLOCK_USER_FORMAT.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("laws-doc-format-$*PID"); $dir.mkdir;
law 'a comment before a sub goes on one line, or on the lines it had when the variable is set', ((('', ''), ('RAKUDO_POD_DECL_BLOCK_USER_FORMAT', '1')) X (('line 1', 'line 2'), ('meow', 'moo'))).map(*.List).List, -> $var, $l { my ($a, $b) = $l.list; my $file = $dir.add('own.raku'); $file.spurt("#|  $a\n#| \n#| $b\nsub foo \{}\n#= line 3\n#= \n#= line 4\n");
    my %env = %*ENV; %env<RAKUDO_POD_DECL_BLOCK_USER_FORMAT>:delete; %env{$var[0]} = $var[1] if $var[0]; my $p = run $*EXECUTABLE, '--doc', $file.Str, :out, :err, :%env; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); $file.unlink;
    ('text' => same-str($out, "sub foo()\n" ~ ($var[0] ?? " $a\n$b" !! "$a $b") ~ "\nline 3 line 4\n"), 'errors' => same-str($err, '')) };
$dir.rmdir;

done-laws;
