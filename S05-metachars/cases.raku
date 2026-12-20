# Laws behind roast/S05-metachars/line-anchors.t, newline.t, tilde.t and closure.t: the patterns of those files, each tried on
# more texts than its own.
# Not covered: closure.t:27-28 and 38-41 (an assignment to a capture inside the pattern, which Rakudo does not have).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A word beside an anchor, against the lines of the text.
my @texts = "abc\ndef\nghi", "abc", "abc\n", "xabc\nghi", "ghi\nabc\ndef", "def\n\nabc";
law 'a word after ^ or ^^, and before $ or $$', (@texts X <abc bc ab def ghi d hi>).map({ (.[0], .[1]) }).eager, -> $s, $w { my @lines = $s.split("\n"); my @starts = $s.ends-with("\n") ?? @lines.head(*-1) !! @lines;
    ('^' => alike(so($s ~~ m/^$w/), $s.starts-with($w)), '^^' => alike(so($s ~~ m/^^$w/), so @starts.grep(*.starts-with($w))), '$' => alike(so($s ~~ m/$w$/), $s.ends-with($w)), '$$' => alike(so($s ~~ m/$w$$/), so @lines.grep(*.ends-with($w))),
     '\n?$$' => alike(so($s ~~ m/$w\n?$$/), so @lines.grep(*.ends-with($w)))) };
law 'the anchors with the words written in the pattern', [ (True, False, True, False, True, True, False, False, False, True, True, True, False, False, True, True, True, True, True), ], -> *@want { my $str = "abc\ndef\nghi";
    alike(($str ~~ m/^abc/, $str ~~ m/^bc/, $str ~~ m/^^abc/, $str ~~ m/^^bc/, $str ~~ m/abc\n?$$/, $str ~~ m/abc$$/, $str ~~ m/ab$$/, $str ~~ m/abc$/, $str ~~ m/^def/, $str ~~ m/^^def/, $str ~~ m/def\n?$$/, $str ~~ m/def$$/, $str ~~ m/def$/, $str ~~ m/^ghi/, $str ~~ m/^^ghi/, $str ~~ m/ghi\n?$$/, $str ~~ m/ghi$$/, $str ~~ m/ghi$/, $str ~~ m/^abc$$\n^^d.*f$$\n^^ghi$/).map(?*).List, @want.List) };
law 'all the lines in one pattern', @texts, -> $s { alike(so($s ~~ m/^abc$$\n^^d.*f$$\n^^ghi$/), $s eq "abc\ndef\nghi") };

# \n and \N anywhere in a text.
law '\n finds a line end of any kind, \N anything else', ("\n", "\o15\o12", "\o12", "a\o12", "\o15", "\x85", "\x2028", "abc", "", "a\o15\o12b", "\o12\o12"), -> $s { my @c = $s.comb; my @end = @c.grep({ .ords.all == any(|(10 .. 13), 0x85, 0x2028, 0x2029) }, :k); my @not = @c.keys.grep({ $_ ne any(@end) });
    ('\n' => alike($s.match(/\n/, :g).map(*.from).List, @end.List), '\N' => alike($s.match(/\N/, :g).map(*.from).List, @not.List), 'm/\n/' => alike(so($s ~~ m/\n/), so @end), 'm/\N/' => alike(so($s ~~ m/\N/), so @not)) };

# ~ .
my regex t1 { '(' ~ ')' 'ab' }
law '~ between fixed texts', ('c(ab)d', 'ab)d', '(a)d', 'x(ab', '(ab)', '()', '(ab', '(abab)', '((ab)'), -> $s { my $m = $s ~~ m/<&t1>/; my $live = exception-of({ $s ~~ m/<&t1>/ }); ('matches' => $s.contains('(ab)') ?? same-str(~$m, '(ab)') !! !$m, 'and never throws' => !$live.defined) };
my regex recursive { '(' ~ ')' [ 'a'* <&recursive>* ] }
my regex m1 { '(' ~ ')' <&m2> }
my regex m2 { a* <&m1>* }
law '~ in a pattern that calls itself, or another that calls it back', (('()', True), ('(a)', True), ('(aa)', True), ('(a(a))', True), ('(()())', True), ('(a(a)(aa))', True), ('((()))', True), ('(', False), ('(()', False), ('())', False), ('a()', False), ('', False), ('((a)a)', False)), -> $s, $want { ('itself' => alike(so($s ~~ m/^ <&recursive> $/), $want), 'each other' => alike(so($s ~~ m/^ <&m1> $/), $want)) };
my regex even_a { ['a' ~ 'a' <&even_a> ]? }
my regex even_b { 'a' ~ 'a' <&even_b>? }
law 'the goal of ~ is found by going back, with the ? outside or inside', (0 .. 9).list, -> $n { my $s = 'a' x $n; ('outside' => alike(so($s ~~ m/^ <&even_a> $ /), $n %% 2), 'inside' => alike(so($s ~~ m/^ <&even_b> $/), $n > 0 && $n %% 2)) };
law 'captures of ~ are numbered as they are written', ('abc', 'xabcy'), -> $s { $s ~~ /a ~ (c) (b)/; my @m = $0, $1; alike(@m.map(~*).List, ('c', 'b')) };
law 'one atom stands inside, the rest after', ('(f)oo', '(fo)o', '(foo)', '(f)o', '()foo', '(f)foo'), -> $s { alike(so($s ~~ /^ \( ~ \) foo $/), $s eq '(f)oo') };

# Blocks.
law 'a block sees and changes the variables around it', ('abc', 'a', 'xabcx'), -> $s { my $x = 3; my $y = 2; my $caught = 'oops!'; my $one = $s ~~ /. { $y = $x; 0 }/; my $two = $s ~~ m/a(bc){$caught = $0}/; ('matched' => $one && same-str(~$one, $s.substr(0, 1)), 'changed' => equal($y, 3), '$0' => same-str(~$caught, $s.contains('abc') ?? 'bc' !! 'oops!')) };
law 'make in a block leaves the match and its captures as they are', ('abc', 'xabc'), -> $s { my $m = $s ~~ m/a(bc){make uc $0}/; ('match' => same-str(~$m, 'abc'), '$0' => same-str(~$m[0], 'bc'), '.made' => same-str($m.made, 'BC')) };

done-laws;
