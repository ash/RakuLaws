# Laws behind roast/S05-grammar/ws.t:29-30: a repeated <ws> on the empty string. In a process of its own, as an
# implementation may never come back from it; it is stopped after a few seconds.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub answer($code) {
    my $out = ''; my $p = Proc::Async.new($*EXECUTABLE, '-e', $code); $p.stdout.tap({ $out ~= $_ }); my $done = $p.start;
    await Promise.anyof($done, Promise.in(4));
    if $done.status ~~ Planned { $p.kill(SIGKILL); await Promise.anyof($done, Promise.in(2)); return 'still running' }
    $out.trim
}
law '<ws>+ and <ws>* match the empty string, and come to an end', [q{say so('' ~~ / <ws>+ /), so('' ~~ / <ws>* /), so('b' ~~ / ^ <ws>* b /)},], -> $code { same-str(answer($code), 'TrueTrueTrue') };

done-laws;
