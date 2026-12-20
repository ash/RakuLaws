# Laws behind roast/S17-procasync/basic.t, print.t, encoding.t and stress.t
# Not covered: windows-arg-quoting.t, which is for Windows; no-runaway-file-limit.t and many-processes-no-close-stdin.t, which start a thousand processes each.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

# The children are this same Raku. Each value of these domains is a process, so the domains are small.
sub child(Str $code, *@args, *%how) { Proc::Async.new($*EXECUTABLE, '-e', $code, |@args, |%how) }

# Runs a child to its end, with &talk to it once it has started: its output, its errors, and its Proc.
sub ran($proc, &talk = -> $ { ; }, *%start) {
    my ($out, $err) = '', '';
    $proc.stdout.tap: { $out ~= $_ };
    $proc.stderr.tap: { $err ~= $_ };
    my $end = $proc.start(|%start);
    my $result = in-time { talk($proc); await $end };
    %( :$out, :$err, :$result )
}

my @texts = 'Hello World', "two\nlines\n", 'Привет, 日本語 𝄞', '';

law 'a child gets its arguments unharmed',     (('one', 'two three'), ('', ' ', 'a"b', "c'd"), ('$HOME', '*', '\\', '`ls`', ';'), ('日本', "new\nline", '--x=1')), -> @args {
    my $got = ran(child('print @*ARGS.map({ .chars ~ ":" ~ $_ }).join("|")', |@args))<out>;
    same-str $got, @args.map({ .chars ~ ':' ~ $_ }).join('|') };
law 'stdout and stderr get what the child printed on each', (0, 1, 40), -> $n {
    my %got = ran child('for ^@*ARGS[0] { say "out $_"; note "err $_" }', ~$n);
    ('out' => same-str(%got<out>, (^$n).map({ "out $_\n" }).join), 'err' => same-str(%got<err>, (^$n).map({ "err $_\n" }).join)) };
law 'a long output comes whole and in order',  (1000, 20000), -> $n {
    my %got = ran child('say (^@*ARGS[0]).join("\n")', ~$n);
    %got<out> eq (^$n).join("\n") ~ "\n" };
law 'the Proc has the exit code',              (0, 1, 7, 255), -> $code {
    my $proc = ran(child('exit +@*ARGS[0]', ~$code))<result>;
    ('a Proc' => $proc ~~ Proc, 'exitcode' => equal($proc.exitcode, $code), 'Bool' => same(?$proc, $code == 0), 'signal' => equal($proc.signal, 0)) };
law 'Supply has both outputs together',        (1, 20), -> $n {
    my $proc = child('for ^@*ARGS[0] { say "out $_"; note "err $_" }', ~$n);
    my $got = '';
    $proc.Supply.tap: { $got ~= $_ };
    my $end = $proc.start;
    in-time { await $end };
    alike $got.lines.Bag, (^$n).map({ |("out $_", "err $_") }).Bag };
law 'stdout.lines are the lines',              (1, 500), -> $n {
    my $proc = child('.say for ^@*ARGS[0]', ~$n);
    my @lines;
    in-time { react { whenever $proc.stdout.lines { @lines.push: $_ }; whenever $proc.start { ; } } };
    alike @lines, [(^$n).map(*.Str)] };
law 'a tap made after the start loses nothing', @texts.head(2), -> $text {
    my $proc = child('print @*ARGS[0]', $text);
    my $out = $proc.stdout;
    my $end = $proc.start;
    in-time { await $proc.ready };
    my $got = '';
    $out.tap: { $got ~= $_ };
    in-time { await $end };
    same-str $got, $text };

# A child that gives back what it is told.
law 'what is printed, said, put and written arrives in order', (('a', 'b', 'c'), ('Привет', '', ' 日本', "\n"), ()), -> @parts {
    my %got = ran child('print $*IN.slurp', :w), -> $proc {
        for @parts { await $proc.print($_); await $proc.say($_); await $proc.put($_); await $proc.write($_.encode) }
        $proc.close-stdin;
    };
    same-str %got<out>, @parts.map({ "$_$_\n$_\n$_" }).join };
law 'the child runs until its stdin is closed', [1], -> $ {
    my $before;
    my %got = ran child('say $*IN.lines.elems', :w), -> $proc { await $proc.say("x\ny"); $before = $proc.started; $proc.close-stdin };
    ('started' => $before, 'lines' => same-str(%got<out>, "2\n")) };
law ':bin gives the bytes',                    ((0, 255, 10, 13, 128), (0xC3, 0xA9), ()), -> @bytes {
    my $proc = child('$*OUT.write(Blob.new(@*ARGS.map(*.Int)))', |@bytes.map(*.Str));
    my @got;
    $proc.stdout(:bin).tap: { @got.append: .list };
    my $end = $proc.start;
    in-time { await $end };
    alike @got, [|@bytes] };
law 'the encoding is that of the constructor or of the stream', (True, False), -> $on-stream {
    my $proc = $on-stream ?? child('$*OUT.write(Blob.new(214, 108))') !! child('$*OUT.write(Blob.new(214, 108))', :enc<latin-1>);
    my $got = '';
    ($on-stream ?? $proc.stdout(:enc<latin-1>) !! $proc.stdout).tap: { $got ~= $_ };
    my $end = $proc.start;
    in-time { await $end };
    same-str $got, 'Öl' };
law 'print encodes as the constructor says',   (('utf-8', 3, 'print $*IN.slurp(:bin).bytes'), ('latin-1', 2, 'print $*IN.slurp(:bin).bytes'), ('latin-1', 2, '$*IN.encoding: "bin"; print $*IN.slurp.bytes')), -> $enc, $bytes, $code {
    same-str ran(child($code, :w, :$enc), -> $p { await $p.print('Öl'); $p.close-stdin })<out>, ~$bytes };
law 'bytes that are not in the encoding make the stream quit', <OUT ERR>, -> $which {
    my $proc = child("\$*{$which}.write(Blob.new(0x65, 0xD6, 0xFF))");
    my %quit = OUT => 0, ERR => 0;
    $proc.stdout.tap: quit => { %quit<OUT>++ };
    $proc.stderr.tap: quit => { %quit<ERR>++ };
    my $end = $proc.start;
    in-time { await $end };
    alike %quit, { OUT => +($which eq 'OUT'), ERR => +($which eq 'ERR') } };
law 'a line end of two characters becomes one', (((65, 13, 10, 66, 10), "A\nB\n"), ((65, 66, 67, 13, 10), "ABC\n")), -> $bytes, $want {
    same-str ran(child('$*OUT.write(Blob.new(@*ARGS.map(*.Int)))', |$bytes.map(*.Str)))<out>, $want };

law 'processes that run together keep their outputs apart', (1, 6), -> $n {
    my @got = in-time { await (^$n).map(-> $i { start { ran(child('say @*ARGS[0] xx 3', "child $i"))<out> } }) };
    alike [|@got], [(^$n).map({ ("child $_" xx 3).gist ~ "\n" })] };
law 'a child gets the environment and directory it is given', [1], -> $ {
    my $dir = $*TMPDIR.add("laws-procasync-$*PID");
    $dir.mkdir;
    LEAVE $dir.rmdir;
    my %env = |%*ENV, LAWS_WORD => 'given';
    my %got = ran child('print %*ENV<LAWS_WORD>, " ", $*CWD.basename'), :ENV(%env), :cwd($dir.Str);
    same-str %got<out>, "given laws-procasync-$*PID" };

done-laws;
