# Tables behind roast/S16-filehandles/*.t: programs with files as arguments and input, and the very texts of Roast.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-fhcases-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');
my $args = $dir.add('args'); $args.spurt("one\ntwo\nthree\n");
sub told($code, @args, $in) { my $p = run($*EXECUTABLE, '-e', $code, |@args, :in, :out, :err); $p.in.print($in); $p.in.close; my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); ($o, $e, $p.exitcode) }
my $foo = "foo\nbar\nbaz\n"; my $one = "one\ntwo\nthree\n"; my $a = $args.Str;
sub f($) { 8 }

law 'a program reads the files in its arguments, or its input when there are none or a dash', (
    ('say get()', ($a,), '', "one\n"), ('say get()', (), $foo, "foo\n"), ('while get() -> $line { say $line }', ($a,), '', $one), ('while get() -> $line { say $line }', ($a,), $foo, $one), ('.say for lines()', ($a, $a, $a), '', $one x 3), ('.say for lines()', (), $foo, $foo), ('.say for lines()', ('-',), $foo, $foo),
    ('.say for lines()', ($a,), $foo, $one), ('.say for lines(); .say for lines()', ($a,), $foo, $one), ("@*ARGS = '$a'; .say for lines()", (), $foo, $one), ('$*IN.nl-in = "+"; say get() eq "A"', (), 'A+B+C+', "True\n"), ("@*ARGS = '$a' xx 2; .say for \$*ARGFILES.lines(5)", (), '', "one\ntwo\nthree\none\ntwo\n"),
    ('.put for $*ARGFILES.lines: 1000', (), "a\nb\nc", "a\nb\nc\n"), ('get', (), '', '')), -> $code, @args, $in, $want { my ($o, $e, $x) = told($code, @args, $in); ('output' => same-str($o, $want), 'errors' => @args eqv ('-',) || same-str($e, ''), 'exit' => equal($x, 0)) };
law 'separators of several characters that begin with the line end', (("\n>", "\r\n>"),), -> @sep { $file.spurt(">roa1\ncgggcgac\n>roa2\ncg\n"); my @l; my $fh = open($file.Str, nl-in => [@sep]); while my $l = get $fh { @l.push: $l }; $fh.close; equal(+@l, 2) && same-str(@l[0], ">roa1\ncgggcgac") && same-str(@l[1], "roa2\ncg\n") };
law 'printf on a handle writes what Roast says', (1,), -> $ { my $fh = $file.open(:w); $fh.printf('%% %d %f %e %x %s', 42, 42.1, 12e100, 16, 'foo'); $fh.close; same-str($file.slurp, '% 42 42.100000 1.200000e+101 10 foo') };

done-laws;
