# Laws behind roast/S32-io/IO-Socket-Async.t, IO-Socket-Async-UDP.t, socket-recv-vs-read.t and the server of S17-promise/nonblocking-await.t:
# sockets that do not wait. Both ends are in this program, on 127.0.0.1 and a port the system picks. Every conversation has a limit of time.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $late = 0;
# What the block gives, if it ends in time; after some that did not, the others are given less, but those with much to do never less than they ask for.
sub limit($least = 0) { max $least, $late > 20 ?? 0.2 !! $late > 2 ?? 0.5 !! 5 }
sub in-time(&do, :$least = 0) { my $p = start do(); await Promise.anyof($p, Promise.in(limit($least))); if $p.status ~~ Planned { $late++; die 'not done in time' }; $p.result }
sub bytes($b) { $b.list.List }
# Every tap of what is received has a quit, and the server catches, as an exception there ends the program otherwise.
# A server that does this with each connection, while the block is given its port; then all is closed.
sub serve(&each, &do, *%o) { my $t; my @in; LEAVE { for @in { (try .close).so }; (try $t.close).so if $t.defined }; in-time({ $t = IO::Socket::Async.listen('127.0.0.1', 0, |%o).tap(-> $s { @in.push($s); each($s); CATCH { default { (try $s.close).so } } }); do(await $t.socket-port) }) }
sub dial($port, *%o) { await IO::Socket::Async.connect('127.0.0.1', $port, |%o) }
# Connects, writes the pieces one after another, and gives all the bytes that come back before the other end closes.
# A write fails when the other end has closed already; what came back is judged then.
sub ask($port, @pieces) { my $c = dial($port); LEAVE { (try $c.close).so if $c.defined }; my $got = Buf[uint8].new; my $all = Promise.new; $c.Supply(:bin).tap({ $got.append($_) }, done => { $all.keep(True) }, quit => { $all.break($_) }); for @pieces { try await $c.write($_); sleep 0.01 if @pieces > 1 }; await $all; $got }
# A port that was free a moment ago, where nobody listens.
sub free-port() { my $l = IO::Socket::INET.new(:localhost<127.0.0.1>, :localport(0), :listen); my $p = $l.localport; $l.close; $p }

my @signs = flat '0' .. '9', 'a' .. 'z', ' ', "\n", 'é', '♥', 'ж', '𝄞', "x\x[323]", "u\x[307]";
my @texts = (('0' .. 'z').join ~ "\n", "пиво\n", "u\x[307]\n", "is this thing on?\n", |(^20).map({ (^(2 + rnd(40))).map({ one-of(@signs) }).join ~ "\n" }).eager).List;
my @blobs = (Buf[uint8].new((^2000).map({ rnd(256) })), Buf[uint8].new(^256), Buf[uint8].new(255, 255), Buf[uint8].new(0), Buf[uint8].new, Buf[uint8].new((^200_000).map({ $_ * 7 % 251 })), |(^8).map({ Buf[uint8].new((^(1 + rnd(5000))).map({ rnd(256) })) }).eager).List;

# ---- what is sent arrives ----

# A supply of text keeps its last character back, as an accent for it may still come; after the end of a line none does.

law 'a server that sends back what it gets: the connection is kept, and the answer is the text', @texts, -> $x { serve -> $s { $s.Supply.tap(-> $t { $s.print($t).then({ $s.close }) }, quit => { $s.close }) }, -> $port { my $p = IO::Socket::Async.connect('127.0.0.1', $port); my $c = await $p; $c.close; ('status' => $p.status === Kept, 'a socket' => $c ~~ IO::Socket::Async, 'answer' => same-str(ask($port, [$x.encode]).decode, $x)) } };
# The bytes of a text, cut at some places.
sub parts($b, @at) { my @c = 0, |@at, $b.elems; (1 ..^ @c).map({ $b.subbuf(@c[$_ - 1], @c[$_] - @c[$_ - 1]) }).List }
law 'bytes that come in pieces, cut anywhere, in a letter or before its accent, are the same text, of as many characters', (("u\x[307]\n", (1,)), ("u\x[307]\n", (1, 2)), ("пиво\n", (3,)), ("пиво\n", (1, 3, 5)), |@texts.map(-> $x { ($x, (^$x.encode.elems).grep(* > 0).grep({ rnd(4) == 0 }).head(5).eager.List) })).List, -> $x, @at { my @got; my $end = Promise.new;
    serve -> $s { $s.Supply.tap(-> $t { @got.push($t) }, done => { $end.keep(True) }, quit => { $end.break($_) }) }, -> $port { my $c = dial($port); for parts($x.encode, @at) { await $c.write($_); sleep 0.01 }; $c.close; await $end; ('text' => same-str(@got.join, $x), 'characters' => equal(@got.map(*.chars).sum, $x.chars), 'first' => $x.starts-with(@got[0])) } };
law 'bytes that are no UTF-8 end the supply with an exception, and the server goes on', ((0xFF, 0xFF), (0xC3, 0x28), (0x61, 0xFF, 0x62), (0xE2, 0x28, 0xA1, 0x0A)), -> *@b { my $quit = Promise.new; my $first = True; serve -> $s { if $first { $first = False; $s.Supply.tap(-> $ { }, done => { $quit.keep('done') if !$quit }, quit => { $quit.keep($_); $s.close }) } else { $s.Supply.tap(-> $t { $s.print($t).then({ $s.close }) }, quit => { $s.close }) } },
    -> $port { my $c = dial($port); await $c.write(Buf.new(@b)); await Promise.anyof($quit, Promise.in(1)); $c.close; my $e = await $quit; ('quit' => $e ~~ Exception, 'goes on' => same-str(ask($port, ["after\n".encode]).decode, "after\n")) } };
law 'a server that closes at the first word answers nothing, and the supply of the other end is done', @texts.head(8).List, -> $x { serve -> $s { $s.Supply.tap(-> $ { $s.close }, quit => { $s.close }) }, -> $port { equal(ask($port, [$x.encode]).elems, 0) } };
law 'bytes written by the server arrive as they were, of any number, after nothing was written to it', @blobs, -> $b { my $wrote = Promise.new; serve -> $s { $s.write($b).then({ $wrote.keep(.result); $s.close }) }, -> $port { my $got = ask($port, [Buf.new,]); ('bytes' => $got eqv $b, 'how many' => equal($got.elems, $b.elems), 'the promise' => equal(await($wrote), $b.elems)) } };

# ---- encodings ----

# The bytes of each letter, written down.
my %bytes = 'utf-8' => (Ö => (0xC3, 0x96), é => (0xC3, 0xA9), l => (0x6C,), '1' => (0x31,), "\n" => (0x0A,)).Map, 'latin-1' => (Ö => (0xD6,), é => (0xE9,), l => (0x6C,), '1' => (0x31,), "\n" => (0x0A,)).Map;
my @letters = (('Ö', 'l', "\n"), ('l', "\n"), |(^4).map({ (|(^(1 + rnd(12))).map({ one-of(<Ö é l 1>) }), "\n") }).eager).List;
sub coded(@t, $enc) { Buf[uint8].new(@t.map({ |%bytes{$enc}{$_} })) }
law 'a server of an encoding reads and answers in it; a supply of another reads in that', (@letters X (Nil, |%bytes.keys.sort) X (Nil, |%bytes.keys.sort)).map({ (.[0], .[1] // '', .[2] // '') }).List, -> @t, $enc, $in { my $out = $enc || 'utf-8'; my %o = $enc ?? %( :$enc ) !! %( ); my %s = $in ?? %( enc => $in ) !! %( ); my $got;
    serve -> $s { $s.Supply(|%s).tap(-> Str $x { $got = $x; $s.print($x).then({ $s.close }) }, quit => { $s.close }) }, -> $port { my $back = ask($port, [coded(@t, $in || $out)]); ('read' => same-str($got, @t.join), 'answer' => alike(bytes($back), bytes(coded(@t, $out)))) }, |%o };
law 'a client of an encoding prints and reads in it', (@letters X %bytes.keys.sort).map({ (.[0], .[1]) }).List, -> @t, $enc { my $n = coded(@t, $enc).elems; serve -> $s { $s.Supply(:bin).tap(-> $b { $s.write(coded([|@t.head(@t - 1), '1', 'l'], $enc)).then({ $s.write("{ $b.elems }\n".encode('ascii')).then({ $s.close }) }) }, quit => { $s.close }) }, -> $port { my $c = dial($port, :$enc); LEAVE { (try $c.close).so if $c.defined }; my $x = ''; my $end = Promise.new; $c.Supply.tap({ $x ~= $_ }, done => { $end.keep(True) }, quit => { $end.break($_) }); my $k = await $c.print(@t.join); await $end; ('bytes' => equal($k, $n), 'answer' => same-str($x, @t.head(@t - 1).join ~ "1l$n\n")) } };

# ---- both ends, and their taps ----

law 'each end knows its address and port and those of the other', (1, 4), -> $k { my $in = Channel.new; serve -> $s { $in.send($s) }, -> $port { my @c = (^$k).map({ my $c = dial($port); ($c, $in.receive) }).eager; LEAVE { for @c { (try .[0].close).so } };
    ('hosts' => alike(@c.map({ |.map({ |(.peer-host, .socket-host) }) }).unique.List, ('127.0.0.1',)), 'dialled' => !@c.grep({ .[0].peer-port != $port }), 'the server' => !@c.grep({ .[1].socket-port != $port }), 'the client' => !@c.grep({ .[0].socket-port != .[1].peer-port }), 'above 1024' => !@c.grep({ .[0].socket-port <= 1024 || .[1].peer-port <= 1024 }), 'each another' => equal(@c.map({ .[0].socket-port }).unique.elems, $k)) } };
law 'closed again and again it is silent, and a write then breaks its promise', (1, 5), -> $k { serve -> $s { }, -> $port { my $c = dial($port); my $quiet = True; { for ^$k { $c.close; sleep 0.01 }; CATCH { default { $quiet = False } } }; ('silent' => $quiet, 'write' => throws-a({ await $c.write('42'.encode('ascii')) }), 'print' => throws-a({ await $c.print('42') })) } };
law 'one supply of listen tapped more than once is a server each time, with a port and clients of its own', (('hello first', 'hello second'), ('a', 'b', 'c'), ('é', '♥')), -> *@say { my $l = IO::Socket::Async.listen('127.0.0.1', 0); my @t; LEAVE { for @t { (try .close).so } }; in-time({ my @end = @say.map({ Promise.new }).eager; my @got = @say.map({ '' }).eager;
    @t = (^@say).map(-> $i { $l.tap(-> $s { $s.Supply.tap({ @got[$i] ~= $_ }, done => { $s.close; @end[$i].keep(True) }, quit => { @end[$i].break($_) }) }) }).eager; my @ports = @t.map({ await .socket-port }).eager; my @c = @ports.map({ dial($_) }).eager; my @n = (^@say).map({ await @c[$_].write(@say[$_].encode) }).eager; my @shut = @c.map({ .close }).eager; await @end;
    ('ports' => !@ports.grep(* == 0) && equal(@ports.unique.elems, +@say), 'hosts' => alike(@t.map({ await .socket-host }).unique.List, ('127.0.0.1',)), 'written' => alike(@n.List, @say.map(*.encode.elems).List), 'closed' => !@shut.grep(!*.defined), 'each its own' => alike(@got.List, @say.List)) }) };
law 'a whenever on a supply of listen gives its tap', (1, 2), -> $ { in-time({ my $tap; react { $tap = do whenever IO::Socket::Async.listen('127.0.0.1', 0) -> $s { }; done }; ('defined' => $tap.defined, 'a Tap' => $tap ~~ Tap) }) };

# ---- a client that waits, at a server that does not ----

my @two = (('first thing', 'another thing'), ('a♥', 'été ж'), ('x', 'yz')).List;
my @asks = (('recv', -> $c { $c.recv }, 0), ('recv(Inf)', -> $c { $c.recv(Inf) }, 0), ('recv(20)', -> $c { $c.recv(20) }, 0), ('recv(2)', -> $c { $c.recv(2) }, 2), ('recv(:bin)', -> $c { $c.recv(:bin).decode }, 0), ('recv(Inf, :bin)', -> $c { $c.recv(Inf, :bin).decode }, 0), ('recv(20, :bin)', -> $c { $c.recv(20, :bin).decode }, 0)).List;
law 'recv of a waiting client gives what the server has printed so far, and then the rest', (@two X @asks).map({ (|.[0], |.[1]) }).List, -> $x, $y, $, &recv, $most { my $go = Promise.new; serve -> $s { $s.print($x); await $go; await $s.print($y); $s.close }, -> $port { my $c = IO::Socket::INET.new(:host("127.0.0.1:$port")); LEAVE { $go.keep if !$go; (try $c.close).so if $c.defined }; my $one = $most ?? $c.recv(20) !! recv($c); $go.keep; my $two = recv($c); ('first' => same-str($one, $x), 'rest' => same-str($two, $most ?? $y.substr(0, $most) !! $y)) } };
law 'read of a waiting client waits for all its bytes, and is cut short only by the end', ((@two[0].List, 20), (('abc', 'defgh'), 5)).map({ (|.[0], .[1]) }).List, -> $x, $y, $n { my $go = Promise.new; serve -> $s { $s.print($x); await $go; await $s.print($y); $s.close }, -> $port { my $c = IO::Socket::INET.new(:host("127.0.0.1:$port")); LEAVE { $go.keep if !$go; (try $c.close).so if $c.defined }; my $p = start { ($c.read($n).decode('ascii'), $c.read(100).decode('ascii')) }; await Promise.anyof($p, Promise.in(0.1)); my $waits = $p.status === Planned; $go.keep; my @got = |await $p;
    ('waits' => $waits, 'first' => same-str(@got[0], ($x ~ $y).substr(0, $n)), 'what is left' => same-str(@got[1], ($x ~ $y).substr($n))) } };

# ---- react at both ends ----

law 'a server in a react that awaits its writes answers clients one after another, and ends when it is told', ((20, 'is this thing on?'), (1, 'é♥'), (5, 'x')), -> $k, $x { my $kill = Promise.new; my $port = Promise.new; LEAVE { $kill.keep if !$kill }; in-time(:least(3), { my $server = start react { my $t = do whenever IO::Socket::Async.listen('127.0.0.1', 0) -> $s { whenever $s.Supply(:bin) -> $b { await $s.write($b); $s.close } }; whenever $t.socket-port { $port.keep($_) }; whenever $kill { done } };
    my $at = await $port; my @got; for ^$k { react { whenever IO::Socket::Async.connect('127.0.0.1', $at) -> $c { await $c.write($x.encode); whenever $c.Supply(:bin) { @got.push(.decode); $c.close } } } }; $kill.keep; my $ends = !throws-a({ await $server }).so; ('answers' => equal(+@got, $k), 'each' => alike(@got.List, ($x xx $k).List), 'the server ends' => $server.status === Kept) }) };
law 'many clients at once are answered, each with its own words', (2, 10, 50), -> $k { serve -> $s { $s.Supply.tap(-> $t { $s.print("<{ $t.chomp }>").then({ $s.close }) }, quit => { $s.close }) }, -> $port { alike((await (^$k).map(-> $i { start { ask($port, ["client $i\n".encode]).decode } })).List, (^$k).map({ "<client $_>" }).List) } };

# ---- what is refused ----

law 'a connection to a port nobody listens on breaks the promise with an exception; the next one, to a server, is kept', (1, 2, 3), -> $ { my $p = IO::Socket::Async.connect('127.0.0.1', free-port()); in-time({ await Promise.anyof($p, Promise.in(4)) }); ('broken' => $p.status === Broken, 'cause' => $p.status === Broken && $p.cause ~~ Exception, 'then' => serve(-> $s { $s.print('here').then({ $s.close }) }, -> $port { same-str(ask($port, []).decode, 'here') })) };
# Names with a label of more than 63 letters fit in no question to a name server, so they are refused on this machine.
law 'to listen at a name that is none quits the supply with an exception, and to connect there is refused', ('very' x 16 ~ 'unlikelyhostname.invalid', 'x' x 64 ~ '.invalid', 'y' x 300), -> $name { in-time({ my $quit = Promise.new; IO::Socket::Async.listen($name, 0).tap(-> $ { }, quit => { $quit.keep($_) }); my $no = throws-a({ await IO::Socket::Async.connect($name, free-port()) }); await Promise.anyof($quit, Promise.in(4)); ('listen' => $quit.status === Kept && $quit.result ~~ Exception, 'connect' => $no) }) };

# ---- datagrams ----

# A socket bound to a port; the number is one the system gave for a listener just closed.
sub bound(*%o) { for ^20 { my $port = free-port(); my $s = try IO::Socket::Async.bind-udp('127.0.0.1', $port, |%o); return $s, $port if $s.defined }; die 'no port to bind' }
my @sends = (('print-to', -> $s, $port, $x { $s.print-to('127.0.0.1', $port, $x) }), ('write-to', -> $s, $port, $x { $s.write-to('127.0.0.1', $port, $x.encode) })).List;
law 'a datagram arrives whole, printed or written; one that is lost is sent again', (@sends X ('Unusually Dubious Protocol', 'Unhelpful Dataloss Protocol', 'é♥', |(^6).map({ (^(1 + rnd(60))).map({ one-of(@signs) }).join }).eager)).map({ (|.[0], .[1]) }).List, -> $, &send, $x { my ($in, $port, $out); LEAVE { (try $in.close).so if $in.defined; (try $out.close).so if $out.defined }; in-time({ ($in, $port) = bound(); my $got = Promise.new; $in.Supply.tap({ $got.keep($_) if !$got }, quit => { ; });
    $out = IO::Socket::Async.udp(); my $n; for ^4 { $n = await send($out, $port, $x); await Promise.anyof($got, Promise.in(1)); last if $got }; ('arrives' => $got.status === Kept && same-str($got.result, $x), 'bytes' => equal($n, $x.encode.elems)) }) };
law 'a datagram tells where it is from, and can be answered', ('ping', 'é♥'), -> $x { my ($in, $port, $out, $from); LEAVE { (try $in.close).so if $in.defined; (try $out.close).so if $out.defined }; in-time({ ($in, $port) = bound(); ($out, $from) = bound(); my $got = Promise.new; my $back = Promise.new; $in.Supply(:datagram).tap(-> $d { $got.keep(($d.data, $d.hostname, $d.port)) if !$got; $in.print-to($d.hostname, $d.port, "<{ $d.data }>") }, quit => { ; }); $out.Supply.tap({ $back.keep($_) if !$back }, quit => { ; });
    for ^4 { await $out.print-to('127.0.0.1', $port, $x); await Promise.anyof($back, Promise.in(1)); last if $back }; ('from' => $got.status === Kept && alike($got.result.map({ $_ ~~ Int ?? +$_ !! ~$_ }).List, ($x, '127.0.0.1', $from)), 'answer' => $back.status === Kept && same-str($back.result, "<$x>")) }) };
law 'a port that is bound cannot be bound again, and once closed it can', (1, 2), -> $ { my ($s, $port); in-time({ ($s, $port) = bound(); my $no = throws-a({ IO::Socket::Async.bind-udp('127.0.0.1', $port).so }); $s.close; my $again; for ^20 { $again = try IO::Socket::Async.bind-udp('127.0.0.1', $port); last if $again.defined; sleep 0.05 }; my $yes = $again.defined; $again.close if $yes; ('refused' => $no, 'again' => $yes) }) };

# These two stay the last, and leave their taps of listen to the end of the program: Rakudo stops with a panic when such a tap is closed
# after the supply of a closed socket was read, or after another listener failed.
law 'the supply of a closed socket is done with nothing, as text and as bytes', (-> $c { $c.Supply }, -> $c { $c.Supply(:bin) }), -> &supply { in-time({ my $t = IO::Socket::Async.listen('127.0.0.1', 0).tap(-> $ { }); my $c = dial(await $t.socket-port); $c.close; alike(supply($c).list.List, ()) }) };
law 'a port that is held cannot be listened on: the supply quits with an exception', (1,), -> $ { in-time({ my $held = IO::Socket::Async.listen('127.0.0.1', 0).tap(-> $ { }); my $port = await $held.socket-port; my $quit = Promise.new; IO::Socket::Async.listen('127.0.0.1', $port).tap(-> $ { }, quit => { $quit.keep($_) }); await Promise.anyof($quit, Promise.in(4)); $quit.status === Kept && $quit.result ~~ Exception }) };

done-laws;
