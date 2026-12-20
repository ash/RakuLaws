# Laws behind roast/S17-channel/basic.t, stress.t and subscription-drain-in-react.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;

sub filled(@values) { my $c = Channel.new; $c.send($_) for @values; $c }

law 'one sender, one receiver: the same values in the same order', @lists, -> @a {
    my $c = filled(@a); alike [@a.map({ $c.receive })], [|@a] };
law 'a closed channel lists what is in it',    @lists, -> @a { my $c = filled(@a); $c.close; alike in-time({ [$c.list] }), [|@a] };
law 'poll is receive, and Nil when there is nothing', @lists, -> @a {
    my $c = filled(@a);
    my @got = @a.map({ $c.poll }).eager;
    my $empty = $c.poll === Nil;
    $c.close;
    ('values' => alike(@got, [|@a]), 'empty' => $empty, 'closed' => $c.poll === Nil) };
law 'receive, poll and list can take turns',   pairs-of(@lists, 0 .. 8), -> @a, $n {
    my $c = filled(@a);
    $c.close;
    my @got = (^($n min @a.elems)).map({ $_ %% 2 ?? $c.receive !! $c.poll }).eager;
    my $open = filled(@a);
    my @in-turn = @a.keys.map({ $_ %% 2 ?? $open.receive !! $open.poll }).eager;
    ('closed' => alike([|@got, |in-time({ $c.list.eager })], [|@a]), 'open' => alike(@in-turn, [|@a]), 'and then' => $open.poll === Nil) };
law 'closed is kept once the channel is closed and empty', @lists, -> @a {
    my $c = filled(@a);
    my $closed = $c.closed;
    my $open = $closed.status;
    $c.close;
    my $waiting = $closed.status;
    $c.receive for @a;
    ('open' => same($open, Planned), 'with values' => same($waiting, @a ?? Planned !! Kept), 'empty' => same($closed.status, Kept)) };
law 'a closed channel refuses to send, and to receive when empty', @lists, -> @a {
    my $c = filled(@a);
    $c.close;
    my $send = throws-a { $c.send(1) }, X::Channel::SendOnClosed;
    $c.receive for @a;
    ('send' => $send, 'receive' => throws-a { $c.receive }, X::Channel::ReceiveOnClosed) };
law 'fail gives the values first and then the error', @lists, -> @a {
    my $c = filled(@a);
    $c.fail('oh no');
    my $send = throws-a { $c.send(1) }, X::Channel::SendOnClosed;
    my @got = @a.map({ $c.receive }).eager;
    ('values' => alike(@got, [|@a]), 'send' => $send, 'poll' => $c.poll === Nil,
     'receive' => same-str(exception-of({ $c.receive }).?message // '', 'oh no'),
     'closed' => same($c.closed.status, Broken), 'cause' => same-str($c.closed.cause.message, 'oh no')) };
law 'fail keeps the exception it is given',    [1], -> $ {
    my class X::Mine is Exception { }
    my $c = Channel.new;
    $c.fail(X::Mine.new);
    ('closed' => $c.closed.cause ~~ X::Mine, 'receive' => throws-a { $c.receive }, X::Mine) };

law 'several senders: every value once, and in order for each sender', pairs-of((1 .. 6), (0, 1, 10, 100), :n(40)), -> $senders, $k {
    my $c = Channel.new;
    my @got = in-time {
        await (^$senders).map(-> $s { start { $c.send($s => $_) for ^$k } });
        $c.close;
        $c.list.eager };
    ('count' => equal(@got.elems, $senders * $k),
     'in order' => ?(^$senders).map(-> $s { @got.grep(*.key == $s).map(*.value).List eqv (^$k).List }).all) };
law 'several receivers: every value reaches one of them', pairs-of((1 .. 6), (0, 1, 10, 200), :n(40)), -> $receivers, $k {
    my $c = Channel.new;
    my @workers = (^$receivers).map({ start { $c.list.eager.List } });
    $c.send($_) for ^$k;
    $c.close;
    my @parts = in-time { await(@workers).map(*.item).eager };
    ('values' => alike(@parts.map(*.Slip).Bag, (^$k).Bag), 'each in order' => ?@parts.map({ [<] .list }).all) };
law 'receive waits for a value',               (1 .. 30), -> $n {
    my $c = Channel.new;
    my $p = start { (^$n).map({ $c.receive }).eager.List };
    my $before = $p.status;
    $c.send($_) for ^$n;
    ('before' => same($before, Planned), 'after' => alike(in-time({ await($p).List }), (^$n).List)) };
law 'await takes one value',                   @lists, -> @a { my $c = filled(@a); alike [@a.map({ await $c })], [|@a] };

law 'the Supply of a channel emits its values', @lists, -> @a { my $c = filled(@a); $c.close; alike emitted($c.Supply), [|@a] };
law 'whenever takes the values in order',      @lists, -> @a {
    my $c = filled(@a);
    $c.close;
    my @got;
    in-time { react { whenever $c { @got.push: $_ } } };
    alike @got, [|@a] };
law 'a react that is done leaves the other values in the channel', pairs-of(@lists, 1 .. 8), -> @a, $n {
    my $c = filled([|@a, |(^$n)]);
    my $taken = 0;
    in-time { react { whenever $c { done if ++$taken == $n } } };
    my @left = [|@a, |(^$n)].skip($n);
    my \polled = $c.poll;
    $c.close;
    ('poll' => @left ?? polled === @left[0] !! polled === Nil, 'the rest' => alike(in-time({ [$c.list] }), [@left.skip(1)])) };
law 'a channel can be drained in the react that listens to it', (1 .. 10), -> $ {
    in-time { react { my $c = Channel.new; whenever $c { ; }; $c.close; for $c.list { } }; True } };
law 'the number of values in a channel is not to be known', @lists.head(10), -> @a { throws-a { filled(@a).elems } };
law 'a failed or closed channel counts as closed only when its last value is out', triples-of((1 .. 5).list, (True, False).list, <receive poll>.list, :n(20)), -> $n, $fails, $how { my $c = filled(^$n); my $closed = $c.closed; my $open = $closed.status === Planned; $fails ?? $c.fail('oh noes') !! $c.close; my @seen; for ^$n { @seen.push: $closed.status === Planned; $c."$how"() };
    try in-time { await $closed }; ('before' => $open && so(@seen.all), 'after' => same($closed.status, $fails ?? Broken !! Kept), 'cause' => !$fails || same-str($closed.cause.message, 'oh noes')) };

done-laws;
