# Laws behind roast/S06-operator-overloading/sub.t: its new prefixes
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @prefixes = ('X', 'ROUGHLY'), ('±', 'AROUND'), ('(+-)', 'ABOUT'), ('∔', 'DOT'), ('Z', 'Z'), ('∓', 'MINUS');
law 'a new prefix, also one that is the name of a metaoperator or a set operator', @prefixes, -> $symbol, $word { same-str((try EVAL "sub prefix:['$symbol'](\$thing) \{ \"$word\$thing\" \}; $symbol \"fish\"") // $!.^name, $word ~ 'fish') };

done-laws;
