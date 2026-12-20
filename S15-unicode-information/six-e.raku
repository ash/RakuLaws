# Laws behind the last two tests of roast/S15-unicode-information/uniname.t for code points beyond Unicode: from language version 6.e on they throw
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The first code point that is none, Roast's 0x110000 and 0x210000, powers of two and random ones above.
my @beyond = |(0x110000, 0x110001, 0x210000, 0x1FFFFF, 0x7FFFFFFF), |(21 .. 30).map(2 ** *), |(^150).map({ 0x110000 + rnd(0x7000_0000) });
law 'uniname of a number beyond the last code point throws and names it', @beyond, -> $n {
    my $sub = exception-of({ uniname($n) }); my $method = exception-of({ $n.uniname });
    ('sub' => $sub ~~ X::AdHoc, 'says' => same-str($sub.message, 'Unassigned codepoint: 0x' ~ $n.base(16)),
     'method' => $method ~~ X::AdHoc && same-str($method.message, $sub.message)) };
law 'within Unicode it gives a name, and below it <illegal>', [|(0, 0x41, 0x10FFFF, 0xE000), |(^100).map({ rnd(0x110000) })], -> $n {
    ('within' => uniname($n) ~~ Str && uniname($n).chars > 0, 'below' => same-str(uniname(-1 - $n), '<illegal>')) };

done-laws;
