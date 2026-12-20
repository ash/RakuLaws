# Laws behind roast/S05-mass/rx.t: every pattern of that file with its text, whether it matches, and, where the file says so
# in a comment it never checks, what was matched and where: path => (text, place), the path being that of the capture.
# Not covered: :: and ::: and <commit>, which Rakudo lacks (Roast skips them).
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;
no worries;

my $rt112450 = 4; my $rt112454 = 3; my $rt116415 = 0;
my $ascii = "\t\n\r" ~ ' !"#$%&\'()*+,-./:;<=>?@[\]^`_{|}0123456789ABCDEFGHIJabcdefghij';

# The match at a path such as '0 1' or '<key>'.
sub at($m, $path) { my $x = $m; for $path.comb(/ \d+ | '<' <( <-[>]>+ )> '>' /) { $x = $_ ~~ / ^ \d+ $ / ?? $x[+$_] !! $x{$_} }; $x }
sub as-told($r, $s, $want) { my $m = $s ~~ $r; return alike(so($m), $want) if $want ~~ Bool; my $got = $want.map(-> $p { my $x = at($m, $p.key); $x ~~ Match ?? (~$x, $x.from) !! Nil });
    so($m) && alike($got.List, $want.map(*.value).List) }

my @quantifiers = (/a* a/, 'bazaar', True), (/^[a|b]*  aba/, 'abbabbababba', True), (/a*: a/, 'bazaar', False), (/^[a|b]*: aba/, 'abbabbababba', False), (/[ if    not | ify ]/, 'verify', True), (/[ when     ever ] | whence/, 'whence', True), (/xa*/, 'xaaaay', ('' => ('xaaaa', 0),)), (/xa*/, 'xay', ('' => ('xa', 0),)), 
    (/xa*/, 'xy', ('' => ('x', 0),)), (/xa*y/, 'xaaaay', ('' => ('xaaaay', 0),)), (/xa*y/, 'xay', ('' => ('xay', 0),)), (/xa*y/, 'xy', ('' => ('xy', 0),)), (/xa+/, 'xaaaay', ('' => ('xaaaa', 0),)), (/xa+/, 'xay', ('' => ('xa', 0),)), (/xa+/, 'xy', False), (/xa+y/, 'xaaaay', ('' => ('xaaaay', 0),)), 
    (/xa+y/, 'xay', ('' => ('xay', 0),)), (/xa+y/, 'xy', False), (/xa?/, 'xaaaay', ('' => ('xa', 0),)), (/xa?/, 'xay', ('' => ('xa', 0),)), (/xa?/, 'xy', ('' => ('x', 0),)), (/xa?y/, 'xaaaay', False), (/xa?y/, 'xay', ('' => ('xay', 0),)), (/xa?y/, 'xy', ('' => ('xy', 0),)), (/xa*?/, 'xaaaay', ('' => ('x', 0),)), 
    (/xa*?/, 'xay', ('' => ('x', 0),)), (/xa*?/, 'xy', ('' => ('x', 0),)), (/xa*?y/, 'xaaaay', ('' => ('xaaaay', 0),)), (/xa*?y/, 'xay', ('' => ('xay', 0),)), (/xa*?y/, 'xy', ('' => ('xy', 0),)), (/xa+?/, 'xaaaay', ('' => ('xa', 0),)), (/xa+?/, 'xay', ('' => ('xa', 0),)), (/xa+?/, 'xy', False), 
    (/xa+?y/, 'xaaaay', ('' => ('xaaaay', 0),)), (/xa+?y/, 'xay', ('' => ('xay', 0),)), (/xa+?y/, 'xy', False), (/xa??/, 'xaaaay', ('' => ('x', 0),)), (/xa??/, 'xay', ('' => ('x', 0),)), (/xa??/, 'xy', ('' => ('x', 0),)), (/xa??y/, 'xaaaay', False), (/xa??y/, 'xay', ('' => ('xay', 0),)), (/xa??y/, 'xy', ('' => ('xy', 0),)), 
    (/:ratchet a* a/, 'bazaar', False), (/:ratchet xa*y/, 'xaaaay', ('' => ('xaaaay', 0),)), (/:ratchet xa*y/, 'xay', ('' => ('xay', 0),)), (/:ratchet xa*y/, 'xy', ('' => ('xy', 0),)), (/:ratchet xa*a/, 'xaaaay', False), (/:ratchet xa*a/, 'xay', False), (/xa*: y/, 'xaaaay', ('' => ('xaaaay', 0),)), 
    (/xa*: y/, 'xay', ('' => ('xay', 0),)), (/xa*: y/, 'xy', ('' => ('xy', 0),)), (/xa*: a/, 'xaaaay', False), (/xa*: a/, 'xay', False), (/.**{2}/, 'a', False), (/.**{2}/, 'ab', True), (/a**{2}/, 'foobar', False), (/a**{2}/, 'baabaa', True), (/a**{0..4}/, 'bbbbbbb', True), (/a**{2..4}/, 'bababab', False), 
    (/a**{2..4}/, 'baabbbb', True), (/a**{2..4}/, 'baaabbb', True), (/a**{2..4}/, 'baaaabb', True), (/a**{2..4}/, 'baaaaaa', True), (/a**{2..*}/, 'baaaaaa', True), (/a**?{2..*}/, 'baaaaaa', True), (/a**2..*/, 'baaaaaa', True), (/a**?2..*/, 'baaaaaa', True), (/a**?{2..4}/, 'baaabbb', True), (/a**?2..4/, 'baaabbb', True), 
    (/.**2/, 'a', False), (/.**2/, 'ab', True), (/a**2/, 'foobar', False), (/a**2/, 'baabaa', True), (/^ f o ** 4 $/, 'foooo', True), (/^ f o ** {$rt112450} $/, 'foooo', True), (/ . ** 0 /, 'foobar', True), (/ . ** {$rt116415} /, 'foobar', True), (/a**0..4/, 'bbbbbbb', True), (/a**2..4/, 'bababab', False), 
    (/a**2..4/, 'baabbbb', True), (/a**2..4/, 'baaabbb', True), (/a**2..4/, 'baaaabb', True), (/a**2..4/, 'baaaaaa', True);
law 'quantifiers, how much they take and what they give back', @quantifiers, -> $r, $s, $want { as-told($r, $s, $want) };

my @captures = (/(a.)..(..)/, 'zzzabcdefzzz', ('' => ('abcdef', 3), '0' => ('ab', 3), '1' => ('ef', 7),)), (/(a(b(c))(d))/, 'abcd', ('' => ('abcd', 0), '0' => ('abcd', 0), '0 0' => ('bc', 1), '0 0 0' => ('c', 2), '0 1' => ('d', 3),)), (/((\w+)+)/, 'abcd', ('' => ('abcd', 0), '0' => ('abcd', 0), '0 0 0' => ('abcd', 0),)), 
    (/((\w+)+)/, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz', True), 
    (/(a) [ (bc) (d) | .* (ef) ] .* (g)/, 'abcdefg', ('0' => ('a', 0), '1' => ('ef', 4), '3' => ('g', 6),)), (/(a) [ (bc) (x) | .* (ef) ] .* (g)/, 'abcdefg', ('1' => ('ef', 4), '3' => ('g', 6),)), (/( (.) )*/, 'abc', ('0 1 0' => ('b', 1),)), (/[ (.) ]*/, 'abc', ('0 1' => ('b', 1),)), (/( [ . ] )*/, 'abc', ('0 1' => ('b', 1),)), 
    (/(.) (.) $7=(.) (.) $4=(.)/, 'abcdefg', ('0' => ('a', 0), '1' => ('b', 1), '7' => ('c', 2), '8' => ('d', 3), '4' => ('e', 4),)), (/:s $<key>=[\w+] \= $<val>=[\S+]/, ' abc = 123', ('<key>' => ('abc', 1), '<val>' => ('123', 7),)), (/:s (\w+) $<foo>=(\w+) (\w+)/, 'abc def ghi', ('<foo>' => ('def', 4), '1' => ('ghi', 8),)), 
    (/<alpha> [ \- <alpha> ]?/, 'abc def ghi', ('<alpha> 0' => ('a', 0),)), (/(.)*x/, '123x', ('' => ('123x', 0),)), (/<key=alpha>/, '12ab34', ('<key>' => ('a', 2),)), (/<ident>/, '2+3 ab2', ('<ident>' => ('ab2', 4),)), (/<.ident>/, '2+3 ab2', True);
law 'captures: which, and where', @captures, -> $r, $s, $want { as-told($r, $s, $want) };

my @classes = (/<[c]>/, 'abcdef', True), (/<[ z ]>/, 'abc def', False), (/<[dcb]>**{3}/, 'abcdef', True), (/^<[a]>/, 'abcdef', True), (/<-[e]>/, 'abcdef', True), (/^<[a]>?/, 'abcdef', True), (/<-[e]>?/, 'abcdef', True), (/<-[dcb]>**{3}/, 'abcdef', False), (/^<-[e]>/, 'abcdef', True), (/^<-[a]>/, 'abcdef', False), (/<[b..d]>/, 'abcdef', True), 
    (/<[b..d]>/, 'abxxef', True), (/<[b..d]>/, 'axcxef', True), (/<[b..d]>/, 'axxdef', True), (/<[b..d]>/, 'axxxef', False), (/<-[b..d]>/, 'abcdef', True), (/<-[b..d]>/, 'bbccdd', False), (/<[\-]>/, 'ab-def', True), (/<[\-]>/, 'abcdef', False), (/<-[\-]>/, '---x--', True), (/<-[\-]>/, '------', False), (/<[\]]>/, ']', True), 
    (/'... --- ...'/, '... --- ...', True), (/'... --- ...'/, '...---...', False), (/"... --- ..."/, '... --- ...', True), (/"... --- ..."/, '...---...', False), (/'?'/, 'ab<?', True), (/'<'/, 'ab<?', True), (/'<?'/, 'ab<?', True), (/'<?'/, 'ab<x?', False), (/abc '#' def
/, 'abc#def', True), (/abc '#' xyz
/, 'abc#def', False), 
    (/^ abc '#' def $
/, 'abc#def', True), (/<[A..Z0..9]>/, 'abcdef', False), (/<[A..Z0..9]>/, 'abcDef', True), (/<[A..MZ]>/, 'Z', True), (/<[a..z]>+/, 'az', True), (/<+[a..z]>+/, 'az', True), (/<+alpha>+/, 'az', True), (/<+alnum+[_]>/, 'ident_1', True), (/^<-upper>dent/, 'ident_1', True), (/^<-upper>dent/, 'Ident_1', False), 
    (/<+alpha-[Jj]>+/, 'abc', True), (/^<+alpha-[Jj]>+$/, 'aJc', False), (/<+[ab]+[\-]>+/, 'aaa-bbb', True), (/<+[ab]+[\-]>+/, '-ab-', True), (/<+[ab]+[\-]>+/, '----', True), (/<+[ab]+[\-]>+/, '-', True), (/<-[ab]+[cd]>+/, 'ccdd', True), (/^<-[ab]+[cd]>+$/, 'caad', False);
law 'classes and quoted characters', @classes, -> $r, $s, $want { as-told($r, $s, $want) };

my @around = (/<before .d> a./, 'abacad', ('' => ('ad', 4),)), (/<before c> ..../, 'abacad', False), (/<!before ..b> aa/, 'aabaaa', ('' => ('aa', 3),)), (/<after a>b/, 'ab', True), (/<after a>b/, 'cb', False), (/<after a>b/, 'b', False), (/<!after c>b/, 'ab', True), (/<!after c>b/, 'cb', False), (/<!after c>b/, 'b', True), 
    (/<!after cd><[ab]>/, 'cbaccb', True), (/<!after <[cd]>>b/, 'dbcb', False), (/<!after <[cd]>><[ab]>/, 'dbaacb', True), (/<!after c|d>b/, 'dbcb', False), (/<!after c|d><[ab]>/, 'dbaacb', True), (/$ <after ^a>/, 'a', True), (/<after x+>y/, 'axxbxxyc', True), (/c <before .d>/, 'abacad', ('' => ('c', 3),)), 
    (/.* <before .d>/, 'abacad', ('' => ('abac', 0),)), (/.* <before .\<>/, 'abaca<d', ('' => ('abac', 0),)), (/.* <before \<>/, 'aba<ca<d', ('' => ('aba<ca', 0),)), (/.*? <before \<>/, 'aba<ca<d', ('' => ('aba', 0),)), (/de<?ww>/, "abc\ndef\n-==\nghi", True), (/<?ww>ef/, "abc\ndef\n-==\nghi", True), 
    (/<?ww>gh/, "abc\ndef\n-==\nghi", False), (/bc<?ww>/, "abc\ndef\n-==\nghi", False), (/<?ww>ab/, "abc\ndef\n-==\nghi", False), (/hi<?ww>/, "abc\ndef\n-==\nghi", False);
law 'a look ahead or behind', @around, -> $r, $s, $want { as-told($r, $s, $want) };

my @edges = (/./, 'a', True), (/./, '\n', True), (/./, '', False), (/a\s+f/, 'abcdef', False), (/ab\s+cdef/, 'ab  cdef', True), (/a\S+f/, 'abcdef', True), (/a\S+f/, 'ab cdef', False), (/^ \s+ $/, "\x0009\x0020\x00a0\x000a\x000b\x000c\x000d\x0085", True), (/^ \h+ $/, "\x0009\x0020\x00a0", True), 
    (/^ \s+ $/, "\x1680\x2000\x2001\x2002\x2003\x2004\x2005\x2006\x2007\x2008\x2008\x2009\x200a\x202f\x205f\x3000", True), (/^ \h+ $/, "\x1680\x2000\x2001\x2002\x2003\x2004\x2005\x2006\x2007\x2008\x2008\x2009\x200a\x202f\x205f\x3000", True), (/a\w+f/, 'a=[ *f', False), (/a\w+f/, 'abcdef', True), (/a\d+f/, 'abcdef', False), 
    (/ab\d+cdef/, 'ab42cdef', True), (/foo\s*'-'?\s*bar/, "foo\t \n-\n\t bar", True), (/foo\s*'-'?\s*bar/, 'foo - bar', True), (/foo\s+'-'?\s*bar/, 'foo   bar', True), (/foo\s+'-'?\s*bar/, 'foo  -bar', True), (/foo\s*'-'?\s+bar/, 'foo-  bar', True), (/^ abc/, 'abcdef', True), (/^ abc/, "abc\ndef", True), (/^ abc/, "def\nabc", False), 
    (/def \n ^ abc/, "def\nabc", False), (/def $/, 'abcdef', True), (/def $/, "abc\ndef", True), (/def $/, "def\nabc", False), (/def $ \n abc/, "def\nabc", False), (/abc \n $/, "abc\n", True), (/abc $/, "abc\n", False), (/<<def/, 'abc-def', True), (/<<bc/, 'abc-def', False), (/c<</, 'abc-def', False), (/<<abc/, 'abc-def', True), 
    (/def<</, 'abc-def', False), (/<</, '-------', False), (/>>def/, 'abc-def', False), (/>>bc/, 'abc-def', False), (/c>>/, 'abc-def', True), (/>>abc/, 'abc-def', False), (/def>>/, 'abc-def', True), (/>>/, '-------', False), (/c \n d/, "abc\ndef", True), (/c \n d/, "abc\rdef", True), (/c \n+ d/, "abc\n\ndef", True), 
    (/a\n+f/, 'abcdef', False), (/c \n d/, "abc\n\rdef", False), (/c \n d/, "abc\r\ndef", True), (/b \n c/, "abc\ndef", False), (/\N/, 'a', True), (/a \N c/, 'abc', True), (/\N/, '', False), (/c \N d/, "abc\ndef", False), (/c \N d/, "abc\rdef", False), (/c \N+ d/, "abc\n\ndef", False), (/a\N+f/, 'abcdef', True), 
    (/c \N d/, "abc\n\rdef", False), (/c \N d/, "abc\r\ndef", False), (/b \N \n/, "abc\ndef", True), (/^^ abc \n ^^ def/, "abc\ndef", True), (/^^ abc \n ^^ def \n ^^/, "abc\ndef\n", False), (/^^ \n/, "\n", True), (/\n ^^/, "\n", False), (/abc $$ \n def $$/, "abc\ndef", True), (/abc $$ \n def $$ \n $$/, "abc\ndef\n", False), 
    (/$$ \n/, "\n", True), (/\n $$/, "\n", False), (/^ \v+ $/, "\x000a\x000b\x000c\x000d\x0085", True), (/^ \h+ $/, "\x000a\x000b\x000c\x000d\x0085", False);
law 'edges of the text, of lines and of words', @edges, -> $r, $s, $want { as-told($r, $s, $want) };

my @alternatives = (/abc # def
/, 'abc#def', True), (/abc # xyz
/, 'abc#def', True), (/abc # def \n \$
/, 'abc#def', True), (/<[a..d]> | <[b..e]>/, 'c', True), (/<[a..d]> | <[d..e]>/, 'c', True), (/<[a..b]> | <[b..e]>/, 'c', True), (/<[a..b]> | <[d..e]>/, 'c', False), (/<[a..d]>+ | <[b..e]>+/, 'bcd', True), 
    (/^ [ <[a..d]>+ | <[b..e]>+ ] $/, 'bcd', True), (/^ [ <[a..c]>+ | <[b..e]>+ ] $/, 'bcd', True), (/^ [ <[a..d]>+ | <[c..e]>+ ] $/, 'bcd', True), (/\|/, '|', True), (/\&/, '&', True), (/<[a..d]> & <[b..e]>/, 'c', True), (/<[a..d]> & <[d..e]>/, 'c', False), (/<[a..b]> & <[b..e]>/, 'c', False), (/<[a..b]> & <[d..e]>/, 'c', False), 
    (/<[a..d]>+ & <[b..e]>+/, 'bcd', True), (/^ [ <[a..d]>+ & <[b..e]>+ ] $/, 'bcd', True), (/<[a..c]>+ & <[b..e]>+/, 'bcd', True), (/<[a..d]>+ & <[c..e]>+/, 'bcd', True), (/^ \V+ $/, "\x0009\x0020\x00a0", True), (/^ \V+ $/, "\x1680\x2000\x2001\x2002\x2003\x2004\x2005\x2006\x2007\x2008\x2008\x2009\x200a\x202f\x205f\x3000", True), 
    (/a\W+f/, 'a&%- f', True), (/a\W+f/, 'abcdef', False), (/a\D+f/, 'abcdef', True), (/a\D+f/, 'ab0cdef', False), (/foo '-'? bar/, 'foo-bar', True), (/foo '-'? bar/, 'foobar', True), (/foo '-'? bar/, 'foo - bar', False);
law 'alternatives, both at once, dots and spaces', @alternatives, -> $r, $s, $want { as-told($r, $s, $want) };

my @characters = (/c \t d/, "abc\tdef", True), (/c \t+ d/, "abc\t\tdef", True), (/a \t+ f/, 'abcdef', False), (/b \t c/, "abc\tdef", False), (/c \r d/, "abc\rdef", True), (/c \r+ d/, "abc\r\rdef", True), (/a \r+ f/, 'abcdef', False), (/b \r c/, "abc\rdef", False), (/c \f d/, "abc\fdef", True), (/c \f+ d/, "abc\f\fdef", True), 
    (/a \f+ f/, 'abcdef', False), (/b \f c/, "abc\fdef", False), (/c \e d/, "abc\edef", True), (/c \e+ d/, "abc\e\edef", True), (/a \e+ f/, 'abcdef', False), (/b \e c/, "abc\edef", False), (/c \x[0021] d/, 'abc!def', True), (/c \x[0021]+ d/, 'abc!!def', True), (/c \x[21,21] d/, 'abc!!def', True), (/a \x[0021]+ f/, 'abcdef', False), 
    (/b \x[0021] c/, 'abc!def', False), (/c \o[41] d/, 'abc!def', True), (/c \o[41]+ d/, 'abc!!def', True), (/c \o[41,41] d/, 'abc!!def', True), (/a \o[41]+ f/, 'abcdef', False), (/b \o[41] c/, 'abc!def', False), (/\X[0021]/, 'a', True), (/a \X[0021] c/, 'abc', True), (/\X[0021]/, '', False), (/c \X[0021] d/, 'abc!def', False), 
    (/c \X[0021]+ d/, 'abc!!def', False), (/a \X[0021]+ f/, 'abcdef', True), (/\O[41]/, 'a', True), (/a \O[41] c/, 'abc', True), (/\O[41]/, '', False), (/c \O[41] d/, 'abc!def', False), (/c \O[41]+ d/, 'abc!!def', False), (/a \O[41]+ f/, 'abcdef', True);
law 'characters by their names and numbers', @characters, -> $r, $s, $want { as-told($r, $s, $want) };

my @modifiers = (/:i bcd/, 'abcdef', True), (/:i bcd/, 'aBcdef', True), (/:i bcd/, 'abCdef', True), (/:i bcd/, 'abcDef', True), (/:i bcd/, 'abc-ef', False), (/ab [:i cd ] ef/, 'abcdef', True), (/ab [:i cd ] ef/, 'abCdef', True), (/ab [:i cd ] ef/, 'abcDef', True), (/ab [:i cd ] ef/, 'abCDef', True), (/ab [:i cd ] ef/, 'aBCDef', False), 
    (/ab [:i cd ] ef/, 'abCDEf', False), (/:i ab [:i cd ] ef/, 'abCDef', True), (/:i ab [:i cd ] ef/, 'AbCDeF', True), (/:i ab [:i cd ] ef/, 'AbcdeF', True), (/:s bcd/, 'a bcdef', True), (/:s bcd/, 'a bcd ef', True), (/:s bcd/, 'abcdef', True), (/:s bcd/, 'abcd ef', True), (/:s bcd/, 'ab cdef', False), 
    (/:s b c d/, 'a b c d ef', True), (/:s b c d/, 'a b c def', True), (/:s b c d/, 'ab c d ef', True), (/:s b c d/, 'a bcdef', False), (/:s b c d/, 'abcdef', False), (/:s foo '-'? bar/, "foo\n \t- \t\t\nbar", True), (/:s foo '-'? bar/, 'foo - bar', True), (/:s foo '-'? bar/, 'foo   bar', True), 
    (/:s foo '-'? bar/, 'foo  -bar', True), (/:s foo '-'? bar/, 'foo-  bar', True), (/:s foo '-'? bar/, 'foo-bar', True), (/:s foo '-'? bar/, 'foobar', False);
law 'the modifiers :i, :s and their scope', @modifiers, -> $r, $s, $want { as-told($r, $s, $want) };

my @names = (/<upper>/, $ascii, ('<upper>' => ('A', 45),)), (/<+upper>/, $ascii, ('' => ('A', 45),)), (/<+upper>+/, $ascii, ('' => ('ABCDEFGHIJ', 45),)), (/<lower>/, $ascii, ('<lower>' => ('a', 55),)), (/<+lower>/, $ascii, ('' => ('a', 55),)), (/<+lower>+/, $ascii, ('' => ('abcdefghij', 55),)), (/<alpha>/, $ascii, ('<alpha>' => ('_', 31),)), 
    (/<+alpha>/, $ascii, ('' => ('_', 31),)), (/<+alpha>+/, $ascii, ('' => ('_', 31),)), (/<digit>/, $ascii, ('<digit>' => ('0', 35),)), (/<+digit>/, $ascii, ('' => ('0', 35),)), (/<+digit>+/, $ascii, ('' => ('0123456789', 35),)), (/<xdigit>/, $ascii, ('<xdigit>' => ('0', 35),)), (/<+xdigit>/, $ascii, ('' => ('0', 35),)), 
    (/<+xdigit>+/, $ascii, ('' => ('0123456789ABCDEF', 35),)), (/<space>/, $ascii, ('<space>' => ("\t", 0),)), (/<+space>/, $ascii, ('' => ("\t", 0),)), (/<+space>+/, $ascii, ('' => ("\t\n\r ", 0),)), (/<blank>/, $ascii, ('<blank>' => ("\t", 0),)), (/<+blank>/, $ascii, ('' => ("\t", 0),)), (/<+blank>+/, $ascii, ('' => ("\t", 0),)), 
    (/<cntrl>/, $ascii, ('<cntrl>' => ("\t", 0),)), (/<+cntrl>/, $ascii, ('' => ("\t", 0),)), (/<+cntrl>+/, $ascii, ('' => ("\t\n\r", 0),)), (/<alnum>/, $ascii, ('<alnum>' => ('_', 31),)), (/<+alnum>/, $ascii, ('' => ('_', 31),)), (/<+alnum>+/, $ascii, ('' => ('_', 31),));
law 'the classes with names', @names, -> $r, $s, $want { as-told($r, $s, $want) };

# The comments of the file take the underscore for no letter; <alpha> has had it since. And of (bc) (d) and .* (ef) the longer wins.
law 'a backreference inside a repetition is to the last one of them', ('bookkeeper' => ('o', 'k', 'e'), 'aabb' => ('a', 'b'), 'xx' => ('x',)), {
    alike(so(.key ~~ / [ (.) $0 ]+ /) ?? $0.map(~*).List !! 'no match', .value) };
law 'a block in quotes and one after a dollar say what the topic is now', <foobar a a.b x*y>, -> $v { my $outer = $v; $_ = $outer;
    ('"{ $_ }"' => alike(~($outer ~~ / "{ $outer }" /), $outer), 'm/ / of the topic' => alike(~(m/ "{ $_ }" /), $outer),
     '$( $_ )' => alike(($outer ~~ /$( $_ )/) ?? ~$/ !! 'no match', $outer)) };

done-laws;
