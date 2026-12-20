# Laws behind roast/S17-supply/basic.t, act.t, from-list.t, on-demand.t, supplier-preserving.t and return-in-tap.t,
# and of the line in most of the others that says the routine is not for the type object
# Not covered: watch-path.t, which is about file system events.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;

law 'from-list emits the values in order',     @lists, -> @a { alike emitted(Supply.from-list(@a)), [|@a] };
law 'a live supply emits the values in order', @lists, -> @a { alike emitted-live(@a, { $_ }), [|@a] };
law 'every tap of an on-demand supply gets all the values', @lists, -> @a {
    my $runs = 0;
    my $listed = Supply.from-list(@a);
    my $made = Supply.on-demand(-> $s { $runs++; $s.emit($_) for @a; $s.done });
    ('from-list' => alike([emitted($listed), emitted($listed)], [@a.Array, @a.Array]),
     'on-demand' => alike([emitted($made), emitted($made)], [@a.Array, @a.Array]), 'runs' => equal($runs, 2)) };
law 'the Supply of a list is its from-list',   @lists, -> @a { ('Array' => alike(emitted(@a.Supply), [|@a]), 'List' => alike(emitted(@a.List.Supply), [|@a])) };
law 'the Supply of one thing emits that thing', (1, 'food', 2.5, True), -> $x { alike emitted($x.Supply), [$x] };
law 'the Supply of a Supply is itself',        @lists.head(20), -> @a {
    my ($listed, $live) = Supply.from-list(@a), Supplier.new.Supply;
    ('from-list' => $listed.Supply === $listed, 'live' => $live.Supply === $live) };

# Two taps of one Supplier that come and go at different times. Each event is an emit, or opens or closes a tap.
my @events = lists-of(<emit emit emit emit open-a open-b close-a close-b>, :max(16));
law 'a tap sees what is emitted while it is open', @events, -> @e {
    my $source = Supplier.new;
    my (%tap, %got, %want);
    for <a b> { %got{$_} = []; %want{$_} = [] }
    for @e.kv -> $i, $event {
        my ($what, $who) = $event.split('-');
        given $what {
            when 'emit'  { %want{$_}.push: $i for %tap.keys; $source.emit: $i }
            when 'open'  { %tap{$who} //= do { my @mine := %got{$who}; $source.Supply.tap: { @mine.push: $_ } } }
            when 'close' { .close with %tap{$who}:delete }
        }
    }
    ('a' => alike(%got<a>, %want<a>), 'b' => alike(%got<b>, %want<b>)) };

law 'nothing comes after done or quit',        triples-of(@lists, @lists, <done quit>, :n(100)), -> @a, @b, $end {
    my $source = Supplier.new;
    my (@got, $done, $quit);
    $source.Supply.tap: { @got.push: $_ }, done => { $done++ }, quit => { $quit++ };
    $source.emit($_) for @a;
    $end eq 'done' ?? $source.done !! $source.quit('stop');
    $source.emit($_) for @b;
    $source.done;
    ('values' => alike(@got, [|@a]), 'done' => equal($done // 0, +($end eq 'done')), 'quit' => equal($quit // 0, +($end eq 'quit'))) };
law 'quit hands its message to every tap',     words-domain(:n(40)), -> $w {
    my $source = Supplier.new;
    my @quit;
    $source.Supply.tap: { ; }, quit => { @quit.push: .message } for ^3;
    $source.quit($w);
    alike @quit, [$w xx 3] };
law 'done reaches every tap once',             (0 .. 8), -> $n {
    my $source = Supplier.new;
    my @done;
    for ^$n -> $k { $source.Supply.tap: { ; }, done => { @done.push: $k } }
    $source.done;
    alike @done.Bag, (^$n).Bag };
law 'emit without a tap is harmless',          @lists.head(20), -> @a {
    my $source = Supplier.new;
    $source.emit($_) for @a;
    alike emitted($source.Supply, { $source.emit('first'); $source.done }), ['first'] };
law 'a preserving Supplier keeps what came before the first tap', pairs-of(@lists, @lists, :n(100)), -> @a, @b {
    my $source = Supplier::Preserving.new;
    $source.emit($_) for @a;
    alike emitted($source.Supply, { $source.emit($_) for @b; $source.done }), [|@a, |@b] };

law 'act sees what tap sees',                  @lists, -> @a {
    my @got; my $done = Promise.new;
    my $tap = Supply.from-list(@a).act: { @got.push: $_ }, done => { $done.keep };
    await Promise.anyof($done, Promise.in(5)) unless $done;
    ('values' => alike(@got, [|@a]), 'Tap' => $tap ~~ Tap, 'done' => ?$done) };
law 'act runs its code for one value at a time', (1 .. 5), -> $threads {
    my $source = Supplier.new;
    my $sum = 0;
    $source.Supply.act: { my $was = $sum; $sum = $was + $_ };
    my $all = Promise.allof((^$threads).map({ start { $source.emit($_) for 1 .. 200 } }));
    await Promise.anyof($all, Promise.in(10));
    ('in time' => ?$all, 'sum' => equal($sum, $threads * 20100)) };
law 'on-close runs when the tap is closed',    (0 .. 4), -> $n {
    my $closed = 0;
    my $s = Supplier.new.Supply.on-close({ $closed++ });
    my @taps = $s.tap xx $n;
    my $before = $closed;
    .close for @taps;
    ('before' => equal($before, 0), 'after' => equal($closed, $n)) };

# The sub is still running when its handler is called, so the handler can return from it.
sub return-from-quit($log) {
    my $source = Supplier.new;
    $source.Supply.tap: { ; }, quit => -> $e { $log.push: $e.message; return 'returned' };
    $source.quit('oh no');
    'came to the end'
}
law 'a quit handler may return',               (1 .. 20), -> $n {
    my @log;
    return-from-quit(@log) for ^$n;
    alike @log, ['oh no' xx $n] };

# [method, its arguments]
my @instance-only = ('Channel', \()), ('Promise', \()), ('act', \({ ; })), ('batch', \(1000)), ('categorize', \({ ; })), ('classify', \({ ; })),
    ('delayed', \(1)), ('do', \({ ; })), ('grab', \({ ; })), ('grep', \({ ; })), ('lines', \()), ('map', \({ ; })), ('max', \()),
    ('migrate', \()), ('min', \()), ('minmax', \()), ('produce', \({ $^a + $^b })), ('reduce', \({ $^a + $^b })), ('reverse', \()),
    ('rotate', \()), ('rotor', \()), ('schedule-on', \(CurrentThreadScheduler)), ('stable', \(1)), ('start', \({ ; })),
    ('throttle', \(1, 1)), ('wait', \()), ('words', \()), ('categorize', \({ a => 1 })), ('categorize', \([<a>])), ('classify', \({ a => 1 })), ('classify', \([<a>])), ('schedule-on', \($*SCHEDULER)),
    ('batch', \(:elems(5))), ('categorize', \({ a => 1 })), ('categorize', \([<a>])), ('classify', \({ a => 1 })), ('classify', \([<a>])), ('grab', \()),
    ('delayed', \(0)), ('stable', \(0)), ('schedule-on', \($*SCHEDULER)), ('rotor', \(3)), ('share', \());
law 'these are methods of a Supply, not of the type', @instance-only, -> $name, $args { throws-a { Supply."$name"(|$args) } };
law 'these are methods of the type, not of a Supply', (('from-list', \(1 .. 10)), ('on-demand', \({ ; })), ('interval', \(1)), ('on-demand', \(1 .. 10))), -> $name, $args {
    throws-a { Supplier.new.Supply."$name"(|$args) } };

done-laws;
