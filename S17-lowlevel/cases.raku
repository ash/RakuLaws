# Tables behind roast/S17-lowlevel/*.t: programs, each with what it prints.
use lib $*PROGRAM.parent(2).add('lib').Str, $*PROGRAM.parent(2).add('S17-supply').Str;
use Test::Laws;

law 'a program does not wait for an app_lifetime thread, but for another it does', ((True, 'main'), (False, 'main thread')), -> $app, $want { my $p = Proc::Async.new($*EXECUTABLE, '-e', 'Thread.start({ ' ~ ($app ?? 'sleep 60' !! 'sleep .3; print " thread"; $*OUT.flush') ~ ' }, app_lifetime => ' ~ $app ~ '); print "main"; $*OUT.flush'); my $o = ''; $p.stdout.tap: { $o ~= $_ }; my $end = $p.start; await Promise.anyof($end, Promise.in(8)); my $ended = ?$end; $p.kill unless $ended; $ended && same-str($o, $want) };

done-laws;
