# Laws behind roast/S02-literals/quoting.t, radix.t and allomorphic.t: what needs a second process - qx and its kin, the
# environment a program is given, and programs that must be refused as files of their own.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- qx ----
sub unix(Str $s) { $s.subst("\r\n", "\n", :g) }
%*ENV<LAWS_QX_VARIABLE> = 'foo';
my $hello = 'howdy'; my $world = 'world';
law 'qx, q:x, Qx and qqx give what the command prints', (
    ('q:x/echo hello/', "hello\n"), ('q:x/echo 一/', "一\n"), ('qq:x/echo hello $world/', "hello world\n"), ('q:x/echo hello; echo world/', "hello\nworld\n"), ('qq:x/echo $hello; echo world/', "howdy\nworld\n"), ('qx/echo world/', "world\n"), ('qqx/echo $world/', "world\n"),
    (｢Qx[echo '\\\\'] eq qx[echo '\\\\\\\\']｣, True), (｢qx/echo world/.trans('wd' => 'WD')｣, "WorlD\n"), (｢qx/env/.lines.grep(/^ LAWS_QX_VARIABLE '=' /).List｣, ('LAWS_QX_VARIABLE=foo',)), (｢my @l = qx/echo a; echo b/.lines; @l.elems｣, 2)).List, -> $src, $want {
    my $got = EVAL $src; alike($got ~~ Str ?? unix($got) !! $got, $want) };
law 'a command that does not exist gives an empty string and does not die, and what a command says on its standard error stays there', (1,), -> $ {
    my $p = run($*EXECUTABLE, '-e', 'my $a = qx/laws-no-such-command-at-all/; my $b = qx/echo 42 1>&2/; print "[", $a, $b, "] lives"', :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ('out' => same-str($out, '[] lives'), 'err' => $err.lines.grep('42').elems == 1, 'status' => $p.exitcode == 0) };

# ---- the environment ----
law 'a variable of the environment that looks like a number is an allomorph', (1,), -> $ { my %vars = LAWS_A => '42', LAWS_B => '0', LAWS_C => '1.5', LAWS_D => 'word', LAWS_E => '2e3';
    my $p = run($*EXECUTABLE, '-e', 'print %*ENV{"LAWS_$_"}.^name, " ", so(%*ENV{"LAWS_$_"}), ";" for <A B C D E>', :out, env => %(|%*ENV, |%vars)); same-str($p.out.slurp(:close), 'IntStr True;IntStr False;RatStr True;Str True;NumStr True;') };

# ---- bad digits in a file ----
law 'a digit the radix lacks: the file is refused, with a message about the base, and the compiler comes to an end', ('a11.111', '1a1.111', '11a.111', '111.a11', '111.1a1', '111.11a', 'a11.a11', '1a1.1a1', '11a.11a').List, -> $digits {
    my $p = run($*EXECUTABLE, '-e', ":3<$digits>", :out, :err); my $err = $p.err.slurp(:close); ('nothing printed' => $p.out.slurp(:close) eq '', 'base' => ?($err ~~ / base .+ 3» /), 'status' => $p.exitcode != 0) };
law 'two blocks beside words in « »: a program of its own prints them apart', (1,), -> $ { my $p = run($*EXECUTABLE, '-e', 'say «1 see{2}it 3»', :out, :err); ('out' => same-str(unix($p.out.slurp(:close)), "(1 see 2 it 3)\n"), 'err' => same-str($p.err.slurp(:close), '')) };

done-laws;
