# Laws behind roast/S17-promise/*.t: a result that has to be waited for, and what each handler of a chain is given.
use lib $*PROGRAM.parent(2).add('lib').Str, $*PROGRAM.parent(2).add('S17-supply').Str;
use Test::Laws;
use Supplies;

# Keeps the promise a little later, so that whoever asked first has to wait.
sub keep-later($gate) { start { await Promise.in(.03); $gate.keep } }

law 'allof and anyof of starts that still run: result and await wait, and give True', (<allof anyof> X <result await>).list, -> $m, $how {
    my $gate = Promise.new;
    my $c = Promise."$m"(|(^3).map({ start { await $gate; '' } }));
    my $before = $c.Bool;
    keep-later($gate);
    my $got = in-time { $how eq 'result' ?? $c.result !! await $c };
    ('type' => $c ~~ Promise, 'before' => same($before, False), 'gives' => same($got, True), 'after' => same($c.Bool, True)) };
law 'the result of a timer waits for it, for whole seconds too', ((1, 'in'), (1, 'at'), (.02, 'in'), (.02, 'at')), -> $t, $how {
    my $start = now;
    my $p = $how eq 'in' ?? Promise.in($t) !! Promise.at($start + $t);
    my $got = in-time { $p.result };
    ('result' => same($got, True), 'time' => now - $start >= $t - .005) };
law 'the result of a start or a then waits for it, and gives its value or throws what it died with', (<start then> X (42, 'trying', 'then died', 'oh noes')).list, -> $kind, $x {
    my $gate = Promise.new;
    my sub ends { $x ~~ Int ?? $x !! die $x }
    my $p = $kind eq 'start' ?? (start { await $gate; ends() }) !! $gate.then({ ends() });
    keep-later($gate);
    my $got;
    my $e = exception-of { $got = in-time { $p.result } };
    $x ~~ Int ?? ('result' => equal($got, $x), 'status' => same($p.status, Kept))
              !! ('result' => same-str($e.?message // '', $x), 'status' => same($p.status, Broken), 'cause' => same-str($p.cause.message, $x)) };
law 'starts can wait for a supply that has a timer of its own', (10, 100), -> $n {
    equal in-time({ [+] await (1 .. $n).map(-> $i { start { await supply { whenever Supply.interval(.001 * $i) { emit $i; done } } } }) }), $n * ($n + 1) div 2 };
law 'a start made in a sub, or in a block in a list of arguments, sees the dynamic variables of the caller', (5, 1, -3), -> $x {
    my $*E = $x;
    my sub plus { my $p = start { $*E + 1 }; return $p.result }
    my sub look { $*E }
    ('in a sub' => equal(plus(), $x + 1), 'in a block' => equal(await(do { start { look() } }), $x)) };

# Step by step: which handlers run, and what each is given.
sub told($p) { $p.status === Kept ?? "Kept {$p.result}" !! "Broken {$p.cause.message}" }
my @kinds = 'andthen ok', 'andthen dies', 'orelse ok', 'orelse dies', 'then ok', 'then dies';
my @chains = (['andthen ok', 'andthen ok', 'orelse dies', 'orelse ok', 'then ok'].item, 'keep'), (['andthen ok', 'andthen ok', 'orelse ok', 'orelse ok', 'then ok'].item, 'break'),
    (['andthen dies', 'andthen ok', 'orelse ok', 'orelse ok', 'then ok'].item, 'keep'), (['andthen ok', 'andthen dies', 'orelse dies', 'orelse ok', 'then ok'].item, 'keep'),
    |pairs-of(lists-of(@kinds, :max(6)), <keep break>, :n(80));
law 'each handler that runs is given the promise before it, with its status and its value or cause', @chains, -> @steps, $end {
    my $now = $end eq 'keep' ?? 'Kept 42' !! 'Broken something is wrong';
    my @want = "beside $now";
    for @steps.kv -> $i, $step {
        my ($how, $what) = $step.words;
        next if $how eq 'andthen' && $now.starts-with('Broken') || $how eq 'orelse' && $now.starts-with('Kept');
        @want.push: "$i $now";
        $now = $what eq 'ok' ?? "Kept v$i" !! "Broken d$i";
    }
    my sub run-it($early) {
        my $p = Promise.new;
        my $lock = Lock.new;
        my @got;
        my sub end-it { $end eq 'keep' ?? $p.keep(42) !! $p.break('something is wrong') }
        end-it() if $early;
        my $beside = $p.then({ my $t = told($_); $lock.protect({ @got.push: "beside $t" }) });
        my $q = $p;
        for @steps.kv -> $i, $step {
            my ($how, $what) = $step.words;
            $q = $q."$how"({ my $t = told($_); $lock.protect({ @got.push: "$i $t" }); $what eq 'ok' ?? "v$i" !! die "d$i" });
        }
        end-it() unless $early;
        await Promise.anyof(Promise.allof($q, $beside), Promise.in(5));
        ('handlers' => alike(@got.sort.List, @want.sort.List), 'end' => same-str(told($q), $now))
    }
    (|run-it(True), |run-it(False).map({ "later, {.key}" => .value })) };

done-laws;
