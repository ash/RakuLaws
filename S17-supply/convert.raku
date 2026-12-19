# Laws behind roast/S17-supply/Channel.t, Promise.t, Seq.t, list.t, wait.t, schedule-on.t, delayed.t and stable.t
# Not covered: delayed and stable with a time, which depend on the clock.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @some = @lists.grep(*.elems).list;

law 'list and Seq hold the values in order',   @lists, -> @a {
    my $s = Supply.from-list(@a);
    ('list' => alike([$s.list], [|@a]), 'Seq' => alike([$s.Seq], [|@a]),
     'a List' => $s.list ~~ List, 'a Seq' => $s.Seq ~~ Seq) };
law 'a supply runs through for',               @lists, -> @a { my @got; @got.push($_) for Supply.from-list(@a).list; alike @got, [|@a] };
law 'Channel receives the values in order',    @lists, -> @a { alike in-time({ [Supply.from-list(@a).Channel.list] }), [|@a] };
law 'Channel receives from a live supply',     @lists, -> @a {
    my $source = Supplier.new;
    my $c = $source.Supply.Channel;
    $source.emit($_) for @a;
    my @got = @a.map({ $c.receive }).eager;
    my $open = !$c.closed;
    $source.done;
    ('values' => alike(@got, [|@a]), 'open' => $open, 'closed by done' => ?$c.closed) };
law 'a quit fails the Channel after its values', @lists.head(40), -> @a {
    my $source = Supplier.new;
    my $c = $source.Supply.Channel;
    $source.emit($_) for @a;
    $source.quit(X::AdHoc.new(payload => 'the supply quit'));
    my @got = @a.map({ $c.receive }).eager;
    ('values' => alike(@got, [|@a]), 'error' => same-str(exception-of({ $c.receive }).?message // '', 'the supply quit')) };

law 'Promise is kept with the last value when the supply is done', @some, -> @a {
    my $source = Supplier.new;
    my $p = $source.Supply.Promise;
    $source.emit($_) for @a;
    my $before = $p.status;
    $source.done;
    ('before' => same($before, Planned), 'after' => same($p.status, Kept), 'result' => equal($p.result, @a.tail)) };
law 'Promise is broken by a quit',             words-domain(:n(40)), -> $w {
    my $source = Supplier.new;
    my $p = $source.Supply.Promise;
    $source.quit($w);
    ('status' => same($p.status, Broken), 'cause' => same-str($p.cause.message, $w)) };
law 'await gives the last value',              @some, -> @a { equal (await Supply.from-list(@a)), @a.tail };
law 'wait gives the last value',               @some, -> @a { equal Supply.from-list(@a).wait, @a.tail };
law 'wait returns once another thread says done', @some.head(30), -> @a {
    my $source = Supplier::Preserving.new;
    start { $source.emit($_) for @a; $source.done };
    equal in-time({ $source.Supply.wait }), @a.tail };

law 'schedule-on the current thread changes nothing', @lists, -> @a { gives @a, *.schedule-on(CurrentThreadScheduler.new), @a };
law 'delayed(0) and stable(0) are the supply itself', @lists.head(30), -> @a {
    my $s = Supply.from-list(@a);
    ('delayed' => $s.delayed(0) === $s, 'stable' => $s.stable(0) === $s) };
law 'serialize and sanitize change nothing in a well-behaved supply', @lists, -> @a { |gives(@a, *.serialize, @a), |gives(@a, *.sanitize, @a) };
law 'share gives every tap the same values',   @lists, -> @a {
    my $source = Supplier.new;
    my $shared = $source.Supply.share;
    my (@x, @y);
    $shared.tap: { @x.push: $_ };
    $shared.tap: { @y.push: $_ };
    $source.emit($_) for @a;
    ('first' => alike(@x, [|@a]), 'second' => alike(@y, [|@a])) };

table 'await-nothing', [1], -> $ { (await Supply.from-list(())).raku };

done-laws;
