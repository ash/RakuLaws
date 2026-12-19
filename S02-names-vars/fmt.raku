# Laws behind roast/S02-names-vars/fmt.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints    = ints(:n(60)).grep(*.abs < 2 ** 62).list;
my @words   = words-domain(:n(50));
my @lists   = int-lists(:n(80));
my @seps    = ', ', '', ' ', '-', "\n", '::', 'é';
my @int-fmt = '%d', '%5d', '%-5d|', '%05d', '%+d', '%x', '%X', '%o', '%b', '%e', '%.2f', '%s', '[%s]', '%3s|', '%%%d', 'n=%d;';
my @str-fmt = '%s', '[%s]', '%10s', '%-10s|', '%.2s', '<%s> ', '%%%s%%';

law 'x.fmt(format) is sprintf(format, x) for a number', pairs-of(@ints, @int-fmt, :n(300)), -> $x, $f { same-str($x.fmt($f), sprintf($f, $x)) };
law 'x.fmt(format) is sprintf(format, x) for a string', pairs-of(@words, @str-fmt, :n(200)), -> $s, $f { same-str($s.fmt($f), sprintf($f, $s)) };
law 'x.fmt() with no format is the string of x',        (flat @ints, @words, 1.5, 2e0), -> $x { same-str($x.fmt, ~$x) && $x.fmt.WHAT === Str };
law 'a numeric string is formatted as its number',      @ints, -> $x { same-str((~$x).fmt('%d'), ~$x) && same-str(($x + 0.75).fmt('%d'), ~($x + 0.75).Int) };

law 'list.fmt(format, sep) formats each element and joins with sep', triples-of(@lists, @int-fmt, @seps, :n(300)), -> $l, $f, $sep {
    same-str($l.fmt($f, $sep), $l.map({ sprintf($f, $_) }).join($sep)) };
law 'the separator defaults to a space, the format to %s', @lists, -> $l {
    same-str($l.fmt('%d'), $l.map({ sprintf('%d', $_) }).join(' ')) && same-str($l.fmt, $l.join(' ')) };
law 'a List, an Array, a Range and a Seq format alike',  @lists, -> $l { my @a = $l.list; my $want = @a.map({ "<$_>" }).join(',');
    ('Array' => same-str(@a.fmt('<%s>', ','), $want), 'List' => same-str($l.List.fmt('<%s>', ','), $want), 'Seq' => same-str(@a.map({ $_ }).fmt('<%s>', ','), $want),
     'itemized' => same-str($[|@a].fmt('<%s>', ','), $want)) };
law 'a one-element list has no separator',               pairs-of(@ints, @seps, :n(100)), -> $x, $sep { same-str([$x].fmt('<<%s>>', $sep), "<<$x>>") && same-str(().fmt('%s', $sep), '') };
law 'Range.fmt formats its elements',                    pairs-of((0 .. 20).list, (0 .. 8).list, :n(100)), -> $lo, $n { my $r = $lo .. $lo + $n;
    same-str($r.fmt('%02d', '/'), $r.map({ sprintf('%02d', $_) }).join('/')) && same-str($r.fmt, $r.join(' ')) };

# ---- pairs and hashes: the format takes key and value ----
my @kv = pairs-of(@words, @ints, :n(150));
law 'pair.fmt(format) is sprintf(format, key, value)',   @kv, -> $k, $v { my $p = $k => $v;
    same-str($p.fmt('%s ==> %d'), sprintf('%s ==> %d', $k, $v)) && same-str($p.fmt, "$k\t$v") };
law 'a list of pairs formats each pair and joins',       pairs-of(lists-of(@words, :n(40), :max(5)), @seps, :n(150)), -> $ks, $sep { my @p = $ks.kv.map(-> $i, $k { $k => $i });
    same-str(@p.fmt('%s:%d', $sep), @p.map({ sprintf('%s:%d', .key, .value) }).join($sep)) && same-str(@p.fmt('(%s => %d)', ''), @p.map({ "({.key} => {.value})" }).join) };
law 'hash.fmt formats every pair once; the separator defaults to a line end', lists-of(@words, :n(80), :max(6)), -> $ks { my %h = $ks.kv.map(-> $i, $k { $k => $i });
    ('lines' => %h.fmt('%s:%d').split("\n").sort.join("\n") eq %h.pairs.map({ "{.key}:{.value}" }).sort.join("\n") || !%h,
     'sep' => %h.fmt('%s:%d', '_').split('_').sort.join('_') eq %h.pairs.map({ "{.key}:{.value}" }).sort.join('_') || !%h,
     'default' => %h.fmt.split("\n").sort.join("\n") eq %h.pairs.map({ "{.key}\t{.value}" }).sort.join("\n") || !%h, 'empty' => {}.fmt('%s:%d') eq '',
     'order' => same-str(%h.fmt('%s=%s', ';'), %h.pairs.map({ "{.key}={.value}" }).join(';'))) };

done-laws;
