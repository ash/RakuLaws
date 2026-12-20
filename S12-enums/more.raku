# More laws behind roast/S12-enums: the enum as an object, and its members mixed into values; the programs with one answer each are in cases.raku
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

enum Day <Sun Mon Tue Wed Thu Fri Sat>;
enum Other <Uno Duo>;
my @days = (Sun, Mon, Tue, Wed, Thu, Fri, Sat);
class Box { }
sub text($v) { $v ~~ Positional && $v !~~ Enumeration ?? $v.map({ text($_) }).join(' ') !! $v.defined ?? $v.gist !! $v.^name }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my $got = try { text(EVAL($program)) }; same-str($got // "died with {$!.^name}", $want) } }

law 'the enum itself: its gist, raku, WHAT; the stash has the members; ^methods is a list', (Day, Other, Bool, Order), -> \e { my @names = e.enums.keys.sort; ('gist' => same-str(e.gist, "({e.^name})"), 'raku' => same-str(e.raku, e.^name), 'WHAT' => e.WHAT === e, 'stash' => alike(e.WHO.keys.grep(@names.any).sort.List, @names.List), ':: .keys' => alike(EVAL("{e.^name}::.keys").grep(@names.any).sort.List, @names.List), 'methods' => e.pick.^methods.elems > 0) };
law 'a member is no method of the enum, and a name that is no member dies', <Sun Mon Sat Nope>, -> $n { throws-a({ Day."$n"() }) && ($n ne 'Nope' || (throws-a({ EVAL "Day::$n" }) && throws-a({ EVAL 'my enum Ez <b>; Ez::c' }))) };
law 'a value the enum does not have, though it is a member of another enum', (Less, Uno but 9, Order::Less), -> $v { my enum Way (:WEST(2), :EAST(3)); my $e = exception-of { Way($v) }; ('type of error' => $e ~~ X::Enum::NoValue, 'type' => $e.type === Way, 'value' => $e.value === $v) };

# Members mixed in.
my @hosts = 'Today', 'text', Box.new;        # nothing that is a number: a number equal to the value of a member matches it
law 'given and when find the member that is mixed in', pairs-of(@hosts, @days), -> $v, $d { my $x = $v but $d; my $hit = do given $x { when Sun { 'Sun' }; when Mon { 'Mon' }; when Tue { 'Tue' }; default { 'later' } }; my $long = do given $x { when Day::Tue { 'Tue' }; when Day::Mon { 'Mon' }; when Day::Sun { 'Sun' }; default { 'later' } };
    my $want = $d.value < 3 ?? $d.key !! 'later'; ('short names' => same-str($hit, $want), 'long names' => same-str($long, $want)) };
law 'a member mixed in, or the member the enum gives for its number: the same accessor, and no other member', pairs-of(@hosts, pairs-of(@days, @days)), -> $v, $p { my ($d, $o) = $p.list; my $x = $v but Day($d.value); my $y = $v but Day($d);
    ('a Day' => $x.Day ~~ Day && $x.Day === $d, 'number' => ($x.Day == $o) === ($d == $o), 'not another' => $d === $o || (!$x.does($o) && $x !~~ $o), 'text' => $v ~~ Box || same-str(~$x, ~$y), 'without it' => !$v.does(Day) && $v !~~ Day && !8.does(Day) && 8 !~~ Day) };
law 'does with a member, on an object: each member is a method, true for the one', pairs-of(@days, @days), -> $d, $e { my $x = Box.new() does Day($d); my $y = Box.new() but Day($d); ('does' => ?$x."{$e.key}"() === ($d === $e), 'but' => ?$y."{$e.key}"() === ($d === $e)) };
law 'a member cannot be mixed into a class',       @days, -> $d { throws-a({ my $c = Box but $d; $c.gist }) };

# Members by their short names.
my @declared = (((foo => -42), (A => Nil), (bar => 100), (B => Nil), (ber => 12), (C => Nil), (D => Nil)), ((RA => 42), (RB => Nil), (RC => 22), (RD => Nil), (RE => Nil)), ((i => 1), (v => 5), (x => 10), (l => 50), (c => 100), (d => 500), (m => 1000)), ((Thing => Nil),), ((Sun => 1), (Mon => Nil), (Tue => Nil)), ((foo-cover => Nil), (bar-cover => Nil), (fo2-cover => 0)), ((A => 1), (B => 2), (C => 2)), |(^5).map({ (^(1 + rnd(6))).map({ "m$_" => (rnd(3) ?? Nil !! rnd(50) - 10) }).eager.List })).map(*.item).List;
law 'each member is in scope by its name, with the value given or one more than the last', @declared, -> $d { my $next = 0; my @want = $d.map({ my $v = .value.defined ?? .value !! $next; $next = $v + 1; $v }).eager; my @names = $d.map({ "n-{.key}" }); my $i = 0;
    my $source = $d.map({ my $n = "n-{.key}"; my $v = .value; !$v.defined ?? "'$n'" !! (("'$n' => $v", ":{$n}($v)", ($v < 0 ?? ":{$n}($v)" !! ":$v$n"))[$i++ % 3]) }).join(', '); my @r = EVAL "my enum E ($source,); ({@names.map({ "+$_, $_.Int, $_.key, ~$_, +E::$_, $_ == E::$_" }).join(', ')},)";
    alike(@r.List, @names.kv.map(-> $k, $n { |(@want[$k], @want[$k], $n, $n, @want[$k], True) }).List) };
law 'the members of an enum made from a computed list are in scope with their numbers', ((3, 2), (1, 1), (2, 4), (4, 1)), -> $a, $b { my $last = ('a' .. *)[$a - 1]; my @names = ('a' .. $last) X~ 1 .. $b; alike((EVAL "my enum rt ('a' .. '$last' X~ 1 .. $b); ({@names.map({ "+$_, +rt::$_" }).join(', ')},)").List, @names.keys.map({ |($_, $_) }).List) };

my @mixed = pairs-of(('Today', 'text', '', 42, -7, Box.new), pairs-of(@days, @days));
law 'a string, a number or an object with a member mixed in through its enum: each member is a method, true for the one', @mixed, -> $v, $p { my ($d, $o) = $p.list; my $x = $v but Day($d.value); my $y = $v but Day($d); ('by number' => ?$x."{$o.key}"() === ($d === $o), 'by member' => ?$y."{$o.key}"() === ($d === $o), 'the enum' => $x.Day === $d && $y.Day === $d) };
law 'a string, a number or an object with a member mixed in does the enum and matches it and the member', @mixed, -> $v, $p { my ($d, $o) = $p.list; my $x = $v but $d; ('does' => ?$x.does(Day), '~~ Day' => $x ~~ Day, '~~ the member' => $x ~~ $d, '~~ another' => $d === $o || $x !~~ $o) };

done-laws;
