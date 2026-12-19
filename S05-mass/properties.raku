# Laws behind roast/S05-mass/properties-general.t, properties-derived.t, properties-script.t, properties-block.t,
# properties-contributory.t, and S05-metasyntax/unicode-property-pair.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Characters from all over, every one assigned: some from each of the ranges Roast looks at.
my @codes = flat (0 .. 255), (^500).map({
    my ($first, $many) = one-of(((0x0370, 0x90), (0x0400, 0x100), (0x05D0, 27), (0x0E01, 58), (0x2010, 0x40), (0x2190, 0x270), (0x3041, 86), (0x4E00, 5000), (0xAC00, 11172), (0x0100, 0x150))).list;
    $first + rnd($many) });
my @chars = @codes.map(*.chr).grep(*.uniprop ne 'Cn').eager;

my @general = <Lu Ll Lt Lm Lo Mn Mc Me Nd Nl No Pc Pd Ps Pe Pi Pf Po Sm Sc Sk So Zs Zl Zp Cc Cf Cs Co Cn>;
my %general = @general.map(-> $g { $g => do { use MONKEY-SEE-NO-EVAL; EVAL "rx/ <:$g> /" } });
law 'a character has the general category its uniprop says, and no other', @chars, -> $c {
    alike(@general.grep(-> $g { $c ~~ %general{$g} }).List, ($c.uniprop,)) };

my %long = Lu => rx/ <:UppercaseLetter> /, Ll => rx/ <:LowercaseLetter> /, Lt => rx/ <:TitlecaseLetter> /, Lm => rx/ <:ModifierLetter> /, Lo => rx/ <:OtherLetter> /,
    Nd => rx/ <:DecimalNumber> /, Nl => rx/ <:LetterNumber> /, No => rx/ <:OtherNumber> /, Pd => rx/ <:DashPunctuation> /, Ps => rx/ <:OpenPunctuation> /,
    Pe => rx/ <:ClosePunctuation> /, Po => rx/ <:OtherPunctuation> /, Sm => rx/ <:MathSymbol> /, Sc => rx/ <:CurrencySymbol> /, So => rx/ <:OtherSymbol> /,
    Zs => rx/ <:SpaceSeparator> /, Cc => rx/ <:Control> /, Cf => rx/ <:Format> /;
law 'the long name of a category means the short one', %long.keys.sort.eager, -> $g {
    alike(@chars.grep({ so($_ ~~ %long{$g}) != so($_ ~~ %general{$g}) }).map(*.uniname).unique.head(5).List, ()) };
law 'a one-letter category is all that begin with it', @chars, -> $c {
    my $g = $c.uniprop.substr(0, 1);
    ('L' => alike(so($c ~~ / <:L> /), $g eq 'L'), 'N' => alike(so($c ~~ / <:N> /), $g eq 'N'), 'P' => alike(so($c ~~ / <:P> /), $g eq 'P'),
     'S' => alike(so($c ~~ / <:S> /), $g eq 'S'), 'Z' => alike(so($c ~~ / <:Z> /), $g eq 'Z'), 'C' => alike(so($c ~~ / <:C> /), $g eq 'C'), 'M' => alike(so($c ~~ / <:M> /), $g eq 'M')) };
law 'and so is its long name',                         @chars, -> $c {
    ('Letter' => alike(so($c ~~ / <:Letter> /), so($c ~~ / <:L> /)), 'Number' => alike(so($c ~~ / <:Number> /), so($c ~~ / <:N> /)),
     'Punctuation' => alike(so($c ~~ / <:Punctuation> /), so($c ~~ / <:P> /)), 'Symbol' => alike(so($c ~~ / <:Symbol> /), so($c ~~ / <:S> /)),
     'Separator' => alike(so($c ~~ / <:Separator> /), so($c ~~ / <:Z> /)), 'Other' => alike(so($c ~~ / <:Other> /), so($c ~~ / <:C> /))) };
law '<:!X> and <-:X> are what <:X> is not',            @chars, -> $c {
    ('L' => alike(so($c ~~ / <:!L> /), !so($c ~~ / <:L> /)), '-L' => alike(so($c ~~ / <-:L> /), !so($c ~~ / <:L> /)),
     'Lu' => alike(so($c ~~ / <:!Lu> /), !so($c ~~ / <:Lu> /)), 'Greek' => alike(so($c ~~ / <:!Greek> /), !so($c ~~ / <:Greek> /)),
     'Alphabetic' => alike(so($c ~~ / <:!Alphabetic> /), !so($c ~~ / <:Alphabetic> /))) };
law 'properties are added and taken away in a class',  @chars, -> $c {
    ('L+N' => alike(so($c ~~ / <:L + :N> /), so($c ~~ / <:L> /) || so($c ~~ / <:N> /)), 'L-Lu' => alike(so($c ~~ / <:L - :Lu> /), so($c ~~ / <:L> /) && !so($c ~~ / <:Lu> /)),
     'L-[a..m]' => alike(so($c ~~ / <:L - [a..m]> /), so($c ~~ / <:L> /) && !('a'.ord <= $c.ord <= 'm'.ord))) };

law 'a code that is not assigned is Cn, and Cn is one of C', (0x378, 0x379, 0x38B, 0x38D, 0x530, 0x1FF0, 0x2FE0, 0xE0080), -> $code {
    my $c = $code.chr;
    ('Cn' => so($c ~~ / <:Cn> /), 'C' => so($c ~~ / <:C> /), 'no letter' => !($c ~~ / <:L> /)) };

# Derived properties, and scripts, as uniprop gives them.
law 'a property that is true or false is what .uniprop says', @chars, -> $c {
    ('Alphabetic' => alike(so($c ~~ / <:Alphabetic> /), ?$c.uniprop('Alphabetic')), 'Uppercase' => alike(so($c ~~ / <:Uppercase> /), ?$c.uniprop('Uppercase')),
     'Lowercase' => alike(so($c ~~ / <:Lowercase> /), ?$c.uniprop('Lowercase')), 'White_Space' => alike(so($c ~~ / <:White_Space> /), ?$c.uniprop('White_Space')),
     'Math' => alike(so($c ~~ / <:Math> /), ?$c.uniprop('Math')), 'Dash' => alike(so($c ~~ / <:Dash> /), ?$c.uniprop('Dash')),
     'ID_Start' => alike(so($c ~~ / <:ID_Start> /), ?$c.uniprop('ID_Start')), 'Ideographic' => alike(so($c ~~ / <:Ideographic> /), ?$c.uniprop('Ideographic')),
     'Hex_Digit' => alike(so($c ~~ / <:Hex_Digit> /), ?$c.uniprop('Hex_Digit'))) };
my %script = Latin => rx/ <:Latin> /, Greek => rx/ <:Greek> /, Cyrillic => rx/ <:Cyrillic> /, Hebrew => rx/ <:Hebrew> /, Thai => rx/ <:Thai> /,
    Hiragana => rx/ <:Hiragana> /, Han => rx/ <:Han> /, Hangul => rx/ <:Hangul> /;
law 'a script holds the characters whose Script it is', @chars, -> $c {
    alike(%script.keys.sort.grep(-> $k { $c ~~ %script{$k} }).List, %script.keys.sort.grep({ $_ eq $c.uniprop('Script') }).List) };
law '<:Script<X>> is <:X>',                             @chars, -> $c {
    ('Greek' => alike(so($c ~~ / <:Script<Greek>> /), so($c ~~ / <:Greek> /)), 'Cyrillic' => alike(so($c ~~ / <:Script<Cyrillic>> /), so($c ~~ / <:Cyrillic> /))) };
law 'a block holds the codes from its first to its last', @chars, -> $c {
    ('BasicLatin' => alike(so($c ~~ / <:InBasicLatin> /), $c.ord <= 0x7F), 'Cyrillic' => alike(so($c ~~ / <:InCyrillic> /), 0x400 <= $c.ord <= 0x4FF),
     'Hebrew' => alike(so($c ~~ / <:InHebrew> /), 0x590 <= $c.ord <= 0x5FF), 'Thai' => alike(so($c ~~ / <:InThai> /), 0xE00 <= $c.ord <= 0xE7F),
     'Arrows' => alike(so($c ~~ / <:InArrows> /), 0x2190 <= $c.ord <= 0x21FF), 'Hiragana' => alike(so($c ~~ / <:InHiragana> /), 0x3040 <= $c.ord <= 0x309F)) };

# A property with a value to match.
law '<:name(/x/)> looks into the name of the character', @chars.head(350), -> $c {
    alike(so($c ~~ / <:name(/ LETTER /)> /), $c.uniname.contains('LETTER')) };
law '<:NumericValue(range)> looks at its number',        (|('0' .. '9'), '¼', '½', '¾', '²', 'Ⅷ', '五', '٣'), -> $c {
    ('whole' => alike(so($c ~~ / <:NumericValue(1 .. 5)> /), 1 <= $c.unival <= 5), 'fraction' => alike(so($c ~~ / <:NumericValue(0 ^..^ 1)> /), 0 < $c.unival < 1)) };

done-laws;
