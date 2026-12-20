# Laws behind roast/S16-unfiled/getpeername.t: the address at the other end of a socket. Only localhost is asked.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

law 'getpeername of a connected socket is there and names the host and the port it is connected to', [1], -> $ { my $listen = IO::Socket::INET.new(:localhost<127.0.0.1>, :localport(0), :listen); LEAVE $listen.close; my $port = $listen.localport;
    my $c = IO::Socket::INET.connect('127.0.0.1', $port); LEAVE $c.?close; my $name = $c.getpeername; ('there' => $name.defined, 'host' => $name.gist.contains('127.0.0.1'), 'port' => $name.gist.contains(~$port)) };

done-laws;
