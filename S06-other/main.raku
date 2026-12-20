# Laws behind roast/S06-other/main.t, main-usage.t, main-semicolon.t and main-eval.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Each law runs a program for a few argument lists: every run is a process.
sub ran($code, @args) {
    my $p = run $*EXECUTABLE, '-e', $code, |@args, :out, :err;
    my $out = $p.out.slurp(:close);
    my $err = $p.err.slurp(:close);
    %( :$out, :$err, code => $p.exitcode )
}

# Argument lists of words, numbers and options, and what MAIN should get for them: options
# come first, -- ends them, --x is True, --/x False, --x=v the value; a name twice makes a list.
my @words = <a b 42 2.5 hello>;
my @argument-lists = (^10).map({
    my @o = (^rnd(4)).map({ one-of(('--x', '--/y', '--z=v1', '--n=7', '-k', '--w=', '--z=v2')) });
    [|@o, |(rnd(4) ?? Empty !! '--'), |(^rnd(4)).map({ one-of(@words) }).eager].item }).eager.List;
sub model(@args) {
    my (@pos, %named);
    my $ended = False;
    for @args {
        if !$ended && $_ eq '--' { $ended = True; next }
        if !$ended && .starts-with('-') {
            my ($name, $value) = .contains('=') ?? .split('=', 2) !! ($_, !.contains('/'));
            $name .= subst(/^ '-'+ '/'?/, '');
            %named{$name} = %named{$name}:exists ?? [|%named{$name}, $value] !! $value;
        }
        else { $ended = True; @pos.push($_) }
    }
    (|@pos, |%named.keys.sort.map({ "$_=" ~ %named{$_}.map(~*).join('+') })).join(' ')
}
law 'MAIN gets the positionals and the options of the command line', @argument-lists, -> @args {
    my %r = ran('sub MAIN(*@p, *%n) { print (|@p, |%n.keys.sort.map({ "$_=" ~ %n{$_}.map(~*).join("+") })).join(" ") }', @args);
    ('out' => same-str(%r<out>, model(@args)), 'code' => equal(%r<code>, 0)) };
law 'a number on the command line is a string and a number', ('42', '2.5', '1e3', 'abc', '2+1i'), -> $arg {
    same-str(ran('sub MAIN($x) { print $x.^name, " ", $x ~~ Str }', [$arg])<out>, %( '42' => 'IntStr', '2.5' => 'RatStr', '1e3' => 'NumStr', 'abc' => 'Str', '2+1i' => 'ComplexStr' ){$arg} ~ ' True') };
law 'arguments that fit no MAIN give the usage on STDERR and exit code 2; --help on STDOUT and 0', (['a'], ['1', '2'], ['--no-such=1', '5'], ['--help']), -> @args {
    my %r = ran('sub MAIN(Int $wanted, :$option) { print "ran" }', @args);
    my $help = @args[0] eq '--help';
    my ($usage, $other) = $help ?? (%r<out>, %r<err>) !! (%r<err>, %r<out>);
    ('usage' => $usage.contains('Usage') && $usage.contains('wanted') && $usage.contains('--option'), 'nothing on the other' => same-str($other, ''), 'code' => equal(%r<code>, $help ?? 0 !! 2)) };
law 'GENERATE-USAGE writes the usage only when MAIN does not fit', ([], ['x']), -> @args {
    my %r = ran('sub MAIN() { print "ran" }; sub GENERATE-USAGE(|) { "my usage" }', @args);
    @args ?? same-str(%r<out> ~ %r<err>, "my usage\n") && equal(%r<code>, 2) !! same-str(%r<out>, 'ran') && equal(%r<code>, 0) };
law 'a multi MAIN dispatches as any multi', (['run'], ['5'], ['other'], []), -> @args {
    same-str(ran('multi MAIN("run") { print "run" }; multi MAIN(Int $n) { print "Int" }; multi MAIN($s) { print "any" }; multi MAIN() { print "none" }', @args)<out>,
        @args ?? (%( run => 'run', '5' => 'Int' ){@args[0]} // 'any') !! 'none') };
law 'a name of an enum or of True and False is that value', (['Rock'], ['Paper'], ['True']), -> @args {
    same-str(ran('enum Hand <Rock Paper>; sub MAIN($x) { print $x.^name }', @args)<out>, @args[0] eq 'True' ?? 'Bool' !! 'Hand') };
law 'options anywhere only when asked for', (True, False), -> $anywhere {
    my %r = ran('my %*SUB-MAIN-OPTS = :named-anywhere(' ~ $anywhere ~ '); sub MAIN($a, $b, :$c) { print "$a $b $c" }; sub GENERATE-USAGE(|) { "usage" }', ['1', '--c=2', '3']);
    $anywhere ?? same-str(%r<out>, '1 3 2') !! same-str(%r<err>, "usage\n") };
law 'sub MAIN with a semicolon takes the rest of the file as its body', (1, 3), -> $n {
    same-str(ran('unit sub MAIN($a, *@r); print "$a {+@r} {&?ROUTINE.name}"', ['x', |('y' xx $n)])<out>, "x $n MAIN") };

# In this process.
law 'a MAIN compiled by EVAL is not run', [1], -> $ {
    my $ran = 0;
    my $after = EVAL 'my @*ARGS = <a b>; sub MAIN($a, $b) { $ran++ }; 5';
    equal($after, 5) && equal($ran, 0) };
law 'sub MAIN; must come first and be an only sub', (('module Before { }' ~ "\n" ~ 'sub MAIN;', 'X::UnitScope::TooLate'), ('{ sub MAIN; }', 'X::UnitScope::Invalid'), ('multi sub MAIN;', 'X::UnitScope::Invalid')), -> $code, $error {
    throws-a({ EVAL $code }, ::($error)) };

done-laws;
