# Laws behind roast/S17-promise/basic.t, nonblocking-await.t, start.t, allof.t and at.t: what an await
# of something broken throws, and what becomes of an error in a start that nobody waits for.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;
use MONKEY-SEE-NO-EVAL;

class Crumbs is Exception { has $.message }
# What the code dies with, as an object. An await in it must not hang.
sub thrown(&code) { my $p = start { my $e; { code(); CATCH { default { $e = $_ } } }; $e }; await Promise.anyof($p, Promise.in(10)); $p ?? $p.result !! Exception }
my @words = words-domain(:n(12));

law 'await with nothing to wait for dies',        ('await', 'await()', '{ await }()', 'my $x = await').list, -> $code { throws-a({ EVAL $code }) };
law 'await of a broken promise dies with its exception, marked X::Await::Died', pairs-of(@words, (1, 2, 5)), -> $w, $n { my $bad = Promise.new; $bad.break(Crumbs.new(message => $w)); my sub one { await $bad }; my sub many { await |(Promise.kept(1) xx $n), $bad }; my sub listed { await [|(Promise.kept(1) xx $n), $bad] };
    (&one, &many, &listed, { await start { die Crumbs.new(message => $w) } }).map({ my $e = thrown($_); .name || 'start' => $e.does(X::Await::Died) && $e ~~ Crumbs && same-str($e.message, $w) }).List };
law 'the message is not lost on the way through starts that await starts', pairs-of(@words, (1 .. 5), :n(100)), -> $w, $depth { my $p = Promise.new; my $q = $p; for ^$depth { my $inner = $q; $q = start { await $inner } }; $p.break(Crumbs.new(message => $w)); my $e = thrown({ await $q }); ('message' => same-str($e.message, $w), 'gist' => $e.gist.contains($w), 'status' => same($q.status, Broken)) };
law 'many that wait on one promise are Planned until it breaks, then all are broken with its message', (('bust', 100), |pairs-of(@words, (1, 10, 60), :n(60))).List, -> $w, $n { my $p = Promise.new; my @all = (^$n).map: { start { await $p } }; my $before = so @all.map({ .status === Planned }).all; $p.break($w); my $e = thrown({ await @all }); my $e1 = thrown({ await @all[*-1] }); in-time { await Promise.allof(@all) };
    ('before' => $before, 'message' => same-str($e.message, $w) && same-str($e1.message, $w), 'all' => so(@all.map({ .status === Broken && .cause.message eq $w }).all)) };
law 'starts that wait on a supply that dies, die with its message', (('strewth', 100), |pairs-of(@words, (1, 10, 40), :n(60))).List, -> $w, $n { my @all = (^$n).map: -> $i { start { await supply { whenever Promise.in(.001) { $i %% 2 ?? die($w) !! done } } } }; my $e = thrown({ await @all }); in-time { await Promise.allof(@all) }; ('message' => same-str($e.message, $w), 'each' => so(@all.kv.map(-> $i, $p { $p.status === ($i %% 2 ?? Broken !! Kept) }).all)) };
law 'starts that wait on a channel that gets closed, die with ReceiveOnClosed', pairs-of((1, 10, 60), (0, 1, 5)), -> $n, $sent { my $c = Channel.new; my @all = (^($n + $sent)).map: { start { await $c } }; $c.send($_) for ^$sent; $c.close; my $e = thrown({ await @all }); in-time { await Promise.allof(@all) }; ('type' => $e ~~ X::Channel::ReceiveOnClosed, 'those served' => alike(@all.grep({ .status === Kept }).map(*.result).Bag, (^$sent).Bag), 'the others' => so(@all.grep({ .status === Broken }).map({ .cause ~~ X::Channel::ReceiveOnClosed }).all) && equal(+@all.grep({ .status === Broken }), $n)) };
law 'arguments that do not fit break the promise of the start', (1, 4, 40).list, -> $n { my sub worker(Any $a, Int $b) { $a }; my $any = 1; my @all = (^$n).map: -> $i { start { $i %% 2 ?? worker($any) !! worker($any, 'x') } }; my $e = thrown({ await @all }); in-time { await Promise.allof(@all) }; $e ~~ Exception && $e !=== Exception && so @all.map({ .status === Broken }).all };

# ---- allof ----
law 'allof is kept when all have ended, whatever the order they end in', (1 .. 8).list, -> $n { my @gate = Promise.new xx $n; my $lock = Lock.new; my @log; my @p = (^$n).map: -> $i { start { await @gate[$i]; $lock.protect: { @log.push: $i } } }; my $all = Promise.allof(@p); my @order = (^$n).pick(*); my $early = False; for @order -> $i { $early ||= ?$all; @gate[$i].keep; in-time { await @p[$i] } }; my $r = in-time { $all.result };
    ('not early' => !$early, 'result' => $r === True, 'order' => alike(@log, [|@order])) };
law 'a timer for a time long past says nothing and lets a then run', (0, 1, 1000, 10 ** 6).list, -> $ago { my @warned; my $r; { CONTROL { when CX::Warn { @warned.push: .message; .resume } }; $r = in-time { await Promise.at(now - $ago).then: { .result } } }; $r === True && alike(@warned, []) };

# ---- starts that share ----
law 'a dynamic variable that a start changes is changed for the code around it', (0 .. 10).list, -> $n { my $*A = $n; my sub bump { $*A++ }; my $p = do { start { $*A++ } }; await Promise.anyof($p, Promise.in(10)); my $one = $*A; my $q = do { do { start { bump() } } }; await Promise.anyof($q, Promise.in(10)); ('in the start' => equal($one, $n + 1) && equal($p.result, $n), 'in a sub' => equal($*A, $n + 2)) };
law '//=, ||= and &&= are safe in many starts',   (1, 4).list, -> $threads { my sub a { my $b = False; my $c; $c //= do { $b = True }; $b }; my sub b { my $b = False; my $c; $c ||= do { $b = True }; $b }; my sub c { my $b = False; my $c = True; $c &&= do { $b = True }; $b }; my sub d { my $b = True; my $c = 1; $c //= do { $b = False }; $c ||= do { $b = False }; $c = 0; $c &&= do { $b = False }; $b };
    (&a, &b, &c, &d).map(-> &f { &f.name => so(in-time({ await (^$threads).map: { start { (^120).map({ f() }).all.so } } }).all) }).List };

# ---- an error nobody waits for ----
sub handled(&code, $for) { my $got = Promise.new; my $old = $*SCHEDULER.uncaught_handler; LEAVE { $*SCHEDULER.uncaught_handler = $old }; $*SCHEDULER.uncaught_handler = -> $e { try $got.keep($e) }; code(); await Promise.anyof($got, $for); $got ?? $got.result !! Nil }
law 'an error in a start that is sunk goes to the uncaught handler of the scheduler', pairs-of(@words, <here at-a-distance>, :n(16)), -> $w, $where { my sub away { start { die Crumbs.new(message => $w) } }; my $e = handled({ if $where eq 'here' { start { die Crumbs.new(message => $w) }; 1 } else { away(); 1 } }, Promise.in(10)); $e ~~ Crumbs && same-str($e.message, $w) };
law 'a start that is sunk and does well does not call it', (1 .. 5).list, -> $n { my $done = Promise.new; handled({ start { $done.keep }; 1 }, $done) === Nil };

done-laws;
