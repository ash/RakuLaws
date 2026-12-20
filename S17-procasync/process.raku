# Laws behind roast/S17-procasync/basic.t, bind-handles.t, nonexistent.t and kill.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

sub child(Str $code, *@args, *%how) { Proc::Async.new($*EXECUTABLE, '-e', $code, |@args, |%how) }
sub settled($p) { await Promise.anyof($p, Promise.in(10)) unless $p; $p.status }

# Before a process has started. None of these starts one.
law 'a process that has not started cannot be told anything', (('print', \('x')), ('say', \('x')), ('write', \(Buf.new(0))), ('close-stdin', \()), ('kill', \())), -> $name, $args {
    my $proc = child('exit', :w);
    my $e = exception-of { $proc."$name"(|$args) };
    ('type' => $e ~~ X::Proc::Async::MustBeStarted, 'method' => same-str($e.?method // '', $name)) };
law 'a stream is characters or bytes, not both', (<stdout stderr> X (True, False)).list, -> $handle, $bin {
    my $proc = child('exit');
    $bin ?? $proc."$handle"(:bin) !! $proc."$handle"();
    my $e = exception-of { $bin ?? $proc."$handle"() !! $proc."$handle"(:bin) };
    ('type' => $e ~~ X::Proc::Async::CharsOrBytes, 'handle' => same-str($e.?handle // '', $handle)) };
law 'Supply excludes stdout and stderr',       (<stdout stderr> X (True, False)).list, -> $handle, $first {
    my $proc = child('exit');
    my @calls = $first ?? ('Supply', $handle) !! ($handle, 'Supply');
    $proc."@calls[0]"();
    throws-a { $proc."@calls[1]"() }, X::Proc::Async::SupplyOrStd };
law 'a handle that is bound cannot be tapped, nor the other way round', (<stdout stderr> X <itself Supply> X (True, False)).list, -> $handle, $other, $bind-first {
    my $proc = child('exit');
    my &bind = { $proc."bind-$handle"($*ERR) };
    my &use  = { $other eq 'Supply' ?? $proc.Supply !! $proc."$handle"() };
    $bind-first ?? bind() !! use();
    my $e = exception-of { $bind-first ?? use() !! bind() };
    ('type' => $e ~~ X::Proc::Async::BindOrUse, 'handle' => same-str($e.?handle // '', $handle)) };
law 'stdin is written to or bound, not both',  [1], -> $ { throws-a { child('exit', :w).bind-stdin($*IN) }, X::Proc::Async::BindOrUse };
law 'command is what it was made with',        (('a',), ('a', 'b c', ''), ('x', '-e', '1')), -> @args {
    ('listed' => alike(Proc::Async.new(@args).command.List, @args.List), 'apart' => alike(Proc::Async.new(|@args).command.List, @args.List)) };
law 'w says whether it was opened for writing', (True, False), -> $w { same ?child('exit', :$w).w, $w };

# One process for each of these.
law 'a process starts once, and has a number', [1], -> $ {
    my $proc = child('exit');
    my $before = $proc.started;
    my $end = $proc.start;
    my $again = throws-a { $proc.start }, X::Proc::Async::AlreadyStarted;
    my $pid = in-time { await $proc.pid };
    my $status = settled($end);
    ('before' => same(?$before, False), 'after' => same(?$proc.started, True), 'again' => $again, 'pid' => $pid ~~ Int && $pid > 0 && $pid != $*PID,
     'end' => same($status, Kept), 'ready' => same($proc.ready.status, Kept), 'ready with the pid' => equal($proc.ready.result, $pid)) };
law 'what was not asked for before the start cannot be had after', [1], -> $ {
    my $proc = child('exit');
    my $end = $proc.start;
    my @errors = <print say>.map(-> $m { $m => throws-a { $proc."$m"('x') }, X::Proc::Async::OpenForWriting }).eager;
    @errors.push: 'write' => throws-a({ $proc.write(Buf.new(0)) }, X::Proc::Async::OpenForWriting);
    @errors.push: $_ => throws-a({ $proc."$_"().tap }, X::Proc::Async::TapBeforeSpawn) for <stdout stderr>;
    settled($end);
    @errors.List };

law 'a program that does not exist breaks every promise', <no-such-program-a no/such/program-b>, -> $name {
    my $proc = Proc::Async.new($name, :w);
    my ($out, $err) = $proc.stdout, $proc.stderr;
    my $end = $proc.start;
    ('start' => same(settled($end), Broken), 'ready' => same(settled($proc.ready), Broken), 'X::OS' => $proc.ready.cause ~~ X::OS,
     'close-stdin' => same($proc.close-stdin, True),
     'stdout' => throws-a({ in-time { react { whenever $out { ; } } } }), 'stderr' => throws-a({ in-time { react { whenever $err { ; } } } })) };
law 'writing to a program that does not exist breaks the promise', <no-such-program-a no/such/program-b x-no-such-program-c>, -> $name {
    # The write races with the news that there is no program. Rakudo keeps five of six such promises, Raku++ one in a thousand:
    # forty writes and a limit between the two give one answer each time. The last law of this file writes after that news.
    my @ended = (^40).map({
        my $proc = Proc::Async.new($name, :w);
        $proc.stdout; $proc.stderr;
        my $end = $proc.start;
        my $status = settled($proc.write(Buf.new(12, 42)));
        settled($end);
        $status }).eager;
    ('broken, of forty' => @ended.grep(Broken).elems > 30) };

law 'bound files take the place of the streams', (('first line', 'second line'),), -> @lines {
    my $dir = $*TMPDIR.add("laws-bind-$*PID");
    $dir.mkdir;
    LEAVE { .unlink for $dir.dir; $dir.rmdir }
    $dir.add('in').spurt: @lines.map(* ~ "\n").join;
    my $proc = child('note $*IN.get; say $*IN.get');
    my ($in, $out, $err) = $dir.add('in').open(:r), $dir.add('out').open(:w), $dir.add('err').open(:w);
    $proc.bind-stdin($in); $proc.bind-stdout($out); $proc.bind-stderr($err);
    my $status = settled($proc.start);
    .close for $in, $out, $err;
    ('end' => same($status, Kept), 'stdout' => same-str($dir.add('out').slurp, "@lines[1]\n"), 'stderr' => same-str($dir.add('err').slurp, "@lines[0]\n")) };
law 'the output of one process can be the input of another', <stdout stderr>, -> $handle {
    my $one = child('for ^50 { ' ~ ($handle eq 'stdout' ?? 'say' !! 'note') ~ ' "line $_" }');
    my $two = child('print $*IN.slurp.uc');
    $two.bind-stdin($one."$handle"());
    my $got = '';
    $two.stdout.tap: { $got ~= $_ };
    my $status = settled(Promise.allof($one.start, $two.start));
    ('end' => same($status, Kept), 'output' => same-str($got, (^50).map({ "LINE $_\n" }).join)) };

# The child says when it is ready to be killed, and would end by itself in 20 seconds.
sub killed($code, &kill) {
    my $proc = child($code);
    my ($result, $said);
    in-time { react {
        whenever $proc.stdout.lines { when 'ready' { kill($proc) }; default { $said = $_ } }
        # A Proc that failed throws when it is sunk, so it must not be the value of the block.
        whenever $proc.start { $result = $_; Nil }
    } };
    $result, $said
}
my $sleeper = 'say "ready"; $*OUT.flush; sleep 20';
law 'a process that is killed has the signal in its Proc', (SIGTERM, SIGKILL, SIGHUP), -> $signal { equal killed($sleeper, *.kill($signal))[0].signal, +$signal };
law 'a signal can be given by name or number, and is SIGHUP otherwise', ((\('TERM'), SIGTERM), (\(SIGKILL.value), SIGKILL), (\(), SIGHUP)), -> $args, $signal {
    equal killed($sleeper, *.kill(|$args))[0].signal, +$signal };
law 'a process can take the signal and go on', [SIGINT], -> $signal {
    my ($proc, $said) = killed('signal(SIGINT).tap: { say "got $_"; exit 3 }; ' ~ $sleeper, *.kill($signal));
    ('said' => same-str($said // '', 'got SIGINT'), 'exitcode' => equal($proc.exitcode, 3), 'signal' => equal($proc.signal, 0)) };

law 'one line from the output of a process is got by another', <stdout stderr>, -> $handle {
    my $one = child(($handle eq 'stdout' ?? 'say' !! 'note') ~ ' "plumbed together"');
    my $two = child('$*IN.get.uc.say');
    $two.bind-stdin($one."$handle"());
    my $got = '';
    in-time { react { whenever $two.stdout { $got ~= $_ }; whenever Promise.allof($one.start, $two.start) { ; } } };
    same-str $got, "PLUMBED TOGETHER\n" };

# Here too Rakudo keeps a promise now and then, one in three hundred, so the limit is below ten.
law 'once the start has failed, what is written breaks too', (<write print say> X <no-such-program-a no/such/program-b x-no-such-program-c>).List, -> ($how, $name) {
    my @ended = (^10).map({
        my $proc = Proc::Async.new($name, :w);
        $proc.stdout; $proc.stderr;
        settled($proc.start);
        settled($proc."$how"($how eq 'write' ?? Buf.new(12, 42) !! 'a text')) }).eager;
    ('broken, of ten' => @ended.grep(Broken).elems > 6) };

done-laws;
