# Laws behind roast/S06-other/main.t, main-usage.t and main-semicolon.t: the programs of those files with their
# command lines, and what each must print, where, and with which exit code. Every case is a process.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-main-$*PID");
$dir.mkdir;
$dir.add('HoldsMain.rakumod').spurt: "unit module HoldsMain;\nsub MAIN(|) is export \{ print 'MAIN of the module' \}\n";
sub ran($code, @args) {
    my $p = run $*EXECUTABLE, "-I$dir", '-e', $code, |@args, :out, :err;
    my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ($out, $err, $p.exitcode)
}
# The third and fourth: STDOUT and STDERR, a string for the whole text and a regex for what it holds; Any when Roast does not say.
my $cd = 'sub MAIN ($a, $b, :$c, :$d) { print "pass" }; sub GENERATE-USAGE(|) { "usage" }';
my @programs =
    ('MAIN does not fit: GENERATE-USAGE', 'sub MAIN($x) { }; sub GENERATE-USAGE(|) { "GENERATE-USAGE() called" }', (), Any, "GENERATE-USAGE() called\n", 2),
    ('MAIN fits', 'sub MAIN() { print "MAIN() called" }; sub GENERATE-USAGE(|) { "GENERATE-USAGE() called" }', (), 'MAIN() called', Any, 0),
    ('an error in a default is shown itself', 'sub MAIN( $a = nosuchsub()) { }; sub GENERATE-USAGE { say 42 }', (), '', /nosuchsub/, Any),
    ('the usage names the parameter', 'sub MAIN($foo) { }', (), '', /<< foo >>/, Any),
    ('--help to STDOUT', 'sub MAIN($bar) { }', ('--help',), /<< bar >>/, Any, Any),
    ('--help beside nameless parameters', 'sub MAIN($, *%) { }', ('--help',), Any, '', Any),
    ('an option too many', 'sub MAIN() { print 42 }', ('--foo',), '', rx:i/usage/, Any),
    ('a where clause that fails', 'sub MAIN(*@arg where { False }) { }; sub GENERATE-USAGE(|) { "GENERATE-USAGE called" }', (), '', "GENERATE-USAGE called\n", Any),
    ('a Bool', 'sub MAIN(Bool :$x) { say "yes" if $x }', ('--x',), "yes\n", '', 0),
    ('a Bool denied', 'sub MAIN(Bool :$x) { print "yes" if $x }', ('--/x',), '', Any, Any),
    ('an option with a value', 'sub MAIN(:$x) { print $x }', ('--x=23',), '23', Any, Any),
    ('a Bool before a word', 'sub MAIN($a, Bool :$var) { say "a: $a, optional: $var"; }', ('--var', 'param'), "a: param, optional: True\n", Any, Any),
    ('a subset without a match', 'subset Command of Str where "run"; multi MAIN(Command $c) { print 1 }, multi MAIN() { print 2 }', (), '2', Any, Any),
    ('the best candidate', 'multi MAIN($) { print q[Any] }; multi MAIN(Str) { print q[Str] }', ('foo',), 'Str', Any, Any),
    ('-- before an option', 'sub MAIN($arg) { print $arg }', ('--', '--23'), '--23', Any, Any),
    ('a Bool before --', 'sub MAIN($arg, Bool :$bool) { print $bool, $arg }', ('--bool', '--', '-option'), 'True-option', Any, Any),
    ('a list given once', 'sub MAIN(:@foo) { print @foo }', ('--foo=bar',), 'bar', Any, Any),
    ('a list given twice', 'sub MAIN(:@foo) { print @foo }', ('--foo=bar', '--foo=baz'), 'bar baz', Any, Any),
    ('a number for a Str', 'sub MAIN (Str $value) { print "String $value" }', ('10',), 'String 10', '', Any),
    ('what MAIN ends with is run', 'sub MAIN() { map { print "ha" }, ^3 }', (), 'hahaha', Any, Any),
    ('names anywhere, not asked for', $cd, <1 --c=2 3 --d=4>, '', "usage\n", 2),
    ('names anywhere, denied', '(my %*SUB-MAIN-OPTS)<named-anywhere> = False; ' ~ $cd, <1 --c=2 3 --d=4>, '', "usage\n", 2),
    ('names anywhere, asked for', '(my %*SUB-MAIN-OPTS)<named-anywhere> = True; ' ~ $cd, <1 --c=2 3 --d=4>, 'pass', '', 0),
    ('a parameter is rw', 'sub MAIN($a is rw) { }; sub GENERATE-USAGE(|) { print "usage" }', (), 'usage', /"'is rw'"/, 2),
    ('a number put into @*ARGS', '@*ARGS = 42; sub MAIN($x) { say $x }', (), "42\n", '', 0),
    ('a capture', 'my %*SUB-MAIN-OPTS = :named-anywhere; sub MAIN(|c) { say c }', <--foo foo>, '\("foo", :foo(Bool::True))' ~ "\n", '', 0),
    ('a Bool beside a list given once', 'sub MAIN(:$o, :@t) { dd $o }', <--o --t=a>, '', "Bool::True\n", 0),
    ('a Bool beside a list given twice', 'sub MAIN(:$o, :@t) { dd $o }', <--o --t=a --t=b>, '', "Bool::True\n", 0),
    ('@*ARGS assigned before MAIN is called', 'sub MAIN($a, $b, *@c) { print "$a $b {~@c}" }; @*ARGS = <a b c d e>; print +@*ARGS, " "', (), '5 a b c d e', '', 0),
    ('sub MAIN with a semicolon', '@*ARGS = <a b c d e>; sub MAIN($a, $b, *@c); print "$a $b {~@c} {&?ROUTINE.name}"', (), 'a b c d e MAIN', '', 0),
    ('a MAIN in a module is not run', 'require HoldsMain; print "here"', (), 'here', '', 0),
;
sub fits($text, $want) { !$want.defined ?? True !! $want ~~ Regex ?? ?($text ~~ $want) !! same-str($text, $want) }
law 'what a program with a MAIN prints, where, and how it ends', @programs, -> $what, $code, @args, $out, $err, $exit {
    my @r = ran($code, @args);
    ('STDOUT' => fits(@r[0], $out), 'STDERR' => fits(@r[1], $err), 'exit code' => !$exit.defined || equal(@r[2], $exit)) };
sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);

law 'sub MAIN; in a wrong place: the exception says what it is about', (("module AtBeginning \{\}\nsub MAIN;", 'X::UnitScope::TooLate'), ('{ sub MAIN; }', 'X::UnitScope::Invalid'), ('multi sub MAIN;', 'X::UnitScope::Invalid')), -> $program, $type {
    my $e = exception-of({ EVAL $program });
    ('type' => same-str($e.^name, $type), 'what' => same-str(~($e.?what // ''), 'sub')) };

done-laws;
