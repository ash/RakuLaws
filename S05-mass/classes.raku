# Laws behind roast/S05-mass/stdrules.t, charsets.t, the standard classes in properties-general.t, and the classes in rx.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @latin = (0 .. 255).map(*.chr).eager;
my @ascii = @latin.head(128).eager;

# What each standard class holds of the first 256 characters, written out.
my $high-upper = 'ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞ';
my $high-lower = 'µßàáâãäåæçèéêëìíîïðñòóôõöøùúûüýþÿ';
my %holds = upper => ('A' .. 'Z').join ~ $high-upper, lower => ('a' .. 'z').join ~ $high-lower, digit => '0123456789', xdigit => '0123456789ABCDEFabcdef',
    punct => q<!"#%&'()*,-./:;?@[\]_{}> ~ '¡§«¶·»¿', space => (9 .. 13, 32, 0x85, 0xA0).flat.map(*.chr).join, blank => "\t \x[A0]", cntrl => (flat 0 .. 31, 127 .. 159).map(*.chr).join;
%holds<alpha> = %holds<upper lower>.join ~ '_ªº';
%holds<alnum> = %holds<alpha digit>.join;
%holds<graph> = %holds<alnum punct>.join;
my %member = %holds.map({ .key => .value.ords.Set });
my @names = %holds.keys.sort.eager;
sub in-class($name, $c) { %member{$name}{$c.ord} }
sub codes(&p) { @latin.grep(&p).map(*.ord).List }

my %rx = @names Z=> (EVAL '[' ~ @names.map({ "[rx/ <.$_> /, rx/ <+$_> /, rx/ <-$_> /, rx/ <+[A\\\$!]+$_> /, rx/ <+[A\\\$!]-$_> /, rx/ <+$_>+ /, rx/ <+$_-[A\\\$!]> /, rx/ <!$_> . /]" }).join(', ') ~ ']').list;
law 'a standard class holds exactly these of the first 256 characters', @names, -> $name { my @rx = %rx{$name}.list; my $want = codes({ in-class($name, $_) }); my $not = codes({ !in-class($name, $_) });
    ('<.name>' => alike(codes({ .match(@rx[0]) }), $want), '<+name>' => alike(codes({ .match(@rx[1]) }), $want), '<-name>' => alike(codes({ .match(@rx[2]) }), $not), '<!name> .' => alike(codes({ .match(@rx[7]) }), $not)) };
law 'added to a class in brackets, or taken away from it', @names, -> $name { my @rx = %rx{$name}.list; my sub listed($c) { $c eq any('A', '$', '!') }
    ('<+[ ]+name>' => alike(codes({ .match(@rx[3]) }), codes({ listed($_) || in-class($name, $_) })), '<+[ ]-name>' => alike(codes({ .match(@rx[4]) }), codes({ listed($_) && !in-class($name, $_) })),
     '<+name-[ ]>' => alike(codes({ .match(@rx[6]) }), codes({ !listed($_) && in-class($name, $_) }))) };
law 'the runs of a class in a string are its members next to each other', pairs-of(@names, (0 .. 8).list, :n(80)), -> $name, $turn { my $s = @ascii.join.substr(13 * $turn) ~ @ascii.join.substr(0, 13 * $turn);
    my @runs; my $last = False; for $s.comb { my $in = in-class($name, $_); if $in { $last ?? (@runs[* - 1] ~= $_) !! @runs.push($_) }; $last = $in }
    alike($s.comb(%rx{$name}[5]).map(~*).List, @runs.map(~*).List) };
law 'the first punctuation among the ASCII signs', (1, 2, 3), -> $n { my $s = "\t\n\r" ~ ' !"#$%&\'()*+,-./:;<=>?@[\]^`_{|}0123456789ABCDEFGHIJabcdefghij'.substr(0, 40 + $n);
    my $a = $s ~~ / <punct> /; my $b = $s ~~ / <+punct>+ /; ('<punct>' => same-str(~$a<punct>, '!') && equal($a.from, 4), '<+punct>+' => same-str(~$b, '!"#') && equal($b.from, 4)) };
law 'print is every ASCII character but the control ones', @ascii, -> $c { alike(so($c ~~ / <print> /), 32 <= $c.ord < 127) && alike(so($c ~~ / <+print> /), so($c ~~ / <.print> /)) && alike(so($c ~~ / <-print> /), !($c ~~ / <print> /)) };
law '<+[A]+print> and <+[A]-print>', @ascii, -> $c { my $in = so $c ~~ / <print> /; ('+' => alike(so($c ~~ / ^ <+[A]+print> $ /), $in || $c eq 'A'), '-' => alike(so($c ~~ / ^ <+[A]-print> $ /), $c eq 'A' && !$in)) };
law '<:alpha>, <:space>, <:cntrl>, <:lower>, <:upper> and <:punct> hold what the classes of those names do, without _ as a letter', @ascii, -> $c {
    ('alpha' => alike(so($c ~~ / <:alpha> /), in-class('alpha', $c) && $c ne '_'), 'space' => alike(so($c ~~ / <:space> /), in-class('space', $c)), 'lower' => alike(so($c ~~ / <:lower> /), in-class('lower', $c)),
     'upper' => alike(so($c ~~ / <:upper> /), in-class('upper', $c)), 'punct' => alike(so($c ~~ / <:punct> /), in-class('punct', $c)), 'cntrl' => alike(so($c ~~ / <:cntrl> /), in-class('cntrl', $c))) };
law 'and their runs are matched whole', (1 .. 6).list, -> $n { my $space = "\t \t " x $n;
    ('alpha' => same-str('1' ~ 'abc' x $n ~ '1' ~~ / <:alpha>+ /, 'abc' x $n), 'space' => same-str('1' ~ $space ~ '1' ~~ / <:space>+ /, $space), 'lower' => same-str('A' ~ 'abc' x $n ~ 'A' ~~ / <:lower>+ /, 'abc' x $n),
     'upper' => same-str('a' ~ 'ABC' x $n ~ 'a' ~~ / <:upper>+ /, 'ABC' x $n), 'punct' => same-str('a' ~ '-./:' x $n ~ 'a' ~~ / <:punct>+ /, '-./:' x $n), 'White_Space' => same-str('a' ~ ' ' x $n ~ 'a' ~~ / <:White_Space>+ /, ' ' x $n)) };
law '<:cntrl> among the first 256', (0 .. 255).list, -> $code { alike(so($code.chr ~~ / <:cntrl> /), $code < 32 || 127 <= $code <= 159) };
law 'properties and classes in one sum', @latin, -> $c { my $hex = in-class('xdigit', $c);
    (':HexDigit - :Upper' => alike(so($c ~~ / <+ :HexDigit - :Upper > /), $hex && !in-class('upper', $c)), ':HexDigit - lower' => alike(so($c ~~ / <+ :HexDigit - lower > /), $hex && !in-class('lower', $c)),
     'xdigit - :Lower' => alike(so($c ~~ / <+ xdigit - :Lower > /), $hex && !in-class('lower', $c))) };
law '<:!Upper>* takes up to the first capital', (^80).map({ (^rnd(7)).map({ <a o é 1 - A Z Ž>[rnd(8)] }).join }).eager, -> $s { my $n = $s.comb.first({ $_ eq any(<A Z Ž>) }, :k) // $s.chars;
    ('*' => same-str(~($s ~~ / <:!Upper>* /), $s.substr(0, $n)), '+' => !$n || same-str(~($s ~~ / <:!Upper>+ /), $s.substr(0, $n))) };
# Roast says so; MoarVM takes the letters only.
law '<alpha> holds an alphabetic character that is no letter too', (0x24B6, 0x24B9, 0x24CF, 0x24D0, 0x24E9, 0x1F130).map(*.chr).list, -> $c { my $m = $c ~~ / <alpha> /; $m ?? same-str(~$m, $c) !! Mismatch.new(got => 'no match', want => $c) };

# White space.
my @vertical = 0x0A, 0x0B, 0x0C, 0x0D, 0x85, 0x2028, 0x2029;
sub is-one($code, @of) { ?@of.first(* == $code, :k).defined }
my @horizontal = flat 0x09, 0x20, 0xA0, 0x1680, 0x2000 .. 0x200A, 0x202F, 0x205F, 0x3000;
law '\v and \h hold these white space characters, and share none', (|(0 .. 255), |(0x1FF0 .. 0x2070), 0x1680, 0x180E, 0x3000, 0x3001, 0xFEFF), -> $code { my $c = $code.chr;
    ('\v' => alike(so($c ~~ / \v /), is-one($code, @vertical)), '\h' => alike(so($c ~~ / \h /), is-one($code, @horizontal)), '\V' => alike(so($c ~~ / \V /), !is-one($code, @vertical)), '\H' => alike(so($c ~~ / \H /), !is-one($code, @horizontal))) };
law 'nor do runs of them', lists-of(@horizontal, :n(40)).grep(*.elems).eager, -> $codes { my $h = $codes.map(*.chr).join; my $v = @vertical[^$codes.elems % 7].map(*.chr).join;
    ('\h is not \v' => !($h ~~ / ^ \v+ $ /) && !($h ~~ / \v /), '\h+' => ?($h ~~ / ^ \h+ $ /), '\v is not \h' => !$v || !($v ~~ / ^ \h+ $ /) && !($v ~~ / \h /) && ?($v ~~ / ^ \v+ $ /)) };

# Classes as Roast writes them, and what each should hold.
my @classes = ('[\-+]', '-+'), ('[+\-]', '-+'), ('["\\\\]', '"\\'), ('[\\\\"]', '"\\'), ('[\'\-]', "'-"), ('[<]', '<'), ('[>]', '>'), ('[><]', '<>'), ('[<>]', '<>'), ('[a<b>]', 'ab<>'), ('[-]', '-'), ('[ - ]', '-'),
    ('[b .. d]', 'bcd'), ('[b..d]', 'bcd'), ('[ b  ..  d x ]', 'bcdx'), ('+  [ a  b ]+[\-]', 'ab-'), ('+ [ab]', 'ab'), ('+[a b] + [ c ]', 'abc'), ('+ alpha - [ Jj ]', ('A' .. 'Z', 'a' .. 'z').flat.grep(none <J j>).join ~ '_'), ('+ digit + [ x ]', '0123456789x');
my @but = ('-[\-+]', '-+'), ('-[+\-]', '-+'), ('-[><]', '<>'), ('-[<>]', '<>'), ('- [b..d]', 'bcd'), ('-  [ a  b ]+[cd]', 'ab'), ('-  [ a  b ]', 'ab'), ('- digit', '0123456789'), ('-[-]', '-');
my @class-rx = (EVAL '[' ~ (|@classes, |@but).map({ "[rx/ <$_[0]> /, rx/ ^ <$_[0]> ** \{2} /, rx/ <$_[0]>+ /]" }).join(', ') ~ ']').list;
law 'a class with a hyphen, a quote, an angle bracket or spaces in it holds what is written', (^(@classes + @but)).map({ ($_, (|@classes, |@but)[$_][0]) }).eager, -> $n, $source {
    my $holds = (|@classes, |@but)[$n][1]; my $turned = $n >= @classes; my $want = codes({ .ord < 128 && ($holds.contains($_) ^^ $turned) }); my ($one, $two, $run) = @class-rx[$n].list;
    ('members' => alike(codes({ .ord < 128 && so .match($one) }), $want), 'two of them' => so($want.head.chr ~ $want.tail.chr ~~ $two), 'a run' => same-str(~(($want.map(*.chr)).join ~~ $run), $want.map(*.chr).join)) };
# Rakudo says of each, as it compiles it, that it will never match.
my @empty-class = (EVAL '[rx/ <-[]> /, rx/ a <-[]> /, rx/ <[]> /]').list;
law '<-[]> matches nothing, as <!> does', strings(:n(40)), -> $s { my @rx = @empty-class; ('<-[]>' => !($s ~~ @rx[0]), 'after a' => !($s ~ 'abc' ~~ @rx[1]), '<[]>' => !($s ~~ @rx[2])) };
law '<!same> holds between two characters that differ, and <?same> between two that do not', pairs-of(<a b c - 1>.list, <a b c - 1>.list), -> $a, $b { my $s = $a ~ $b;
    ('<!same>' => alike(so($s ~~ / ^ . <!same> . /), $a ne $b), '<?same>' => alike(so($s ~~ / ^ . <?same> . /), $a eq $b), 'after a' => alike(so('a' ~ $b ~ 'c' ~~ / ^ a <!same> /), $b ne 'a')) };

done-laws;
