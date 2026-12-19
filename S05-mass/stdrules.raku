# Laws behind roast/S05-mass/stdrules.t and charsets.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @chars = flat (0 .. 383).map(*.chr), <λ Ж ж 日 ٣ ५ ½ € „ “ … ǅ ᴬ ʰ _>, "\x[2003]", "\x[2028]", "\x[FEFF]", "\x[1F600]", "\x[1D11E]";
my @ascii = (0 .. 127).map(*.chr).eager;

# Each standard class three ways: as a subrule, in a class, and as the Unicode property behind it.
my %rule = alpha => rx/ ^ <.alpha> $ /, digit => rx/ ^ <.digit> $ /, alnum => rx/ ^ <.alnum> $ /, upper => rx/ ^ <.upper> $ /, lower => rx/ ^ <.lower> $ /,
    punct => rx/ ^ <.punct> $ /, space => rx/ ^ <.space> $ /, blank => rx/ ^ <.blank> $ /, cntrl => rx/ ^ <.cntrl> $ /, xdigit => rx/ ^ <.xdigit> $ /,
    graph => rx/ ^ <.graph> $ /, print => rx/ ^ <.print> $ /;
my %class = alpha => rx/ ^ <+alpha> $ /, digit => rx/ ^ <+digit> $ /, alnum => rx/ ^ <+alnum> $ /, upper => rx/ ^ <+upper> $ /, lower => rx/ ^ <+lower> $ /,
    punct => rx/ ^ <+punct> $ /, space => rx/ ^ <+space> $ /, blank => rx/ ^ <+blank> $ /, cntrl => rx/ ^ <+cntrl> $ /, xdigit => rx/ ^ <+xdigit> $ /,
    graph => rx/ ^ <+graph> $ /, print => rx/ ^ <+print> $ /;
my %not = alpha => rx/ ^ <-alpha> $ /, digit => rx/ ^ <-digit> $ /, alnum => rx/ ^ <-alnum> $ /, upper => rx/ ^ <-upper> $ /, lower => rx/ ^ <-lower> $ /,
    punct => rx/ ^ <-punct> $ /, space => rx/ ^ <-space> $ /, blank => rx/ ^ <-blank> $ /, cntrl => rx/ ^ <-cntrl> $ /, xdigit => rx/ ^ <-xdigit> $ /,
    graph => rx/ ^ <-graph> $ /, print => rx/ ^ <-print> $ /;
my %ahead = alpha => rx/ ^ <!alpha> . $ /, digit => rx/ ^ <!digit> . $ /, alnum => rx/ ^ <!alnum> . $ /, upper => rx/ ^ <!upper> . $ /, lower => rx/ ^ <!lower> . $ /,
    punct => rx/ ^ <!punct> . $ /, space => rx/ ^ <!space> . $ /, blank => rx/ ^ <!blank> . $ /, cntrl => rx/ ^ <!cntrl> . $ /, xdigit => rx/ ^ <!xdigit> . $ /,
    graph => rx/ ^ <!graph> . $ /, print => rx/ ^ <!print> . $ /;
my @names = %rule.keys.sort;
sub is-in($name, $c) { so $c ~~ %rule{$name} }

law '<.name>, <+name>, <-name> and <!name> agree', @names, -> $name {
    my sub differ(&p) { @chars.grep(&p).map(*.ord).head(5).List }
    ('<+name>' => alike(differ({ is-in($name, $_) != so $_ ~~ %class{$name} }), ()), '<-name>' => alike(differ({ is-in($name, $_) == so $_ ~~ %not{$name} }), ()),
     '<!name>' => alike(differ({ is-in($name, $_) == so $_ ~~ %ahead{$name} }), ())) };

# What the classes hold among the ASCII characters, by code.
my %ascii = alpha => { $_ ~~ 65 .. 90 || $_ ~~ 97 .. 122 || $_ == 95 }, digit => { $_ ~~ 48 .. 57 }, upper => { $_ ~~ 65 .. 90 }, lower => { $_ ~~ 97 .. 122 },
    space => { $_ ~~ 9 .. 13 || $_ == 32 }, blank => { $_ == 9 || $_ == 32 }, cntrl => { $_ < 32 || $_ == 127 },
    xdigit => { $_ ~~ 48 .. 57 || $_ ~~ 65 .. 70 || $_ ~~ 97 .. 102 };
law 'the ASCII members of a class are those of POSIX, and _ is an alpha', %ascii.keys.sort.eager, -> $name {
    alike(@ascii.grep({ is-in($name, $_) }).map(*.ord).List, (0 .. 127).grep(%ascii{$name}).List) };

# How the classes are made of each other.
law 'alnum is alpha or digit, and \w',     @chars, -> $c {
    ('alnum' => alike(is-in('alnum', $c), is-in('alpha', $c) || is-in('digit', $c)), '\w' => alike(so($c ~~ / \w /), is-in('alnum', $c)),
     '\d' => alike(so($c ~~ / \d /), is-in('digit', $c)), '\s' => alike(so($c ~~ / \s /), is-in('space', $c)), '\h' => alike(so($c ~~ / \h /), is-in('blank', $c))) };
law 'a space is horizontal or vertical',   @chars, -> $c { alike(is-in('space', $c), so($c ~~ / \h /) || so($c ~~ / \v /)) };
law 'upper and lower have nothing in common, and are letters', @chars, -> $c {
    !(is-in('upper', $c) && is-in('lower', $c)) && (!(is-in('upper', $c) || is-in('lower', $c)) || is-in('alpha', $c)) };
law 'graph is alnum or punct among ASCII', @ascii, -> $c {
    alike(is-in('graph', $c), is-in('alnum', $c) || is-in('punct', $c)) };
law 'nothing is punct and alnum at once but _', @chars, -> $c { $c eq '_' || !(is-in('punct', $c) && is-in('alnum', $c)) };

# Longer ones.
my @mixed = (^150).map({ (^rnd(10)).map({ ('a', 'é', '_', '7', ' ', '-', "'", "\n")[rnd(8)] }).join }).eager;
sub span($m) { $m ?? ($m.from, $m.to) !! () }
law '<ident> is <alpha> \w*',              @mixed, -> $s { alike(span($s ~~ / <ident> /), span($s ~~ / <alpha> \w* /)) };
law '<ws> matches all the white space there is, or the edge of a word', @mixed, -> $s {
    my $m = $s ~~ / ^ <ws> /;
    $m && same-str(~$m<ws>, ~($s ~~ / ^ \s* /)) };
law '<.name> leaves nothing behind, <name> a capture', @mixed, -> $s {
    my $a = $s ~~ / <.ident> /; my $b = $s ~~ / <ident> /;
    !$a || ('no capture' => equal($a.hash.elems, 0), 'capture' => same-str(~$b<ident>, ~$a)) };

done-laws;
