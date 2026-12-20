# Laws behind roast/S17-supply/snip.t: Supply.snip exists from language version 6.e on
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Unlike snip on a list, a test says where to cut: an element that passes the test in turn ends the piece before it
# and begins the next one, and what comes after the last cut is one more piece.
sub cut-up(@l, @tests) { my @p; my @piece; my @left = @tests;
    for @l -> $x { if @left && $x ~~ @left[0] { @p.push(@piece.List); @piece = (); @left.shift }; @piece.push($x) }
    @p.push(@piece.List) if @piece; @p.List }
my @limits = (* > 9,), (* > 9, * > 11), (* < 10,), (* < 10, * < 12), (Int,), (Str,), (Str, Int), (3, 3), (* < 0, * < 3, * < 7), (* !%% 4,);
my @lists  = (1 .. 14).List, ('a', 'b', 'c', 1, 2, 3), (1, 2, 3, 'a', 'b'), (), (3,), |int-lists(:n(12));
my @named  = 'the thread pool' => ThreadPoolScheduler.new, 'the current thread' => CurrentThreadScheduler.new;
# The number of the tests is the domain, as a WhateverCode is not written the same way by every implementation. A list with
# strings is cut by types only, and the empty list, which gives one empty piece, has its own part.
my @cuts = (@lists.grep(+*).list X (^@limits)).grep(-> ($l, $t) { @limits[$t].grep({ .defined }) == 0 || $l.grep(Str) == 0 }).eager.List;
law 'Supply.snip cuts before the first element that passes each test in turn, under both schedulers', (@cuts X (^@named)).map({ (|.[0], .[1]) }).list, -> (@l, $t, $s) {
    my $*SCHEDULER = @named[$s].value; my @tests = @limits[$t]<>; my @got; my $done = False;
    my $p = Promise.new; Supply.from-list(@l).snip(|@tests).tap({ @got.push($_) }, :done({ $done = True; $p.keep }));
    await Promise.anyof($p, Promise.in(5)) unless $done;
    ('pieces' => alike(@got.map(*.List).List, cut-up(@l, @tests)), 'done' => $done) };
law 'the pieces of Supply.snip put together are the list, and a single test is snip on the list with the test turned round', @cuts, -> (@l, $t) {
    my @tests = @limits[$t]<>; my $one = @tests[0]; my @p = Supply.from-list(@l).snip(|@tests).list;
    ('together' => alike(@p.map(*.Slip).List, @l.List), 'at most one more than the tests' => +@p <= @tests + 1,
     'turned round' => @l[0] ~~ $one || alike(Supply.from-list(@l).snip($one).list.map(*.List).List, @l.snip({ $_ !~~ $one }).map(*.List).List)) };
law 'snip of the type object Supply throws', (1000, Int, 'a').list, -> $test { exception-of({ Supply.snip($test) }).defined };

done-laws;
