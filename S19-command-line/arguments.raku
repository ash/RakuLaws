# Laws behind roast/S19-command-line/arguments.t, dash-e.t, help.t and repl.t
# Not covered: anything about the REPL that needs a terminal
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("laws-args-$*PID"); $dir.mkdir;
# Runs this implementation: what it wrote to each stream, and its exit code.
sub ran(*@args, :$in) {
    my $p = run $*EXECUTABLE, |@args, :out, :err, :in;
    $p.in.print($in) if $in.defined; my $closed = $p.in.close;   # kept: a Proc in sink context throws when it failed
    my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ($out, $err, $p.exitcode)
}
# A program that writes its arguments as code points, so that nothing is lost on the way.
my $echo = 'print @*ARGS.map({ .NFC.list.join(q[ ]) }).join(q[,])';
sub points(@a) { @a.map({ .NFC.list.join(' ') }).join(',') }

my @texts = flat strings(:n(60)), '“Hello”', 'yağmur', '*', '$HOME', '`ls`', '\\', "'", '"', '--x=1', '-e', '--', '-', '!', '%d', '~';
my @lists = (|(^4).map({ ('first', |(^12).map({ one-of(@texts) })).eager.List.item }), ('yağmur', '“Hello world”', '-100', '', '--', '-e=foo', '*', "'", '"')).List;
law '@*ARGS has the arguments exactly as they were given', @lists, -> $l { same-str(ran('-e', $echo, |$l)[0], points($l)) };
law 'what follows the program is for it, also when it looks like an option', ('-e=foo', '-e', '--help', '-n', '-I', '--'), -> $a { my $r = ran('-e', $echo, $a, 'x'); same-str($r[0], points(($a, 'x'))) && equal($r[2], 0) };

# One program, given in three ways.
my @programs = (^3).map({ my ($a, $b) = rnd(100), rnd(250); ("say $a + 1; say '“é” ', @*ARGS.elems; exit $b", "{$a + 1}\n“é” 2\n", $b).List }).List;
law 'a program is the same from -e, from a file and from standard input', @programs, -> $text, $out, $exit { my $f = $dir.add('p.raku'); $f.spurt($text);
    my @r = ran('-e', $text, 'x', 'y'), ran($f.Str, 'x', 'y'), ran('-', 'x', 'y', :in($text)); $f.unlink;
    ('-e' => alike(@r[0].List, ($out, '', $exit)), 'file' => alike(@r[1].List, ($out, '', $exit)), '-' => alike(@r[2].List, ($out, '', $exit))) };

law 'a program that is not there, or is a directory, is a short error that names it', ('ThisDoesNotExistAtAll.raku', 'omg-a-folder'), -> $n { $dir.add('omg-a-folder').mkdir; my $path = $dir.add($n).Str;
    my ($out, $err, $exit) = |ran($path); $dir.add('omg-a-folder').rmdir;
    ('nothing on standard output' => same-str($out, ''), 'names it' => $err.contains($n), 'short' => $err.subst($path, $n, :g).chars < 256, 'says what it is' => $n ne 'omg-a-folder' || $err.contains('directory'), 'exit' => $exit != 0) };
law 'an unknown option says so on standard error and not on standard output', ('--nosucharg=foo', '--nosucharg'), -> $o { my ($out, $err, $exit) = |ran($o, 'foo.raku'); same-str($out, '') && ?$err };
law '--help and -h write a text to standard output and succeed', ('--help', '-h'), -> $o { my ($out, $err, $exit) = |ran($o); ('text' => $out.chars > 20, 'no error' => same-str($err, ''), 'exit' => equal($exit, 0)) };
law '-c checks a program and does not run it',     (('say 1', True), ('say 1 +', False), ('my $x = ; 5', False)), -> $text, $ok { my ($out, $err, $exit) = |ran('-c', '-e', $text); ('exit' => same($exit == 0, $ok), 'not run' => !$out.lines.grep('1')) };

# [program, what it writes]
my @dash-e = ('q[Moin].print', 'Moin'), ("q[\c[LATIN SMALL LETTER A WITH DOT ABOVE]].print", "\c[LATIN SMALL LETTER A WITH DOT ABOVE]"), ('[6,6,6]».print', '666'), ("print '“Hello world”'", '“Hello world”'), ('', ''), ('my $ж = 6; print $ж × 7', '42');
law '-e runs a program, also one with characters outside ASCII, and says nothing of its own', @dash-e, -> $text, $out { alike(ran('-e', $text).List, ($out, '', 0)) };
law 'a program on standard input, with no arguments at all, runs and its exit is the exit', (42, 0, 1, 255), -> $n { equal(ran(:in("exit($n)\n"))[2], $n) };

$dir.rmdir;
done-laws;
