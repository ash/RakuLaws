# Laws behind roast/S32-str/chop.t, chomp.t, trim.t, comb.t, words.t, lines.t, ords.t, length.t, substr.t, substr-rw.t, flip.t, uc.t and capitalize.t:
# the string routines on a number, a list, a Match or a path; what they give back; limits; and parts of a string that can be assigned to.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings(:n(60));
# Values that are not strings, each with the string it stands for written beside it.
my @cools = ((0, '0'), (42, '42'), (-17, '-17'), (3.25, '3.25'), (-0.5, '-0.5'), (1e100, '1e+100'), (True, 'True'), (1+2i, '1+2i'), (10 ** 20, '100000000000000000000'), ('A' .. 'C', 'A B C'), (<a Bc d>, 'a Bc d'), (1234, '1234'),
    (' ab Cd '.match(/.*/), ' ab Cd '), ('foo bar'.match(/.+/), 'foo bar'), (' foo '.IO, ' foo '), ('Xy Z'.IO, 'Xy Z')).List;
my @routines = (uc => &uc, lc => &lc, tc => &tc, tclc => &tclc, wordcase => &wordcase, flip => &flip, trim => &trim, trim-leading => &trim-leading, trim-trailing => &trim-trailing, chop => &chop, chomp => &chomp, chars => &chars, codes => -> $x { $x.codes }, ords => &ords, ord => &ord, words => &words, comb => -> $x { $x.comb }).List;
# A path's words and comb are those of its file. A list has elements of its own to reverse or comb, so it is asked only for what it does as a string.
law 'a string routine on a value that is no string answers as on its string, by method and sub', (@cools X @routines).grep({ !(.[0][0] ~~ IO::Path && .[1].key eq 'words' | 'comb') }).map({ (.[0][0], .[0][1], .[1]) }).List, -> $v, $t, $r { my $name = $r.key; my &list = { $_ ~~ Seq | List ?? .List !! $_ }; my $want = list($t."$name"());
    ('Str' => same-str($v.Str, $t), 'method' => alike(list($v."$name"()), $want), 'sub' => alike(list($r.value.($v)), $want)) };
law 'trim, case and ords of a value, against the same worked out from its characters', @cools, -> $v, $t { my @c = $t.comb; my @in = (^@c).grep({ @c[$_] ne ' ' }); my $in = @c[@in[0] .. @in[*-1]].join;
    ('trim' => same-str($v.trim, $in), 'trim-leading' => same-str($v.trim-leading, @c[@in[0] .. *].join), 'trim-trailing' => same-str($v.trim-trailing, @c[0 .. @in[*-1]].join), 'flip' => same-str($v.flip, @c.reverse.join),
     'ords' => alike($v.ords.List, @c.map(*.ord).List), 'uc' => same-str($v.uc, $t.trans('a' .. 'z' => 'A' .. 'Z'))) };
law 'the subs leave the variable they are given alone, a string or a number', (|(|@s, "foo\n", "foo\r", "foo\r\n", "   foo  \n", 'foo').map({ $_ }), 42, -7, 3.5), -> $x { my $y = $x; my $before = $x.raku; my @changed;
    for @routines { .value.($y); @changed.push: .key if $y.raku ne $before }; for 1 .. 4 -> $n { chop($y, $n); @changed.push: "chop $n" if $y.raku ne $before }; alike(@changed, []) };
law 'chop takes a count of any kind, and one past the beginning leaves nothing', pairs-of((|@s, 'bar', 'xx', 'foo', 42, 1234), (1, 2, 3, 4, 999_999, 999_999_999, 999_999_999_999, 2 ** 62, 10 ** 30)), -> $x, $n { my $t = ~$x; my $want = $n >= $t.chars ?? '' !! $t.comb.head($t.chars - $n).join;
    ('method' => same-str($x.chop($n), $want), 'sub' => same-str(chop($x, $n), $want), 'Str' => same-str($x.chop(~$n), $want) && same-str(chop($x, ~$n), $want)) };
law 'chop of the type object Str is refused, with a count and without', <chop(Str) chop(Str,10) Str.chop Str.chop(10)>, -> $code { use MONKEY-SEE-NO-EVAL; throws-a({ EVAL $code }) };

# Seqs, limits
my @texts = (|@s, 'a b  c', "a\nb\n\nc\n", 'Th3r3 4r3 s0m3 numb3rs').List;
law 'comb, split, words and lines give a Seq: of a Str or of a number, by method or sub, with a limit or none', (|@texts.head(40).grep(* ne ''), 123, 3.14, 1234567), -> $x {
    ('comb' => $x.comb ~~ Seq && $x.comb(/./) ~~ Seq && comb(/./, $x) ~~ Seq && $x.comb(/./, 2) ~~ Seq && comb(/./, $x, 2) ~~ Seq, 'split' => $x.split(',') ~~ Seq && split(/\s/, $x) ~~ Seq && $x.split(',', 2) ~~ Seq, 'words' => $x.words ~~ Seq && words($x) ~~ Seq && $x.words(2) ~~ Seq && words($x, 2) ~~ Seq,
     'lines' => $x.lines ~~ Seq && lines($x) ~~ Seq && $x.lines(2) ~~ Seq, 'Iterable' => $x.comb ~~ Iterable, 'values' => $x.comb(/./) eqv $x.Str.comb.List.Seq) };
my @limits = (0, -1, -10, 1, 2, 3, 10, Inf, *).List;
sub limited($l, $n) { $n ~~ Whatever || $n == Inf ?? $l.List !! $n < 1 ?? () !! $l.head($n).List }
law 'words with a limit: so many, all for Inf and *, never more than there are', pairs-of((|@texts, '', 'foo', 'foo bar', 1234, 'foo bar'.match(/.+/)), @limits), -> $x, $n { my @all; my $w = ''; for (~$x).comb -> $c { if $c ~~ /\s/ { @all.push: $w if $w ne ''; $w = '' } else { $w ~= $c } }; @all.push: $w if $w ne '';
    my $want = limited(@all, $n); alike($x.words($n).List, $want) && alike(words($x, $n).List, $want) };
my @ends = "\n", "\r", "\r\n";
# Lines built from their texts and any mixture of line ends, with a last end or without.
my @built = (|(^150).map({ my @l = (^(1 + rnd(6))).map({ ('a' .. 'e').head(rnd(4)).join }); @l[*-1] = 'z'; my @e = @l.map({ one-of(@ends) }); @e[*-1] = '' if rnd(2); ([@l], [@e]) }), (['a', 'b', '', 'c'], ["\n", "\r", "\r", "\r"]), (['a', 'b', '', 'c'], ["\n", "\r", "\r", '']), (['a', 'b', '', 'c'], ["\r\n" xx 4])).List;
my @roast-lines = (|("\n", "\r", "\r\n").map(-> $e { (['a', 'b', '', 'c'], [$e xx 4]) }), (['a', 'b', '', 'c'], ["\n", "\r", "\r", '']), (['a', 'b', '', 'c'], ["\n", "\r", "\r", "\r"]), (['a', 'b', 'c'], ["\n" xx 3]), (['foo', 'bar', 'baz'], ["\n" xx 3])).List;
law 'lines ends a line at LF, CR and CRLF, also mixed; limits; and :!chomp keeps the ends', (|(|(@roast-lines X (Inf, *, 2).List)), |pairs-of(@built, @limits)).List, -> $b, $n { my (@l, @e) := $b.list; my $x = (^@l).map({ @l[$_] ~ @e[$_] }).join; my $ambiguous = so (^@l).grep({ @e[$_] eq "\r" && $_ < @l.end && @l[$_ + 1] eq '' && @e[$_ + 1].starts-with("\n") });
    $ambiguous || ('lines' => alike($x.lines.List, @l.List), 'limit' => alike($x.lines($n).List, limited(@l, $n)), 'sub' => alike(lines($x).List, @l.List) && alike(lines($x, $n).List, limited(@l, $n)), ':chomp' => alike($x.lines(:chomp).List, @l.List), ':!chomp' => alike($x.lines(:!chomp).List, (@l Z~ @e).List)) };

# comb
law 'comb by a number: pieces that long, one by one for 0, below 0 and the empty string; with a limit', (|(|((0, -1) X (Inf, *, 1, 2, 3, 4, 10)).map({ ('foobarbaz', $_) }), ('abc', (1, -1))), |pairs-of((|@s.head(50), 'foobarbaz', 'abc', '', 1337), ((0, -1, -5, 1, 2, 3, 4, 100) X @limits).List)).List, -> $x, $p { my ($n, $limit) = $p.list; my @c = (~$x).comb; my $k = $n max 1; my @pieces = (0, $k ...^ * >= @c).grep(* < @c).map({ @c[$_ .. ($_ + $k - 1 min @c.end)].join }); my $want = limited(@pieces, $limit);
    ('method' => alike($x.comb($n, $limit).List, $want), 'sub' => alike(comb($n, $x, $limit).List, $want), 'no limit' => alike($x.comb($n).List, @pieces.List), 'empty' => $n > 0 || alike($x.comb('', $limit).List, $want) && alike($x.comb('').List, @pieces.List)) };
my @rx = (/\d+/, /./, /\w+/, /« a \S* /, /\S* a \S*/, /<< a \S*/, /\w (\d+)/, /<[aeiou]>/, /(.) (.)/, /:m <[o]>/).List;
my @combed = (|@texts, 'Th3r3 4r3 s0m3 numb3rs 1n th1s str1ng', 'a ab bc ad ba', 'a23 b c58', 'hello', 3.14159265358979323, 1234, (<a ab>, <bc ad ba>)).List;
law 'comb by a regex: the texts of its matches, from the left, as Strs, up to the limit', (|(|(Inf, -10, 0, 2).map({ ('Th3r3 4r3 s0m3 numb3rs 1n th1s str1ng', /\d+/, $_) }), ('a ab bc ad ba', /« a \S* /, Inf), ('a ab bc ad ba', /\S* a \S*/, Inf), ('a ab bc ad ba', /<< a \S*/, Inf), ((<a ab>, <bc ad ba>), /\S* a \S*/, Inf), ('a23 b c58', /\w (\d+)/, Inf), ('abcd', /./, 2)), |triples-of(@combed, @rx, @limits)).List, -> $x, $rx, $limit { my @m; my $at = 0; my $t = ~$x; while $at <= $t.chars && $t.match($rx, :c($at)) -> $m { @m.push: $t.substr($m.from, $m.to - $m.from); $at = $m.to }; my $want = limited(@m, $limit);
    ('method' => alike($x.comb($rx).List, @m.List) && alike($x.comb($rx, $limit).List, $want), 'sub' => alike(comb($rx, $x).List, @m.List) && alike(comb($rx, $x, $limit).List, $want), 'Strs' => so($x.comb($rx).all ~~ Str) || !@m) };
law 'comb by a string in a number: each place it is at, up to the limit', pairs-of((3.14159265358979323, 1223334444, 'aaaa', 55555), (('3', '44', 'aa', '5', 4) X @limits).List), -> $x, $p { my ($n, $limit) = $p.list; my $want = limited(~$n xx (~$x).split(~$n).elems - 1, $limit); alike($x.comb(~$n).List, (~$n xx (~$x).split(~$n).elems - 1).List) && alike($x.comb(~$n, $limit).List, $want) };
law 'comb with :match gives Matches that say where their text is, and whose gist is it in corner brackets', pairs-of(@combed.grep(Str).grep(* !~~ Numeric).List, @rx), -> $x, $rx { my @m = $x.comb($rx, :match); my @t = $x.comb($rx);
    ('Matches' => so(@m.all ~~ Match) || !@t, 'texts' => alike(@m.map(~*).List, @t.List), 'place' => so(@m.map({ $x.substr(.from, .to - .from) eq ~$_ }).all) || !@t, 'in order' => [<=](@m.map({ |(.from, .to) })), 'gist' => so(@m.map({ .gist.starts-with("｢$_｣") }).all) || !@t) };
law 'the gist of a list of Matches without captures', strings(:n(40)).grep({ .chars && !.contains("\n") }).List, -> $x { same-str($x.comb(/./, :match).List.gist, '(' ~ $x.comb.head(100).map({ "｢$_｣" }).join(' ') ~ ($x.chars > 100 ?? ' ...' !! '') ~ ')') };

# Code points and characters
my @plain = ('', 'moose', 'møøse', 'C:\Program Files', "\x[20AC] \\x020ac", "\x[5D1]\x[5D3]\x[5D9]\x[5E7]\x[5D4]", 'rántottcsirke', 'aáeéiíoóöőuúüű', 'AÁEÉIÍOÓÖŐUÚÜŰ', '»«', '>><<', |(^100).map({ (^rnd(12)).map({ one-of((0x41, 0xE9, 0x431, 0x65E5, 0x1F600, 0x10428, 0x20)) }).chrs })).List;
law 'text without combining marks has as many characters and codes as code points', (^150).map({ [(^rnd(12)).map({ one-of((0x41, 0x7A, 0xE9, 0xF8, 0x171, 0x431, 0x5D1, 0x65E5, 0x20AC, 0x1F600, 0x10428, 0x20, 0x3C, 0xBB)) })] }), -> @cp { my $x = chrs(|@cp); equal($x.chars, +@cp) && equal($x.codes, +@cp) && alike($x.ords.List, @cp.List) };
law 'the lengths written down for some texts of several scripts', (('moose', 5), ('møøse', 5), ('C:\Program Files', 16), ("בדיקה", 5), ("בדיקה 123", 9), ('rántottcsirke', 13), ('aáeéiíoóöőuúüű', 14), ('»«', 2), ('>><<', 4), ('', 0)), -> $x, $n { equal($x.chars, $n) && equal($x.codes, $n) };
law 'chr of a code point is one code and one character, beyond the BMP too', (0x41, 0x300, 0xFFFF, 0x10000, 0x1F600, 0xE0100, 0xEFFFF, 0x10FFFF, |(^80).map({ 0x10000 + rnd(0x100000) }).eager, |(^40).map({ 0x20 + rnd(0xD000) }).grep({ .chr.NFC.codes == 1 && .chr.ord == $_ }).eager), -> $c { equal($c.chr.codes, 1) && equal($c.chr.chars, 1) };
law 'a mark that does not compose with its letter is a code of its own in one character', (<. q ! 7>.List X ((0x301,), (0x308,), (0x20DD,), (0x301, 0x20DD), (0x323, 0x301))).List, -> $c, @m { my $x = $c ~ chrs(|@m);
    ('ords' => alike(ords($x).List, ($c.ord, |@m).List) && alike($x.ords.List, ($c.ord, |@m).List), 'codes' => equal($x.codes, 1 + @m), 'chars' => equal($x.chars, 1)) };

# substr: a start and a length of every kind
my @starts = 0, 1, 2, 5; my @lengths = 0, 1, 3, 100;
law 'substr takes a start and a length from the end', (^250).map({ my $x = one-of((|@s, 'foobar', 'hello foo and bar', 123456789, 1234567890)); my $n = (~$x).chars; ($x, rnd($n + 1), rnd($n + 2)) }), -> $x, $i, $k { my @c = (~$x).comb; my $n = +@c; my &cut = -> $from, $to { @c[$from ..^ ($to min $n)].join }; my $back = $n - $i;
    ('*-i' => same-str($x.substr(*-$back), cut($i, $n)) && same-str(substr($x, *-$back), cut($i, $n)), '*-i, len' => same-str($x.substr(*-$back, $k), cut($i, $i + $k)), 'i, *-k' => $n - $k < $i || same-str($x.substr($i, *-$k), cut($i, $n - $k)),
     'both' => $n - $k < $i || same-str(substr($x, *-$back, *-$k), cut($i, $n - $k))) };
law 'substr by a Range: its ends left out or not, and open at the end', (^250).map({ my $x = one-of((|@s, 'hello foo and bar', 1234567890)); my $n = (~$x).chars; my $a = rnd($n + 1); ($x, $a, $a + rnd($n + 2)) }), -> $x, $a, $b { my @c = (~$x).comb; my &cut = -> $from, $to { (^@c).grep({ $from <= $_ <= $to }).map({ @c[$_] }).join };
    ('a..b' => same-str($x.substr($a .. $b), cut($a, $b)) && same-str(substr($x, $a .. $b), cut($a, $b)), 'a..^b' => same-str($x.substr($a ..^ $b), cut($a, $b - 1)) && same-str(substr($x, $a ..^ $b), cut($a, $b - 1)), 'a..*' => same-str($x.substr($a .. *), cut($a, Inf)) && same-str(substr($x, $a .. *), cut($a, Inf)),
     'a^..b' => $a >= @c || same-str($x.substr($a ^.. $b), cut($a + 1, $b)) && same-str(substr($x, $a ^.. $b), cut($a + 1, $b)), 'a^..^b' => $a >= @c || $b <= $a || same-str($x.substr($a ^..^ $b), cut($a + 1, $b - 1)) && same-str(substr($x, $a ^..^ $b), cut($a + 1, $b - 1))) };
law 'an empty Range inside the string gives nothing', ((0 ^..^ 0), (1 ^..^ 1), (4 ^..^ 4), (2 ^..^ 3), (3 .. 2), (3 ..^ 3), (3 ^.. 3), (0 ..^ 0), (5 .. 0)).map(*.item).List, -> $r { same-str('abcdef'.substr($r), '') && same-str(substr('abcdef', $r), '') };
law 'a start or a length that is a Rat or code is its whole part', (('1234567890', 1234567890, 'abcdefghij', 'straße日本') X (0, 1, 3, 6) X (0, 1, 3)).List, -> $x, $i, $k { my $from = (~$x).comb.skip($i); my $want = $from.head($k).join; my $rest = (~$x).comb.skip($i).join;
    ('Rats' => same-str($x.substr($i + .1, $k + .8), $want) && same-str(substr($x, $i + .1, $k + .8), $want), 'Rat' => same-str($x.substr($i + .1), $rest) && same-str(substr($x, $i + .1), $rest), 'Range' => !$k || same-str($x.substr($i + .1 .. $i + $k - 1 + .8), $want) && same-str(substr($x, $i + .1 .. $i + $k - 1 + .8), $want),
     'code' => same-str($x.substr({ $i + .1 }), $rest) && same-str(substr($x, { $i + .1 }), $rest) && same-str($x.substr({ $i + .1 }, $k + .8), $want) && same-str(substr($x, $i + .1, { $k + .8 }), $want)) };
law 'a start beyond either end is a Failure of X::OutOfRange, with a length or without', triples-of((|@s, 'foo', 12345), (1, 2, 100), (0, 3, 10)), -> $x, $by, $k { my $n = (~$x).chars; my &fails = -> \f { f ~~ Failure && f.exception ~~ X::OutOfRange && !f.defined };
    ('past the end' => fails($x.substr($n + $by)) && fails(substr($x, $n + $by)) && fails($x.substr($n + $by, $k)) && fails(substr($x, $n + $by, $k)), 'before the beginning' => fails($x.substr(*-($n + $by))) && fails(substr($x, *-($n + $by), $k)) && fails($x.substr(*-($n + $by), $k))) };

# substr-rw
sub replaced($x, $from, $len, $new) { my @c = $x.comb; @c.head($from).join ~ $new ~ @c.skip($from + $len).join }
law 'substr-rw takes every kind of length and Range that substr takes', (^200).map({ my $x = one-of(('foobaz', 'gorch ding', 'abcdefghi', 'straße日本')); my $i = rnd($x.chars); ($x, $i, rnd($x.chars - $i + 1), one-of(('', 'x', 'bar', 'lengthy text'))) }), -> $x, $i, $k, $new { my $n = $x.chars; my &set = -> &how { my $y = $x; how($y); $y };
    my $want = replaced($x, $i, $k, $new); my $all = replaced($x, $i, $n, $new);
    ('Rat' => same-str(set(-> $y is rw { $y.substr-rw($i, $k + .3) = $new }), $want), '*' => same-str(set(-> $y is rw { $y.substr-rw($i, *) = $new }), $all), 'Inf' => same-str(set(-> $y is rw { $y.substr-rw($i, Inf) = $new }), $all), '*-k' => same-str(set(-> $y is rw { $y.substr-rw($i, *-($n - $i - $k)) = $new }), $want),
     'a..^b' => same-str(set(-> $y is rw { substr-rw($y, $i ..^ $i + $k) = $new }), $want), 'a^..b' => !$i || same-str(set(-> $y is rw { substr-rw($y, $i - 1 ^.. $i + $k - 1) = $new }), $want), 'a^..^b' => !$i || same-str(set(-> $y is rw { substr-rw($y, $i - 1 ^..^ $i + $k) = $new }), $want)) };
# The name stands for a place and a length, so it reads back what it was given when that has the same length.
law 'a substr-rw that is bound: what it is given is in the string and is what it then says, again and again', (^150).map({ my $x = one-of(('gorch ding', 'gloop ding', 'abcdefghi')); my $i = rnd($x.chars); ($x, $i, my $k = rnd($x.chars - $i + 1), (('a' .. 'z').head($k).join, one-of(('foo', 'longer text', 'q', ''))))}), -> $x, $i, $k, @new { my $y = $x; my $r := substr-rw($y, $i, $k); my $first = $r;
    $r = @new[0]; my $one = replaced($x, $i, $k, @new[0]); my ($a, $b) = ~$r, $y; $r = @new[1]; ('first' => same-str($first, $x.substr($i, $k)), 'string' => same-str($b, $one), 'reads back' => same-str($a, @new[0]), 'again' => same-str($y, replaced($one, $i, $k, @new[1])) && same-str(~$r, $y.substr($i, $k))) };
law 'another substr-rw that is bound stays at its place when the string changes size', (^150).map({ (one-of(('boing ding', 'abcdefghij')), 1 + rnd(5), rnd(4), 1 + rnd(3), one-of(('foo', 'x', 'lengthy text'))) }), -> $x, $k, $i, $len, $new { my $y = $x; my $r := substr-rw($y, 0, $k); my $o := substr-rw($y, $i, $len); my $before = ~$o; $r = $new;
    ('before' => same-str($before, $x.substr($i, $len)), 'after' => same-str(~$o, $y.substr($i, $len)), 'string' => same-str($y, replaced($x, 0, $k, $new))) };

done-laws;
