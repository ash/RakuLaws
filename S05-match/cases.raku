# Laws behind roast/S05-match/arrayhash.t, basics.t, blocks.t, capturing-contexts.t, make.t, non-capturing.t, positions.t and
# raku.t: the patterns of those files, each tried on every text of a list.
# Not covered: raku.t:34-37 (a rule TOP of the class Grammar itself, which Rakudo does not have), blocks.t:54 (it wants $/ to
# keep a match that a later, failed match has replaced).
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

sub text($m) { $m ?? ~$m !! 'no match' }
sub caught(&code) { my ($out, $err) = '', ''; my class Sink-to { has $.to; method print(*@a) { $!to(@a.join); True }; method flush { True }; method nl-out { "\n" }; method say(*@a) { $!to(@a.map(*.gist).join ~ "\n"); True }; method put(*@a) { $!to(@a.join ~ "\n"); True }; method printf($f, *@a) { $!to(sprintf($f, @a)); True } }
    { my $*OUT = Sink-to.new(to => { $out ~= $^s }); my $*ERR = Sink-to.new(to => { $err ~= $^s }); code() }; ($out, $err) }

# A list, a sequence or a hash on the left.
my @lists = ('a', 'b'), ('b',), ('ab', 'c'), (), ('ba', 'xb'), ('x', 'y', 'a');
law 'a list, a sequence and a hash match when an element or a key does', @lists, -> @l { my @a = @l; my %h = @l.map(* => 1);
    my sub has(&test) { so @l.first(&test, :k).defined }
    my @want = has(*.contains('b')), has(*.starts-with('b')), has(*.starts-with('a')), has(* eq 'a');
    ('array' => alike((so(@a ~~ / 'b' /), so(@a ~~ / ^ 'b' /), so(@a ~~ / ^ 'a' /), so(@a ~~ / ^ 'a' $ /)), @want.List), 'hash' => alike((so(%h ~~ / 'b' /), so(%h ~~ / ^ 'b' /), so(%h ~~ / ^ 'a' /), so(%h ~~ / ^ 'a' $ /)), @want.List),
     'sequence' => alike((so(@l.Seq ~~ / 'b' /), so(@l.Seq ~~ / ^ 'b' /), so(@l.Seq ~~ / ^ 'a' /), so(@l.Seq ~~ / ^ 'a' $ /)), @want.List)) };
law 'a sequence without an end is searched only as far as needed', (('a', / z /), ('a', / ab /), ('x', / y /), ('a', / ^ . $ /)), -> $first, $r { so(($first ... *) ~~ $r) };
law 'a Match assigned to a Str(Match)', (('abc', / b /, 'b'), ('abc', / .+ /, 'abc'), ('xyz', / <?> /, '')), -> $s, $r, $want { my $m = $s ~~ $r; my Str(Match) $sm = $m; ('a Str' => $sm.WHAT === Str, 'text' => same-str($sm, $want)) };

# $/ in blocks.
law 'a match in a block is seen after the block', <a b xyc>.list, -> $s { my $first = $s.substr(0, 1);
    my sub in-if { if 1 { $s ~~ /./ }; defined($/) ?? ~$/ !! 'none' }; my sub in-bare { { $s ~~ /./ }; defined($/) ?? ~$/ !! 'none' }; my sub in-condition { if $s ~~ /./ { }; ~$/ }; my sub inside { my $in; if 1 { $in = ($s ~~ /./) ?? ~$/ !! '' }; $in }
    ('if 1 { }' => same-str(in-if(), $first), '{ }' => same-str(in-bare(), $first), 'if match { }' => same-str(in-condition(), $first), 'inside' => same-str(inside(), $first)) };
law 'a match as the condition of while', <abc b bb xyz>.list, -> $s { my $str = $s; my $count = 0; my $match = ''; while $str ~~ /b/ { $count++; $match = "$/"; $str = '' }; ('times' => equal($count, +$s.contains('b')), '$/ in the block' => same-str($match, $s.contains('b') ?? 'b' !! '')) };
law 'in given, an if with a pattern asks $_, and $/ is the new match', ('-Wall', 'al', 'foo', '--', 'xalx'), -> $s { my @seen; given $s { if $_ ~~ /al/ { @seen.push: ~$/ } else { @seen.push: 'no' }; if /\w+/ { @seen.push: ~$/ } else { @seen.push: 'no' }; if /foo/ { @seen.push: 'foo' }; if /not/ { @seen.push: 'not' } }
    alike(@seen.List, ($s.contains('al') ?? 'al' !! 'no', $s.comb(/ <alpha>+ /)[0] // 'no', |('foo' if $s eq 'foo'))) };

# What a Match gives.
law 'a match, what it captured by number and by name, as a list and as a hash', <abd abc xbd abcabd xyz>.list, -> $s {
    my $m = $s ~~ m/ (a) (b) c || (\w) b d /; my $same = $/ === $m; my $isa = $/.WHAT === Match && $m.isa(Match); my @by-number = $m ?? ($/[0], @($/)[0], $/.list[0], $0).map(~*) !! ();
    my $elems = $m ?? (@($/).elems, $/.list.elems) !! ();
    my $n = $s ~~ m/ <alpha> <alpha> c || <alpha> b d /; my @by-name = $n ?? ($/<alpha>, %($/)<alpha>).map(~*) !! (); my @keys = $n ?? (|%($/).keys, |$/.hash.keys) !! (); my $exists = %($/)<alpha>:exists;
    my $abc = $s.contains('abc'); my $one = $s eq 'abd' | 'xbd';
    $s eq 'xyz' ?? ('fails' => !$m && !$n, '$/' => $same || $/ === Nil)
    !! ('a Match' => $same && $isa, 'first' => same-str(@by-number.unique.join('|'), $s.substr(0, 1)), 'how many' => alike($elems.List, $abc ?? (2, 2) !! (1, 1)), 'the names' => alike(@keys.List, ('alpha', 'alpha')) && $exists,
        'by name' => $abc ?? same-str(~$n<alpha>[1], 'b') && same-str(~$n<alpha>[0], 'a') !! same-str(@by-name.unique.join('|'), $s.substr(0, 1))) };
law 'a match that fails is Nil, and so is $/', (('xyz', / abc /), ('abc', / \d+ /), ('', / . /)), -> $s, $r { ('result' => ($s ~~ $r) === Nil, '$/' => $/ === Nil, 'unset' => do { my $m = $s ~~ $r; !$m.defined }) };
law 'a method added to Match may look at its captures', [1], -> $ { EVAL(q:to/CODE/) };
    use MONKEY-TYPING;
    augment class Match { method beys () { return %(self).keys } }
    my rule a {H};
    "Hello" ~~ /<a=&a>/;
    my $x = $/;
    ('of $/' => same-str(~$/.beys, 'a'), 'of a copy' => same-str(~$x.beys, 'a'))
    CODE
law 'a repeated capture is a list, and reads as one', (1 .. 5).list, -> $n { my regex o { o }; "f{'o' x $n}" ~~ /f<o=&o>+/; my $l = $<o>; ('as text' => same-str(~$l, ('o' xx $n).join(' ')), 'Positional' => $l ~~ Positional, 'elems' => equal($l.elems, $n), 'in $/' => same-str(~$<o>, ~$l)) };
law 'an element of a repeated group', <ab a abc>.list, -> $s { $s ~~ /(.)+/; my @m = @( $s ~~ /(.)+/ ); ('$/[0][i]' => alike((^$s.chars).map({ ~$/[0][$_] }).List, $s.comb.List), '@( )[0][i]' => alike((^$s.chars).map({ ~@m[0][$_] }).List, $s.comb.List), 'none after' => !$/[0][$s.chars].defined) };
law 'a capture that is not there matches nothing', ('aa', 'ab', 'a', ''), -> $s { quietly ('(.)$1' => !($s ~~ /(.)$1/), '(.)$0' => alike(so($s ~~ /(.)$0/), $s eq 'aa')) };
law 'using a capture that is not there warns', [1], -> $ { my $said = ''; { my $m = 'aa' ~~ /(.)$1/; CONTROL { when CX::Warn { $said ~= .message; .resume } } }; $said.contains('undef') || $said.contains('uninit') };
law '.orig has the methods of the string', (('abc', 'a'), ('abca', 'a'), ('banana', 'an')), -> $s, $t { $s ~~ /$t/; ('rindex' => alike($/.orig.rindex($t), $s.rindex($t)), 'with a place' => alike($/.orig.rindex($t, 2), $s.rindex($t, 2)), 'same text' => same-str($/.orig, $s)) };
law '$/ can be bound, also to what is no match', (42, 'x', Any, (1, 2)), -> $v { my $/ := $v; $/ === $v };
law '(y)? that took nothing is Nil, (z)* an empty list', ('x', 'xy', 'xz', 'xyzz'), -> $s { $s ~~ /x (y)? (z)*/; my $z = $1; ('?' => $s.contains('y') ?? same-str(~$0, 'y') !! $0 === Nil, '*' => $z ~~ Positional && equal($z.elems, $s.comb('z').elems)) };
law 'a dot passes line ends, and the match has its lines', ("a \n \b \n c \n d", "a c", "a\n\n\nc", "b\nc"), -> $s { my $m = $s ~~ /a .* c/; my $want = $s.contains('a') ?? $s.substr($s.index('a'), $s.rindex('c') + 1 - $s.index('a')) !! 'no match'; ('text' => same-str(text($m), $want), 'lines' => !$m || equal(+$m.lines, $want.comb("\n").elems + 1), 'Cool' => !$m || $m.isa(Cool)) };
law '.Bool of a match, of one that failed and of the type', (('foo', / bar /, False), ('foo', / foo /, True), ('foo', / <?> /, True), ('', / ^ $ /, True)), -> $s, $r, $want { ('.match' => alike($s.match($r).Bool, $want), '~~' => alike(($s ~~ $r).Bool, $want), 'Match' => alike(Match.Bool, False)) };

# Interpolation.
my $five = '5x3' ~~ /(.)x(.)/;
law 'what follows $0 or $/[0] in a string is text', (('"$0a"', '5a'), ('"$0foo $1b"', '5foo 3b'), ('"$/[0]-"', '5-'), ('"$/[0]--"', '5--'), ('"$/[0]++"', '5++'), ('my sub postfix:<foo> { 42 }; "$/[0]foo"', '5foo'), ('"$0--"', '5--')), -> $code, $want { my $/ := $five; same-str(EVAL($code), $want) };
law 'names and digits outside ASCII', (('my grammar { token TOP { <número>+ }; token número {<< \d+ >>} }.parse("12")<número>[0].Str', '12'), ('("abc 123" ~~ /$<número>=\d+/)<número>.Str', '123'), ('"a b" ~~ /(\w) \s (\w)/; my $a = $١; $a.Str', 'b'), ('"a b" ~~ /(\w) \s (\w)/; my $a = $٠; $a.Str', 'a')), -> $code, $want { same-str(EVAL($code), $want) };

# <( )> .
constant $marked = '1234567890foobarMEOW';
my @marks = (/foo <(bar  /, 'bar'), (/foo )>bar  /, 'foo'), (/fo<(oba)>r /, 'oba'), (/<:lower>**3 <(<:lower>+   /, 'bar'), (/<:lower>**3 )> .+         /, 'foo'), (/<:lower>**2 <( .**3 )> .+ /, 'oba'), (/ <( \d+ )> foo /, '1234567890'), (/ bar <( .* /, 'MEOW');
law '<( and )> among texts, classes and quantifiers', @marks, -> $r, $want { my $m = $marked ~~ $r; ('text' => same-str(~$m, $want), 'place' => equal($m.from, $marked.index($want)) && equal($m.to, $marked.index($want) + $want.chars)) };
my grammar Marks1 { token TOP { <foo><bar><ber> }; token foo { 12345 <( 67890 }; token bar { foo   )> bar   }; token ber { M <(EO)>  W    } }
my grammar Marks2 { token TOP { <foo><bar><ber> }; token foo { \d**5 <( \d+ }; token bar { <:lower>**3 )> <:lower>+ }; token ber { <:upper> <(.**2)> .+  } }
law '<( and )> in the tokens of a grammar', (Marks1, Marks2), -> $g { my $m = $g.parse($marked); ('<foo>' => same-str(~$m<foo>, '67890'), '<bar>' => same-str(~$m<bar>, 'foo'), '<ber>' => same-str(~$m<ber>, 'EO'), 'all' => same-str(~$m, $marked)) };

# A rule that ends in what may be empty goes on from the right place.
my $*guard = 0;
grammar Foo1 { regex TOP { [a | [ "[" <R> b? "]" ]]+ % b { die if $*guard++ > 500 } }; regex b { b }; regex R { <TOP>+ % [ <.b>? "/" ] } }
grammar Foo2 { regex TOP { [a | [ "[" <R> b? "]" ]]+ % b { die if $*guard++ > 500 } }; regex b { b }; regex R { <TOP>+ % [ <b>? "/" ] } }
law 'a subrule that is tried and given up does not lose the place', (Foo1, Foo2).map({ |(($_, '[aba]', 'aba'), ($_, '[abab]', 'aba'), ($_, '[a]', 'a')) }).eager, -> $g, $s, $inner { my $*guard = 0; same-str($g.parse($s).gist, "｢$s｣\n R => ｢$inner｣\n  TOP => ｢$inner｣") };

# Groups.
law '( ) captures and [ ] does not', ('abbbbbbbbc', 'abc', 'ac', 'xabbcx'), -> $s { my $a = $s ~~ m{a(b+)c}; my $sa = ~($/ // ''); my $b = $s ~~ m{a[b+]c}; my $sb = ~($/ // ''); my $want = $s eq 'ac' ?? '' !! $s.trans('x' => '');
    $want ?? ('( )' => same-str($sa, $want) && same-str(~$a[0], $want.substr(1, *-1)), '[ ]' => same-str($sb, $want) && !defined($b[0]) && equal($b.list.elems, 0)) !! ('none' => !$a && !$b) };
law 'a rule that calls a rule, called by name', ('abcabcabcabcd', 'abc', 'xabx', 'zabc'), -> $s { my rule abc {abc}; my rule once {<&abc>}; same-str(text($s ~~ m/<&once>/), $s.contains('abc') ?? 'abc' !! 'no match') };

# Places.
law 'a greedy match goes from the first start to the last end', ('abrAcadAbbra', 'aAaA', 'axxA', 'Aaxa'), -> $s { my regex Aa { A .* a }; my sub want($from, $to) { my $i = $s.index($from); my $j = $s.rindex($to); $i.defined && $j.defined && $j > $i + 1 ?? ($i, $j + 1) !! () }
    my $a = $s ~~ m/ a .+ A /; my $b = $s ~~ m/ A .+ a /; my $c = $s ~~ m/ .*? <Aa> /; my $i = $s.index('A'); my $j = $s.rindex('a');
    ('a .+ A' => alike($a ?? ($a.from, $a.to) !! (), want('a', 'A')), 'chars' => !$a || equal($a.chars, $a.to - $a.from), 'A .+ a' => alike($b ?? ($b.from, $b.to) !! (), want('A', 'a')), '.*? <Aa>' => $j > $i ?? alike(($c.from, $c.to, $c<Aa>.from, $c<Aa>.to), (0, $j + 1, $i, $j + 1)) !! !$c) };
law 'after m:g, $/ starts where the first did and ends where the last did', ('abc123def', '1', 'a1b2c', '12'), -> $s { $s ~~ m:g/\d/; my @at = $s.comb.grep(/ \d /, :k); ('from' => same($/.from, @at.head), 'to' => same($/.to, @at.tail + 1)) };
law 'blocks in a token see how far it has come', ('abc123', 'xabc123y', '--abc123'), -> $s { my @res; my token foo { { @res.push: $/.to } abc { @res.push: $/.to } 123 { @res.push: $/.to } }; my $at = $s.index('abc'); my $m = $s ~~ /<foo>/; ('matched' => so $m, 'places' => alike(@res.tail(3).List, ($at, $at + 3, $at + 6))) };

# make and .raku .
law 'make in a pattern, and before any make', ('blah foo blah', 'foo', 'xfoo'), -> $s { my $m = $s ~~ / foo   # a comment
    { make 'bar' }  # and another
    /; my $none = $s ~~ / foo /; ('.ast' => same-str($m.ast, 'bar'), 'matched foo' => same-str(~$m, 'foo'), '.made before' => $none.made === Nil, '.ast before' => $none.ast === Nil) };
law '$/.make with a type', (Any, Int, Nil, class FooBar { }, Match), -> Mu $v { '' ~~ /^/; $/.make: $v; my $want := $v =:= Nil ?? $/.made !! $v; ('.made' => $/.made === $want, '.ast' => $/.ast === $want) };
law 'make in a loop in a block, again and again', (1, 10, 100), -> $n { my $lived = 0; for ^$n { '' ~~ /{ (make 0 for 0) }/; $lived++ }; equal($lived, $n) };
my grammar Expr { rule TOP { ^ \d+ [ <operator> \d+ ]* }; token operator { '/' | '*' | '+' | '-' } }
law 'a Match written by .raku and read again is the same', ('2 + 4', '1', '7 * 8 - 1'), -> $s { my $m = Expr.parse($s); my $back = EVAL($m.raku); ('the same' => alike($back, $m), 'the operators' => same-str($back<operator>.map(~*).join(' '), $s.comb(/ <[*+-]> /).join(' ')), 'is deeply' => same-str($back.raku, $m.raku)) };
law 'and so is one with repeated names', <foo fo foooo>.list, -> $s { my regex f { f }; my regex o { o }; my $m = $s ~~ /<f=&f> <o=&o>+ /; alike(EVAL($m.raku), $m) };
law '.say, .put and .note write a match', ("bar\n", "r\n"), -> $s { my $m = $s ~~ / r\n /; my @say = caught({ $m.say }); my @put = caught({ $m.put }); my @note = caught({ $m.note });
    ('.say' => alike(@say.List, ("｢r\n｣\n", '')), '.put' => alike(@put.List, ("r\n\n", '')), '.note' => alike(@note.List, ('', "｢r\n｣\n"))) };
law 'the methods .say, .put and .note of a match run and write its text', ("bar\n", "r\n"), -> $s { my $m = $s ~~ / r\n /; my sub wrote(&code) { caught(&code).join.contains("r\n") }; ('.say' => wrote({ $m.say }), '.put' => wrote({ $m.put }), '.note' => wrote({ $m.note })) };

done-laws;
