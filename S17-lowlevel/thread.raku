# Laws behind roast/S17-lowlevel/thread.t and thread-start-join-stress.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

law 'finish waits for the code of the thread', (1 .. 30), -> $x {
    my $got = 0;
    my $t = Thread.start({ $got = $x });
    $t.finish;
    equal $got, $x };
law 'join is finish',                          (1 .. 10), -> $x { my $got = 0; Thread.start({ $got = $x }).join; equal $got, $x };
law 'many threads run their code once each',   (0, 1, 2, 10, 50), -> $n {
    my atomicint $ran = 0;
    my @t = (^$n).map({ Thread.start({ $ran⚛++ }) }).eager;
    .finish for @t;
    equal ⚛$ran, $n };
law 'a thread does not run before run',        (1 .. 10), -> $x {
    my $got = 0;
    my $t = Thread.new(code => { $got = $x });
    my $before = $got;
    $t.run; $t.finish;
    ('before' => equal($before, 0), 'after' => equal($got, $x)) };
law 'threads have numbers of their own, none of them 0', (1 .. 12), -> $n {
    my @t = (^$n).map({ Thread.start({ 1 }) }).eager;
    my @ids = @t.map(*.id).eager;
    .finish for @t;
    ('different' => equal(@ids.unique.elems, $n), 'not 0' => ?(@ids.all != 0), 'nor mine' => ?(@ids.all != $*THREAD.id)) };
law '$*THREAD is the thread the code runs in', (1 .. 12), -> $n {
    my $c = Channel.new;
    my @u = (^$n).map(-> $i { Thread.start({ $c.send($i => $*THREAD.id) }) }).eager;
    my @before = @u.map(*.id).eager;
    .finish for @u;
    $c.close;
    my @inside = $c.list.sort.map(*.value);
    ('before' => alike(@inside.List, @before.List), 'after' => alike(@inside.List, @u.map(*.id).List)) };
law 'only the first thread is the initial one', (1 .. 5), -> $n {
    my $c = Channel.new;
    my @t = (^$n).map({ Thread.start({ $c.send($*THREAD.is-initial-thread); $c.send(Thread.is-initial-thread) }) }).eager;
    .finish for @t;
    $c.close;
    ('here' => Thread.is-initial-thread && $*THREAD.is-initial-thread, 'there' => !$c.list.any) };
law 'a thread keeps its name',                 ('My little thready', 'Magical threader', |words-domain(:n(20))).list, -> $w {
    my $t = Thread.start(:name($w), { 1 });
    my $before = $t.name;
    my $text = $t.Str;
    $t.finish;
    ('before' => same-str($before, $w), 'Str before' => same-str($text, "Thread<{$t.id}>($w)"), 'after' => same-str($t.name, $w), 'Str' => same-str(~$t, "Thread<{$t.id}>($w)")) };
law 'a thread without a name is <anon>',       (1 .. 3), -> $ {
    my $t = Thread.start({ 1 });
    my @before = $t.name, $t.Str;
    $t.finish;
    ('before' => alike(@before.List, ('<anon>', "Thread<{$t.id}>(<anon>)")), 'name' => same-str($t.name, '<anon>'), 'Str' => same-str(~$t, "Thread<{$t.id}>(<anon>)"), 'Numeric' => equal(+$t, $t.id)) };
law 'app_lifetime is remembered',              (True, False), -> $b {
    my $t = Thread.start({ 1 }, :app_lifetime($b)); $t.finish; same $t.app_lifetime, $b };
law 'a thread may yield',                      [1], -> $ { Thread.yield; my $t = Thread.start({ Thread.yield }); $t.finish; True };

done-laws;
