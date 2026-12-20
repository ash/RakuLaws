# Laws behind roast/S12-attributes/mutators.t and class.t: how often a method that gives a Proxy is called, and the
# warning about an attribute outside a class.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# r is a read and w a write; first Roast's: one read, then a write and a read.
my @steps = flat 'r', 'wr', 'w', '', (^30).map({ (^(1 + rnd(8))).map({ <r w>[rnd(2)] }).join }).eager;
law 'a method that gives a Proxy is called once for each read and each write, with FETCH and STORE as subs or as methods', (@steps X <sub method>).map(*.List).List, -> ($steps, $how) { my $calls = 0; my $v = 6;
    my class M { method v is rw { $calls++; $how eq 'sub' ?? Proxy.new(FETCH => sub ($) { $v }, STORE => sub ($, $new) { $v = $new + 1 }) !! Proxy.new(FETCH => method () { $v }, STORE => method ($new) { $v = $new + 1 }) } }
    my $o = M.new; my $want = 6; my $right = True; for $steps.comb -> $s { if $s eq 'r' { my $got = $o.v; $right &&= $got == $want } else { $o.v = 13; $want = 14 } }
    ('values' => $right && $v == $want, 'calls' => equal($calls, $steps.chars)) };
law 'an attribute outside a class, with our or my, is warned of: a useless accessor', ('our $.a', 'my $.a', 'our @.list', 'my %.map'), -> $code { my $p = run $*EXECUTABLE, '-e', $code, :out, :err; my $err = $p.err.slurp(:close); my $out = $p.out.slurp(:close);
    ('runs' => $p.exitcode == 0 && $out eq '', 'useless' => so($err ~~ /:i useless/), 'accessor' => so($err ~~ /:i accessor/)) };
law 'a class that another one trusts reads and sets its private attributes as $object!Class::name', ('hello', 42, Int), -> $v { my @l = 1, 2, 3; my %h = m => 'v';
    alike(EVAL('my class B { ... }; my class A { trusts B; has $!foo; has @!bar; has %!baz; method seen { ($!foo, @!bar.List, %!baz.pairs.List) } }; my class B { method set($a) { $a!A::foo = $v; $a!A::bar = @l; $a!A::baz = %h; ($a!A::foo, $a!A::bar.List, $a!A::baz.pairs.List) } }; my $a = A.new; my $got = B.new.set($a); ($got, $a.seen)'), (($v, (1, 2, 3), (m => 'v',)) xx 2).List) };

done-laws;
