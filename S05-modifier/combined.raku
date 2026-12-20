# Laws behind roast/S05-modifier/exhaustive.t, counted.t, counted-match.t, my.t, sigspace.t, ignorecase.t, ignoremark.t,
# ignorecase-and-ignoremark.t and samemark.t: modifiers with captures, with variables, with each other, and with letters
# that are more than one code.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
no worries;
use Test::Laws;

sub text($m) { $m ?? ~$m !! Nil }
my @ab = (^100).map({ (^rnd(9)).map({ <a b c>[rnd(3)] }).join }).eager;

# :ex with captures.
my regex noun { time | flies | arrow }
my regex subj { <noun> }
my regex obj  { <noun> }
my regex verb { flies | like | time }
my regex adj  { time }
my regex art  { an? }
my regex prep { like }
my %words = noun => <time flies arrow>, subj => <time flies arrow>, obj => <time flies arrow>, verb => <time flies like>, adj => ('time',), art => ('an', 'a'), prep => ('like',);
my @readings = <adj subj verb art obj>, <subj verb prep art noun>, <verb obj prep art noun>;
my @sentences = (|(<time flies like an arrow>,), |(^120).map({ (^5).map({ rnd(6) ?? <time flies like an arrow>[$_] !! <time flies like an arrow>[rnd(5)] }).eager.List })).map(*.item).eager;
my @gaps = ' ', '  ', '   ';
law ':ex gives every reading of a text, each with the captures of its own', @sentences, -> @w { my $s = @w.join(@gaps[@w.head.chars % 3]);
    my @want = @readings.grep(-> @r { (^5).map({ so @w[$_] eq any(%words{@r[$_]}.list) }).all.so }).map(-> @r { (@r Z=> @w).sort(*.key).map({ .key ~ '=' ~ .value }).join(' ') }).eager;
    my sub is(@m) { alike(@m.map(-> $m { $m.hash.keys.sort.map({ $_ ~ '=' ~ $m{$_} }).join(' ') }).List, @want.List) }
    my @noun = <time flies arrow>; my @verb = <time flies like>; my @adj = <time>.list; my @art = <an a>; my @prep = <like>.list;
    my @one = $s.match(/:s ^[<adj> <subj> <verb> <art> <obj>|<subj> <verb> <prep> <art> <noun>|<verb> <obj> <prep> <art> <noun>]$/, :ex);
    my @two = $s.match(/:s ^[ $<adj> = (@adj) $<subj> = (@noun) $<verb> = (@verb) $<art> = (@art) $<obj> = (@noun) | $<subj> = (@noun) $<verb> = (@verb) $<prep> = (@prep) $<art> = (@art) $<noun> = (@noun) | $<verb> = (@verb) $<obj> = (@noun) $<prep> = (@prep) $<art> = (@art) $<noun> = (@noun) ]$/, :ex);
    ('subrules' => is(@one), 'names for groups' => is(@two)) };
law 'each match of :ex has its own captures', (|('abrAcadAbbra', 'abcdefgh'), |(^80).map({ (^rnd(9)).map({ <a A b c>[rnd(4)] }).join })), -> $s { my @at = (^$s.chars).grep({ $s.substr($_, 1).lc eq 'a' });
    my @want = (@at X @at).grep({ .[1] - .[0] > 1 }).sort({ .[0], -.[1] }).map({ (.[0], $s.substr(.[0], .[1] - .[0] + 1), $s.substr(.[0] + 1, .[1] - .[0] - 1)) });
    alike($s.match(/ :i a (.+) a /, :ex).map({ (.from, ~$_, ~.[0]) }).List, @want.List) && alike(so($s ~~ m:ex:i/ a (.+) a /), @want > 0) && alike(@($/).map({ ~.[0] }).List, @want.map(*[2]).List) };

# Counting.
my @by-times = (EVAL '[' ~ (0 .. 8).map({ "[-> \$s is copy \{ my \$r = \$s ~~ s:{$_}x/fo+/bar/; (\$s, so \$r) }, -> \$s \{ my \@m = (\$s ~~ m:{$_}x/fo+/) ?? \@(\$/) !! (); \@m.map(~*).List }, -> \$s is copy \{ my \$r = \$s ~~ s:{$_}x\{fo+}=q\{bar}; (\$s, so \$r) }]" }).join(', ') ~ ']').list;
my @fos = ('f fo foo fooo foooo fooooo foooooo', '', 'f', |(^40).map({ (^rnd(9)).map({ 'f' ~ 'o' x rnd(4) }).join(' ') }));
law 'm:Nx and s:Nx take the first N, or nothing when there are fewer', pairs-of((0 .. 8).list, @fos.eager, :n(400)), -> $n, $s { my @all = $s.comb(/ fo+ /); my $ok = 0 < $n <= @all; my $k = 0; my $want = $ok ?? $s.split(' ').map({ $_.chars > 1 && $k++ < $n ?? 'bar' !! $_ }).join(' ') !! $s;
    ('s:Nx' => alike(@by-times[$n][0]($s), ($want, $ok)), 'm:Nx' => alike(@by-times[$n][1]($s), $ok ?? @all.head($n).List !! ()), 's:Nx{ } =' => alike(@by-times[$n][2]($s), ($want, $ok))) };
law 's:th below 1 is an error and changes nothing', (|((@fos[0],) X (':0th', ':th(-1)', ':th(-Inf)', ':nth(0)', ':nth(-3)')), |pairs-of(@fos.eager.grep(*.contains('fo')).eager, (':0th', ':th(-1)', ':th(-Inf)', ':nth(0)', ':nth(-3)'), :n(40))).List, -> $s, $adverb { my $t = $s; my $e = exception-of({ EVAL "\$t ~~ s{$adverb}\{fo+}=q\{bar}" }); ('dies' => $e.defined && $e.message.contains('nth'), 'unchanged' => same-str($t, $s)) };
law ':x with :nth and :ov takes that many of those, or none', (('abcdefg', 2 .. 3), ('abcdefg', 6 .. 8), |pairs-of(@ab, ((1 .. 3), (2 .. 3), (6 .. 8), 2, 6, (1 .. 1)), :n(200))).List, -> $s, $x { my @nth = 2, 4, 6, 7; my ($min, $max) = $x ~~ Int ?? ($x, $x) !! ($x.min, $x.max);
    my @odd = $s.match(/ . /, :g).map(~*).pairs.grep({ .key + 1 == any(1, 3, 5, 7, 9) }).map(*.value); my @ov = (^$s.chars).map({ $s.substr($_) }).pairs.grep({ .key + 1 == any(@nth) }).map(*.value);
    my sub few(@l) { @l >= $min ?? @l.head($max).join('|') !! '' }
    (':nth :x' => same-str($s.match(/ . /, :nth(1, 3, 5, 7, 9), :$x).join('|'), few(@odd)), ':nth :x :ov' => same-str($s.match(/ .+ /, :nth(2, 4, 6, 7), :$x, :overlap).join('|'), few(@ov))) };
law ':nth with a junction is the junction of the matches', triples-of((1 .. 5).list, (1 .. 5).list, (0 .. 5).list, :n(150)), -> $p, $q, $n { my $s = 'abcde'.substr(0, $n); my ($a, $b) = $p <= $n, $q <= $n;
    ('|' => alike($s ~~ m:nth($p|$q)/./, $a || $b), '&' => alike($s ~~ m:nth($p&$q)/./, $a && $b), '^' => alike($s ~~ m:nth($p^$q)/./, so $a ^^ $b),
     'what matched' => do { $s ~~ m:nth($p|$q)/./; !($a && $b) || so($/ ~~ Junction) && so($/ eq 'abcde'.substr($p - 1, 1)) && so($/ eq 'abcde'.substr($q - 1, 1)) && !($/ eq 'x') }) };

# Variables of a pattern.
my token counted { :state $z++; c $z }
law ':state goes on from one match to the next', (6,), -> $n { my @m = (1 .. $n).map({ text("c$_" ~~ &counted) }).eager; ('each in turn' => alike(@m.List, (1 .. $n).map({ "c$_" }).List), 'not what is gone' => !("c$n" ~~ &counted)) };
my grammar HasOur { token TOP { :our $our = 'zho'; d $our } }
law ':our is a variable like any other', ('dzho', 'd', 'zho', 'dzhoz', ''), -> $s { alike(text(HasOur.parse($s)), $s eq 'dzho' ?? $s !! Nil) };
my $level = 1;
my regex twice { $level $level }
my regex for-now { :temp $level = 5; <&twice> }
law ':temp changes a variable while the pattern runs, and no longer', ('11', '55', '15', '1', '5', ''), -> $s { my $before = so $s ~~ / ^ <twice=&twice> $ /; my $in = so $s ~~ / ^ <x=&for-now> $ /; my $after = so $s ~~ / ^ <twice=&twice> $ /;
    ('outside' => alike($before, $s eq '11'), 'inside' => alike($in, $s eq '55'), 'again' => alike($after, $s eq '11'), 'the variable' => equal($level, 1)) };
my $kept = 1;
my regex kept-twice { $kept $kept }
my regex for-good { :let $kept = 5; <&kept-twice> }
law ':let keeps the new value when the pattern matches', ('55',), -> $s { $kept = 1; ('matches' => so($s ~~ / ^ <x=&for-good> $ /), 'kept' => equal($kept, 5)) };
law 'and gives the old one back when it does not', ('23', '11', '5', ''), -> $s { $kept = 1; ('no match' => !($s ~~ / ^ <x=&for-good> $ /), 'as it was' => equal($kept, 1)) };

# White space.
my grammar Spacey { rule TOP { ^ <foo> }; rule foo { foo }; token tight { ^ <foo> } }
my grammar Tight  { rule TOP { ^<foo> }; rule foo { foo } }
law 'in a rule a space after ^ is white space, and no space is none', pairs-of(('', ' ', '   ', "\n"), ('foo', 'foo ', 'bar'), :n(12)), -> $before, $word { my $s = $before ~ $word; my $foo = $word.starts-with('foo');
    ('^ <foo>' => alike(so(Spacey.parse($s)), $foo), '^<foo>' => alike(so(Tight.parse($s)), $foo && $before eq ''), 'a token' => alike(so(Spacey.parse($s, :rule<tight>)), $foo && $before eq ''), 'called with \ ' => alike(so(Spacey.parse\ ($s)), $foo)) };
law 'under :s the space before the first atom is nothing, the one after the last is white space', pairs-of(('', ' ', '  ', 'z'), ('', ' ', '   ', 'mef', ' mef', '.'), :n(24)), -> $before, $after { my $s = $before ~ 'abc  def' ~ $after; my $ws = $after.starts-with(' ') ?? $after.chars - $after.trim-leading.chars !! 0;
    (":s'abc' def" => equal(($s ~~ m/:s'abc' def/).chars, 8), 'before' => equal(($s ~~ m:s/     abc def/).from, $before.chars), ':s inside' => equal(($s ~~ m/:s     abc def/).from, $before.chars), 'after' => alike(text($s ~~ m/:s abc def  /), $after.starts-with('mef') ?? Nil !! 'abc  def' ~ ' ' x $ws)) };
law 'and starts anew in a pattern made anew', (1 .. 4).list, -> $n { my token anew { :state $z++; c $z }; alike((1 .. $n).map({ text("c$_" ~~ &anew) }).eager.List, (1 .. $n).map({ "c$_" }).List) };

done-laws;
