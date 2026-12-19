# Laws behind roast/S17-promise/allof.t and anyof.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

# How several promises end, in the order in which they end: [number, kept or broken].
my @endings = (^120).map({
    my @left = ^(1 + rnd(6));
    my @order;
    while @left { @order.push: (@left.splice(rnd(+@left), 1)[0], one-of(<keep break>)) }
    @order.List.item }).eager;

sub settled($p) { await Promise.anyof($p, Promise.in(5)) unless $p; $p.status }

law 'allof waits for the last of them, kept or broken', @endings, -> @e {
    my @p = Promise.new xx @e;
    my $all = Promise.allof(@p);
    my @before = @e.map(-> ($i, $how) { my $s = $all.status; @p[$i]."$how"('x'); $s }).eager;
    ('before' => ?(@before.all === Planned), 'after' => same(settled($all), Kept), 'result' => same($all.result, True)) };
law 'anyof waits for the first of them, kept or broken', @endings, -> @e {
    my @p = Promise.new xx @e;
    my $any = Promise.anyof(@p);
    my $before = $any.status;
    my ($i, $how) = @e[0];
    @p[$i]."$how"('x');
    my $after = settled($any);
    @p[$_[0]]."$_[1]"('y') for @e.skip(1);
    ('before' => same($before, Planned), 'after' => same($after, Kept), 'result' => same($any.result, True), 'and stays so' => same($any.status, Kept)) };
law 'of promises that have all ended, both are kept', @endings, -> @e {
    my @p = @e.map(-> ($, $how) { $how eq 'keep' ?? Promise.kept !! Promise.broken }).eager;
    ('allof' => same(settled(Promise.allof(@p)), Kept), 'anyof' => same(settled(Promise.anyof(@p)), Kept)) };
law 'of no promises, both are kept',           <allof anyof>, -> $m { my @none; same(Promise."$m"(@none).status, Kept) };
law 'they take a list or separate promises',   pairs-of(<allof anyof>, 1 .. 6, :n(20)), -> $m, $n {
    my @p = Promise.new xx $n;
    my ($listed, $apart) = Promise."$m"(@p), Promise."$m"(|@p);
    my $before = ($listed.status, $apart.status);
    .keep for @p;
    ('before' => alike($before, (Planned, Planned)), 'after' => alike((settled($listed), settled($apart)), (Kept, Kept))) };
law 'allof of allofs is allof of everything',  pairs-of((1 .. 4), (1 .. 4), :n(16)), -> $m, $n {
    my @p = Promise.new xx ($m + $n);
    my $all = Promise.allof(Promise.allof(@p.head($m)), Promise.allof(@p.skip($m)));
    .keep for @p.head($m + $n - 1);
    my $before = $all.status;
    @p.tail.keep;
    ('before' => same($before, Planned), 'after' => same(settled($all), Kept)) };
law 'after allof every promise has ended',     (1 .. 20), -> $n {
    my @p = (^$n).map(-> $i { start { $i %% 3 ?? die('x') !! $i } });
    my $status = settled(Promise.allof(@p));
    ('in time' => same($status, Kept), 'ended' => ?(@p.map(*.so).all),
     'kept' => alike([@p.grep({ .status ~~ Kept }).map(*.result)], [(^$n).grep(* !%% 3)])) };
law 'only promises can be combined',           pairs-of(<allof anyof>, (42, 'x', Nil), :n(10)), -> $m, $x { throws-a { Promise."$m"($x) }, X::Promise::Combinator };

done-laws;
