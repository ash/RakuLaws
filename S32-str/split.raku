# Laws behind roast/S32-str/split.t, split-simple.t, comb.t, words.t and lines.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @small = flat '', 'a', ',', 'a,b', 'a,,b', ',a,', ',,', 'abab', 'a b  c', 'banana', 'é,é',
    (^120).map({ (^rnd(11)).map({ one-of(('a', 'a', 'b', ',', ',', 'é', ' ')) }).join });
my @s = flat @small, strings(:n(60));
my @seps = ',', 'a', ',,', 'ab', ' ', 'é', 'zz', 'an', 'aa';
my @ss = pairs-of(@s, @seps);
my @ssn = (^400).map({ (one-of(@s), one-of(@seps), 1 + rnd(5)) }).list;

# split
law 'joining the pieces with the separator gives the string back', @ss, -> $x, $sep { same-str($x.split($sep).join($sep), $x) };
law 'split gives one piece more than the separators found', @ss, -> $x, $sep { equal($x.split($sep).elems, $x.indices($sep).elems + 1) };
law 'no piece holds the separator',          @ss, -> $x, $sep { so $x.split($sep).none.contains($sep) };
law 'a string without the separator is one piece', @ss, -> $x, $sep { $x.contains($sep) || alike($x.split($sep).List, ($x,)) };
law 'the pieces are Strs',                   @ss, -> $x, $sep { so $x.split($sep).all ~~ Str };
law 'splitting on the empty string gives the characters, with an empty piece at each end', @s, -> $x {
    alike($x.split('').List, $x eq '' ?? () !! ('', |$x.comb, '')) };
law 'the sub split takes the separator first', @ss, -> $x, $sep { alike(split($sep, $x).List, $x.split($sep).List) };
law 'a limit stops the splitting',           @ssn, -> $x, $sep, $n { my @all = $x.split($sep); my @some = $x.split($sep, $n);
    ('elems' => equal(@some.elems, @all.elems min $n), 'join' => same-str(@some.join($sep), $x),
     'head' => alike(@some.head($n - 1).List, @all.head($n - 1).List), 'sub' => alike(split($sep, $x, $n).List, @some.List)) };
law 'a limit of zero or less gives nothing, of Inf or * everything', @ss, -> $x, $sep {
    ('0' => alike($x.split($sep, 0).List, ()), '-1' => alike($x.split($sep, -1).List, ()),
     'Inf' => alike($x.split($sep, Inf).List, $x.split($sep).List), '*' => alike($x.split($sep, *).List, $x.split($sep).List)) };
law ':skip-empty leaves out the empty pieces', @ss, -> $x, $sep {
    alike($x.split($sep, :skip-empty).List, $x.split($sep).grep(*.chars).List) };
law 'a regex of the separator splits as the separator does', @ss, -> $x, $sep { alike($x.split(/ $sep /).List, $x.split($sep).List) };
law ':v puts the separators between the pieces', @ss, -> $x, $sep { my @p = $x.split($sep); my @v = $x.split($sep, :v);
    ('elems' => equal(@v.elems, 2 * @p.elems - 1), 'join' => same-str(@v.join, $x),
     'value' => alike(@v.List, @p.map({ ($_, $sep) }).flat.head(2 * @p.elems - 1).List)) };
law ':k puts 0, the place of the only separator, between the pieces', @ss, -> $x, $sep { my @p = $x.split($sep);
    alike($x.split($sep, :k).List, @p.map({ ($_, 0) }).flat.head(2 * @p.elems - 1).List) };
law ':kv and :p say which separator and what it was', @ss, -> $x, $sep { my @p = $x.split($sep);
    ('kv' => alike($x.split($sep, :kv).List, @p.map({ ($_, 0, $sep) }).flat.head(3 * @p.elems - 2).List),
     'p' => alike($x.split($sep, :p).List, @p.map({ ($_, 0 => $sep) }).flat.head(2 * @p.elems - 1).List)) };
law 'with a regex :v gives the Match of each separator', @ss, -> $x, $sep { my @v = $x.split(/ $sep /, :v);
    same-str(@v.join, $x) && so @v[1, 3 ... *].all ~~ Match };
law 'a regex that matches the empty string splits between the characters', @s, -> $x {
    my $want = ('', |$x.comb, '');
    ('<?>' => alike($x.split(/<?>/).List, $want), 'empty' => alike($x.split(/''/).List, $want),
     'x*' => $x.contains('q') || alike($x.split(/q*/).List, $want)) };
law 'several separators: joining with :v gives the string back', triples-of(@s, @seps, @seps), -> $x, $a, $b {
    ('join' => same-str($x.split(($a, $b), :v).join, $x), 'none' => so $x.split(($a, $b)).none.contains($a),
     'same twice' => alike($x.split(($a, $a)).List, $x.split($a).List)) };
law 'several separators of one character split at each of them', pairs-of(@s, ((',', ' '), ('a', 'b'), ('é', ',', 'a'))), -> $x, $seps {
    my @want = ''; for $x.comb { if $_ eq $seps.any { @want.push: '' } else { @want[*-1] ~= $_ } }
    alike($x.split($seps).List, @want.List) };
law 'with several separators :k says which one', pairs-of(@s, ((',', ' '), ('a', 'b'), ('é', ',', 'a'))), -> $x, $seps {
    my @k = $x.split($seps, :k); my @v = $x.split($seps, :v);
    so (1, 3 ...^ * >= @k.elems).map({ $seps[@k[$_]] eq @v[$_] }).all };
law 'a number is split as its string',       pairs-of(ints(:n(80)), (0 .. 9)), -> $v, $d { alike($v.split($d).List, (~$v).split(~$d).List) };

# join
my @lists = lists-of(@s.head(60));
law 'join is reduction with ~ and the separator', pairs-of(@lists, @seps), -> @l, $sep {
    my $want = ''; for @l.kv -> $i, $v { $want ~= $sep if $i; $want ~= $v }
    same-str(@l.join($sep), $want) };
law 'the sub join takes the separator first', pairs-of(@lists, @seps), -> @l, $sep {
    same-str(join($sep, @l), @l.join($sep)) && same-str(join($sep, |@l), @l.join($sep)) };
law 'the length of a join',                  pairs-of(@lists, @seps), -> @l, $sep {
    equal(@l.join($sep).chars, @l.map(*.chars).sum + $sep.chars * ((@l.elems - 1) max 0)) };
law 'join without a separator is concatenation', @lists, -> @l { same-str(@l.join, @l.join('')) && same-str(@l.join, [~] @l) };
law 'splitting a join gives the list back when no element holds the separator', lists-of(words-domain, :max(6)), -> @l {
    !@l || alike(@l.join(',').split(',').List, @l.List) };

# comb
law 'comb gives the characters',             @s, -> $x { same-str($x.comb.join, $x) && equal($x.comb.elems, $x.chars) && so $x.comb.all.chars == 1 };
law 'comb is substr at every position',      @s, -> $x { alike($x.comb.List, (^$x.chars).map({ $x.substr($_, 1) }).List) };
law 'comb(n) cuts into pieces of n characters', pairs-of(@s, (1 .. 6)), -> $x, $n { my @p = $x.comb($n);
    ('join' => same-str(@p.join, $x), 'elems' => equal(@p.elems, ($x.chars + $n - 1) div $n),
     'sizes' => (!@p || (so @p.head(*-1).all.chars == $n) && 1 <= @p.tail.chars <= $n), 'sub' => alike(comb($n, $x).List, @p.List)) };
law 'comb(n) with a limit gives the first pieces', triples-of(@s, (1 .. 4), (0 .. 5)), -> $x, $n, $limit {
    alike($x.comb($n, $limit).List, $x.comb($n).head($limit).List) };
law 'comb with a string gives one copy for each place it is found', @ss, -> $x, $t {
    alike($x.comb($t).List, ($t xx $x.indices($t).elems).List) };
law 'comb with a string and a limit',        @ssn, -> $x, $t, $n { alike($x.comb($t, $n).List, $x.comb($t).head($n).List) };
law 'comb with a regex gives what matches',  @s, -> $x {
    ('dot' => alike($x.comb(/./).List, $x.comb.List), 'literal' => alike($x.comb(/a/).List, $x.comb('a').List),
     'words' => alike($x.comb(/\S+/).List, $x.words.List), 'sub' => alike(comb(/\S+/, $x).List, $x.comb(/\S+/).List)) };
law 'a regex that matches the empty string matches once at every position', @s.grep({ !.contains('q') }).list, -> $x {
    ('q*' => alike($x.comb(/q*/).List, ('' xx $x.chars + 1).List), '<?>' => equal($x.comb(/<?>/).elems, $x.chars + 1),
     'optional' => same-str($x.comb(/a?/).join, 'a' x $x.comb('a').elems)) };
law 'comb with a regex and a limit gives the first matches', pairs-of(@s, (0 .. 5)), -> $x, $n {
    alike($x.comb(/\S+/, $n).List, $x.comb(/\S+/).head($n).List) };
law 'comb with :match gives Matches of the same text', @s, -> $x { my @m = $x.comb(/\S+/, :match);
    (so @m.all ~~ Match) && alike(@m.map(~*).List, $x.comb(/\S+/).List) };
law 'what comb leaves out is what split gives', @s, -> $x {
    alike($x.split(/\s+/, :skip-empty).List, $x.comb(/\S+/).List) };
law 'a number is combed as its string',      ints(:n(80)), -> $v { alike($v.comb.List, (~$v).comb.List) && alike($v.comb(2).List, (~$v).comb(2).List) };

# words
my @w = words-domain;
my @wl = lists-of(@w);
my @blank = ' ', '  ', "\t", "\n", " \t ", "\r\n", "\x[3000]", "\x[2003] ";
law 'words of words joined by white space are the words', pairs-of(@wl, @blank), -> @l, $sep {
    ('plain' => alike(@l.join($sep).words.List, @l.List), 'padded' => alike(($sep ~ @l.join($sep) ~ $sep).words.List, @l.List)) };
law 'no word is empty or holds white space', @s, -> $x { so $x.words.all ~~ /^ \S+ $/ };
law 'words taken again from the words are the same', @s, -> $x { alike($x.words.join(' ').words.List, $x.words.List) };
law 'the words in order make the string without its white space', @s, -> $x { same-str($x.words.join, $x.subst(/\s+/, '', :g)) };
law 'words with a limit gives the first words', pairs-of(@s, (0 .. 5)), -> $x, $n { alike($x.words($n).List, $x.words.head($n).List) };
law 'the sub words agrees with the method',  @s, -> $x { alike(words($x).List, $x.words.List) };
law 'trimming does not change the words',    @s, -> $x { alike($x.trim.words.List, $x.words.List) && alike((" $x\n").words.List, $x.words.List) };
law 'a string of white space has no words',  @blank, -> $x { equal($x.words.elems, 0) && equal(($x x 3).words.elems, 0) };
law 'the words of a concatenation with a space between', pairs-of(@s, @s), -> $x, $y {
    alike(($x ~ ' ' ~ $y).words.List, (|$x.words, |$y.words)) };

# lines
my @line = flat '', 'a', 'two words', '  indented', 'é𝄞', @w.head(40);
my @ll = lists-of(@line);
my @nl = "\n", "\r\n", "\r", "\x[85]", "\x[2028]", "\x[2029]";
law 'lines of lines, each ended by a line end, are the lines', pairs-of(@ll, @nl), -> @l, $nl {
    alike(@l.map(* ~ $nl).join.lines.List, @l.List) };
law 'the last line end may be left out',     pairs-of(@ll, @nl), -> @l, $nl {
    !@l || @l[*-1] eq '' || alike(@l.join($nl).lines.List, @l.List) };
law 'no line holds a line end',              @s, -> $x { so $x.lines.none.contains(/\n/) };
law 'lines is split on line ends, less an empty last piece', @s, -> $x { my @p = $x.split(/\n/);
    @p.pop if @p[*-1] eq ''; alike($x.lines.List, @p.List) };
law 'lines with a limit gives the first lines', triples-of(@ll, @nl, (0 .. 5)), -> @l, $nl, $n {
    alike(@l.join($nl).lines($n).List, @l.join($nl).lines.head($n).List) };
law 'the sub lines agrees with the method',  pairs-of(@ll, @nl), -> @l, $nl { my $x = @l.join($nl); alike(lines($x).List, $x.lines.List) };
law 'with :!chomp the lines keep their ends and make the string', pairs-of(@ll, @nl), -> @l, $nl { my $x = @l.map(* ~ $nl).join;
    ('join' => same-str($x.lines(:!chomp).join, $x), 'each' => alike($x.lines(:!chomp).List, @l.map(* ~ $nl).List),
     'chomped' => alike($x.lines(:!chomp).map(*.chomp).List, $x.lines.List)) };
law 'the number of lines',                   pairs-of(@ll, @nl), -> @l, $nl {
    equal(@l.map(* ~ $nl).join.lines.elems, @l.elems) && equal(@l.map(* ~ $nl).join.lines(*).elems, @l.elems) };
law 'a string with no line end is one line, the empty string none', @line, -> $x {
    $x eq '' ?? alike($x.lines.List, ()) !! alike($x.lines.List, ($x,)) };

table 'split',     pairs-of(@small.head(50), @seps, :n(150)), -> $x, $sep { $x.split($sep).List };
table 'split limit', triples-of(('', 'a', 'a,b,c', ',a,,b,'), (',', '', 'a'), (-1 .. 5), :n(120)), -> $x, $sep, $n { $x.split($sep, $n).List };
table 'split regex', pairs-of(@small.head(50), (rx/','/, rx/','+/, rx/<[a,]>/, rx/\s+/, rx/a|b/), :n(150)), -> $x, $r { $x.split($r).List };
# The pieces are written as code points: a piece that is not a whole character must not break the output.
table 'split zero-width', pairs-of(@small.head(50), (rx/''/, rx/\s*/, rx/<?>/, rx/a?/, rx/<?before a>/), :n(150)), -> $x, $r { $x.split($r).map({ .ords.join('.') }).List };
table 'comb',      pairs-of(@small.head(50), (rx/a+/, rx/<[ab]>/, rx/\w/, rx/\w+/, rx/','?/, rx/../), :n(150)), -> $x, $r { $x.comb($r).List };
table 'words',     @s, -> $x { $x.words.List };
table 'lines',     ("a\nb", "a\n\nb", "\n", "\n\n", "a\r\nb\r\n", "a\rb", "a\n\rb", "a\x[2028]b", "a\x[85]b", "a\x[0B]b", "a\x[0C]b", " \n ", "a\r\n\r\nb"), -> $x { $x.lines.List };

done-laws;
