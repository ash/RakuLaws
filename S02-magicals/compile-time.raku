# Laws behind roast/S02-magicals/{DISTRO,KERNEL,VM,PERL,RAKU}.t: $?DISTRO, $?KERNEL and $?VM, the machine that a
# program was compiled on, and the signatures and descriptions of these objects.
# A text given to EVAL is compiled and run on one machine, so $?X and $*X have to agree there.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my %asks = DISTRO => <name auth version desc release path-sep raku gist Str>, KERNEL => <name auth version desc release hardware arch bits raku gist Str>,
    VM => <name auth version desc precomp-ext precomp-target prefix raku gist Str>;
my @asks = %asks.keys.sort.map(-> $v { |%asks{$v}.map({ ($v, $_) }) }).List;
law '$?DISTRO, $?KERNEL and $?VM answer as $*DISTRO, $*KERNEL and $*VM do, with a text', @asks, -> $v, $q { my $c = EVAL "\$?$v.$q\()"; ('text' => $c.defined && ?($c.Str ~~ /\w/ || $q eq 'path-sep' && $c.chars), 'same' => $c.Str eq ::("\$*$v")."$q"().Str) };
law 'the version of each is a Version, the signature a Blob, is-win a Bool and bits an Int', (|(<DISTRO KERNEL VM> X (('version', Version), ('signature', Blob))).map({ (.[0], |.[1]) }), ('DISTRO', 'is-win', Bool), ('KERNEL', 'bits', Int)), -> $v, $q, $type { (EVAL "\$?$v.$q\()") ~~ $type };
law 'its name is one of those that the language knows', <DISTRO KERNEL VM>, -> $v { my $name = EVAL "\$?$v.name"; ?($name eq ::('$*RAKU')."{$v}names"().any && $name eq (EVAL "\$?PERL.{$v}names").any) };
law '$?VM.config is the configuration that $*VM has', [1], -> $ { my $c = EVAL '$?VM.config'; ('some' => $c.elems > 0, 'same' => $c.elems == $*VM.config.elems) };
law 'a virtual machine has properties', <* ?>, -> $t { ?EVAL "\${$t}VM.properties" };
law 'whatever names the parts of a running program is signed: its signature is a Blob with bytes in it', <$*DISTRO $*KERNEL $*VM $*RAKU $*RAKU.compiler $?DISTRO $?KERNEL $?VM $?RAKU $?RAKU.compiler>, -> $v { my $s = EVAL "$v.signature"; $s.defined && $s ~~ Blob && $s.elems > 0 };
law 'and described in words', <$*DISTRO $*KERNEL $*VM>, -> $v { my $d = EVAL "$v.desc"; $d.defined && ?($d ~~ /\w/) };

done-laws;
