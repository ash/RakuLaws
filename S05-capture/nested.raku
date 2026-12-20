# Laws behind roast/S05-capture: what array-alias.t, caps.t, dot.t, match-object.t, named.t and subrule.t try beside the laws
# of alias.raku, caps.raku, captures.raku and match-object.raku.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub show-caps(@pairs) { @pairs.map({ .key ~ ':' ~ .value }).join('|') }
my @words = words-domain(:n(40));
my @ab = (^100).map({ (^(1 + rnd(8))).map({ <a b>[rnd(2)] }).join }).eager;
my @letters = (|<bookkeeper bokeper aaaaa aabbab>, |(^60).map({ (^(1 + rnd(8))).map({ <o k e p>[rnd(4)] }).join })).eager;

# & and && .
law '.caps of & and && holds what each side captured', (|('a', 'ab', 'abc', 'b', 'ba', 'c', 'cab'), |@ab.head(20)), -> $s { my $at = $s.comb.first({ $_ eq 'a' | 'b' }, :k); my $a = $s.contains('a'); my $first = $s.substr(0, 1); my $two = $at.defined ?? $s.substr($at).comb.head(2).grep(* ne 'c').List !! ();
    my $word = ~($s ~~ / <ident> /);
    ('a && <alpha>' => alike($s ~~ / a && <alpha> / ?? show-caps($/.caps) !! '', $a ?? 'alpha:a' !! ''), '<alpha> && a' => alike($s ~~ / <alpha> && a / ?? show-caps($/.caps) !! '', $a ?? 'alpha:a' !! ''),
     '<alpha> & <digit>' => !($s ~~ / <alpha> & <digit> /), '<alpha> & <ident>' => $s.chars > 1 || alike($s ~~ / <alpha> & <ident> / ?? show-caps($/.caps.sort(*.key)) !! '', "alpha:$first|ident:$first"), '<alpha> && <ident>' => $s.chars > 1 || alike($s ~~ / <alpha> && <ident> / ?? show-caps($/.caps.sort(*.key)) !! '', "alpha:$first|ident:$first"),
     '( && )**1..2' => alike($s ~~ / ([a|b] && <alpha>)**1..2 / ?? show-caps($/.caps) !! '', $two.map({ "0:$_" }).join('|')), '[ && ]**1..2' => alike($s ~~ / [[a|b] && <alpha>]**1..2 / ?? show-caps($/.caps) !! '', $two.map({ "alpha:$_" }).join('|'))) };

# Lists of lists.
my regex spaces { @<spaces>=[(\s+)] }
my @parts = (|(('  ', 'a', ' ', 'b', "\t", 'c'), ('  ', 'a', '  ', 'b', " \t", 'c')), |(^60).map({ (^(1 + rnd(4))).map({ |((' ', '  ', "\t", " \t")[rnd(4)], <a bc def>[rnd(3)]) }).eager.List })).map(*.item).eager;
law 'a list alias holds lists of its own, one for each repetition', @parts, -> @p { my $s = @p.join; my @gap = @p[0, 2 ... *].head(@p div 2); my @word = @p[1, 3 ... *].head(@p div 2); my @both = (@gap Z~ @word);
    my sub texts($m) { $m.map(~*).List }; my $direct = $s ~~ / ^ @<chars>=( @<spaces>=[\s+] (\S+) )+ $ /; my $rule = $s ~~ / ^ @<chars>=( <spaces=&spaces> (\S+) )+ $ /; my $group = $s ~~ / ^ @<chars>=( @<spaces>=(<.&spaces>) (\S+) )+ $ /; my $numbers = $s ~~ / ^ @<chars>=( (\s+) (\S+) )+ $ /;
    ('outer' => alike(texts($direct<chars>), @both.List) && alike(texts($rule<chars>), @both.List) && alike(texts($group<chars>), @both.List), 'a group in brackets' => alike($direct<chars>.map({ ~.<spaces> }).List, @gap.List), 'a subrule' => alike($rule<chars>.map({ ~.<spaces> }).List, @gap.List), 'a subrule in a group' => alike($group<chars>.map({ ~.<spaces> }).List, @gap.List),
     'words' => alike($direct<chars>.map({ ~.[0] }).List, @word.List), '[i][0] and [i][1]' => alike($numbers<chars>.map({ (~.[0], ~.[1]) }).List, (@gap Z @word).map(*.List).List), 'each a Match' => so($numbers<chars>.map({ .WHAT === Match }).all), 'a list' => $numbers<chars> ~~ Positional) };
law 'a list alias adds no capture but its own name', words-domain(:n(40)).grep(*.chars).eager, -> $w { my $s = "a{ $w x 2 }d"; my $many = $s ~~ / ^ a @<foo>=(.(.))+ d $ /; my $one = $s ~~ / ^ a @<foo>=(.(.)) /;
    ('( )+' => alike($many.keys.map(~*).List, ('foo',)), '( )' => alike($one.keys.map(~*).List, ('foo',)), 'its text' => same-str($many<foo>.join, $w x 2)) };

# What a block in a pattern sees.
law 'a block sees only the captures that are left after going back', (1 .. 6).list, -> $n { my $s = 'a' x $n; my regex w { \w }; my (@opt, @alt, @seq, @sub, @keys, @sep);
    $s ~~ / ^ (\w)? { @opt.push: $0.defined } <!> /; "ab" ~~ / ^ [ (a) b | a ] { @alt.push: $0.defined } b /; "ab" ~~ / ^ [ (a) b || a ] { @seq.push: $0.defined } b /; "{$s}bc" ~~ / ^ <w=&w>+ { @sub.push: $<w>.elems } bc /;
    "{$s}bc" ~~ / ^ (\w)+ $<t>=(\w)? { @keys.push: $/.hash.keys.join } c /; ('a' xx $n + 1).join(',') ~~ / ^ (\w)+ % ',' { @sep.push: $0.elems } ',a' /;
    ('( )?' => alike(@opt.List, (True, False)), '|' => alike(@alt.List, (True, False)), '||' => alike(@seq.List, (True, False)), '<w>+' => alike(@sub.List, (($n + 2) ... $n).List), 'names' => alike(@keys.List, ('', 't', '')), '%' => alike(@sep.List, ($n + 1, $n)),
     'make' => equal(("{$s}bc" ~~ / ^ (\w)+ { make $0.elems } bc /).made, $n), '<!{ }>' => same-str(~("{$s}bc" ~~ / ^ (\w)+ <!{ $0.tail eq 'c' }> /), $s ~ 'b')) };
law 'a block sees a capture of a subrule as a match', @words.grep({ $_ ~~ / <alpha> / }).eager, -> $w { my $seen; my $m = $w ~~ / <alpha> { $seen = $<alpha> } /; ('the same' => same-str($seen.Str, ~$m<alpha>), 'text' => same-str(~$m, ~$m<alpha>)) };
law 'of | only one side captures, and the other reads as nothing', <0 a 7 _ b>.map(*.Str).eager, -> $c { $c ~~ / <alpha> | <digit> /; my $digit = $c ~~ '0' .. '9'; ('taken' => same-str((quietly ($digit ?? $<digit> !! $<alpha>).Str), $c), 'the other' => same-str((quietly ($digit ?? $<alpha> !! $<digit>).Str), '')) };

# A match without captures, a match that failed, and what was matched.
law 'a match without captures has nothing in its lists', @words, -> $w { my $m = $w ~~ / .* /; ('.list' => equal($m.list.elems, 0), '.hash' => equal($m.hash.elems, 0), '.keys' => equal($m.keys.elems, 0), '.values' => equal($m.values.elems, 0), '.pairs' => equal($m.pairs.elems, 0), '.kv' => equal($m.kv.elems, 0)) };
law 'a failed match is false and reads as the empty string', @words, -> $w { $w ~~ / <!> /; ('false' => !$/.Bool, '.Str' => same-str((quietly $/.Str), ''), '~' => same-str((quietly ~$/), '')) };
law 'matches of two texts are === or eqv only when they are one', pairs-of(@words.grep(*.chars).eager, @words.grep(*.chars).eager, :n(80)), -> $a, $b { my $m = $a ~~ / (.+) /; my $n = $b ~~ / (.+) /; ('===' => !($m === $n), 'eqv' => alike($m eqv $n, ~$m eq ~$n && $a eq $b), 'itself' => $m === $m) };
law 'a number keeps its type in .orig, and what stands around the match is text', (^40).map({ 10000 + rnd(90000) }).eager, -> $n { my $m = $n ~~ / \d <( \d\d )> /; ('.orig' => alike($m.orig, $n), '.prematch' => alike($m.prematch, $n.Str.substr(0, 1)), '.postmatch' => alike($m.postmatch, $n.Str.substr(3))) };
law 'a match against text in NFD is a match', ("7\x[308]", 'é', 'a', '12'), -> $s { my $number = so $s ~~ / ^ \d /; $/ = Nil; my $got = so $s.NFD ~~ / ^ \d+ $ /; ('matches' => alike($got, $number), '$/' => $number ?? $/ ~~ Match !! !$/.defined) };
law 'and has the NFD text in .orig', ("7\x[308]", '12'), -> $s { $s.NFD ~~ / ^ \d+ $ /; $/.orig ~~ NFD };
law '.match and .subst of a number set $/', (^20).map({ rnd(1000) }).eager, -> $n { my @seen; for $n { if .match(/ . $ /) { @seen.push: ~$/ } }; for $n { if .subst(/ . /, 'x') { @seen.push: ~$/ } }; alike(@seen.List, ($n.Str.substr(*-1), $n.Str.substr(0, 1))) };

# References back.
law 'a reference back inside a repeated group is to the capture of its own round', @letters, -> $s { my $m = $s ~~ / (((\w)$0)+) /; my $at = (^($s.chars - 1 max 0)).first({ $s.substr($_, 1) eq $s.substr($_ + 1, 1) }); my $end = $at // 0; $end += 2 while $end + 1 < $s.chars && $s.substr($end, 1) eq $s.substr($end + 1, 1);
    $at.defined ?? same-str(~$m[0], $s.substr($at, $end - $at)) && alike($m[0][0].map(~*).List, $s.substr($at, $end - $at).comb(2).List) !! !$m };
law 'after ( )+ $0 is all that was captured, and it is given back until it fits', (|('aaaaa', 'abab', 'aabaab'), |@ab), -> $s { my $want; for ^$s.chars -> $i { for (1 .. ($s.chars - $i) div 2).reverse -> $k { if $s.substr($i, $k) eq $s.substr($i + $k, $k) { $want = ($i, $k); last } }; last if $want }
    my $m = $s ~~ / (\w)+$0 /; $want ?? alike(($m.from, $m.chars, $m[0].join), ($want[0], 2 * $want[1], $s.substr($want[0], $want[1]))) !! !$m };
law 'a reference by name does not match another text', @letters.grep({ !.comb.rotor(2 => -1).first({ .[0] eq .[1] }).defined }).eager, -> $s { my regex single { o | k | e }; ('<single> $<single>' => !($s ~~ / <single=&single> $<single> /), '<single> ($<single>)' => !($s ~~ / <single=&single> ($<single>) /)) };

# Names.
law '.caps and .chunks of a capture are those of its own text', (('  ', 'abc'), |pairs-of(@words, ('abc', 'axa', 'a--'), :n(60))).List, -> $before, $t { my $m = ($before.subst('a', '', :g) ~ $t ~ 'z') ~~ / .*? (a(.).) /; ('.caps' => same-str(show-caps($m[0].caps), "0:{ $t.substr(1, 1) }"), '.chunks' => same-str(show-caps($m[0].chunks), "~:a|0:{ $t.substr(1, 1) }|~:{ $t.substr(2) }")) };
law '.caps keeps the order also when a separator is empty', (1 .. 6).list, -> $n { my $m = 'XX' x $n ~~ / ^ ('XX')+ %% $<delim>=<[a..z]>* $ /; my $g = 'XX' x $n ~~ / ^ ('XX')+ %% $<delim>=[<[a..z]>*] $ /; my $s = ('XX' xx $n).join('b') ~~ / ^ ('XX')+ %% $<delim>=[<[a..z]>*] $ /;
    ('quantified' => alike($m.caps.map(~*.key).List, (|('0', 'delim') xx $n).List), 'in brackets' => alike($g.caps.map(~*.key).List, (|('0', 'delim') xx $n).List), 'with letters' => same-str($s.caps.map(~*.value).join, ('XX' xx $n).join('b'))) };
law '$<x>=@(list) captures the word that matched', pairs-of(<foo3bar4 bar4 foo4 foo3 foobar4 ba4 foo4bar4>.list, (<foo bar>, <bar>.list, <foo fo foob>), :n(21)), -> $s, $list { my $at = (^$s.chars).first(-> $i { $list.first(-> $w { $s.substr($i).starts-with($w ~ '4') }).defined }); my $m = $s ~~ / $<cat>=@($list.list)  4 /; my $w = $at.defined ?? $s.substr($at).split('4')[0] !! '';
    $at.defined ?? same-str(~$m<cat>, $w) && same-str(~$m, $w ~ '4') !! !$m };
law 'a subrule in a named group is captured in the group', pairs-of(<Jon Ann x>.list, <Lee Poe y1>.list, :n(9)), -> $a, $b { my $m = "$a $b" ~~ /:s $<first>=(<.ident>) $<family>=(<ident>) /; ('in the group' => same-str(~$m<family><ident>, $b), 'the group' => same-str(~$m<family>, $b), '<.ident> is not' => !$m<first><ident>.defined, 'not outside' => !$m<ident>.defined) };
my grammar Aliased { token TOP { <a>? $<b>='b' }; token a { a } }
my grammar Spaced { token x { a }; token y { z }; rule TOP { [ <x> ]? [ c || b <y> ] } }
my grammar Asked { token TOP { ^ [ '?' <digit> ]? [ '#' <digit> ]? $ } }
law 'an alias of a literal has no captures of its own', ('ab', 'b'), -> $s { my $m = Aliased.parse($s); ('names' => alike($m.keys.map(~*).sort.List, $s.comb.List), 'nothing in b' => equal($m<b>.elems, 0) && equal($m<b>.hash.elems, 0), 'a Match' => $m<b> ~~ Match) };
law 'a capture in an optional group stays when || follows', ('a b z', 'b z', 'a c', 'c', 'a z'), -> $s { my $m = Spaced.parse($s); $s eq 'a z' ?? !$m !! alike(($m<x> // '').Str, $s.starts-with('a') ?? 'a' !! '') && alike(($m<y> // '').Str, $s.ends-with('z') ?? 'z' !! '') };
law 'a subrule in two optional groups captures a list when both matched', ('?5', '#7', ''), -> $s { my $m = Asked.parse($s); my @got = ($m<digit> // ()).list.elems; ('the digit' => $s eq '' ?? !$m<digit>.defined || $m<digit>.elems == 0 !! so($m<digit> eq $s.substr(1)), 'matches' => so $m) };

done-laws;
