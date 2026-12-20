# Laws behind roast/S15-literals/identifiers.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Letters that start a name, of several scripts and of every letter category.
my @letters = (flat 'a' .. 'z', 'A' .. 'Z', (0xE0 .. 0xF6, 0x100 .. 0x17E, 0x3B1 .. 0x3C9, 0x410 .. 0x44F, 0x5D0 .. 0x5EA, 0x621 .. 0x63A, 0x915 .. 0x939, 0x4E00 .. 0x4E20,
    0xAC00 .. 0xAC20, 0x1E00 .. 0x1E9B, 0x3041 .. 0x3096, 0xFF41 .. 0xFF5A, 0x1D400 .. 0x1D419).map({ |$_ }).map(*.chr)).list;
my @digits = (0x30 .. 0x39, 0x660 .. 0x669, 0x966 .. 0x96F, 0xFF10 .. 0xFF19).map({ |$_ }).map(*.chr).list;
my @marks = flat 0x300 .. 0x304, 0x307, 0x308, 0x30A .. 0x30C, 0x323 .. 0x328;
sub name { one-of(@letters) ~ (^(1 + rnd(5))).map({ rnd(4) ?? one-of(@letters) !! one-of(@digits) }).join ~ 'q' }
my @names = ('foo', 'ｆｏｏ', |(^40).map({ name })).list;

law 'letters of any script, and digits after them, make a name', @names, -> $n {
    equal(EVAL("my \$$n = 42; \$$n + 1"), 43) };
law 'they make the name of a sub, a constant, a key and a parameter', @names.head(16), -> $n {
    alike(EVAL("sub {$n}s(:\$$n) \{ \$$n \}; my constant {$n}c = 5; ({$n}s(:$n\(7)), {$n}c, ($n => 1).key)").List, (7, 5, $n)) };

# Names are compared as strings are: canonical equivalents are one name
law 'two spellings of a name that are canonically equivalent are the same name', (^30).map({ my $u = Uni.new(one-of(('a' .. 'z').list).ord, |(^(1 + rnd(3))).map({ one-of(@marks) }));
        ($u.NFC.list.List, $u.NFD.list.List) }).list, -> $c, $d {
    # Given as UTF-8 bytes, so that the source itself holds the two spellings.
    my sub bytes(@l) { @l.map({ |chr($_).encode.list }).List }
    my $src = buf8.new(|'my $'.encode, |bytes($c), |' = 42; $'.encode, |bytes($d)).decode('utf-8');
    equal(EVAL($src), 42) };
law 'compatibility equivalents are different names', (|(0xFB00 .. 0xFB06), |(0xFF41 .. 0xFF46), 0x1D41A, 0x17F, 0x2B0, 0x1C6).map(*.chr).list, -> $c { my $plain = $c.NFKC.Str;
    alike(EVAL("my \$x$c = 1; my \$x$plain = 2; (\$x$c, \$x$plain)").List, (1, 2)) };
law 'case tells names apart',                ('a', 'é', 'ж', 'λ', 'ａ', 'ḋ').list, -> $c {
    alike(EVAL("my \$x$c = 1; my \$x{$c.uc} = 2; (\$x$c, \$x{$c.uc})").List, (1, 2)) };

# What cannot start a name
law 'a decimal digit of any script cannot start a name', (@digits.grep({ $_ ne any('0' .. '9') })[0, 1, 5, 9, 10, 15, 20, 29]).list, -> $d {
    throws-a({ EVAL "my \$$d" ~ 'kinds' }, X::Syntax::Variable::Numeric) };
law 'a combining mark cannot start a name',  @marks.head(8), -> $m { throws-a({ EVAL 'my $' ~ $m.chr ~ 'a;' }, X::Comp) };

done-laws;
