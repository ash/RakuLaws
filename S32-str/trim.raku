# Laws behind roast/S32-str/trim.t, chomp.t, chop.t, indent.t and space-chars.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @blank = '', ' ', '  ', "\t", "\n", " \t\n ", "\r\n", "\x[3000]", "\x[2003] ", "\x[A0]";
my @core = flat '', 'a', 'a b', "a\tb", 'é', "in\nside", words-domain(:n(40));
my @plain = strings;      # taken first: strings draws its values when it is read, not when it is called
my @s = flat @plain, triples-of(@blank, @core, @blank, :n(150)).map({ $_[0] ~ $_[1] ~ $_[2] });
my @parts = triples-of(@blank, @core.grep(*.chars), @blank, :n(300));

# trim
law 'trim takes the white space off both ends', @parts, -> $l, $core, $r {
    ('trim' => same-str(($l ~ $core ~ $r).trim, $core), 'leading' => same-str(($l ~ $core ~ $r).trim-leading, $core ~ $r),
     'trailing' => same-str(($l ~ $core ~ $r).trim-trailing, $l ~ $core)) };
law 'trim is trim-leading and trim-trailing in either order', @s, -> $x {
    same-str($x.trim, $x.trim-leading.trim-trailing) && same-str($x.trim, $x.trim-trailing.trim-leading) };
law 'the trims are idempotent',              @s, -> $x {
    ('trim' => same-str($x.trim.trim, $x.trim), 'leading' => same-str($x.trim-leading.trim-leading, $x.trim-leading),
     'trailing' => same-str($x.trim-trailing.trim-trailing, $x.trim-trailing)) };
law 'what a trim gives has no white space at that end', @s, -> $x {
    ('trim' => $x.trim !~~ /^\s | \s$/, 'leading' => $x.trim-leading !~~ /^\s/, 'trailing' => $x.trim-trailing !~~ /\s$/) };
law 'what a trim takes off is white space only', @s, -> $x { my ($l, $t) = $x.trim-leading, $x.trim-trailing;
    ('leading' => $x.ends-with($l) && so($x.substr(0, $x.chars - $l.chars) ~~ /^\s*$/),
     'trailing' => $x.starts-with($t) && so($x.substr($t.chars) ~~ /^\s*$/),
     'chars' => equal($x.trim.chars, $l.chars + $t.chars - $x.chars) || so($x ~~ /^\s*$/)) };
law 'trim is what a regex for the ends would take', @s, -> $x {
    ('trim' => same-str($x.trim, $x.subst(/^\s+/, '').subst(/\s+$/, '')), 'leading' => same-str($x.trim-leading, $x.subst(/^\s+/, '')),
     'trailing' => same-str($x.trim-trailing, $x.subst(/\s+$/, ''))) };
law 'a string with no white space at its ends is not changed', @core, -> $x {
    same-str($x.trim, $x) && same-str($x.trim-leading, $x) && same-str($x.trim-trailing, $x) };
law 'a string of white space trims to nothing', @blank, -> $x {
    same-str($x.trim, '') && same-str($x.trim-leading, '') && same-str($x.trim-trailing, '') };
law 'the trim subs agree with the methods',  @s, -> $x {
    same-str(trim($x), $x.trim) && same-str(trim-leading($x), $x.trim-leading) && same-str(trim-trailing($x), $x.trim-trailing) };
law 'trim leaves its invocant alone and gives a Str', @s, -> $x { my $y = $x; $y.trim; $y.trim-leading; $y.trim-trailing;
    same-str($y, $x) && $x.trim ~~ Str };
law 'trim keeps the words',                  @s, -> $x { alike($x.trim.words.List, $x.words.List) };
law 'trim on a number is its string',        (flat ints(:n(40)), rats(:n(40))), -> $v { same-str($v.trim, ~$v) };

# chomp
my @nl = "\n", "\r\n", "\r", "\x[85]", "\x[2028]", "\x[2029]";
my @body = @s.grep({ $_ !~~ /\n$/ }).list;
law 'chomp takes one line end off the end',  pairs-of(@body, @nl), -> $x, $nl { same-str(($x ~ $nl).chomp, $x) };
law 'chomp takes only one line end',         triples-of(@body, @nl, @nl), -> $x, $a, $b {
    $a eq "\r" && $b eq "\n" || same-str(($x ~ $a ~ $b).chomp, $x ~ $a) };
law 'chomp changes nothing when there is no line end at the end', @body, -> $x { same-str($x.chomp, $x) };
law 'chomp takes at most one character, from the end', @s, -> $x {
    $x.starts-with($x.chomp) && $x.chars - $x.chomp.chars == 0 | 1 };
law 'chomp is what a regex for the end would take', @s, -> $x { same-str($x.chomp, $x.subst(/\n$/, '')) };
law 'the sub chomp agrees with the method',  pairs-of(@s, @nl), -> $x, $nl { same-str(chomp($x ~ $nl), ($x ~ $nl).chomp) && same-str(chomp($x), $x.chomp) };
law 'chomp leaves its invocant alone',       pairs-of(@body, @nl), -> $x, $nl { my $y = $x ~ $nl; $y.chomp; same-str($y, $x ~ $nl) };
law 'lines are the chomped pieces',          pairs-of(@core.grep({ !.contains("\n") }), @nl), -> $x, $nl {
    $x eq '' || same-str(($x ~ $nl).lines[0], ($x ~ $nl).chomp) };

# chop
law 'chop takes the last character',         @s, -> $x { same-str($x.chop, $x.chars ?? $x.substr(0, $x.chars - 1) !! '') };
law 'chop(n) takes the last n characters',   pairs-of(@s, (0 .. 8)), -> $x, $n { same-str($x.chop($n), $x.substr(0, ($x.chars - $n) max 0)) };
law 'chop(n) is chop n times',               pairs-of(@s, (0 .. 5)), -> $x, $n { my $y = $x; $y = $y.chop for ^$n; same-str($x.chop($n), $y) };
law 'chop undoes appending a character',     pairs-of(@s, ('a', ' ', "\n", 'é', '𝄞')), -> $x, $c { same-str(($x ~ $c).chop, $x) };
law 'chop(0) changes nothing, chop(chars) leaves nothing', @s, -> $x {
    same-str($x.chop(0), $x) && same-str($x.chop($x.chars), '') && same-str($x.chop(1), $x.chop) };
law 'the sub chop agrees with the method',   pairs-of(@s, (0 .. 5)), -> $x, $n { same-str(chop($x), $x.chop) && same-str(chop($x, $n), $x.chop($n)) };
law 'chop leaves its invocant alone',        @s, -> $x { my $y = $x; $y.chop; $y.chop(2); same-str($y, $x) };
law 'chop is flip, drop the first, flip',    @s.grep({ .chars == .codes }).list, -> $x { same-str($x.chop, $x.flip.substr($x.chars min 1).flip) };

# indent
my @text-line = flat 'a', 'quack', 'two words', 'é', words-domain(:n(30));
my @texts = lists-of(@text-line, :n(100), :max(5)).grep(*.elems).list;
law 'indent(n) puts n spaces before every line', pairs-of(@texts, (0 .. 6)), -> @l, $n {
    ('one line' => same-str(@l[0].indent($n), ' ' x $n ~ @l[0]),
     'lines' => same-str(@l.join("\n").indent($n), @l.map({ ' ' x $n ~ $_ }).join("\n")),
     'ended' => same-str((@l.join("\n") ~ "\n").indent($n), @l.map({ ' ' x $n ~ $_ ~ "\n" }).join)) };
law 'indent(-n) undoes indent(n)',           pairs-of(@texts, (0 .. 6)), -> @l, $n { my $x = @l.join("\n");
    same-str($x.indent($n).indent(-$n), $x) };
law 'indents add up',                        triples-of(@texts, (0 .. 5), (0 .. 5)), -> @l, $n, $m { my $x = @l.join("\n");
    ('add' => same-str($x.indent($n).indent($m), $x.indent($n + $m)), 'take' => same-str($x.indent($n + $m).indent(-$m), $x.indent($n))) };
law 'indent(0) changes nothing',             @texts, -> @l { same-str(@l.join("\n").indent(0), @l.join("\n")) };
law 'indent(*) takes off the indentation all lines share', pairs-of(@texts, (0 .. 5)), -> @l, $n {
    my @in = @l.kv.map(-> $i, $v { ' ' x ($n + $i % 3) ~ $v });
    same-str(@in.join("\n").indent(*), @l.kv.map(-> $i, $v { ' ' x ($i % 3) ~ $v }).join("\n")) };
law 'indent(*) after indent(n) is the text',  pairs-of(@texts, (0 .. 6)), -> @l, $n { my $x = @l.join("\n");
    same-str($x.indent($n).indent(*), $x) };
law 'lines that are empty are not indented', pairs-of(@texts, (1 .. 5)), -> @l, $n {
    same-str((@l[0] ~ "\n\n" ~ @l[0]).indent($n), ' ' x $n ~ @l[0] ~ "\n\n" ~ ' ' x $n ~ @l[0]) };
law 'indent keeps the number of lines and their text', pairs-of(@texts, (0 .. 6)), -> @l, $n { my $x = @l.join("\n");
    alike($x.indent($n).lines.map(*.trim-leading).List, $x.lines.List) };

# The characters that are white space, and those that are not although they look it.
my @breaking = 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x1680, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008,
    0x2009, 0x200A, 0x2028, 0x2029, 0x205F, 0x3000, 0x85, 0xA0, 0x202F;
my @not-space = 0x2060, 0xFEFF, 0x200B, 0x200C, 0x200D, 0x180E;
law 'a white space character is \s, splits words and is trimmed', @breaking, -> $c { my $ch = $c.chr;
    ('\s' => ?($ch ~~ /^\s$/), 'words' => alike("a{$ch}b".words.List, <a b>), 'trim' => same-str("{$ch}a{$ch}".trim, 'a'),
     'property' => ?uniprop($c, 'White_Space')) };
law 'a character that is not white space is kept', @not-space, -> $c { my $ch = $c.chr;
    ('\s' => !($ch ~~ /^\s$/), 'words' => equal("a{$ch}b".words.elems, 1), 'trim' => same-str("{$ch}a{$ch}".trim, "{$ch}a{$ch}")) };
law 'chr and ord round-trip the space characters', (flat @breaking, @not-space, 0x2060, 0x202F), -> $c { equal($c.chr.ord, $c) };
law 'EN QUAD and EM QUAD are normalized to EN SPACE and EM SPACE', (0x2000 => 0x2002, 0x2001 => 0x2003), -> $p {
    equal($p.key.chr.ord, $p.value) };

table 'trim',   @s.head(80), -> $x { $x.trim };
table 'chomp',  ("a\n", "a\r\n", "a\r", "a\n\n", "a\n\r", "\n", "\r\n", "a\x[2028]", "a\x[85]", "a\x[0B]", "a\x[0C]", "a ", "a\t"), -> $x { $x.chomp };
table 'indent', triples-of(('a', '  a', "\ta", " \ta", "a\n  b", "  a\n b\n", "\n", "  \n  a", "\x[2000]a"), (-5 .. 5), (1,), :n(120)), -> $x, $n, $ { $x.indent($n) };
table 'indent whatever', ('a', '  a', "\ta", " \ta", "a\n  b", "  a\n b\n", "   a\n  b\n    c", "\n", "  \n  a", "    a\n\n    b"), -> $x { $x.indent(*) };
table 'is space', (flat 0 .. 0x20, 0x7F .. 0xA0, 0x1680, 0x180E, 0x2000 .. 0x200F, 0x2028 .. 0x202F, 0x205F, 0x2060, 0x3000, 0xFEFF), -> $c { ?($c.chr ~~ /^\s$/) };

done-laws;
