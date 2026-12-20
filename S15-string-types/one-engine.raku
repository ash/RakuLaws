# Laws behind roast/S15-string-types/{NF-types,NFK-types,Str}.t: the adverbs of a quote that choose a normalization form.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my %type = nfc => NFC, nfd => NFD, nfkc => NFKC, nfkd => NFKD;
my @texts = 'ẛ̣', 'ä', 'abc', 'Å', 'ﬁ', '한', "e\x[323]\x[301]";
law 'q:nfd"..." and its sisters give the text in that form, as .NFD does', (%type.keys.sort X @texts).map(*.List).List, -> $f, $s { my $r = EVAL "q:$f\"$s\""; ('type' => $r.WHAT === %type{$f}, 'codes' => alike($r.list.List, $s."{$f.uc}"().list.List)) };
law 'there .chars and .codes are the number of code points, and .comb gives them one by one', (%type.keys.sort X @texts).map(*.List).List, -> $f, $s { my $want = $s."{$f.uc}"().list.List; my $r = EVAL "q:$f\"$s\""; alike(($r.chars, $r.codes, $r.comb.map(*.ords).flat.List), ($want.elems, $want.elems, $want)) };
law 'q:nfg and qq:nfg give a Str, as a quote without the adverb does', (<q qq> X @texts).map(*.List).List, -> $q, $s { (EVAL "{$q}:nfg/$s/") eqv $s };

done-laws;
