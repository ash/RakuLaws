# Tables behind roast/S17-promise/*.t: forms of start, and programs that die or never end.
use lib $*PROGRAM.parent(2).add('lib').Str, $*PROGRAM.parent(2).add('S17-supply').Str;
use Test::Laws;
use Supplies;
use MONKEY-SEE-NO-EVAL;

my @places = 'await foo()', 'my $p = Promise.kept(42); await $p, foo()', 'await [Promise.kept(1), foo()]';

law 'the gist of an error has its message, the place it died and the place that waited', (@places X ('golly!', 'uh-oh')).list, -> ($wait, $word) { my ($e, $trace) = EVAL "sub death-bar() \{ die '$word' }; sub through() \{ death-bar() }; sub foo() \{ start \{ through() } }; sub waiting-for-it() \{ $wait }; my \$e; \{ waiting-for-it(); CATCH \{ default \{ \$e = \$_ } } }; (\$e, \$e.backtrace.Str)";
    ('role' => $e.does(X::Await::Died), 'message' => same-str($e.message, $word) && $e.gist.contains($word), 'died' => $e.gist.contains('death-bar') && $e.gist.contains('through') && $trace.contains('death-bar'), 'waited' => $e.gist.contains('waiting-for-it')) };
law 'what is told of a program that dies in an await: the message, both places, and a failed exit', ('golly!',), -> $w { my $p = run($*EXECUTABLE, '-e', "sub death-bar() \{ die '$w' }; sub waiting-for-it() \{ await start \{ death-bar() } }; waiting-for-it(); say 'never'", :out, :err); my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); ('out' => same-str($o, ''), 'err' => $e.contains($w) && $e.contains('death-bar') && $e.contains('waiting-for-it'), 'exit' => $p.exitcode != 0) };
law 'a start with a list, a lazy map, a split, or a statement without a block', (
    ({ await Promise.start({ 42 }) }, 42), ({ (await start (1, 2, 3, 4)).List }, (1, 2, 3, 4)), ({ my \seq = await start { (0 .. 3).map: * + 1; }; seq.join(', ') }, '1, 2, 3, 4'), ({ my @outer = 0 .. 3; my \seq = await start { @outer.map: * + 1; }; seq.join(', ') }, '1, 2, 3, 4'), ({ (await start "d\te\tf".split("\t")).List }, ('d', 'e', 'f')), ({ (await start { gather { take $_ for 1 .. 3 } }).List }, (1, 2, 3))), -> &code, $want { my $p = start { code() }; await Promise.anyof($p, Promise.in(10)); $p && $p.result eqv $want };
law 'a start that never ends keeps neither the others nor the end of the program', ('start loop { }; await start { await Promise.in(.1); print "survived" }',), -> $code { my $p = Proc::Async.new($*EXECUTABLE, '-e', $code); my $o = ''; $p.stdout.tap: { $o ~= $_ }; my $end = $p.start; await Promise.anyof($end, Promise.in(9)); my $ended = ?$end; $p.kill unless $ended; $ended && same-str($o, 'survived') && $end.result.exitcode == 0 };

done-laws;
