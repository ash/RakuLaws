# Laws behind roast/S17-lowlevel/thread-start-join-stress.t. In a file of its own since it takes Rakudo some ten seconds.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

law 'a thousand threads can be started and joined one after another', (1000,), -> $n { my $ran = 0; for ^$n { Thread.start({ $ran++ }).join }; equal($ran, $n) };

done-laws;
