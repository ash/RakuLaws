# Laws behind roast/S05-modifier/ignorecase.t, ignoremark.t, ignorecase-and-ignoremark.t and samemark.t: :i and :m with
# classes, with letters of more than one code, and with two texts in variables.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
no worries;
use Test::Laws;

sub text($m) { $m ?? ~$m !! Nil }

# :m and classes. What each holds is said of the letter without its mark; \n is a carriage return too.
my %bare = flat <a a à a á a ä a A A À A b b>, "b\x[300]", 'b', <x x ñ n n n>, "\n", "\n", "\r", "\r";
my @characters = %bare.keys.sort.eager;
my @classes = ('<[ a \n ]>', -> $b { $b eq 'a' | "\n" | "\r" }), ('<[ a \r\n ]>', -> $b { $b eq 'a' | "\r" | "\n" }), ('[ \n | <[ a ]> ]', -> $b { $b eq 'a' | "\n" | "\r" }), ('[ <[ a ]> | \n ]', -> $b { $b eq 'a' | "\n" | "\r" }), ('<[ \x[E0] ]>', -> $b { $b eq 'a' }),
    ('<[ a \x[300] ]>', -> $b { $b eq 'a' }), ('[ \n | <[ b a ]> ]', -> $b { $b eq 'a' | 'b' | "\n" | "\r" }), ('<-[ a \x[300] ]>', -> $b { $b ne 'a' }), ('[ \n | <-[ a ]> ]', -> $b { $b ne 'a' }), (':i <[ \x[61] ]>', -> $b { $b.lc eq 'a' }), (':i <[ \x[C0] ]>', -> $b { $b.lc eq 'a' }),
    ('<[ \x[D]\x[A] \x[A] ]>', -> $b { $b eq "\r" | "\n" }), ('<-[ a \n ]>', -> $b { $b eq none('a', "\n", "\r") });
my @class-rx = (EVAL '[' ~ @classes.map({ "rx/ :ignoremark $_[0] /" }).join(', ') ~ ']').list;
law ':m and a class with a code, a line end or no such letter in it, alone or in an alternative', (^@classes).map({ ($_, @classes[$_][0]) }).eager, -> $n, $source { my &holds = @classes[$n][1];
    alike(@characters.map({ text($_ ~~ @class-rx[$n]) }).List, @characters.map({ holds(%bare{$_}) ?? $_ !! Nil }).List) };

# :i and classes whose letters fold to two, or are two codes.
my @entries = ('\x[DF]', 'ß'), ('ß', 'ß'), ('\c[LATIN SMALL LIGATURE FF]', 'ﬀ'), ('ﬀ', 'ﬀ'), ('ǆ', 'ǆ'), ('a \x[308]', 'ä'), ('\x[4D]', 'm'), ('\c[LATIN CAPITAL LETTER M]', 'm'), ('\x[300]', "\x[300]");
my @entry-rx = (EVAL '[' ~ @entries.map({ "rx/:i <[ $_[0] ]>/, rx/:i <-[ $_[0] ]>/" }).join(', ') ~ ']').list;
law 'under :i a letter in a class is itself in any case, and no part of what it folds to', pairs-of((^@entries).list, <ß s f ﬀ ǆ ǅ Ǆ d z ä Ä a A m M n x>.List, :n(160)), -> $n, $c { my $in = $c.lc eq @entries[$n][1]; ('in' => alike(so($c ~~ @entry-rx[2 * $n]), $in), 'not in' => alike(so($c ~~ @entry-rx[2 * $n + 1]), !$in)) };
law 'a mark alone in a class is that mark', ("\x[300]", "\x[308]"), -> $m { my $rx = EVAL "rx/:i <[ \\x[{ $m.ord.base(16) }] ]>/"; ('itself' => so($m ~~ $rx), 'another letter' => !('a' ~~ $rx)) };

# Ligatures.
my @ligatures = ('ﬁ', 'fi'), ('ﬆ', 'st'), ('ﬀ', 'ff'), ('ß', 'ss');
law 'a letter that folds to two in a variable matches the two', (@ligatures X ('', '_', 'ab')).map({ (|.[0], .[1]) }).eager, -> $one, $two, $around { my $s = $around ~ $two ~ $around; ('the two' => alike(text($s ~~ /:i $one /), $two), 'capitals' => alike(text($s.uc ~~ /:i $one /), $two.uc), 'without :i' => !($s ~~ / $one /)) };
law 'and in double quotes', @ligatures, -> $one, $two { alike(text($two ~~ /:i "$one" /), $two) };
law 'the two match the one letter, and nothing around it', (@ligatures X ('', '_', 'ab')).map({ (|.[0], .[1]) }).eager, -> $one, $two, $around { my $s = $around ~ $one ~ $around; my $rx = EVAL "rx/:i $two /";
    ('written' => alike(text($s ~~ $rx), $one), 'in a variable' => alike(text($s ~~ /:i $two /), $one)) };
law 'the two match the one letter when it is all there is', @ligatures, -> $one, $two { alike(text($one ~~ (EVAL "rx/:i $two /")), $one) };

# Letters with several codes.
my @marks = "\x[300]", "\x[303]", "\x[323]", "\x[30C]", "\x[20DD]", "\x[36B]";
my @built = (('X', "\x[36B]\x[20DD]"), ('x', "\x[36B]\x[20DD]"), |pairs-of(('a', 'J', '"', 'x', '1', '['), (^20).map({ (^(1 + rnd(3))).map({ one-of(@marks) }).join }).eager, :n(120))).List;
law 'under :m a character with any marks is its first code', @built, -> $base, $marks { my $s = "$base$marks"; my $quoted = EVAL "rx/:m \"\\x[{ $base.ord.base(16) }]\" /"; my $escaped = EVAL "rx/ ^ :ignoremark { $base ~~ / \w / ?? $base !! "\\$base" } /";
    ('in a variable' => alike(text($s ~~ / :m $base /), $s), 'in quotes' => alike(text($s ~~ $quoted), $s), 'with a backslash' => alike(text($s ~~ $escaped), $s), ':i' => alike(text($s ~~ / :m:i $($base.lc) /), $s), 'another' => !($s ~~ / :m z /), 'without :m' => !($s ~~ / $base /),
     'alone it is another letter for :i' => !($s ~~ / :i $base /), 'with the letter after it' => alike(($s ~ $base ~~ / :i $base /).from, 1)) };
law 'a letter with a caron made of one code, and more marks, is still the letter', ("\x[1F0]\x[323]", "\x[1F0]", "j\x[323]\x[30C]"), -> $s { ('j' => alike(text($s ~~ / :m:i j /), $s), 'J' => alike(text($s ~~ / :m:i J /), $s)) };
law 'a code that joins the one before it is passed over too', ("\"\x[200D]", "a\x[200D]"), -> $s { my $c = $s.ord.chr; ('whole' => alike(text($s ~ 'b' ~~ / ^ :m $c /), $s), 'without :m' => $s.chars == 2 || !($s ~~ / ^ $c /)) };
law 'signs that join the letter after them are passed over', (0 .. 9).list, -> $n { my $s = "\c[ARABIC NUMBER SIGN]" x $n ~ 'a'; ('a' => alike(text($s ~~ / :m a /), $s), 'b' => !($s ~~ / :m b /)) };
law 'and when there is no letter after them the first code counts', (("\x[600]", 0x600, 0x70F), ("\x[70F]\x[600]", 0x70F, 0x600), ("\x[70F]\x[30C]", 0x70F, 0x30C), ("\x[600]\x[600]", 0x600, 0x70F)), -> $s, $first, $other { ('the first' => alike(text($s ~~ / :m $($first.chr) /), $s), 'the second' => !($s ~~ / :m $($other.chr) /)) };
law 'a bar through a letter is no mark', (<ƌ d>, <ø o>, <đ d>, <ł l>, <ħ h>, <ŧ t>, <ı i>), -> $c, $bare { ('the plain letter' => !($c ~~ m:m:i/$bare/), 'turned round' => !($bare ~~ m:m:i/$c/), 'itself' => so($c ~~ m:m:i/$c/)) };

# Two texts.
my %fold = flat <a a A a à a Ā a b b B b ḃ b l l Ĺ l>, ' ', ' ';
my @long = (^60).map({ (^(1 + rnd(9))).map({ one-of(%fold.keys.sort.List) }).join }).eager;
law 'under :i:m a text matches when all of it is there, not one letter of it', pairs-of(@long, @long.map(*.substr(0, 4)).eager, :n(200)), -> $s, $t { my sub fold($x) { $x.comb.map({ %fold{$_} }).join }; my $want = fold($s).index(fold($t)); my $got = $s ~~ m:i:m/$t/;
    ('where' => alike($got ?? $got.from !! Nil, $want // Nil), 'in a long text' => alike("All hell is breaking loose$s" ~~ m:i:m/"All is fine, I am sure of it"/, False), 'the same in a variable' => do { my $var = 'All is fine, I am sure of it'; alike("word{$s}Āll hell" ~~ m:i:m/$var/, False) }) };
law 'under :i a list of words matches in any case', <a A b B c ab AB Ab xa>.list, -> $s { ('< >' => alike(text($s ~~ / :i < A B > /), $s.comb.first({ .lc eq 'a' | 'b' }) // Nil), 'the longest' => alike(text($s ~~ / :i ^ < A ab > /), $s.lc.starts-with('ab') ?? $s !! $s.lc eq 'a' ?? $s !! Nil)) };

# :mm with :s.
my @dots = '', "\x[308]";
my @sentences = (|(('aääa', 'öoöö', 'OOOOO', 'UUU'),), |(^60).map({ my sub w($c, $marked) { (^(1 + rnd(5))).map({ $c ~ ($marked ?? @dots[rnd(2)] !! '') }).join }; (w('a', True), w('o', True), w('O', False), w('U', False)) })).eager;
law 'with :s, :mm carries the marks over word by word, the last one to all that is left', @sentences, -> $a, $o, $x, $y { my $s = "$a $o"; my sub carried($from, $to) { my @m = $from.comb.map({ .NFD.list.skip.map(*.chr).join }); $to.comb.kv.map(-> $i, $c { $c ~ (@m[$i min @m.end]) }).join }
    my $r = $s ~~ s:mm:s/a+ o+/$x $y/; ('matched' => so($r), 'result' => same-str($s, carried($a, $x) ~ ' ' ~ carried($o, $y))) };

done-laws;
