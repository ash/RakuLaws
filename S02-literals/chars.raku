# Laws behind roast/S02-literals/char-by-number.t, char-by-name.t and hex_chars.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Code points that stand as one character by themselves: no controls, no surrogates,
# no combining marks (which would attach to the quote before them).
my @ranges = 0x21 .. 0x7E, 0xA1 .. 0xFF, 0x100 .. 0x17F, 0x391 .. 0x3A1, 0x3B1 .. 0x3C9, 0x410 .. 0x44F,
             0x2190 .. 0x21FF, 0x2200 .. 0x22FF, 0x4E00 .. 0x4FFF, 0x1F600 .. 0x1F64F, 0x1D400 .. 0x1D454;
my @cps = flat 0x20, 0x41, 0x7E, 0xA0, 0xE6, 0x263A, 0x5583, 0x6211, 0x28B81, 0x10FFFD, (^150).map({ my $r = one-of(@ranges); $r.min + rnd($r.elems) });
my @cp-lists = lists-of(@cps, :n(80), :max(5)).grep(*.elems).list;

law '"\x[hex]" is chr of the number',      @cps, -> $c { same-str(EVAL('"\x[' ~ $c.base(16) ~ ']"'), chr($c)) };
law '"\x[hex]" takes lower-case hex',      @cps, -> $c { same-str(EVAL('"\x[' ~ $c.base(16).lc ~ ']"'), chr($c)) };
law '"\xhex" without brackets',            @cps, -> $c { same-str(EVAL('"\x' ~ $c.base(16) ~ '"'), chr($c)) };
law '"\o[oct]" is chr of the number',      @cps, -> $c { same-str(EVAL('"\o[' ~ $c.base(8) ~ ']"'), chr($c)) };
law '"\ooct" without brackets',            @cps, -> $c { same-str(EVAL('"\o' ~ $c.base(8) ~ '"'), chr($c)) };
law '"\c[dec]" is chr of the number',      @cps, -> $c { same-str(EVAL('"\c[' ~ $c ~ ']"'), chr($c)) };
law '"\cdec" without brackets',            @cps, -> $c { same-str(EVAL('"\c' ~ $c ~ '"'), chr($c)) };
law '"\c[0xhex]" takes a radix prefix',    @cps, -> $c { same-str(EVAL('"\c[0x' ~ $c.base(16) ~ ']"'), chr($c)) };
law 'the three forms agree and have one character', @cps, -> $c {
    my @s = EVAL('"\x[' ~ $c.base(16) ~ ']"'), EVAL('"\o[' ~ $c.base(8) ~ ']"'), EVAL('"\c[' ~ $c ~ ']"');
    ('agree' => @s[0] eq @s[1] eq @s[2], 'chars' => equal(@s[0].chars, 1), 'ord' => equal(@s[0].ord, $c)) };
law 'leading zeros change nothing: \x[0041]', @cps, -> $c { same-str(EVAL('"\x[00' ~ $c.base(16) ~ ']"'), chr($c)) };
law 'the escape ends at the first non-digit', @cps, -> $c {
    ('x' => same-str(EVAL('"\x' ~ $c.base(16) ~ ',z"'), chr($c) ~ ',z'), 'c' => same-str(EVAL('"\c' ~ $c ~ ',z"'), chr($c) ~ ',z'),
     'o' => same-str(EVAL('"\o' ~ $c.base(8) ~ ',9"'), chr($c) ~ ',9')) };
law 'an escape inside a string is concatenation', @cps, -> $c { same-str(EVAL('"ab\x[' ~ $c.base(16) ~ ']cd"'), 'ab' ~ chr($c) ~ 'cd') };

law '"\x[a,b,c]" is the characters in order',  @cp-lists, -> $l { same-str(EVAL('"\x[' ~ $l.map(*.base(16)).join(',') ~ ']"'), $l.chrs) };
law '"\o[a,b,c]" is the characters in order',  @cp-lists, -> $l { same-str(EVAL('"\o[' ~ $l.map(*.base(8)).join(',') ~ ']"'), $l.chrs) };
law '"\c[a,b,c]" is the characters in order',  @cp-lists, -> $l { same-str(EVAL('"\c[' ~ $l.join(',') ~ ']"'), $l.chrs) };
law 'spaces after the commas are allowed',     @cp-lists, -> $l { same-str(EVAL('"\x[' ~ $l.map(*.base(16)).join(', ') ~ ']"'), $l.chrs) };

# By name.
my @named = @cps.grep({ my $n = .uniname; $n && $n !~~ /^ '<'/ && $n ~~ /^ <[A..Z0..9\ -]>+ $/ }).unique.list;
law '"\c[NAME]" is the character with that name', @named, -> $c { same-str(EVAL('"\c[' ~ $c.uniname ~ ']"'), chr($c)) };
law '"\c[NAME]" agrees with .parse-names and .uniparse', @named, -> $c { same-str(EVAL('"\c[' ~ $c.uniname ~ ']"'), $c.uniname.uniparse) };
law '"\c[NAME, NAME]" is the characters in order', lists-of(@named, :n(60), :max(4)).grep(*.elems).list, -> $l {
    same-str(EVAL('"\c[' ~ $l.map(*.uniname).join(', ') ~ ']"'), $l.chrs) };
law 'names and numbers mix in one \c[]',       pairs-of(@named, @cps, :n(100)), -> $a, $b { same-str(EVAL('"\c[' ~ $a.uniname ~ ', ' ~ $b ~ ']"'), chr($a) ~ chr($b)) };

# Not escapes.
law '\x and friends are not escapes in single quotes', @cps, -> $c { same-str(EVAL("'\\x[" ~ $c.base(16) ~ "]'"), '\x[' ~ $c.base(16) ~ ']') };
law 'an unclosed bracket is an error',          @cps, -> $c {
    ('x' => !(try EVAL('"\x[' ~ $c.base(16) ~ '"')).defined, 'o' => !(try EVAL('"\o[' ~ $c.base(8) ~ '"')).defined, 'c' => !(try EVAL('"\c[' ~ $c ~ '"')).defined) };
law '"\123" (a bare octal) is an error, "\0" is NUL', (1 .. 99).list, -> $n {
    ('bare' => !(try EVAL('"\\' ~ $n ~ '"')).defined, 'nul' => same-str(EVAL('"\0' ~ $n ~ '"'), chr(0) ~ $n)) };

table 'char-escapes', ('"\x41"', '"\x[41,42]"', '"\x 41"', '"\x[]"', '"\x[110000]"', '"\c[BELL]"', '"\c[LF]"', '"\c[LINE FEED]"', '"\c[NULL]"',
    '"\c[latin small letter a]"', '"\c[NO SUCH NAME]"', '"\c@"', '"\cA"', '"\c[65,COMBINING GRAVE ACCENT]".ords', '"\x[0041,0300]".chars', '"\c[woman gesturing OK]".ords',
    '"\e".ord', '"\a".ord', '"\b".ord', '"\f".ord', '"\r".ord', '"\t".ord', '"\n".ords', '"\0".ord', ｢"\q"｣, '"\1"', '"\x[41 ,42]"', '"\o[101, 102]"', '"\X41"'),
    -> $s { EVAL $s };

done-laws;
