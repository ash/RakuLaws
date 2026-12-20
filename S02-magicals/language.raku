# Laws behind roast/S02-magicals/PERL.t and RAKU.t: $?RAKU and $?PERL, the language that the program is compiled
# with, and what $*RAKU and its compiler say of themselves.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub text($x) { $x ~~ Str:D && $x.trim.chars > 0 }
my @now     = '$?RAKU', '$?PERL';
my @tongues = |@now, '$*RAKU';

# Written as text: an implementation that has not one of the variables shall still run the rest.
law '$?RAKU and $?PERL are the language of $*RAKU: the same name, auth and version', (@now X <name auth version>).map(*.List).List, -> $var, $of { my $v = EVAL $var; $v."$of"() eqv $*RAKU."$of"() && $v.defined && $v."$of"().Str.chars > 0 };
law 'the language has a name, an auth and a description, and a version that is a Version', @tongues, -> $var { my $o = EVAL $var;
    ('name' => text($o.name), 'auth' => text($o.auth), 'desc' => text($o.desc), 'version' => $o.version ~~ Version:D) };
law 'its compiler has them as well, with a release and a code name', @tongues.map(* ~ '.compiler').List, -> $var { my $o = EVAL $var;
    ('name' => text($o.name), 'auth' => text($o.auth), 'desc' => text($o.desc), 'version' => $o.version ~~ Version:D, 'release' => text($o.release), 'codename' => text($o.codename)) };
law 'the compiler is a Compiler, and the one that $*RAKU names', @now, -> $var { my $c = (EVAL $var).compiler; $c ~~ Compiler:D && same-str($c.name, $*RAKU.compiler.name) && $c.version eqv $*RAKU.compiler.version };
law 'the signatures are Blobs, if only the type', @now.map({ |($_, "$_.compiler") }).List, -> $src { (EVAL $src).signature ~~ Blob };
law '.raku, .gist and .Str of language and compiler are words, with the name in the first two', @now.map({ |($_, "$_.compiler") }).List, -> $src { my $o = EVAL $src;
    ('raku' => $o.raku.contains($o.name), 'gist' => $o.gist.contains($o.name), 'Str' => so $o.Str ~~ /\w/) };

done-laws;
