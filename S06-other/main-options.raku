# Laws behind roast/S06-other/main-usage.t and main.t: how options are read. Every case is a process.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub ran($code, *@args) { my $p = run $*EXECUTABLE, '-e', $code, |@args, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); %( :$out, :$err, code => $p.exitcode ) }
sub refused(%r) { %r<out> eq '' && %r<err>.contains('Usage') && %r<code> == 2 or Mismatch.new(got => %r.raku, want => 'the usage on STDERR, exit code 2') }

# An option of the type Any may stand alone, so a word after it is an argument; one of the type Str takes the next word.
my @spaced = ('Any :$x', '--x'), ('Any :xen(:$x)', '--xen'), ('Any :xen(:$x)', '-x'), ('Any :xen(:$xin)', '--xin'), ('Str :$x', '--x'), ('Str :xen(:$x)', '--xen'), ('Str :xen(:$x)', '-x'), ('Str :xen(:$xin)', '--xin');
law 'a word after an option is its value only when the option needs one', @spaced.map({ (|$_, 10 + rnd(90)).item }).List, -> $param, $option, $n { my $var = $param.contains('$xin') ?? '$xin' !! '$x'; my %r = ran("sub MAIN($param) \{ print $var \}", $option, $n); $param.starts-with('Str') ?? same-str(%r<out>, $n) && equal(%r<code>, 0) !! refused(%r) };
law 'an option may be given by any of its names', <--xin --xen>.map({ ($_, 10 + rnd(90)).item }).List, -> $option, $n { my %r = ran('sub MAIN(:xen(:$xin)) { print $xin }', "$option=$n"); same-str(%r<out>, $n) && same-str(%r<err>, '') };
law 'an option that is no Bool needs a value: alone at the end it gives the usage', ('Str', 'Int'), -> $type { my %r = ran("sub MAIN(\$a, $type :\$var) \{ print 'ran' \}", 'param', '--var'); refused(%r) && %r<err>.contains('--var') };
law 'an option without a type and without a value, after an argument, gives the usage', [1], -> $ { refused(ran('sub MAIN($a, :$var) { print "ran" }', 'param', '--var')) };
my @blank = '', ' ', '  ', "\n", "\t", "\t ", 'a b', ' a';
law 'the value of an option is kept to the last space', [1], -> $ { my %r = ran('sub MAIN(*%o) { print (^8).map({ %o{<a b c d e f g h>[$_]}.ords.join(" ") }).join("|") }', |@blank.kv.map(-> $i, $v { "-{<a b c d e f g h>[$i]}=$v" })); same-str(%r<out>, @blank.map(*.ords.join(' ')).join('|')) && same-str(%r<err>, '') };
law 'an option nobody asked for gives the usage, whatever its value', @blank.head(6).List, -> $v { my %r = ran('sub MAIN() { print "ran" }; sub GENERATE-USAGE(|) { "USG" }', "-y=$v"); same-str(%r<out>, '') && same-str(%r<err>, "USG\n") && equal(%r<code>, 2) };
law 'a multi MAIN: an option given once goes to the scalar, given twice to the array', (1, 2, 3), -> $n { same-str(ran('multi MAIN(:$foo) { print "Scalar" }; multi MAIN(:@foo) { print "Array" }', |(1 .. $n).map({ "--foo=b$_" }))<out>, $n == 1 ?? 'Scalar' !! 'Array') };
my @settings = (':bundling', '-ab', 'a=True b=True'), (':coerce-allomorphs-to(Str)', '42', 'Str 42'), (':coerce-allomorphs-to(Int)', '42', 'Int 42'), (':allow-no', '--no-foo', 'foo=False'), (':numeric-suffix-as-value', '-j2', 'j=2');
law 'every key of %*SUB-MAIN-OPTS changes how the command line is read', @settings, -> $setting, $arg, $want { same-str(ran('my %*SUB-MAIN-OPTS = ' ~ $setting ~ '; sub MAIN(*@p, *%n) { print (|@p.map({ .^name ~ " $_" }), |%n.keys.sort.map({ "$_=%n{$_}" })).join(" ") }', $arg)<out>, $want) };

done-laws;
