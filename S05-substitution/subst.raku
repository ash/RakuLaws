# Laws behind roast/S05-substitution/subst.t, match.t and 67222.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ab = (^150).map({ (^rnd(10)).map({ <a b c>[rnd(3)] }).join }).eager;
my @texts = strings(:n(80));
my @patterns = rx/ a /, rx/ b+ /, rx/ a . /, rx/ <[ab]>+? c /, rx/ [ ab || b ] /, rx/ . /, rx/ a* /, rx/ z /, rx/ ^ . /, rx/ <?before b> /;
my @cases = (^300).map({ my $i = rnd(+@patterns); ($i, one-of(@ab), one-of(('', 'X', '<>', 'ab'))) }).eager;
my @counted = (^300).map({ my $i = rnd(+@patterns); ($i, one-of(@ab), 1 + rnd(5)) }).eager;

# The string with each of some matches replaced.
sub replaced($s, @m, &by) {
    my $at = 0; my $out = '';
    for @m { $out ~= $s.substr($at, .from - $at) ~ by($_); $at = .to }
    $out ~ $s.substr($at)
}

law '.subst replaces the first match, with :g each of them', @cases, -> $pattern, $s, $new {
    my $r = @patterns[$pattern];
    ('first' => same-str($s.subst($r, $new), replaced($s, $s.match($r, :g).head(1), { $new })), ':g' => same-str($s.subst($r, $new, :g), replaced($s, $s.match($r, :g), { $new }))) };
law 's///, S/// and .subst agree',            @cases, -> $pattern, $s, $new {
    my $r = @patterns[$pattern]; my $one = $s; my $all = $s;
    $one ~~ s/<$r>/$new/; $all ~~ s:g/<$r>/$new/;
    ('s///' => same-str($one, $s.subst($r, $new)), 's:g///' => same-str($all, $s.subst($r, $new, :g)),
     'S///' => same-str((S/<$r>/$new/ given $s), $one), 'S:g///' => same-str((S:g/<$r>/$new/ given $s), $all)) };
law 's[ ] = is s///, and S[ ] = is S///',     @cases, -> $pattern, $s, $new {
    my $r = @patterns[$pattern]; my $one = $s; my $all = $s;
    $one ~~ s[<$r>] = $new; $all ~~ s:g[<$r>] = $new;
    ('s[ ]' => same-str($one, $s.subst($r, $new)), 's:g[ ]' => same-str($all, $s.subst($r, $new, :g)), 'S[ ]' => same-str((S[<$r>] = $new given $s), $one)) };
law '.subst and S/// leave the string as it was, .= and s/// change it', @cases, -> $pattern, $s, $new {
    my $v = $s; my $r = @patterns[$pattern];
    my $x = $v.subst($r, $new, :g); my $y = (S:g/<$r>/$new/ given $v);
    my $before = $v;
    $v .= subst($r, $new, :g);
    ('not changed' => same-str($before, $s), '.=' => same-str($v, $x)) };
law 's/// gives the match, s:g/// the list of them',  @cases, -> $pattern, $s, $new {
    my $r = @patterns[$pattern]; my $one = $s; my $all = $s; my @m = $s.match($r, :g);
    my $a = $one ~~ s/<$r>/$new/; my $b = $all ~~ s:g/<$r>/$new/;
    ('one' => @m ?? $a ~~ Match && same-str(~$a, ~@m[0]) !! !$a, 'all' => alike($b.map(~*).List, @m.map(~*).List)) };
law 'what was not matched is what is left',   @ab, -> $s {
    ('taken out' => same-str($s.subst(/ a /, :g), $s.comb.grep(none 'a').join), 'chars' => equal($s.subst(/ b /, 'xyz', :g).chars, $s.chars + 2 * $s.comb('b').elems),
     'by itself' => same-str($s.subst(/ . /, { ~$/ }, :g), $s)) };
law 'put back, the string is as before',      @texts, -> $s {
    my @taken;
    my $t = $s.subst(/ \w+ /, { @taken.push: ~$/; "\x1" }, :g);
    same-str($t.subst(/ \x1 /, { @taken.shift }, :g), $s) };

# A string as what to look for.
law 'a string is looked for as it is written', pairs-of(@texts, ('.', 'a', '+', ' ', 'ab', '', 'zz'), :n(250)), -> $s, $t {
    $t eq '' || ('one' => same-str($s.subst($t, '[]'), $s.contains($t) ?? $s.substr(0, $s.index($t)) ~ '[]' ~ $s.substr($s.index($t) + $t.chars) !! $s),
                 ':g' => same-str($s.subst($t, '[]', :g), $s.split($t).join('[]')), 'as a pattern' => same-str($s.subst($t, '[]', :g), $s.subst(/ $t /, '[]', :g))) };
law 'the replacement is made a string',       @ab, -> $s { ('Int' => same-str($s.subst('a', 3), $s.subst('a', '3')), 'block' => same-str($s.subst(/ a /, { 1/2 }), $s.subst(/ a /, '0.5'))) };

# A block as the replacement.
law 'a block is called for each match, with $/ set', @cases, -> $pattern, $s, $new {
    my $r = @patterns[$pattern]; my $n = 0;
    ('$/' => same-str($s.subst($r, { "<$/.from()-$/.to()>" }, :g), replaced($s, $s.match($r, :g), { "<{ .from }-{ .to }>" })),
     'argument' => same-str($s.subst($r, -> $m { $m.uc ~ '!' }, :g), replaced($s, $s.match($r, :g), { .uc ~ '!' })),
     'in order' => same-str($s.subst($r, { $n++ }, :g), do { my $k = 0; replaced($s, $s.match($r, :g), { $k++ }) })) };
law 'the captures are there in the replacement', @ab, -> $s {
    my $v = $s; $v ~~ s:g/ (.) (.) /$1$0/; my $w = $s; $w ~~ s:g/ $<x>=(.) $<y>=(.) /$<y>$<x>/;
    my $want = $s.comb(2).map(*.flip).join;
    ('s///' => same-str($v, $want), 'names' => same-str($w, $want), 'block' => same-str($s.subst(/ (.) (.) /, { $1 ~ $0 }, :g), $want),
     's[ ] =' => do { my $u = $s; $u ~~ s:g[ (.) (.) ] = $1 ~ $0; same-str($u, $want) }) };
law 's[ ] op= works on the match',            (^60).map({ 'a ' ~ rnd(100) ~ ' b ' ~ rnd(100) }).eager, -> $s {
    my $v = $s; $v ~~ s[\d+] += 5; my $w = $s; $w ~~ s:g[\d+] x= 2;
    ('+=' => same-str($v, $s.subst(/ \d+ /, { $/ + 5 })), 'x=' => same-str($w, $s.subst(/ \d+ /, { $/ x 2 }, :g))) };

# Which matches.
law ':x, :nth, :c and :p choose what .match chooses', @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my $at = $n min $s.chars;
    my sub one($m) { $m ?? ($m,) !! () }
    (':x' => same-str($s.subst($r, '-', :x($n)), replaced($s, $s.match($r, :x($n)), { '-' })), ':x range' => same-str($s.subst($r, '-', :x(1 .. $n)), replaced($s, $s.match($r, :g).head($n), { '-' })),
     ':nth' => same-str($s.subst($r, '-', :nth($n)), replaced($s, one($s.match($r, :nth($n))), { '-' })), ':nth list' => same-str($s.subst($r, '-', :nth($n, $n + 2)), replaced($s, $s.match($r, :nth($n, $n + 2)), { '-' })),
     ':c' => same-str($s.subst($r, '-', :c($at)), replaced($s, one($s.match($r, :c($at))), { '-' })), ':c :g' => same-str($s.subst($r, '-', :c($at), :g), replaced($s, $s.match($r, :c($at), :g), { '-' })),
     ':p' => same-str($s.subst($r, '-', :p($at)), replaced($s, one($s.match($r, :p($at))), { '-' }))) };
law 's:x( ), s:nth( ) and s:2nd do as .subst',  @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my ($x, $nth, $second) = $s xx 3;
    $x ~~ s:x($n)/<$r>/-/; $nth ~~ s:nth($n)/<$r>/-/; $second ~~ s:2nd/<$r>/-/;
    (':x' => same-str($x, $s.subst($r, '-', :x($n))), ':nth' => same-str($nth, $s.subst($r, '-', :nth($n))), ':2nd' => same-str($second, $s.subst($r, '-', :nth(2)))) };
law ':x and :nth with a string to look for',  pairs-of(@ab, (1 .. 5).list), -> $s, $n {
    (':x' => same-str($s.subst('a', '-', :x($n)), $s.subst(/ a /, '-', :x($n))), ':nth' => same-str($s.subst('a', '-', :nth($n)), $s.subst(/ a /, '-', :nth($n))),
     ':x(*)' => same-str($s.subst('a', '-', :x(*)), $s.subst(/ a /, '-', :g))) };

# White space and case kept.
my @three = (^60).map({ (^5).map({ $_ %% 2 ?? <a b cd Ef>[rnd(4)] !! (' ', "\t", '  ', "\n")[rnd(4)] }).join }).eager;
law 'ss/// keeps the white space, s:s/// does not', @three, -> $s {
    my ($a, $b, $c) = $s xx 3;
    $a ~~ ss/(\w+) (\w+) (\w+)/x y z/; $b ~~ s:s/(\w+) (\w+) (\w+)/x y z/; $c ~~ s:ss/(\w+) (\w+) (\w+)/x y z/;
    my @gaps = $s.comb(/ \s+ /);
    ('ss' => same-str($a, "x@gaps[0]y@gaps[1]z"), 's:s' => same-str($b, 'x y z'), 's:ss' => same-str($c, $a)) };
law ':samecase is .samecase of what was matched', pairs-of(<ab AB Ab aB abc ABC>.list, <x xy XYZ uvwxyz>.list, :n(24)), -> $old, $new {
    ('pattern' => same-str("-$old-".subst(/ \w+ /, $new, :samecase), "-{ $new.samecase($old) }-"), ':ii' => same-str("-$old-".subst(/ \w+ /, $new, :ii), "-{ $new.samecase($old) }-"),
     'string' => same-str("-$old-".subst($old, $new, :samecase), "-{ $new.samecase($old) }-")) };

# What cannot be changed, and what is no string.
law 's/// on a value that cannot change is an error', @ab.grep(*.contains('a')).head(20).eager, -> $s { throws-a({ my sub f($_) { s/a/b/ }; f($s) }) };
law 's/// on a number changes its string',    naturals(:n(20)), -> $n {
    my $v = $n; $v ~~ s/\d/x/;
    ('changed' => same-str($v, (~$n).subst(/ \d /, 'x')), 'a Str' => $v ~~ Str) };

# What is in $/ after a substitution.
my @chosen = (':2nd:g', -> $s { my $r = (S:2nd:g/./Z/ given $s); ($r, $/) }, -> $s is copy { my $r = $s ~~ s:2nd:g/./Z/; ($r, $/, $s) }, -> $n { (1,) }), (':x(1..3)', -> $s { my $r = (S:x(1..3)/./Z/ given $s); ($r, $/) }, -> $s is copy { my $r = $s ~~ s:x(1..3):g/./Z/; ($r, $/, $s) }, -> $n { ^min($n, 3) }),
    (':th(1, 3)', -> $s { my $r = (S:th(1, 3)/./Z/ given $s); ($r, $/) }, -> $s is copy { my $r = $s ~~ s:th(1, 3):g/./Z/; ($r, $/, $s) }, -> $n { $n > 2 ?? (0, 2) !! (0,) }), (':g', -> $s { my $r = (S:g/./Z/ given $s); ($r, $/) }, -> $s is copy { my $r = $s ~~ s:g/./Z/; ($r, $/, $s) }, -> $n { ^$n });
law 'after s/// or S/// with many matches $/ is the list of them, with one chosen it is that match, and s/// returns it', pairs-of((^@chosen).list, (3 .. 9).list, :n(28)), -> $k, $n { my ($name, $S, $s, $which) = @chosen[$k].list; my $t = 'abcdefghi'.substr(0, $n); my @want = $which($n).map({ $t.substr($_, 1) }); my ($made, $after) = $S($t).list; my ($r, $m, $changed) = $s($t).list; my $one = $k == 0;
    ('type after S///' => $one ?? $after ~~ Match !! $after ~~ List, 'after s///' => $one ?? $m ~~ Match !! $m ~~ List, 'texts' => alike($after.list.map(~*).List, $one ?? () !! @want.List) && alike($m.list.map(~*).List, $one ?? () !! @want.List), 'the one' => !$one || (same-str(~$after, @want[0]) && same-str(~$m, @want[0])),
     'returned' => $r === $m, 'the string' => same-str($changed, $made), 'is' => same-str($made, $t.comb.kv.map(-> $i, $c { $i == any($which($n).list) ?? 'Z' !! $c }).join)) };
law 'and so after .subst, of a string or of a number', pairs-of(('1234567', 1234567, 'abcdef', '12', 98), (:g, :2x, :x(2), :st(1 .. 3), :nd(1 .. 3), :rd(1 .. 3), :nth(1 .. 3), :th(1 .. 3), :x(1 .. 2)), :n(45)), -> $v, $adverb { my @two = $v.Str.comb(2).grep(*.chars == 2); my $few = $adverb.key eq 'g' ?? +@two !! $adverb.value ~~ Int ?? $adverb.value !! $adverb.value.max;
    $v.subst(|%($adverb), / .. /, 'XX'); my $enough = $adverb.value !~~ Int || $adverb.value ~~ Bool || @two >= $adverb.value; !$enough || (('a list' => $/ ~~ List && $/ !~~ Match, 'how many' => equal(+$/, min(+@two, $few)), 'texts' => alike($/.map(~*).List, @two.head($few).List), 'each a Match' => so($/.map({ .WHAT === Match }).all))) };
law 'with a string to look for $/ is left alone', @ab, -> $s { $/ = ('-'); $s.subst('a', 'b'); ('$/' => same-str(~$/, '-'), 'also with :g' => do { $s.subst('a', 'b', :g); same-str(~$/, '-') }) };
law 'a string on the right is made before the match, a block after it', (('a', 'nope'), |pairs-of(@ab.grep(*.chars).eager, <nope x>.list, :n(60))).List, -> $s, $old { $/ = [$old]; my $text = $s.subst(/(.)/, "$0"); $/ = [$old]; my $block = $s.subst(/(.)/, { $0 ~ $0 }); ('"$0"' => same-str($text, $old ~ $s.substr(1)), '{ $0 }' => same-str($block, $s.substr(0, 1) ~ $s)) };
law 'a match is the same with .match and with ~~, and leaves its string alone', (('hello', rx/ h /), ('hello', rx/ l+ /), |pairs-of(@ab, (rx/a/, rx/b/, rx/ <[bc]>+ /, rx/ d /, rx/ ^ c? /), :n(200))).List, -> $s, $rx { my $v = $s; my $m = $v.match($rx); my $n = $v ~~ $rx; ('same' => $n ?? $m.from == $n.from && same-str(~$m, ~$n) !! !$m, 'a Match' => !$n || $m ~~ Match, 'left alone' => same-str($v, $s)) };
law 'under :i a letter after ligatures is found and replaced as it stands', pairs-of(('ﬆ', 'ﬁ', 'ß', 'ﬀ'), (1 .. 10).list, :n(40)), -> $l, $n { my $before = $l x $n; my $s = $before ~ 'T';
    ('m:i' => same-str(~($s ~~ m:i/T/), 'T') && equal($/.from, $n), '[:i ]' => same-str(~($s ~~ /. <( [:i T]/), 'T'), '.match' => same-str(~$s.match(/:i T/), 'T'), 'S:i' => same-str((S:i/T/Z/ given $s), $before ~ 'Z'), '.subst' => same-str($s.subst(/:i T/, 'Z'), $before ~ 'Z'), 'the small letter' => same-str($s.subst(/:i t/, 'Z'), $l eq 'ﬆ' ?? $s.subst(/:i t/, 'Z') !! $before ~ 'Z')) };
law ':samecase works with a block, called for each match', (|('The foo and the bar',), |(^60).map({ (^(1 + rnd(6))).map({ <the The THE foo bar>[rnd(5)] }).join(' ') })), -> $s { my $n = 0; my sub as($w, $c) { $c eq 'the' ?? $w !! $c eq 'The' ?? $w.tc !! $w.uc };
    my $first = $s.subst(/:i the/, { $n++; 'thau' }, :samecase); my $calls = $n; my $word = 'that'; my $all = $s.subst(/:i the/, { $word++ }, :g, :samecase); my $next = 'that'; my $seen = False;
    ('one' => same-str($first, $s.split(' ').map({ .lc eq 'the' && !$seen ?? do { $seen = True; as('thau', $_) } !! $_ }).join(' ')), 'called' => equal($calls, +$s.lc.contains('the')), 'all' => same-str($all, $s.split(' ').map({ .lc eq 'the' ?? as($next++, $_) !! $_ }).join(' '))) };
law 'an adverb that s/// does not know, or that makes no sense there, is refused', ('unkonwn', 'overlap', 'ov', 'ex', 'exhaustive', 'foo'), -> $adverb { use MONKEY-SEE-NO-EVAL; throws-a({ EVAL "\$_ = 'a'; s:{$adverb}/a/b/" }, X::Syntax::Regex::Adverb) };

done-laws;
