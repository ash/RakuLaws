# Laws behind roast/S32-io/io-handle.t, io-cathandle.t, lock.t, pipe.t, native-descriptor.t, open.t, other.t, slurp.t, seek.t, tell.t,
# out-buffering.t, chdir.t, chdir-process.t, dir.t, indir.t and mkdir_rmdir.t: a handle of one's own, what is closed when, descriptors,
# locks as another program sees them, pipes, and the current directory in threads and in other programs.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-handles-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $n = 0;
sub fresh() { $dir.add("p{ $n++ }") }
sub made($x) { my $f = fresh(); $f.spurt($x); $f }

# ---- a handle of one's own: whatever reads goes by its READ and EOF, whatever writes by its WRITE ----

my class Source is IO::Handle { has Buf[uint8] $.data; has Int $.most = 1_000_000; submethod TWEAK { self.encoding: 'utf8' }; method READ(\bytes) { $!data.splice: 0, bytes min $!most }; method EOF { ! $!data } }
my class Drain is IO::Handle { has Buf[uint8] $.data .= new; submethod TWEAK { self.encoding: 'utf8' }; method WRITE(Blob:D \data --> True) { $!data.append: data } }
my class Plain is IO::Handle { }
my @texts = ("I ♥ Raku\nprogramming", "one line\n", 'no end', "a\n\nb\n", "𝄞é x\ny z", |(^12).map({ (^(1 + rnd(4))).map({ (^(1 + rnd(5))).map({ one-of(<a bc ♥ Raku é 42>) }).join(' ') }).join("\n") })).List;
sub source($x) { Source.new(data => Buf[uint8].new($x.encode)) }
my %whole = slurp => (-> $h { $h.slurp }, -> $x { $x }), lines => (-> $h { $h.lines.Array.List }, -> $x { $x.lines.List }), words => (-> $h { $h.words.Array.List }, -> $x { $x.words.List }), split => (-> $h { $h.split(/ak/).Array.List }, -> $x { $x.split(/ak/).List }),
    comb => (-> $h { $h.comb(/:i <[A..Z]>/).Array.List }, -> $x { $x.comb(/:i <[A..Z]>/).List }), 'get, get' => (-> $h { { my @l; while ($_ = $h.get).defined { @l.push: $_ }; @l.List }() }, -> $x { $x.lines.List }), getc => (-> $h { ($h.getc xx 1000).grep(*.defined).join }, -> $x { $x }), readchars => (-> $h { $h.readchars(100_000) }, -> $x { $x }), read => (-> $h { $h.read(100_000).decode }, -> $x { $x });
law 'everything that reads reads a handle with a READ and an EOF of its own, to its end, and eof is false before and true after', (%whole.keys.sort.List X @texts).List, -> $how, $x { my (&ask, &want) := %whole{$how}; my $h = source($x); my $before = $h.eof; my $got = ask($h); my $after = $h.eof; ('read' => alike($got, want($x)), 'before' => $before === False, 'after' => $after === True) };
law 'a part of it is read, and the rest after that', (@texts X (1, 3, 5)).List, -> $x, $k { my $bytes = $x.encode; my &both = -> &part, $want, $end { my $h = source($x); my $got = part($h); my $eof = $h.eof; alike($got, $want) && ($eof === $end) };
    my $h = source($x); my $one = $h.readchars($k); my $e = $h.eof; my $two = $h.readchars(1000); my $l = source($x); my $line = $l.get; my $le = $l.eof; my $r = source($x); my $raw = $r.read($k); my $re = $r.eof; my $rest = $r.read(1000); my $c = source($x); my $five = ($c.getc xx $k).join; my $ce = $c.eof;
    ('readchars' => same-str($one, $x.substr(0, $k)) && same-str($two, $x.substr($k min $x.chars)) && $e === ($x.chars <= $k) && $h.eof === True, 'get' => same-str($line, $x.lines[0]) && $le === ($x.lines == 1), 'third get' => do { $l.get xx 10; $l.get === Nil && $l.eof === True },
     'read' => alike($raw.list.List, $bytes.head($k).List) && alike($rest.list.List, $bytes.skip($k).List) && $re === ($bytes.elems <= $k) && $r.eof === True, 'getc' => same-str($five, $x.comb.head($k).join) && $ce === ($x.chars <= $k)) };
law 'its nl-in is what its lines go by', @texts, -> $x { my $h = source($x); $h.nl-in = [<ak gra>]; my @want = $x.split([<ak gra>]); @want.pop if @want.tail eq ''; alike($h.lines.List, @want.List) && $h.eof === True };
law 'all that writes goes to a WRITE of its own, in order', (|strings(:n(10)), '♥', 'a b', '').unique.List, -> $s { my $h = Drain.new; $h.print: "1$s"; $h.printf: 'pri%s', "ntf$s"; $h.put: "2$s"; $h.say: my class { method gist { "3$s" } }.new; $h.spurt: "4$s"; $h.spurt: "5$s".encode; $h.write: "6$s".encode; $h.print-nl; $h.say: 1, 2; $h.put: 3, 4;
    alike($h.data.list.List, "1{$s}printf{$s}2$s\n3$s\n4{$s}5{$s}6$s\n12\n34\n".encode.list.List) };
law 'a class that is an IO::Handle begins as that does, and what is open takes new line ends', (Plain, Source, Drain), -> \T { my $h = T === Plain ?? Plain.new !! T === Source ?? Source.new(data => Buf[uint8].new) !! Drain.new; alike($h.nl-in, IO::Handle.new.nl-in) && alike($h.nl-in.List, ("\n", "\r\n")) && same-str($h.nl-out, "\n") && $h.chomp === True };
my @shown = (\(), ''), (\('foo'), 'foo'), (\(<a b c>), '(a b c)'), (\(1, 2, 3), '123'), (\((Mu, my class Foo { }, my class { method gist { 'I ♥ Raku' } }, 1, 2, [3, 5, ('foos',).Seq], %(<meow bar>), :42bar.Pair)), '((Mu) (Foo) I ♥ Raku 1 2 [3 5 (foos)] {meow => bar} bar => 42)');
law 'say of a handle: nothing, one thing, a list, several, types and objects, and then nl-out', (@shown X (Str, '', 'foos', '♥', "\n")).map({ (|.[0], .[1]) }).List, -> $args, $want, $nl { my $f = fresh(); my $h = $nl.defined ?? $f.open(:w, :nl-out($nl)) !! $f.open(:w); $h.say: |$args; $h.close; same-str($f.slurp, $want ~ ($nl // "\n")) };
law 'nl-in and encoding of an open handle: set to what is assigned, which the assignment also gives', ('42', ['a', 'b'], "\n", ''), -> $in { my $h = made('foo').open; my $said = ($h.nl-in = $in); my $now = $h.nl-in; my $a = $h.encoding('ascii'); my $b = $h.encoding; my \c = $h.encoding('bin'); my \d = $h.encoding; $h.close; alike($said, $in) && alike($now, $in) && $a eq 'ascii' && $b eq 'ascii' && c === Nil && d === Nil };

# ---- closing ----

law 'DESTROY closes a handle, and what it held is in the file', ('', 'pass', '♥' x 3000), -> $x { my $f = fresh(); my $h = $f.open(:w); $h.print($x); $h.DESTROY; $h.opened === False && same-str($f.slurp, $x) };
law 'DESTROY of the three standard handles leaves them open', ($*IN, $*OUT, $*ERR), -> $h { $h.DESTROY; $h.opened === True };
law 'DESTROY of a cat handle closes all it was given, and there is nothing to read after', (1, 2, 5, 26), -> $k { my @f = (^$k).map({ made("f$_") }).map({ $++ %% 2 ?? .open !! $_ }); my $cat = IO::CatHandle.new(@f); my $open = @f.grep(IO::Handle).grep(*.opened).elems; $cat.DESTROY; $open > 0 && equal(@f.grep(IO::Handle).grep(*.opened).elems, 0) && $cat.slurp === Nil };
law 'a loop over a handle goes round once, with the handle', ("a\nb\nc", ''), -> $x { my $h = made($x).open; my @got; for $h { @got.push: $_ }; my $ok = +@got == 1 && @got[0] === $h; $h.close; $ok };
law 'the type object of a special stream is the empty string', (IO::Special, IO::Special), -> $t { same-str((quietly $t.Str), '') };

# ---- descriptors ----

law 'an open file and the standard handles have descriptors, each its own', (1, 2, 4), -> $k { my @h = (^$k).map({ made('x').open }); my @d = ($*IN, $*OUT, $*ERR, |@h).map(*.native-descriptor); .close for @h; so(@d.all ~~ Int) && so(@d.all >= 0) && equal(@d.unique.elems, +@d) };
law 'a cat handle has the descriptor of the file being read, and none at the end', (('foo', 'bar', 'ber'), ('ab', 'c'), ('x',)), -> @c { my @h = @c.map({ made($_).open }); my $cat = IO::CatHandle.new(@h, made('meow')); my @want = @h.map(*.native-descriptor); my @got; for @c -> $x { $cat.read(1) ; @got.push: $cat.native-descriptor; $cat.read($x.chars - 1) if $x.chars > 1 }; $cat.read(1); my $own = $cat.native-descriptor ~~ Int; $cat.read(10_000); my $end = $cat.native-descriptor === Nil; $cat.close; alike(@got, @want) && $own && $end };
law 'a file locked, unlocked, locked and closed gives its descriptor back', (1, 5), -> $k { my $f = fresh(); my $first = $f.open(:w); my $d = $first.native-descriptor; $first.lock; $first.unlock; $first.lock; $first.close; my @d = (^$k).map({ my $h = $f.open(:w); my $e = $h.native-descriptor; $h.lock; $h.close; $e }); alike(@d, [$d xx $k]) };
law 'what is written is kept by a TTY-like handle for tell: after something was printed it is not at 0', ("# a line for tell\n",), -> $x { $*OUT.print($x); $*OUT.flush; $*OUT.tell != 0 };

# ---- locks: one program holds the file, another asks for it ----

my $asker = $dir.add('asker.raku');
$asker.spurt: q:to/END/;
    # Each line: a file, how to open it, how to lock it. The answer is what came of it, without waiting.
    for $*IN.lines { my ($file, $open, $shared) = .split('|'); my $h = $open eq 'r' ?? $file.IO.open(:r) !! $file.IO.open(:a); my \got = $h.lock(:non-blocking, :shared(?+$shared)); $*OUT.put(got ~~ Failure ?? "no {got.exception.^name}" !! got === True ?? 'yes' !! 'what'); $*OUT.flush; got.so; $h.close }
    END
my $other = Proc::Async.new(:w, $*EXECUTABLE, $asker); my $answers = Channel.new; $other.stdout.lines.tap: { $answers.send($_) }; my $done = $other.start;
END { if $other { $other.close-stdin; await Promise.anyof($done, Promise.in(5)) } }
sub asks($f, $open, $shared) { await $other.say("$f|$open|{+$shared}"); my $a = await Promise.anyof((my $p = start $answers.receive), Promise.in(20)); $p.status === Kept ?? $p.result !! 'no answer' }
my @held = ({ }, { :non-blocking }, { :!non-blocking }, { :!shared }, { :!shared, :non-blocking }, { :!shared, :!non-blocking }, { :shared }, { :shared, :non-blocking }, { :shared, :!non-blocking }).List;
law 'an exclusive lock keeps every other out, a shared one keeps out those that want to write, and unlock or close lets all in', (@held X ('unlock', 'close')).List, -> %o, $end { my $f = made('test'); my $shared = ?%o<shared>; my $h = $shared ?? $f.open(:r) !! $f.open(:rw); my $mine = $h.lock(|%o) === True; my $write = asks($f, 'a', False); my $read = asks($f, 'r', True); $h."$end"(); my $after = asks($f, 'a', False); my $after-read = asks($f, 'r', True); $h.close;
    ('held' => $mine, 'write' => same-str($write, 'no X::IO::Lock'), 'read' => same-str($read, $shared ?? 'yes' !! 'no X::IO::Lock'), 'after' => $after eq 'yes' && $after-read eq 'yes') };
law 'a handle opened to read takes no exclusive lock, one opened to write no shared one', @held, -> %o { my $f = made('test'); my $shared = ?%o<shared>; my $h = $shared ?? $f.open(:w) !! $f.open(:r); my \got = $h.lock(|%o); my $ok = got ~~ Failure && got.exception ~~ X::IO::Lock; got.so; $h.close; $ok };
law 'one that waits for a lock gets it when it is let go', ((True, False), (False, True)), -> $mine, $its { my $f = made('test'); my $h = $mine ?? $f.open(:r) !! $f.open(:a); $h.lock(:shared($mine)); my $p = Proc::Async.new($*EXECUTABLE, '-e', 'my ($f, $s) = @*ARGS; my $h = +$s ?? $f.IO.open(:r) !! $f.IO.open(:a); $*OUT.print("ready "); $*OUT.flush; $h.lock(:shared(?+$s)); print "DONE"', ~$f, ~+$its);
    my $out = ''; my $ready = Promise.new; $p.stdout.tap: { $out ~= $_; try $ready.keep if $out.contains('ready') }; my $end = $p.start; await Promise.anyof($ready, Promise.in(20)); sleep .3; my $waits = $out; $h.unlock; await Promise.anyof($end, Promise.in(20)); $h.close; same-str($waits.trim, 'ready') && same-str($out, 'ready DONE') };
law 'a cat handle locks the file being read; with no file, or at the end, it gives Nil', (1, 2, 3), -> $k { my @f = (^$k).map({ made("c$_") }); my $none = IO::CatHandle.new; my $cat = IO::CatHandle.new(@f); my @said; my $fails = 0; for @f -> $f { my \own = $cat.lock; $fails++ if own ~~ Failure && own.exception ~~ X::IO::Lock; own.so; @said.push: $cat.lock(:shared) === True, asks($f, 'a', False), asks($f, 'r', True); $cat.unlock; @said.push: asks($f, 'a', False); $cat.next-handle }; alike(@said, [|((True, 'no X::IO::Lock', 'yes', 'yes') xx $k).flat]) && equal($fails, $k) && $none.lock === Nil && $none.unlock === Nil && $cat.lock === Nil && $cat.unlock === Nil };

# ---- other programs, at the other end of a pipe ----

my @ends = ('1', '', 0), ('42.say', '42', 0), ('exit(1)', '', 1), ('exit(42)', '', 42), ('exit(say(42))', '42', 1);
law 'the pipe of a program: its lines, and its exit code from close', @ends, -> $code, $out, $exit { my $p = run($*EXECUTABLE, '-e', $code, :out, :!err); my $lines = $p.out.lines.join(''); my $ps = $p.out.close; ('Proc' => $p ~~ Proc && $p.out ~~ IO::Pipe && $p.out.proc === $p, 'close' => $ps === $p, 'lines' => same-str($lines, $out), 'exit' => equal($ps.exitcode, $exit) && ?$ps === ($exit == 0), 'no path' => $p.out.IO === IO::Path && $p.out.path === IO::Path && same-str((quietly $p.out.Str), '')) };
law 'a program at both ends of a pipe, and two in a row', ("foo\nbar\nbaz", "♥\n1\n2\n3"), -> $x { my @want = $x.lines.reverse; my $a = run($*EXECUTABLE, '-e', 'say join "\n", reverse lines', :in, :out); my $b = run($*EXECUTABLE, '-e', 'my @l = lines; .say for @l; note @l.elems', :in($a.out), :out, :err); $a.in.say: $x; $a.in.close; my $out = $b.out.slurp(:close); my $err = $b.err.slurp(:close); $a.out.close; same-str($out, @want.map({ "$_\n" }).join) && same-str($err, "{+@want}\n") };
law 'a binary pipe all ways, and a million bytes through it', ((^256).List.item, ('a'.ord xx 1_000_000).List.item), -> $bytes { my $p = run(:bin, :out, :err, :in, $*EXECUTABLE, '-e', 'my $b = $*IN.slurp(:bin, :close); $*ERR.write($b.subbuf(0, 3)); $*OUT.write($b)'); my $b = Blob.new($bytes.list); my $w = start { $p.in.write: $b; $p.in.close }; my $out = $p.out.slurp(:close, :bin); await $w; my $err = $p.err.slurp(:close, :bin); $out eqv Buf[uint8].new($b) && alike($err.list.List, $bytes.head(3).List) };
law 'output and errors merged into a handle, in order', ("stderr out\n",), -> $x { my $f = fresh(); my $out = $f.open(:w); run($*EXECUTABLE, '-e', '$*ERR.say: "stderr out"; $*OUT.say: "stdout out"', :$out, :merge); $out.close; same-str($f.slurp, "stderr out\nstdout out\n") };
law 'the errors of a program that cannot be run can be read and closed', (<blah blah blah>.List.item, <no-such-program-here>.List.item), -> $args { my $e = run(:err, $*EXECUTABLE, |$args).err.slurp(:close); $e ~~ Str && $e.chars > 0 };
# What several small programs say, each of its own, asked of one engine
my ($foo, $bar, $ber) = <foo bar ber>.map({ made($_) }); my $late = fresh();
my @programs = ('print slurp', [$foo, $bar, $ber], 'foobarber'), ('$*ARGFILES.encoding: Nil; say slurp.decode', [$foo, $bar, $ber], "foobarber\n"), ("indir '.', \{;}; print 'ok'", [], 'ok'), ('my $fh = @*ARGS[0].IO.open(:w, :out-buffer(5000)); $fh.print: "pass"; $fh.print: "-pass2"; print "pass"', [$late], 'pass'), ('say prompt "FOO"', [], "FOObar\n"),
    ('&*chdir(IO::Path.new(".", :CWD(@*ARGS[0]))); .basename.say for dir; say IO::Path.new(".").resolve eq @*ARGS[0]', [do { my $d = $dir.add('there'); $d.mkdir; $d.add('pass1').spurt('pass1'); $d }], "pass1\nTrue\n"), ('&*chdir(@*ARGS[0]); my $p = run("pwd", :out); print $p.out.slurp(:close)', [$dir.add('there')], "$dir/there\n"), ('my $p = run("pwd", :out, :cwd(@*ARGS[0])); print $p.out.slurp(:close)', [$dir.add('there')], "$dir/there\n");
law 'a small program: slurp of the files named, an indir that warns of nothing, a file closed at its end, a prompt, the directory changed for what it starts', @programs, -> $code, @args, $want { my $p = run($*EXECUTABLE, '-e', $code, |@args.map(~*), :in, :out, :err); $p.in.say('bar'); $p.in.close; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('out' => same-str($out, $want), 'err' => same-str($err, ''), 'status' => equal($p.exitcode, 0), 'late' => !@args || @args[0] !=== $late || same-str($late.slurp, 'pass-pass2')) };

# ---- the current directory ----

law 'the directory changed by &*chdir is that of the programs started after', ('there',), -> $d { my $was = $*CWD; my $ok; { temp $*CWD; &*chdir($dir.add($d)); $ok = same-str(qx{pwd}.chomp.IO.resolve.Str, "$dir/$d") && same-str($*CWD.Str, "$dir/$d"); &*chdir($was) }; $ok };
law 'indir in other threads at once: each has its own directory, none sees that of another, and none outside changes', (1, 50, 300), -> $k { my $out = $dir; my @inner = (^$k).map({ $dir.add("i$_") }); my $bad = 0; my @p = @inner.kv.map(-> $i, $to { my $*CWD = $i; my $p = start indir :!d, $to, { my $seen = $*CWD.Str eq $to.Str; $*CWD = 42; $seen ?? $i !! -1 }; $bad++ unless $*CWD eq $i; $p }); my @got = await @p; equal($bad, 0) && alike(@got.List, (^$k).List) };
law 'indir in a thread: its block is there while the directory outside stays, and its value comes back', ('there', 'i0'), -> $d { temp $*CWD = $dir; $dir.add($d).mkdir; my $here = $*CWD; my $there = $dir.add($d); my $go = Promise.new; my $in = Promise.new; my $seen; my $p = start { indir $there, { $seen = $*CWD.Str; $in.keep; await $go; $*CWD = $dir.add('elsewhere'); 42 } }; await $in; my $during = $*CWD === $here; $go.keep; (await $p) === 42 && $during && $*CWD === $here && same-str($seen, $there.Str) };
law 'a :test of dir is asked with $*CWD in the directory that is read, for every name there', ('there',), -> $d { my $at = $dir.add($d); my @seen; my @got = dir(IO::Path.new($at, :CWD($at)), :test{ @seen.push: (~$_, ~$*CWD); $_ eq 'pass1' }); alike(@seen.map(*[0]).sort.List, ('.', '..', 'pass1')) && so(@seen.map({ .[1].IO.resolve.Str eq $at.Str }).all) && equal(+@got, 1) };
law 'dir of the root: no path begins with two slashes', ('/', '/'.IO), -> $r { my @d = dir $r; ?@d && !@d.grep(*.Str.starts-with('//')) && so(@d.map({ .Str eq "/{.basename}" }).all) };
law 'mkdir of the root, again and again, harms nothing', ('/',), -> $r { for ^5 { my \m = $r.IO.mkdir; m.so }; $r.IO.d };
law 'chdir with nothing to go to does not compile, or dies', ('chdir()', ' chdir() ', 'chdir'), -> $code { my $was = $*CWD; my $dies = throws-a({ EVAL $code }); $dies && $*CWD === $was };
law 'signal takes signals one by one and in lists, in any order', (-> $a, $b { signal($a, $b) }, -> $a, $b { signal($a, ($b,)) }, -> $a, $b { signal(($a,), $b) }, -> $a, $b { signal(($a, $b)) }), -> &make { my @known = Signal::.values.grep({ $_ ~~ Signal && .value > 0 }).sort(*.value); my $s = make(@known.head, @known.tail); $s ~~ Supply };
law 'a socket takes no family that is not one of ProtocolFamily', ((0 .. 200).grep(ProtocolFamily.^enum_value_list.none).head(5).List, (1000, 99999)).flat.List, -> $family { throws-a({ my $s = IO::Socket::INET.new(:localhost<127.0.0.1>, :0localport, :$family); $s.close }) };
law 'note of one thing, of several, of an array and of a list in a scalar', (('basic form', \('basic form')), ('multiple params', \('multiple', ' ', 'params')), ('[array of params]', \(["array", "of", "params"])), ('(stringify args)', \(<stringify args>.List.item)), ('Noted', \())), -> $want, $args { my $f = fresh(); { my $*ERR = $f.open(:w); note |$args; $*ERR.close }; same-str($f.slurp, "$want\n") };

done-laws;
