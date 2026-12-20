# Laws behind roast/S32-io/IO-Socket-INET.t, IO-Socket-INET-UNIX.t, socket-recv-vs-read.t, socket-accept-and-working-threads.t and
# socket-host-port-split.t: sockets that wait. Both ends are in this program, on 127.0.0.1 and a port the system picks, or on a path of our own.
# Every conversation has a limit of time, so that an end that never answers breaks the law and does not hang the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rlsock-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $fresh = 0;

my $late = 0;
# What the block gives, if it ends in time; after some that did not, the others are given less, but those with much to do never less than they ask for.
sub limit($least = 0) { max $least, $late > 20 ?? 0.2 !! $late > 2 ?? 0.5 !! 5 }
sub in-time(&do, :$least = 0) { my $p = start do(); await Promise.anyof($p, Promise.in(limit($least))); if $p.status ~~ Planned { $late++; die 'not done in time' }; $p.result }
# Closing has its limit too: where a thread still waits for a socket, closing it may wait as well.
sub shut(*@s) { my $p = start { for @s { (try .close).so if .defined } }; await Promise.anyof($p, Promise.in(min 1, limit)) }
sub listener(*%o) { IO::Socket::INET.new(:localhost<127.0.0.1>, :localport(0), :listen, |%o) }
# Both ends of one connection, given to the block: the one that connected, the one that was accepted.
sub both(&do, *%o) { my ($l, $c, $a); LEAVE shut($c, $a, $l); in-time({ $l = listener(); $c = IO::Socket::INET.new(:host<127.0.0.1>, :port($l.localport), |%o); $a = $l.accept; do($c, $a) }) }
# The port was free a moment ago, and nobody listens there.
sub free-port() { my $l = listener(); my $p = $l.localport; $l.close; $p }
sub bytes($b) { $b.list.List }

my @signs = flat '0' .. '9', 'a' .. 'z', ' ', 'é', '♥', 'ж', '𝄞', "x\x[323]", chr(0xA001), chr(0xA002);
my @roast = flat '0' .. '9', 'a' .. 'z';
# Texts as lists of characters, each of them one character also when it stands beside another.
my @texts = ([@roast].item, [|@roast, chr(0xA001), chr(0xA002)].item, ['x' xx 4].item, ['♥'].item, ["Hello, world!".comb].item, ["Don't hang up".comb].item, |(^25).map({ [(^(1 + rnd(60))).map({ one-of(@signs) })].item }).eager).List;
my @blobs = (Buf[uint8].new(^256), Buf[uint8].new((^4000).map({ rnd(256) })), Buf[uint8].new(0), Buf[uint8].new(13, 10, 0, 255, 254), |(^12).map({ Buf[uint8].new((^(1 + rnd(3000))).map({ rnd(256) })) }).eager).List;

# ---- what is sent arrives ----

law 'a text sent by either end is received whole by the other, and may be sent back', @texts, -> @t { my $x = @t.join; both -> $c, $a { my $said = $c.print($x); my $got = $a.recv; my $more = $a.print($got ~ '!'); ('True' => $said === True && $more === True, 'there' => same-str($got, $x), 'chars' => equal($got.chars, +@t), 'back' => same-str($c.recv, $x ~ '!')) } };
law 'bytes written arrive as they were, and as a Buf of uint8', @blobs, -> $b { both -> $c, $a { my $r = $a.write($b); my $got = $c.read($b.elems); $c.write($b); ('True' => $r === True, 'bytes' => alike(bytes($got), bytes($b)), 'type' => alike($got, $b), 'the other way' => alike(bytes($a.read($b.elems)), bytes($b))) } };
law 'when the other end has read all and closed, there is nothing to receive, asked in any way, and again', (@texts.head(6) X (-> $c { $c.recv eq '' }, -> $c { $c.recv(5) eq '' }, -> $c { $c.recv(:bin).elems == 0 }, -> $c { $c.read(5).elems == 0 }, -> $c { !$c.get.defined }, -> $c { $c.lines.elems == 0 })).map({ (.[0], .[1]) }).List, -> @t, &nothing { my $x = @t.join; both -> $c, $a { $c.print($x); my $got = $a.read($x.encode.elems); $a.close; ('read' => same-str($got.decode, $x), 'nothing' => so(nothing($c)), 'again' => so(nothing($c)), 'false' => !$c.recv) } };
law 'a megabyte written by one thread and read by another, in pieces that end anywhere', (1, 100_000, 1_000_000), -> $n { my $b = Buf[uint8].new((^$n).map({ $_ * 7 % 251 })); both -> $c, $a { my $w = start { $a.write($b); $a.close; True }; my $got = Buf[uint8].new; while $c.recv(50_000, :bin) -> $piece { $got.append($piece) }; ('all' => equal($got.elems, $n), 'the same' => $got eqv $b, 'written' => await($w)) } };

# ---- recv(n) and read(n) ----

# The sizes cut the text; the last piece takes what is left.
sub cut(@t, @sizes) { my $at = 0; my @p; for @sizes -> $k { last if $at >= @t; @p.push(@t[$at ..^ ($at + $k min +@t)].List); $at += $k }; @p.List }
my @cuts = (([|@roast, chr(0xA001), chr(0xA002)].item, (7, 3, 26, 1, 1)), ([@roast].item, (7, 3, 26)), (['x' xx 4].item, (1, 1, 1, 1)), |@texts.map(-> @t { (@t.item, (^30).map({ 1 + rnd(12) }).eager.List) })).List;
law 'recv(n) takes the next n characters and leaves the others for the next one', @cuts, -> @t, @sizes { both -> $c, $a { $a.print(@t.join); $a.close; my @want = cut(@t, @sizes); my @got = @want.map({ $c.recv(.elems) }).eager; ('pieces' => alike(@got.List, @want.map(*.join).List), 'chars' => alike(@got.map(*.chars).List, @want.map(*.elems).List)) } };
law 'recv(n) and recv(n, :bin) take turns on one text', @cuts.map(-> ($t, $s) { ([$t.grep({ .encode.elems == 1 })].item, $s) }).grep({ .[0].elems }).List, -> @t, @sizes { both -> $c, $a { $a.print(@t.join); $a.close; my @want = cut(@t, @sizes); my @got = @want.kv.map(-> $i, $p { $i %% 2 ?? $c.recv($p.elems) !! $c.recv($p.elems, :bin).decode }).eager; alike(@got.List, @want.map(*.join).List) } };
law 'recv(n, :bin) until it gives none: no piece is longer than n, and together they are all', (@blobs X (1000, 7, 4096)).grep({ .[0].elems / .[1] < 600 }).map({ (.[0], .[1]) }).List, -> $b, $n { both -> $c, $a { $a.write($b); $a.close; my $all = Buf.new; my @sizes; while my $piece = $c.recv($n, :bin) { @sizes.push($piece.elems); $all ~= $piece }; ('all' => alike(bytes($all), bytes($b)), 'sizes' => !@sizes.grep({ !(1 <= $_ <= $n) }), 'then' => equal($c.recv($n, :bin).elems, 0)) } };
law 'read(n) gives n bytes as long as there are so many, also one by one, and then what is left', (|(@blobs X (1000, 333, 4096)).map({ (.[0], .[1]) }), (Buf[uint8].new('xxxx'.encode), 1), (Buf[uint8].new(^256), 1)).List, -> $b, $n { both -> $c, $a { $a.write($b); $a.close; my @b = $b.list; my @want = (^(@b / $n).ceiling).map({ @b[$_ * $n ..^ (($_ + 1) * $n min +@b)].List }); my @got = @want.map({ bytes($c.read($n)) }).eager; ('pieces' => alike(@got.List, @want.List), 'then' => equal($c.read($n).elems, 0)) } };
law 'read waits for all it was asked for, over several prints', ((4, 4096), (2, 10), (30, 100)), -> $k, $n { both -> $c, $a { $a.print($_ % 10 x $n) for ^$k; my $got = $c.read($k * $n); ('how many' => equal($got.bytes, $k * $n), 'first' => same-str($got[0].chr, '0'), 'last' => same-str($got[*-1].chr, ~(($k - 1) % 10)), 'all' => same-str($got.decode('ascii'), (^$k).map({ $_ % 10 x $n }).join)) } };

my @two = (('first thing', 'another thing'), ('a', 'b'), ('♥♥', 'été ж'), |(^6).map({ ((^(1 + rnd(15))).map({ one-of(@signs) }).join, (^(2 + rnd(15))).map({ one-of(@signs) }).join) }).eager).List;
my @asks = (('recv', -> $c { $c.recv }, Inf), ('recv(Inf)', -> $c { $c.recv(Inf) }, Inf), ('recv(20)', -> $c { $c.recv(20) }, 20), ('recv(2)', -> $c { $c.recv(2) }, 2)).List;
law 'recv gives what is there and does not wait for more; the number is the most it gives', (@two X @asks).map({ (|.[0], |.[1]) }).List, -> $x, $y, $, &ask, $most { both -> $c, $a { $a.print($x); my $first = $c.recv(20); $a.print($y); ('first' => same-str($first, $x), 'rest' => same-str(ask($c), $most == Inf ?? $y !! $y.substr(0, $most))) } };
law 'and so with bytes', (@two X (('recv', -> $c { $c.recv(:bin) }, 1000), ('recv(Inf)', -> $c { $c.recv(Inf, :bin) }, 1000), ('recv(100)', -> $c { $c.recv(100, :bin) }, 100), ('recv(2)', -> $c { $c.recv(2, :bin) }, 2))).map({ (|.[0], |.[1]) }).List, -> $x, $y, $, &ask, $most { both -> $c, $a { $a.print($x); my $first = $c.recv(100, :bin); $a.print($y); ('first' => same-str($first.decode, $x), 'rest' => alike(bytes(ask($c)), bytes($y.encode).head($most).List)) } };
law 'read(n) does not end before it has n bytes, or the other end closes', (('first thing', 'another thing', 20), ('abc', 'defgh', 5), ('x' x 10, 'y' x 100, 50)), -> $x, $y, $n { both -> $c, $a { $a.print($x); my $p = start { my $one = $c.read($n); my $two = $c.read(1000); ($one.decode('ascii'), $two.decode('ascii')) }; await Promise.anyof($p, Promise.in(0.1)); my $waits = $p.status === Planned; $a.print($y); $a.close; my @got = |await $p; ('waits' => $waits, 'first' => same-str(@got[0], ($x ~ $y).substr(0, $n)), 'what is left' => same-str(@got[1], ($x ~ $y).substr($n))) } };

# ---- lines ----

my @words = ("'Twas brillig, and the slithy toves", 'Did gyre and gimble in the wabe;', 'All mimsy were the borogoves,', 'And the mome raths outgrabe', '', 'one', 'a b', 'é♥ж', '𝄞').List;
sub some-lines($max) { (^(1 + rnd($max))).map({ one-of(@words) }).eager.List }
law 'get gives line after line without its end, \n or \r\n, and then nothing', (@words.head(4).List, |(^20).map({ some-lines(6) }).eager).map({ ($_, (^10).map({ one-of(("\n", "\r\n")) }).eager.List) }).List, -> @l, @ends { both -> $c, $a { $a.print("@l[$_]@ends[$_]") for ^@l; $a.close; my @got = @l.map({ $c.get }).eager; my $then = $c.get; ('lines' => alike(@got.List, @l.List), 'chars' => alike(@got.map(*.encode.elems).List, @l.map(*.encode.elems).List), 'then' => !$then.defined) } };
law 'the last line needs no end', (^12).map({ (some-lines(4), one-of(<x yz ♥>)) }).eager.List, -> @l, $last { both -> $c, $a { $a.print(@l.map({ "$_\n" }).join ~ $last); $a.close; alike((^(@l + 1)).map({ $c.get }).eager.List, (|@l, $last)) && !$c.get.defined } };
my @seps = ("\n", "\r\n", '.', '!', '|', 'END', '♥').List;
my @verse = ("'Twas brillig, and the slithy toves", "\n"), ('Did gyre and gimble in the wabe;', "\n"), ('All mimsy were the borogoves,', "\r\n"), ('And the mome raths outgrabe', '.'), ('O frabjous day', '!'), (' Callooh', '!'), (' Callay', '!');
law 'nl-in says where a line ends; it may be set before the first get and before every other', (@verse.List, ((('All mimsy were the borogoves,', "\r\n"), ('And the mome raths outgrabe.', "\r\n"))), |(^25).map({ (^(1 + rnd(6))).map({ (one-of(('one', 'a b', 'é', 'x,y', '')), one-of(@seps)) }).eager.List }).eager).List, -> @p { both -> $c, $a { $a.print(@p.map(*.join).join); $a.close; my @got; for @p -> ($, $end) { $c.nl-in = $end; @got.push($c.get) }; ('lines' => alike(@got.List, @p.map(*[0]).List), 'then' => !$c.get.defined) } };
law 'the last one without its end, and nl-in a list of several', (^12).map({ ((^(1 + rnd(5))).map({ (one-of(('one', 'a b', 'é')), one-of(('.', '!', '|'))) }).eager.List) }).eager.List, -> @p { both -> $c, $a { $a.print(@p.map(*.join).join ~ 'the end'); $a.close; $c.nl-in = ('.', '!', '|'); alike((^(@p + 1)).map({ $c.get }).eager.List, (|@p.map(*[0]), 'the end')) } };
law 'a line may end with the same character twice', (('a', 'b'), ('a', 'b', 'c'), ('é', '', 'x')).map({ |(($_, '♥♥'), ($_, '--')) }).List, -> @l, $end { both -> $c, $a { $a.print(@l.map(* ~ $end).join); $a.close; $c.nl-in = $end; alike(@l.map({ $c.get }).eager.List, @l.List) && !$c.get.defined } };
law 'nl-in and nl-out say what they were given', ("\n", "\r\n", '!', 'END'), -> $x { both -> $c, $a { my $plain = $c.nl-out; $c.nl-in = $x; $c.nl-out = $x; ('nl-in' => same-str($c.nl-in, $x), 'nl-out' => same-str($c.nl-out, $x), 'at first' => same-str($plain, "\n")) } };
law 'lines gives them all and ends when the other end has closed', (("foo\nbar\r\nmeows\n", <foo bar meows>), ('', ()), ("\n\n", ('', '')), ("a\nb", <a b>), |(^12).map({ my @l = some-lines(8); (@l.map({ $_ ~ one-of(("\n", "\r\n")) }).join, @l.List) }).eager).List, -> $x, @want { both -> $c, $a { $a.print($x); $a.close; my @got = $c.lines.head(100); alike(@got.List, @want.List) } };
law 'put adds nl-out, a new line if it is not told another', (@words X ("\n", "\r\n", '', '--')).map({ (.[0], .[1]) }).List, -> $x, $end { both -> $c, $a { $a.nl-out = $end unless $end eq "\n"; my $r = $a.put($x); $a.close; my $got = ''; while $c.recv -> $p { $got ~= $p }; $r === True && same-str($got, $x ~ $end) } };

# ---- encodings ----

# The bytes of each letter, written down.
my %bytes = 'utf8' => (Ö => (0xC3, 0x96), é => (0xC3, 0xA9), l => (0x6C,), '1' => (0x31,)).Map, 'latin-1' => (Ö => (0xD6,), é => (0xE9,), l => (0x6C,), '1' => (0x31,)).Map;
law 'a socket with an encoding prints and receives in it; the other end sees the bytes', (%bytes.keys.sort X (<Ö l>, <l>, <Ö>, <é 1 Ö l é>, |(^8).map({ (^(1 + rnd(20))).map({ one-of(<Ö é l 1>) }).eager.List }).eager)).map({ (.[0], .[1].List) }).List, -> $enc, @t { my @b = @t.map({ |%bytes{$enc}{$_} }); both :encoding($enc), -> $c, $a { $c.print(@t.join); my $sent = $a.read(+@b); $a.write(Blob.new(@b)); my $got = $c.recv; ('sent' => alike(bytes($sent), @b.List), 'received' => same-str($got, @t.join)) } };

# ---- addresses, and ways to make one ----

my @makers = (('new', -> { listener() }, -> $p { IO::Socket::INET.new(:host<127.0.0.1>, :port($p)) }), ('listen and connect', -> { IO::Socket::INET.listen('127.0.0.1', 0) }, -> $p { IO::Socket::INET.connect('127.0.0.1', $p) }),
    (':!listen', -> { listener() }, -> $p { IO::Socket::INET.new(:!listen, :host<127.0.0.1>, :port($p)) }), ('host:port', -> { IO::Socket::INET.new(:localhost<127.0.0.1:0>, :listen) }, -> $p { IO::Socket::INET.new(:host("127.0.0.1:$p")) }),
    ('host:port, PF_INET', -> { IO::Socket::INET.new(:localhost<127.0.0.1:0>, :listen, :family(PF_INET)) }, -> $p { IO::Socket::INET.new(:host("127.0.0.1:$p"), :family(PF_INET)) }), ('PF_INET', -> { IO::Socket::INET.listen('127.0.0.1', 0, :family(PF_INET)) }, -> $p { IO::Socket::INET.connect('127.0.0.1', $p, :family(PF_INET)) })).List;
law 'each way to make the two ends: they know their address and port, and talk', (@makers X ("Don't hang up", 'Test passed')).map({ (|.[0], .[1]) }).List, -> $, &server, &client, $x { my ($l, $c, $a); LEAVE shut($c, $a, $l); in-time({ $l = server(); my $port = $l.localport; $c = client($port); $a = $l.accept; $c.print("$x\n"); my $got = $a.get; $a.print($got ~ "\n");
    ('port' => 1024 <= $port <= 65535, 'localhost' => same-str($l.localhost, '127.0.0.1'), 'host' => same-str($c.host, '127.0.0.1'), 'its port' => equal($c.port, $port), 'there' => same-str($got, $x), 'and back' => same-str($c.get, $x)) }) };
law 'a port given with the host is the port that is dialled, and one beside it goes first', (1, 2), -> $ { my ($l, $c, $a); LEAVE shut($c, $a, $l); in-time({ $l = listener(); my $p = $l.localport; $c = IO::Socket::INET.new(:host("127.0.0.1:1"), :port($p)); $a = $l.accept; $c.print('here'); same-str($a.recv, 'here') }) };
law 'listeners at once have ports of their own, and each gets its own client', (2, 10), -> $k { my (@l, @c, @a); LEAVE shut(|@c, |@a, |@l); in-time({ @l = (^$k).map({ listener() }); @c = @l.map({ IO::Socket::INET.new(:host<127.0.0.1>, :port(.localport)) }); .value.print("to {.key}") for @c.pairs.reverse; @a = @l.map({ .accept }); ('ports' => equal(@l.map(*.localport).unique.elems, $k), 'each' => alike(@a.map(*.recv).List, (^$k).map({ "to $_" }).List)) }) };

# ---- several clients, and threads ----

my class Dummy { has ($.a, $.b, $.c, $.d, $.e) }
law 'clients one after another are answered, each with its own words, while work goes on in other threads', ((5, "Don't hang up", 3000), (20, 'again', 100)), -> $k, $x, $work { my $l = listener(); my @open; LEAVE shut(|@open, $l); in-time(:least(3), { my $done = Channel.new; my $server = start { for ^$k { my $a = $l.accept; @open.push($a); while my $b = $a.recv(:bin) { $a.write($b); start { Dummy.new(:1a, :2b, :3c, :4d, :5e) for ^$work; $done.send('ok') } }; $a.close }; True };
    my @got = (^$k).map({ my $c = IO::Socket::INET.new(:host<127.0.0.1>, :port($l.localport)); $c.print("$x $_"); my $r = $c.recv; $c.close; $r }).eager; my $all = await $server; ('answers' => alike(@got.List, (^$k).map({ "$x $_" }).List), 'server' => $all, 'work' => alike((^$k).map({ $done.receive }).List, ('ok' xx $k).List)) }) };
law 'what was accepted in one thread is received and answered in another, for one client and for many at once', ((1, "Can be handled on a thread"), (5, "Can be handled on a thread"), (12, 'é♥')), -> $k, $x { my $l = listener(); my @c; LEAVE shut(|@c, $l); in-time({ my $server = start { my @t = (^$k).map({ my $a = $l.accept; start { while my $b = $a.recv(:bin) { $a.write($b) }; $a.close; True } }).eager; await @t };
    @c = (^$k).map({ IO::Socket::INET.new(:host<127.0.0.1>, :port($l.localport)) }); .value.print("$x {.key}") for @c.pairs.reverse; my @got = @c.map(*.recv).eager; .close for @c; my @ok = await $server; ('answers' => alike(@got.List, (^$k).map({ "$x $_" }).List), 'all of them' => equal(+@ok.grep(* === True), $k)) }) };

# ---- what is refused ----

law 'a port nobody listens on is an exception, and one that does is not', (1, 2, 3), -> $ { my $p = free-port(); my $l = listener(); my $c; LEAVE shut($c, $l); my $no = in-time({ throws-a({ IO::Socket::INET.new(:host<127.0.0.1>, :port($p)).so }) }); $c = in-time({ IO::Socket::INET.new(:host<127.0.0.1>, :port($l.localport)) }); ('refused' => $no, 'taken' => $c.defined) };
law 'thousands of connections that fail harm nothing: after them one that can be made is made', (10, 2000), -> $k { my $bad = in-time(:least(4), { my $n = 0; for ^$k { IO::Socket::INET.new(:0port, :host<127.0.0.1>).so; $n++; CATCH { default { next } } }; $n }); ('all failed' => equal($bad, 0), 'after' => both(-> $c, $a { $c.print('here'); same-str($a.recv, 'here') })) };
law 'a port that is held cannot be listened on', (1, 2), -> $ { my $l = listener(); LEAVE shut($l); in-time({ throws-a({ my $m = IO::Socket::INET.new(:localhost<127.0.0.1>, :localport($l.localport), :listen); $m.close }) }) };
law 'no port, and one that is none, is refused, beside the host or within it', (-> { IO::Socket::INET.new(:host<127.0.0.1>) }, -> { IO::Socket::INET.new(:host<127.0.0.1>, :port(65536)) }, -> { IO::Socket::INET.new(:host<127.0.0.1>, :port(-1)) }, -> { IO::Socket::INET.new(:host<127.0.0.1:70000>) }, -> { IO::Socket::INET.new(:localhost<127.0.0.1:70000>, :listen) }, -> { IO::Socket::INET.new(:localhost<127.0.0.1>, :localport(65536), :listen) }, -> { IO::Socket::INET.new }), -> &make { in-time({ throws-a({ my $s = make(); $s.so; $s.close }) }) };
law 'a socket that was closed does nothing more, and says so', (-> $c { $c.recv }, -> $c { $c.read(1) }, -> $c { $c.print('x') }, -> $c { $c.write('x'.encode) }, -> $c { $c.close }), -> &do { both -> $c, $a { my $first = $c.close; my $no = throws-a({ do($c).sink }); ('closed' => $first === True, 'refused' => $no, 'the other end' => same-str($a.recv, '')) } };

# ---- a path in place of an address ----

law 'sockets of PF_UNIX on a path: made, accepted, written to, read and closed', (@texts.head(12).List X (-> $p { IO::Socket::INET.listen($p, 0, family => PF_UNIX) }, -> $p { IO::Socket::INET.new(:listen, :localhost($p), :localport(0), :family(PF_UNIX)) }) X (-> $p, $l { IO::Socket::INET.connect($p, $l.localport, family => PF_UNIX) }, -> $p, $l { IO::Socket::INET.new(:host($p), :port(0), :family(PF_UNIX)) })).map({ (.[0], .[1], .[2]) }).List,
    -> @t, &server, &client { my $path = $dir.add("s{ $fresh++ }"); my $x = @t.join; my ($l, $c, $a); LEAVE { shut($c, $a, $l); $path.unlink }; in-time({ $l = server(~$path); my $made = $path.e; $c = client(~$path, $l); $a = $l.accept; my $sent = $c.print($x); my $got = $a.recv; $a.print("$got."); my $back = $c.recv; my $closed = $c.close; my $end = $a.recv; my $down = $l.close;
    ('server' => $l.defined && $made, 'client' => $c.defined, 'accepted' => $a.defined, 'sent' => $sent === True, 'received' => same-str($got, $x), 'back' => same-str($back, "$x."), 'closed' => $closed === True && $down === True, 'the end' => same-str($end, '')) }) };
law 'a path where nobody listens is refused', (1, 2), -> $ { my $path = $dir.add("s{ $fresh++ }"); in-time({ throws-a({ IO::Socket::INET.connect(~$path, 0, family => PF_UNIX).so }) }) };

done-laws;
