# Checks the lists in coverage/: raku check-coverage.raku [S32-num ...] [--roast=/path/to/roast] [--run] [--engine=/path/to/raku]
#
# The lists name, for every hand-written test of Roast, the laws behind it, or the reason why there is none.
# Always checked: every law file that is named is there, no test is listed twice, and no reason is empty.
# --roast also asks that every test file is there and that a listed line is not blank. The line numbers
# are those of the commit named in coverage/README.md, so check that one out first.
# --run also runs every law file that is named and asks that a law of that number is in it.

my %*SUB-MAIN-OPTS = :named-anywhere;

sub MAIN(*@sections, Str :$roast, Bool :$run, Str :$engine = $*EXECUTABLE.Str) {
    my $home = $*PROGRAM.parent;
    my @lists = $home.add('coverage').dir.grep(*.basename.ends-with('.txt')).sort;
    @lists .= grep({ .basename.substr(0, *-4) (elem) @sections }) if @sections;
    my (%cited, %seen, @wrong);
    my $behind = 0;
    my $without = 0;

    for @lists -> $list {
        my $test = '';
        my @text;
        for $list.lines -> $line {
            if $line.starts-with('S') {
                $test = $line;
                @text = ();
                if $roast {
                    my $file = $roast.IO.add($test);
                    if $file.e { @text = $file.slurp(:bin).decode('latin-1').split("\n") }
                    else { @wrong.push("$test is not in $roast") }
                }
            }
            elsif $line.starts-with('  ') {
                my $colon = $line.index(': ');
                my @at = $line.substr(2, $colon - 2).split(',');
                my $what = $line.substr($colon + 2);
                for @at -> $n {
                    @wrong.push("$test:$n is listed twice") if %seen{"$test:$n"}++;
                    @wrong.push("$test:$n is a blank line") if @text && !(@text[$n - 1] // '').trim;
                }
                if $what.starts-with('no law: ') {
                    $without += @at;
                    @wrong.push("$test:@at[0] has no reason") if $what.substr($what.index(']') + 1).trim.chars < 4;
                }
                else {
                    $behind += @at;
                    for $what.words -> $word {
                        my ($file, @numbers) = $word.split('#').map(*.subst(',', ''));
                        %cited{$file}.push(|@numbers.map(*.Int));
                    }
                }
            }
        }
    }

    for %cited.keys.sort -> $file {
        my $path = $home.add($file);
        if !$path.e { @wrong.push("$file is not there"); next }
        next unless $run;
        my $proc = run $engine, $path.Str, '--seed=1', :in, :out, :merge, :bin;
        my $closed = $proc.in.close;    # kept: a discarded Proc throws when its program failed
        my $plan = $proc.out.slurp(:close, :bin).decode('latin-1').split("\n").first(*.starts-with('1..'));
        if !$plan { @wrong.push("$file did not run to its end"); next }
        my $laws = $plan.substr(3).Int;
        @wrong.push("$file has $laws laws, and number $_ is named") for %cited{$file}.unique.grep({ $_ < 1 || $_ > $laws }).sort;
    }

    .say for @wrong;
    say "{$behind + $without} tests in {+@lists} lists: $behind behind laws of {+%cited} files, $without without a law; {+@wrong} mistakes";
    exit 1 if @wrong;
}
