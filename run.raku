# Runs the law files: raku run.raku [S32-num ...] [--engine=/path/to/raku] [--reference=/path/to/another] [--seed=N] [-v]
#
# Name sections (S32-num) or files (S32-num/sign) to run only those; with none, everything runs.
# The seed is new on every run unless --seed gives one; it is printed first, to replay the run.
# A gate should always give one.
# -v prints every law, not only the broken ones, what a broken law got and what it expected,
# and up to 20 differing rows of a table.
# On a terminal, a line at the bottom tells which file is running and for how long.
#
# A law file states properties of the numbers ("abs(-x) == abs(x)") and tries each
# on a few hundred generated values. With --reference, the files also print tables
# of plain results, and the two implementations' tables are compared row by row:
# that finds the differences no law was written for.

my %*SUB-MAIN-OPTS = :named-anywhere;

sub run-file(Str $engine, IO::Path $file, Int $seed, Bool $tables) {
    my %env = %*ENV;
    %env<LAWS_SEED> = ~$seed;
    if $tables { %env<LAWS_TABLE> = '1' } else { %env<LAWS_TABLE>:delete }
    # Both streams come down one pipe, so a file that warns a lot cannot fill the other and
    # stall; and line by line, so one line of bytes that are not UTF-8 spoils only itself.
    # Standard input is empty, so a law about reading it cannot wait for the keyboard.
    my $proc = run $engine, $file.Str, :in, :out, :merge, :bin, :%env;
    my $closed = $proc.in.close;        # kept: a discarded Proc throws when its program failed
    my @lines = $proc.out.slurp(:close, :bin).decode('latin-1').split("\n")
        .map({ (try .encode('latin-1').decode('utf8')) // $_ });
    # A law about printing may leave text without a line end, and the next result then
    # follows it on the same line. Results are numbered, so the next one can be found there.
    my $next = 1;
    for @lines -> $line is rw {
        next unless $line.contains("ok $next - ");
        $line = ~$0 if $line ~~ / (['not ']? "ok $next - " .*) $/;
        $next++;
    }
    my $plan = @lines.first({ $_ ~~ /^ '1..' \d+ $/ });
    %( lines => @lines, finished => ?@lines.first({ $_ ~~ /^ '# ' \d+ ' checks' / }),
       lost => $plan ?? $plan.substr(3).Int - ($next - 1) !! 0 )
}

# Runs the code and gives its result. Meanwhile the last line of the terminal shows the text
# and the seconds gone by; it is wiped before anything else is printed. Nothing is shown when
# standard error is not a terminal, so logs and pipes hold the results only.
sub showing(Str $text, &code) {
    return code() unless $*ERR.t;
    my $lock = Lock.new;
    my $over = False;
    my $start = now;
    my sub show { $lock.protect: { $*ERR.print("\r\e[K$text, {(now - $start).Int} s") unless $over } }
    show;
    my $clock = Supply.interval(1, 1).tap({ show });
    my $result = code();
    $lock.protect: { $over = True; $*ERR.print("\r\e[K") };
    $clock.close;
    $result
}

sub MAIN(*@what, Str :$engine = $*EXECUTABLE.Str, Str :$reference, Int :$seed = (^4294967296).pick, Str :$only, Bool :$v) {
    my @files = $*PROGRAM.parent.dir.grep({ .d && .basename ~~ /^ S \d\d / }).sort.map({ .dir(test => /'.raku' $/).sort.Slip });
    @files .= grep(*.Str.contains($only)) if $only;
    if @what {
        my @want = @what.map({ .subst(/ '/' $/, '').subst(/ '.raku' $/, '') });
        my $known = @files.elems;
        @files .= grep(-> $f { my $name = $f.parent.basename ~ '/' ~ $f.basename.subst('.raku', '');
            ?@want.first({ $name eq $_ || $name.starts-with("$_/") }) });
        for @want -> $w { note "nothing matches $w" unless @files.first({ ($_.parent.basename ~ '/' ~ $_.basename).starts-with($w) }) }
        exit 2 unless @files;
    }
    my ($broken, $held, $died, $lost, $differing, $rows) = 0 xx 6;
    say "# seed $seed";

    for @files.kv -> $n, $file {
        my $name = $file.parent.basename ~ '/' ~ $file.basename.subst('.raku', '');
        my $progress = "[{$n + 1} of {+@files}] $name: $held hold, $broken broken";
        my %ours = showing($progress, { run-file($engine, $file, $seed, ?$reference) });
        my @bad = %ours<lines>.grep(*.starts-with('not ok'));
        $held   += %ours<lines>.grep(*.starts-with('ok')).elems;
        $broken += @bad.elems;
        $died++ unless %ours<finished>;
        $lost += %ours<lost>;
        say "$name: " ~ (%ours<finished> ?? '' !! 'DID NOT FINISH, ') ~ (@bad ?? "{+@bad} broken" !! 'all laws hold')
            ~ (%ours<lost> ?? ", {%ours<lost>} RESULTS LOST" !! '');
        if $v || @bad {
            for %ours<lines>.kv -> $i, $line {
                next unless $line.starts-with('not ok') || ($v && $line.starts-with('ok'));
                say "  $line";
                for %ours<lines>[$i + 1 .. *] {
                    last unless .starts-with('    ');
                    say "  $_" if $v || !.starts-with('        ');
                }
            }
        }

        next unless $reference;
        my %theirs = showing("$progress, on the reference", { run-file($reference, $file, $seed, True) });
        my @a = %ours<lines>.grep(*.starts-with("T\t"));
        my @b = %theirs<lines>.grep(*.starts-with("T\t"));
        $rows += +@a;
        if +@a != +@b {
            say "  tables: {+@a} rows here, {+@b} on the reference; not compared";
            $differing++;
            next;
        }
        my %diffs;
        for @a Z @b -> ($x, $y) {
            next if $x eq $y;
            my ($, $table, $input, $ours)   = $x.split("\t", 4);
            my ($, $,      $input2, $theirs) = $y.split("\t", 4);
            %diffs{$table}.push: $input eq $input2
                ?? "$input\n        here:      $ours\n        reference: $theirs"
                !! "the inputs differ: $input | $input2";
        }
        for %diffs.sort -> (:key($table), :value(@d)) {
            $differing += +@d;
            say "  table $table: {+@d} rows differ";
            say "      $_" for @d.head($v ?? 20 !! 2);
        }
    }

    say "# $held laws hold, $broken broken" ~ ($died ?? ", $died files did not finish" !! '')
        ~ ($lost ?? ", $lost results lost" !! '')
        ~ ($reference ?? ", $differing of $rows table rows differ from the reference" !! '') ~ ", seed $seed";
    exit ($broken || $died || $lost) ?? 1 !! 0;
}
