# Laws behind roast/S17-supply/lines.t, words.t, comb.t, split.t, encode.t and decode.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

# A text that arrives in pieces: the routines must not care where it was cut.
my @pieces     = lists-of(('a', 'b', 'bc', ' ', '  ', 'a1', '2', 'b3 ', ' c', 'Ж', 'é1', '', 'x y z'), :n(200));
my @line-parts = lists-of(("a", "b c", "\n", "a\n", "\nb", "\r\n", "\r", "x\r", "a\nb\r\nc", ''), :n(200));

law 'lines does not depend on the cuts',       @line-parts, -> @p { gives @p, *.lines, @p.join.lines };
law 'lines(:!chomp) does not depend on the cuts', @line-parts, -> @p { gives @p, *.lines(:!chomp), @p.join.lines(:!chomp) };
law 'lines(:!chomp) joined is the text',       @line-parts, -> @p { same-str emitted(Supply.from-list(@p).lines(:!chomp)).join, @p.join };
law 'words does not depend on the cuts',       @pieces, -> @p { gives @p, *.words, @p.join.words };
law 'words sees line ends as spaces',          @line-parts, -> @p { gives @p, *.words, @p.join.words };
law 'comb gives the characters',               @pieces, -> @p { gives @p, *.comb, @p.join.comb };
law 'comb(n) does not depend on the cuts',     pairs-of(@pieces, 1 .. 5), -> @p, $n { gives @p, *.comb($n), @p.join.comb($n) };
law 'comb(string) does not depend on the cuts', pairs-of(@pieces, ('a', 'b', 'ab', 'bb', 'a1')), -> @p, $s { gives @p, *.comb($s), @p.join.comb($s) };
law 'comb(regex) does not depend on the cuts', pairs-of(@pieces, (/\w\d/, /<[ab]>/, /'b' . /)), -> @p, $r { gives @p, *.comb($r), @p.join.comb($r) };
law 'comb with a limit is the head of comb',   pairs-of(@pieces, 0 .. 4), -> @p, $n {
    |gives(@p, *.comb(2, $n), @p.join.comb(2).head($n)), |gives(@p, *.comb('a', $n), @p.join.comb('a').head($n)) };

# split has something to say only once there is a piece.
my @some = @pieces.grep(*.elems).list;
law 'split(string) does not depend on the cuts', pairs-of(@some, ('a', 'b', ' ', 'bc')), -> @p, $s { gives @p, *.split($s), @p.join.split($s) };
law 'split(regex) does not depend on the cuts', pairs-of(@some, (/\d/, /<[ab]>/)), -> @p, $r { gives @p, *.split($r), @p.join.split($r) };
law 'split(:skip-empty) is split without the empty parts', pairs-of(@some, ('a', 'b', ' ')), -> @p, $s {
    gives @p, *.split($s, :skip-empty), @p.join.split($s).grep(*.chars) };
law 'split with a limit is the head of split', pairs-of(@some, 0 .. 4), -> @p, $n { gives @p, *.split('b', $n), @p.join.split('b').head($n) };
law 'the parts joined with the separator are the text', @some, -> @p { same-str emitted(Supply.from-list(@p).split('b')).join('b'), @p.join };

my @encodings = <utf8 utf-16 iso-8859-1 ascii>;
my @latin = lists-of(('a', 'bc', ' ', 'x1', "\n", 'Hello'), :n(60));
law 'encode encodes each string',              pairs-of(@latin, @encodings, :n(120)), -> @p, $enc {
    |gives(@p, *.encode($enc).map(*.list.List), @p.map(*.encode($enc).list.List)) };
law 'encode alone is utf8',                    @pieces, -> @p { gives @p, *.encode.map(*.list.List), @p.map(*.encode('utf8').list.List) };
law 'decode undoes encode',                    pairs-of(@latin, @encodings, :n(120)), -> @p, $enc {
    ('from-list' => same-str(emitted(Supply.from-list(@p.map(*.encode($enc))).decode($enc)).join, @p.join),
     'live' => same-str(emitted-live(@p.map(*.encode($enc)).list, *.decode($enc)).join, @p.join)) };
law 'decode alone is utf8',                    @pieces, -> @p {
    same-str emitted(Supply.from-list(@p.map(*.encode)).decode).join, @p.join };
law 'decode puts a line end cut in two together', (1 .. 5), -> $n {
    my @bytes = (utf8.new(13), utf8.new(10)) xx $n;
    same-str emitted(Supply.from-list(@bytes.map(*.Slip)).decode).join, "\r\n" x $n };

# Where a character of several bytes is cut in two.
table 'decode-cut-character', (<é Ж 日 𝄞>), -> $c {
    (try emitted(Supply.from-list($c.encode.list.map({ utf8.new($_) })).decode).join) // 'quits' };

done-laws;
