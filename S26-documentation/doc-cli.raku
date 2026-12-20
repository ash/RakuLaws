# Laws behind roast/S26-documentation/10-doc-cli.t, and =finish
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-doc-$*PID"); $dir.mkdir;
# Runs a program in a file of its own: what it wrote, and its exit code.
sub program(Str $text, *@options) {
    my $file = $dir.add('program.raku'); $file.spurt($text);
    my $p = run $*EXECUTABLE, |@options, $file.Str, :out, :err;
    my $out = $p.out.slurp(:close); $p.err.slurp(:close); $file.unlink;
    ($out, $p.exitcode)
}
sub words($n) { (^(1 + rnd($n))).map({ (^(2 + rnd(5))).map({ one-of(['a' .. 'z']) }).join }).join(' ') }
my @docs = (^4).map({ (words(3), words(6), words(4), words(2), words(2)).List }).List;

law '--doc writes the text of every block, in order, and does not run the program', @docs, -> $head, $para, $code, $item, $cell {
    my ($out, $exit) = program("=begin pod\n=head1 $head\n\n$para\n\n    $code\n\n=item $item\n\n=end pod\n\n=table\n$cell | b\n\nsay 'it ran';\n", '--doc');
    my @at = ($head, $para, $code, $item, $cell).map({ $out.index($_) // -1 });
    ('all there' => so(@at.all >= 0), 'not run' => !$out.contains('it ran'), 'exit' => equal($exit, 0)) };
law 'without --doc the program runs and its Pod is not written', @docs.head(2), -> $head, $para, $code, $item, $cell { alike(program("=begin pod\n$para\n=end pod\n\nprint 'it ran';\n").List, ('it ran', 0)) };
law 'a DOC phaser runs under --doc only',            ('INIT', 'BEGIN'), -> $phaser { my $t = "=pod text\n\nDOC $phaser \{ say 'alive' }\nsay 'body';\n";
    ('--doc' => program($t, '--doc')[0].contains('alive'), 'plain' => same-str(program($t)[0], "body\n")) };

# =finish
my @data = (^60).map({ (^(1 + rnd(4))).map({ one-of(['some text', '', '  indented', '}}} not code {{{', '=begin pod', '$x = 5;', 'é日']) }).join("\n") ~ "\n" }).List;
law '$=finish in a program is the text after =finish', @data.head(3), -> $t { same-str(program("print \$=finish;\n=finish\n$t")[0], $t) };
law 'so it is in EVALed code',                       @data, -> $t { same-str((EVAL "\$=finish\n=finish\n$t") // '', $t) };

# Roast's own program, with what goes to the errors.
law '--doc of a heading and a paragraph, with a DOC INIT or without, writes nothing to the errors', (('', 'Some Text'), ("DOC INIT \{ say 'alive'; exit };\n", 'alive')), -> $more, $want { my $file = $dir.add('own.raku'); $file.spurt("=begin pod\n\n=head1 Some Heading\n\nSome Text\n\n=end pod\n\n$more");
    my $p = run $*EXECUTABLE, '--doc', $file.Str, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); $file.unlink; ('text' => $out.contains($want), 'heading' => $more ne '' || $out.contains('Some Heading'), 'errors' => same-str($err, ''), 'exit' => equal($p.exitcode, 0)) };
law '--doc of a sub with comments writes its signature and the comments', ('foo', 'bar'), -> $n { my $file = $dir.add('own.raku'); $file.spurt("#|  line 1\n#| \n#| line 2\nsub $n \{}\n#= line 3\n#= \n#= line 4\n");
    my $p = run $*EXECUTABLE, '--doc', $file.Str, :out, :err; my $out = $p.out.slurp(:close); $p.err.slurp(:close); $file.unlink; alike($out.words.List, ('sub', "$n\()", |'line 1 line 2 line 3 line 4'.words)) };

$dir.rmdir;
done-laws;
