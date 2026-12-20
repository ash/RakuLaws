# Tables behind roast/S16-io/*.t: programs that no general law can state, each with its output.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("rakulaws-s16-iocases-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');
sub out(&code, |c) { { my $*OUT = $file.open(:w, |c); code(); $*OUT.close }; $file.slurp(:bin).decode }
sub err(&code, |c) { { my $*ERR = $file.open(:w, |c); code(); $*ERR.close }; $file.slurp(:bin).decode }
sub told($code, @args = (), :$in = '', :%env = %*ENV) { my $p = run($*EXECUTABLE, '-e', $code, |@args, :in, :out, :err, :%env); $p.in.print($in); $p.in.close; my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); ($o, $e, $p.exitcode) }
class Odd { has $.x; method gist { "[$.x]" }; method Str { 'pass' } }

law 'a bare say, put or print is refused with the exception Roast names', (('say', X::Comp::Group), ('print', X::Comp::Group), ('put', X::Comp::Group), ('put for 1', Exception), ('say for 1', X::Obsolete), ('say  for 1', X::Obsolete)), -> $code, \type {
    my $e; { EVAL $code; CATCH { default { $e = $_ } } }; $e.defined && ($e ~~ type || ($e ~~ X::Comp::Group && so ($e.?panic, |$e.sorrows).grep(type))) || Mismatch.new(got => $e.^name, want => type.^name) };
law 'the empty string, nothing, lists of lists and objects are written as Roast has them', (
    ({ say('') }, "\n"), ({ put('') }, "\n"), ({ print('') }, ''), ({ say () }, "()\n"), ({ put () }, "\n"), ({ print () }, ''), ({ put 'a' }, "a\n"), ({ put 42 }, "42\n"), ({ put |<a b c> }, "abc\n"), ({ put |[<a b>, (42, (3, 5))] }, "a b42 3 5\n"), ({ put Odd.new }, "pass\n"),
    ({ my %h = flat <a b c> Z 1, 2, 3; for %h.sort(*.key) { .say } }, "a => 1\nb => 2\nc => 3\n"), ({ my @a = 'o', 'k'; print @a }, 'o k'), ({ my @a = 'o', 'k'; @a.print }, 'o k'), ({ my $a = ('o', 'k'); print $a }, 'o k'), ({ print $*OUT: 'ok' }, 'ok'), ({ say $*OUT: 'ok' }, "ok\n"), ({ $*OUT.say: 'o' ~ "k\n" }, "ok\n\n"),
    ({ my @a = <o k k>; $*OUT.print: @a }, 'o k k'), ({ print 'o'; print 'k' }, 'ok'), ({ print 'o', 'k', 'k' }, 'okk'), ({ say Odd.new(x => 1), 'foo' }, "[1]foo\n"), ({ say Int }, "(Int)\n"), ({ IO.say }, "(IO)\n"), ({ my $a = [1, 2, 3]; say $a }, "[1 2 3]\n"), ({ my $a = [1, 2, 3]; print $a }, '1 2 3'),
    ({ $*OUT.printf: '%% %d %f %e %x %s', 42, 42.1, 12e100, 16, 'foo' }, '% 42 42.100000 1.200000e+101 10 foo')), -> &code, $want { same-str(out(&code), $want) };
law 'a program reads its input on another thread, and lines may be asked for after the end', (('await(Promise.start({ get().uc.say }))', "foo", "FOO\n"), ('await start { say $*IN.get.uc for ^3 }', "foo\nbar\nbaz\n", "FOO\nBAR\nBAZ\n"), ('lines; lines; print "end"', "a\nb\nc", 'end')), -> $code, $in, $want { my ($o, $e, $x) = told($code, :$in); same-str($o, $want) && same-str($e, '') && equal($x, 0) };
law '$*HOME comes from HOME alone here, is Nil without it, and can be set', (({ HOME => '/foobar' }, '$*HOME.absolute eq "/foobar".IO.absolute'), ({ HOMEDRIVE => 'C:', HOMEPATH => '\foobar' }, '$*HOME === Nil'), ({}, '$*HOME === Nil')), -> %set, $check { my %env = %*ENV; %env{$_}:delete for <HOME HOMEDRIVE HOMEPATH>; %env{.key} = .value for %set; my ($o, $e, $x) = told("print $check; \$*HOME = 42; print \$*HOME", :%env); $*DISTRO.is-win || same-str($o, 'True42') && same-str($e, '') && equal($x, 0) };

done-laws;
