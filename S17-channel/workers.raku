# Laws behind roast/S17-channel/*.t: what a failed channel throws, channels as lists, and workers that share one.
use lib $*PROGRAM.parent(2).add('lib').Str, $*PROGRAM.parent(2).add('S17-supply').Str;
use Test::Laws;
use Supplies;

law 'a failed channel: the value first, then X::AdHoc with the payload, and Nil from poll', ('oh noes', 'x', 42), -> $error { my $c = Channel.new; my $closed = $c.closed; $c.send(1); $c.fail($error); my $before = $closed.status; my $v = $c.poll; my $e = exception-of({ $c.receive });
    ('before' => $before === Planned, 'value' => equal($v, 1), 'closed' => $closed.status === Broken && same-str($closed.cause.message, ~$error), 'poll' => $c.poll === Nil, 'receive' => $e ~~ X::AdHoc && $e.payload eqv $error, 'send' => throws-a({ $c.send(18) }, X::Channel::SendOnClosed)) };
law 'failing or closing an empty channel ends its closed promise at once', <fail close>, -> $how { my $c = Channel.new; my $closed = $c.closed; $how eq 'fail' ?? $c.fail('x') !! $c.close; $closed.status === ($how eq 'fail' ?? Broken !! Kept) };
law 'a Supply as a channel, read by list and by @()', (0 .. 6).list, -> $n { my $s = Supply.from-list(1 .. $n); same-str(in-time({ ~$s.Channel.list }), (1 .. $n).join(' ')) && same-str(in-time({ ~@($s.Channel) }), (1 .. $n).join(' ')) };
law 'the type object Channel has one element, a channel does not say', (Channel,), -> \type { equal(type.elems, 1) && throws-a({ type.new.elems }) };
law 'two workers that loop over one channel both end when it is closed', (0, 1, 50), -> $k { my $c = Channel.new; my atomicint $seen = 0; my @w = (^2).map({ start { for @$c { $seen⚛++ }; True } }).eager; $c.send($_) for ^$k; $c.close; my @r = in-time { await @w }; alike(@r.List, (True, True)) && equal(⚛$seen, $k) };
law 'sort by sleeping: what many starts send is all there, in a list', ((3, 2, 1, 5, 4), (), (2, 2, 1)), -> @l { my $c = Channel.new; in-time { await @l.map(-> $d { Promise.start({ await Promise.in($d / 1000); $c.send($d) }) }); $c.close; True }; my @got = $c.list; alike(@got.sort.List, @l.sort.List) };
law 'sort by guessing: the first start with the right order sends it', (<p e r l>, <b a>, <c a b>), -> @l { my $c = Channel.new; my atomicint $done = 0; my @w = (^4).map({ start { until ⚛$done { my @g = @l.pick(*); if [!after] @g { $done ⚛= 1; $c.send(@g) } } } }).eager; my $got = in-time { $c.receive }; in-time { await @w; True }; alike($got.List, @l.sort.List) };
law 'the Supply of a channel tells when the channel is closed, after the last value', ('meows', 'ab', 'x'), -> $word { my @seen; my $drained = Promise.new; my Channel $c .= new; $c.Supply.tap: { @seen.push($_) }, done => { $drained.keep }; my sub urls($u) { gather { take $u; $u.chars > 1 and (.take for urls $u.chop) } }; in-time { await urls($word).Supply.throttle: 3, { $c.send: $_ }; $c.close; await $drained }; alike(@seen.sort.List, (1 .. $word.chars).map({ $word.substr(0, $_) }).sort.List) };

done-laws;
