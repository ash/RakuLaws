# Laws behind roast/S05-metachars/line-anchors.t and newline.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Short strings with many line ends.
my @lines = flat '', "\n", "\n\n", "a\n", "\na", (^150).map({ (^rnd(9)).map({ ('a', 'b', "\n", "\n")[rnd(4)] }).join });
sub places($s, $r) { $s.match($r, :g).map(*.from).List }

law '^ matches at the start only',                @lines, -> $s { alike(places($s, / ^ /), (0,)) };
law '$ matches at the end only',                  @lines, -> $s { alike(places($s, / $ /), ($s.chars,)) };
law '^^ matches at the start and after each line end but the last thing in the string', @lines, -> $s {
    alike(places($s, / ^^ /), (0 .. $s.chars).grep({ $_ == 0 || $_ < $s.chars && $s.substr($_ - 1, 1) eq "\n" }).List) };
law '$$ matches before each line end, and at the end unless a line has just ended', @lines, -> $s {
    alike(places($s, / $$ /), (0 .. $s.chars).grep({ $_ == $s.chars ?? !$s.ends-with("\n") !! $s.substr($_, 1) eq "\n" }).List) };
law '^^ \N* finds the lines of a string',         @lines.grep(*.chars).eager, -> $s {
    alike($s.match(/ ^^ \N* /, :g).map(~*).List, $s.lines.List) };
law 'the beginnings of lines are as many as their ends', @lines.grep(*.chars).eager, -> $s {
    equal(places($s, / ^^ /).elems, places($s, / $$ /).elems) };
law 'a text between ^^ and $$ is a line',         pairs-of(@lines, ('', 'a', 'b', 'ab', 'aa', 'ba'), :n(300)), -> $s, $t {
    alike(so($s ~~ / ^^ $t $$ /), so ($s.chars ?? $s.lines !! ('',)).first(* eq $t, :k).defined) };
law 'an anchor takes no room',                    @lines, -> $s {
    ('^' => equal(($s ~~ / ^ /).chars, 0), '$' => equal(($s ~~ / $ /).chars, 0), '^ $' => alike(so($s ~~ / ^ $ /), $s eq ''),
     '^^ ^' => so($s ~~ / ^^ ^ /), '<after ^>' => equal(($s ~~ / <?after ^> /).from, 0), '<after $>' => equal(($s ~~ / <?after $> /).from, $s.chars)) };

# \n and its opposite.
my @ends = "\n", "\r\n", "\r", "\x[85]", "\x[2028]", "\x[2029]", "\x[0B]", "\x[0C]";
law '\n matches every kind of line end, \N none of them', @ends, -> $e {
    ('\n' => so($e ~~ / ^ \n $ /), '\N' => !($e ~~ / \N /), '\v' => so($e ~~ / ^ \v $ /), '\s' => so($e ~~ / ^ \s $ /), '\h' => !($e ~~ / \h /)) };
law '\N matches every character that is not a line end', strings(:n(80)).grep(*.chars).eager, -> $s {
    alike($s.match(/ \N /, :g).map(~*).List, $s.comb.grep({ $_ ne any @ends }).List) };
law 'a dot matches every character, line ends too', (|@lines, |@ends), -> $s { equal($s.match(/ . /, :g).elems, $s.chars) };

# An anchor cannot be repeated.
law 'a quantifier on an anchor is an error',      pairs-of(<^ ^^ $ $$>, <+ * ?>, :n(12)), -> $a, $q {
    throws-a({ use MONKEY-SEE-NO-EVAL; EVAL "/ $a$q /" }, X::Syntax::Regex::NonQuantifiable) };

law 'CR LF is one line end: there is no ^^ or $$ between the two', (|("a\n", "\n", "a\nb", "a\n\nb", "\n\n", "a\n \nb"), |@lines.head(60)), -> $s { my $t = $s.subst("\n", "\r\n", :g); my sub span($m) { $m ?? ($m.from, $m.to) !! Nil }
    ('^^' => alike(places($t, / ^^ /), places($s, / ^^ /)), '$$' => alike(places($t, / $$ /), places($s, / $$ /)), '^^\s*$$' => alike(span($t ~~ /^^\s*$$/), span($s ~~ /^^\s*$$/)), 'not after a letter' => !("a\r\n" ~~ /^^\s*$$/)) };

done-laws;
