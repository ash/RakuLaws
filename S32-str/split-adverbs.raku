# Laws behind roast/S32-str/split.t and split-simple.t: :v, :k, :kv, :p, :skip-empty and a limit in every combination,
# for separators that are a string, a number, a regex, a regex without width, or a list of any of these.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Where the separators are, worked out by hand: at each place the longest needle of the list that is there, then on from its end.
# Each is [from, to, which needle, its text].
sub by-text($x, @needles) {
    my @found; my $at = 0;
    while $at < $x.chars {
        my $k = (^@needles).grep({ my $n = ~@needles[$_]; $n.chars && $x.substr($at, $n.chars) eq $n }).max({ (~@needles[$_]).chars });
        if $k ~~ Int { my $n = ~@needles[$k]; @found.push: [$at, $at + $n.chars, $k, $n]; $at += $n.chars } else { $at++ }
    }
    @found
}
# For a regex: the same from a test on one character (runs of characters that pass it, or each one), or on the place between two.
sub by-class($x, &in, $run) {
    my @found; my $at = 0;
    while $at < $x.chars {
        if in($x.substr($at, 1)) { my $to = $at + 1; $to++ while $run && $to < $x.chars && in($x.substr($to, 1)); @found.push: [$at, $to, 0, $x.substr($at, $to - $at)]; $at = $to } else { $at++ }
    }
    @found
}
sub word($c) { ?($c ~~ /^ \w $/) }
sub between($x, &there) { my @c = $x.comb; (0 .. @c.elems).grep({ there(($_ ?? @c[$_ - 1] !! ''), (@c[$_] // '')) }).map({ [$_, $_, 0, ''] }).List }

# What split must give: a limit takes the first separators only; :skip-empty then drops the empty pieces, and never a separator.
sub expected($x, @found, $limit, $how, $skip) {
    return () if $limit < 1 || $x eq '' && !@found && $skip;
    my @use = $limit == Inf ?? @found !! @found.head($limit - 1); my @out; my $at = 0;
    for @use -> $f { my $piece = $x.substr($at, $f[0] - $at); @out.push: $piece unless $skip && $piece eq '';
        given $how { when 'v' { @out.push: $f[3] }; when 'k' { @out.push: $f[2] }; when 'kv' { @out.push: $f[2]; @out.push: $f[3] }; when 'p' { @out.push: $f[2] => $f[3] } }; $at = $f[1] }
    my $rest = $x.substr($at); @out.push: $rest unless $skip && $rest eq ''; @out.List
}
# Split's own answer with its Matches as text, so that the two can be compared.
sub plain($l) { my @at-once = $l<>; @at-once.map({ $_ ~~ Pair ?? (.key => ~.value) !! $_ ~~ Match ?? ~$_ !! $_ }).List }

my @how = ('', 'v', 'k', 'kv', 'p').List;
sub adverbs($how, $skip) { my %a; %a{$how} = True if $how; %a<skip-empty> = True if $skip; %a }
my @limits = (Inf, -1, 0, 1, 2, 3, 4, 100).List;
my @modes = (@how X (False, True) X @limits).map(*.List).List;
# Both ways to call it, and with the * or no limit at all for Inf.
# What an empty string is under a limit, when empty pieces are dropped, is not written down anywhere: that is left out.
sub both($x, $sep, $how, $skip, $limit, $want) { return True if $x eq '' && $skip && 1 <= $limit < Inf; my %a = adverbs($how, $skip); my $m = $limit == Inf ?? $x.split($sep, |%a) !! $x.split($sep, $limit, |%a); my $s = $limit == Inf ?? split($sep, $x, |%a) !! split($sep, $x, $limit, |%a);
    ('method' => alike(plain($m), $want), 'sub' => alike(plain($s), $want), '*' => $limit != Inf || $x eq '' && $skip || alike(plain($x.split($sep, *, |%a)), $want) && alike(plain(split($sep, $x, *, |%a)), $want) && alike(plain($x.split($sep, Inf, |%a)), $want)) }

my @fixed = ('', 'abcde', 'abcd', 'aaaa', 'foo bar baz', 'thisisit', '|foo|bar|baz|zoo', 'foo|bar|baz|zoo|', 'comma, separated, values', 'hello world', 'hello-world', '-a-b-c-', 'zzzzz', 'a4b5', 'ab34d5z', 'a1b24f', 'aa bb', ';').List;
my @strings = (|@fixed, |(^40).map({ (^rnd(10)).map({ one-of((|<a b e 1 2 | - ; s>, ' ')) }).join })).List;
# A try is a string, one of the 80 ways to ask, and a separator: every way comes up with every kind of separator.
sub tries(@seps, :$n = 4) { (^$n).map({ |@modes.map(-> $m { (one-of(@strings), one-of(@seps), $m) }) }).eager.List }

law 'a string that separates, with every adverb and limit', tries(('a', 'foo', ' ', 's', '|', ', ', 'zz', 'ab', '1', '-')), -> $x, $sep, $m { my ($how, $skip, $limit) = $m.list; both($x, $sep, $how, $skip, $limit, expected($x, by-text($x, [$sep]), $limit, $how, $skip)) };
my @classes = (/\d+/, *.match(/\d/).so, True), (/\d/, *.match(/\d/).so, False), (/./, { True }, False), (/<[aeiou]>/, *.match(/<[aeiou]>/).so, False), (/a/, * eq 'a', False), (/a|b/, { $_ eq 'a' || $_ eq 'b' }, False), (/\s/, * eq ' ', False),
    (/' '/, * eq ' ', False), (/\s+/, * eq ' ', True), (/'|'/, * eq '|', False), (/s/, * eq 's', False), (/<[;|]>+/, { $_ eq ';' || $_ eq '|' }, True);
law 'a regex that separates, with every adverb and limit', tries(@classes), -> $x, $c, $m { my ($how, $skip, $limit) = $m.list; both($x, $c[0], $how, $skip, $limit, expected($x, by-class($x, $c[1], $c[2]), $limit, $how, $skip)) };
law 'a list of separators: the longest one at a place, :k its number in the list', tries((<a b>, <a e i o u>, <aa a>, <a aa>, <aaa aa bb bbb>, <e 1 s>, ('foo', 'bar', '|'), <x y>, ('-', ' ', ';'))), -> $x, @l, $m { my ($how, $skip, $limit) = $m.list; both($x, @l, $how, $skip, $limit, expected($x, by-text($x, @l), $limit, $how, $skip)) };
law 'separators that start alike: the longest one wins, whatever the order they are listed in', pairs-of((^120).map({ 'a' x rnd(7) ~ 'b' x rnd(7) }).eager.List, (<aaa aa bb bbb>, <aa aaa bbb bb>, <b bb a aaaa>, <a aa aaa>)), -> $x, @l { my $want = expected($x, by-text($x, @l), Inf, 'v', False);
    alike($x.split(@l, :v).List, $want) && ($x ne 'aaaaabbbbb' || @l.sort.List !eqv <aa aaa bb bbb> || alike($want, ('', 'aaa', '', 'aa', '', 'bbb', '', 'bb', ''))) };
# A place without width: before a digit, at the edge of a word, or where white space may be. <.ws> matches at every place that is not inside a word.
my @edges = (/<?before \d>/, -> $l, $r { $r ~~ /^ \d $/ }), (/<.before \d>/, -> $l, $r { $r ~~ /^ \d $/ }), (/<.wb>/, -> $l, $r { ($l ne '' && word($l)) !== ($r ne '' && word($r)) }), (/<.ws>/, -> $l, $r { !($l ne '' && $r ne '' && word($l) && word($r)) }),
    (/<<|>>/, -> $l, $r { ($l ne '' && word($l)) !== ($r ne '' && word($r)) }), (/^/, -> $l, $r { $l eq '' }), (/$/, -> $l, $r { $r eq '' });
my @unspaced = @strings.grep({ $_ ne '' && !.contains(' ') }).List;
law 'a regex without width separates at each place it matches, with every adverb and limit', (^5).map({ |@modes.map(-> $m { (one-of(@unspaced), one-of(@edges), $m) }) }).List, -> $x, $e, $m { my ($how, $skip, $limit) = $m.list; both($x, $e[0], $how, $skip, $limit, expected($x, between($x, $e[1]), $limit, $how, $skip)) };
law 'the empty string separates every character, and no adverb shows it', (^3).map({ |@modes.map(-> $m { (one-of(@strings), $m) }) }).List, -> $x, $m { my ($how, $skip, $limit) = $m.list; my @c = $x.comb; my @all = $x eq '' ?? () !! ('', |@c, '');
    my @cut = $limit < 1 ?? () !! $limit >= @all ?? @all !! (|@all.head($limit - 1), @all.tail(@all - $limit + 1).join); both($x, '', $how, $skip, $limit, ($skip ?? @cut.grep(* ne '') !! @cut).List) };
law ':skip-empty gives nothing for a string that is empty, or only separators', ((('', ';'), ('', ''), ('', rx/^/), ('', /$/), (';', ';'), (';;;', ';'), ('1234', /\d/), ('', /\d/), ('aa', <a b>))), -> $x, $sep { equal($x.split($sep, :skip-empty).elems, 0) && equal(split($sep, $x, :skip-empty).elems, 0) };

# What is in the answer
law 'with :v a regex leaves its Matches, with their captures, between the pieces', (|@strings, 'a4b5', 'hello world', 'abc def ghi', 'a1x2'), -> $x { my @a = $x.split(/(<[aeiou\d]>)(.)/, :v); my @m = $x.match(/(<[aeiou\d]>)(.)/, :g); my @b = $x.split(/(\s+)/, :v); my @s = $x.comb(/\s+/);
    ('elems' => equal(@a.elems, 2 * @m + 1) && equal(@b.elems, 2 * @s + 1), 'Matches' => so(@a[1, 3 ...^ * >= @a].all ~~ Match) || !@m, 'pieces' => so(@a[0, 2 ...^ * >= @a].all ~~ Str), 'captures' => alike(@a[1, 3 ...^ * >= @a].map({ ~.[0], ~.[1] }).List, @m.map({ ~.[0], ~.[1] }).List),
     'each captured' => alike(@b[1, 3 ...^ * >= @b].map(~*).List, @s.List), 'joined' => same-str(@a.join, $x) && same-str(@b.join, $x)) };
law 'a Cool is split as its string, by a Cool as by its string', (|(|('', 'v', 'k', 'kv', 'p').map({ (123, '2', ($_, False, Inf)) }), (4, '', ('', True, Inf)), ('a1b', 1, ('', False, Inf)), (123, 2, ('', False, Inf)), ('102030405', 0, ('', False, 3))), |triples-of((123, 4, 12345, 102030405, 3.14, -7, True), (2, '2', 0, 3, 1, '.', 34), @modes)).List, -> $x, $sep, $m { my ($how, $skip, $limit) = $m.list; both($x, $sep, $how, $skip, $limit, expected(~$x, by-text(~$x, [~$sep]), $limit, $how, $skip)) };
law 'a Cool is split by a regex or the empty string as its string is', triples-of((123, 4, 12345, 3.14, True), (/2/, /\d/, /<<|>>/, ''), @modes), -> $x, $sep, $m { my ($how, $skip, $limit) = $m.list; my %a = adverbs($how, $skip);
    alike(plain($x.split($sep, $limit, |%a)), plain((~$x).split($sep, $limit, |%a))) && alike(plain(split($sep, $x, $limit, |%a)), plain((~$x).split($sep, $limit, |%a))) && ($limit == 1 || $x.split($sep, $limit, |%a) ~~ Seq) };
law 'a list of separators may mix strings, numbers and regexes', @strings, -> $x { my $want = expected($x, by-class($x, { $_ eq '2' || $_ eq 'a' || $_ eq 's' }, False), Inf, '', False);
    ('string and regex' => alike($x.split(('2', /<[as]>/)).List, $want), 'regex first' => alike($x.split((/a/, 's', 2)).List, $want), 'sub' => alike(split((2, /a/, /s/), $x).List, $want), 'a number' => alike(12345.split(('2', /4/)).List, ('1', '3', '5')) && 12345.split(('2', /4/)) ~~ Seq) };
law 'a limit that is NaN is refused', (('o', 'o'), (/o/, 'o'), ((1, 2, 3), 'o'), ('', 'foo')), -> $sep, $x { throws-a({ split($sep, $x, NaN) }) && throws-a({ $x.split($sep, NaN) }) };
law 'the pieces assigned to variables: those there are, and an empty array for the rest', pairs-of(<aa b ccc>, <bb x yy>), -> $l, $r { my ($a, $b, @c) = "$l $r".split(/\s+/); same-str($a, $l) && same-str($b, $r) && alike(@c, []) };
law 'split leaves the string alone', pairs-of(@strings, @modes), -> $x, $m { my $y = $x; my $before = $x.ords.List; my %a = adverbs($m[0], $m[1]); $y.split('a', $m[2], |%a).List; $y.split(/a/, $m[2], |%a).List; alike($y.ords.List, $before) };
law 'the pieces taken one by one are the pieces taken at once', (^2).map({ |@modes.map(-> $m { (one-of(@strings), one-of(('', '', 'a', ' ', /\d/, <a b>)), $m) }) }).List, -> $x, $sep, $m { my %a = adverbs($m[0], $m[1]); my @one; @one.push(~$_) for $x.split($sep, $m[2], |%a); my @all = $x.split($sep, $m[2], |%a); alike(@one, [@all.map(~*)]) };

done-laws;
