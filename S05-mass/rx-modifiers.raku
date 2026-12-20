# Laws behind roast/S05-mass/rx.t: :i and :s inside a pattern, under all their names, switched on and off in groups
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Two spaces, not one: of one space between letters, outside :s, Rakudo says as it compiles that it is nothing.
sub compiled(@sources) {
    my $all = try EVAL '[' ~ @sources.map({ "rx/$_/" }).join(', ') ~ ']';
    $all ?? $all.list !! @sources.map({ my $one = try EVAL "rx/$_/"; $one ~~ Regex ?? $one !! rx/ { die 'this pattern was refused' } / }).eager
}
sub span($m) { $m ?? ($m.from, $m.to) !! () }
my @i-on = ':i', ':i(1)', ':1i', ':ignorecase', ':ignorecase(1)', ':1ignorecase', ':i(2)', ':2i', ':i(999)', ':999i';
my @i-off = ':!i', ':i(0)', ':0i', ':!ignorecase', ':ignorecase(0)';
my %on = flat (@i-on X=> True), (@i-off X=> False);
my @i = flat '', @i-on, @i-off;
sub text-matches($s, $want, $fold) { ($fold ?? $s.lc !! $s) eq $want }

my @single-i = compiled(@i.map({ "$_ bcd" }));
my @any-case = flat 'abcdef', 'abCdef', 'aBCDef', 'aBxDef', 'abc-ef', 'ABCDEF', '', 'bcd', (^30).map({ (^6).map({ ('a' .. 'f')[$_] }).map({ rnd(2) ?? .uc !! $_ }).join });
law ':i under each of its names, and with a number, matches any case; with 0 or ! it does not', (^@i).map({ ($_, @i[$_]) }).eager, -> $n, $mod { alike(@any-case.grep({ .match(@single-i[$n]) }).List, @any-case.grep({ $_ && text-matches(.substr(.chars == 3 ?? 0 !! 1, 3), 'bcd', %on{$mod} // False) }).List) };

my @two = (@i X @i).map(*.List).eager;
my @two-rx = compiled(@two.map(-> ($o, $n) { "$o ab [$n cd ] ef" }));
my @cases = (<ab AB Ab aB> X~ <cd CD Cd cD> X~ <ef EF Ef eF>).eager;
law 'in a group :i holds to the end of the group, and what held before holds again after it', (^@two).map({ ($_, |@two[$_]) }).eager, -> $number, $outer, $inner { my $o = $outer ?? %on{$outer} !! False; my $i = $inner ?? %on{$inner} !! $o;
    alike(@cases.grep({ .match(@two-rx[$number]) }).List, @cases.grep({ text-matches(.substr(0, 2), 'ab', $o) && text-matches(.substr(2, 2), 'cd', $i) && text-matches(.substr(4, 2), 'ef', $o) }).List) };

my @nested = flat((^40).map({ [ (^6).map({ one-of(@i) }) ].item }).eager.List, [':i', ':i(0)', ':i(1)', ':0i', ':1i', ':i(0)'].item).map(*.item).eager;
my @nested-rx = compiled(@nested.map(-> @m { (^6).map({ ('a' .. 'f')[$_] x 2 }).kv.map(-> $k, $t { $k ?? "[@m[$k] $t" !! "@m[$k] $t" }).join(' ') ~ ' ]' x 5 }));
my @doubled = flat 'AabbCcddEeff', 'AabbCcddEeFf', 'aabbccddeeff', (^60).map({ (^6).map({ (('a' .. 'f')[$_] x 2).comb.map({ rnd(3) ?? $_ !! .uc }).join }).join });
law 'switched on and off again in groups inside groups', (^@nested).map({ ($_, @nested[$_].join(' ')) }).eager, -> $number, $mods { my $now = False; my @state = @nested[$number].map({ $now = %on{$_} if $_; ?$now }).eager;
    alike(@doubled.grep({ .match(@nested-rx[$number]) }).List, @doubled.grep(-> $s { so (^6).map({ text-matches($s.substr(2 * $_, 2), ('a' .. 'f')[$_] x 2, @state[$_]) }).all }).List) };

# White space.
my @s-on = ':s', ':s(1)', ':1s', ':sigspace', ':sigspace(1)', ':1sigspace';
my @s-off = ':!s', ':s(0)', ':0s', ':!sigspace', ':sigspace(0)';
my %s = flat (@s-on X=> True), (@s-off X=> False);
my @s = flat '', @s-on, @s-off;
my @spaced = (('', ' ') X ('', ' ') X ('', ' ') X ('', ' ')).map(-> @g { 'a b' ~ @g[0] ~ 'c' ~ @g[1] ~ 'd' ~ @g[2] ~ 'e' ~ @g[3] ~ 'f' }).eager;
my @s-two = (@s X @s).map(*.List).eager;
my @s-rx = compiled(@s-two.map(-> ($o, $n) { "$o b  c [$n d  e  f ]" }));
law 'under :s a space between letters is white space between them, and without it nothing, group by group', (^@s-two).map({ ($_, |@s-two[$_]) }).eager, -> $number, $outer, $inner { my $o = $outer ?? %s{$outer} !! False; my $i = $inner ?? %s{$inner} !! $o;
    alike(@spaced.grep({ .match(@s-rx[$number]) }).List, @spaced.grep({ $_ eq 'a b' ~ ($o ?? ' ' !! '') ~ 'c' ~ ($o ?? ' ' !! '') ~ 'd' ~ ($i ?? ' ' !! '') ~ 'e' ~ ($i ?? ' ' !! '') ~ 'f' }).List) };
my @word-rx = compiled(@s.map({ "$_ bcd" })); my @letters-rx = compiled(@s.map({ "$_ b  c  d" }));
law 'the space after :s itself is nothing', (^@s).map({ ($_, @s[$_]) }).eager, -> $n, $mod { my $on = %s{$mod} // False; my @subjects = 'a bcdef', 'a bcd ef', 'abcdef', 'a b c d ef', 'a b c def', 'ab c d ef', 'ab cdef';
    ('one word' => alike(@subjects.grep({ .match(@word-rx[$n]) }).List, @subjects.grep(*.contains('bcd')).List), 'three' => alike(@subjects.grep({ .match(@letters-rx[$n]) }).List, @subjects.grep(*.contains($on ?? 'b c d' !! 'bcd')).List)) };
law 'a space at the end of a pattern under :s takes the white space there, and not the middle of a word', pairs-of(<ab xab>.list, ('', ' ', '   ', "\n ", 'c', ' c', '  c', '-', ' -').list, :n(50)), -> $a, $tail { my $s = $a ~ $tail; my $m = $s ~~ /:s ab /; my $ws = ~($tail ~~ / ^ \s* /);
    $tail.starts-with('c') ?? !$m !! same-str(~$m, 'ab' ~ $ws) && equal($m.to, $s.chars - $tail.chars + $ws.chars) };
law 'so does a space before the end of a group', (^60).map({ (^rnd(5)).map({ rnd(100) ~ ' ' x rnd(3) }).join ~ <abc ab 1abc>[rnd(3)] }).eager, -> $s { my $want = so $s ~~ / ^ [ \d+ <.ws> ]* <.ws> abc /; my $n = $s.comb(/ \d+ /).elems;
    ('[ ]*' => alike(so($s ~~ /:s^[\d+ ]* abc/), $want), '( )*' => alike(so($s ~~ /:s^(\d+ )* abc/), $want), 'a number against the letter' => !($s ~~ /\dabc/) || !$want) };
my @assigned = (^60).map({ my @g = (^4).map({ ('', ' ', '  ')[rnd(3)] }); (<foo bar dog>[rnd(3)], @g[0], <- := = >[rnd(3)], @g[1], <bar spot foo>[rnd(3)]) }).eager;
law ':s may stand right before a group, an assertion or an anchor', @assigned, -> $l, $g, $op, $h, $r { my $s = $l ~ $g ~ $op ~ $h ~ $r; my $foo = $l eq 'foo' && $op eq '-' && $r eq 'bar'; my $m = $s ~~ /:s(\w+) ':=' (\S+)/;
    (':s(\w+)' => $op eq ':=' ?? alike(($m[0].Str, $m[1].Str), ($l, $r)) !! !$m, ':s<?wb>' => alike(so($s ~~ /:s<?wb>foo '-'? bar/), $foo), ':s[foo]' => alike(so($s ~~ /:s[foo] '-'? bar/), $foo), ':s foo' => alike(so($s ~~ /:s foo '-'? bar/), $foo),
     ':s^' => alike(so($s ~~ /:s^foo '-' bar$/), $foo), 'without' => alike(so($s ~~ /foo '-'? bar/), $foo && $g eq '' && $h eq '')) };
law 'a part that may be missing leaves two words apart', ('foobar', 'foo bar', 'foo  bar', 'foo-bar', 'foo - bar').list, -> $s { alike(so($s ~~ /:s foo '-'? bar/), $s ne 'foobar') };

done-laws;
