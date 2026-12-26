#!/usr/bin/env perl
# One long picture of something that is longer than the screen, while you scroll through it.
#   long-picture.pl "<x>,<y> <width>x<height>" <file.png>
#
# Takes a picture of that part of the screen again and again, finds out how far it moved, and
# puts what is new below. A line at the top or bottom that stays, or a scroll bar, does no harm.
#   what it says:  high <pixels>   the picture is that long now
#                  lost            it moved too far at once, scroll back a little
#   what it hears: done, or the end of its input. 'stop' throws everything away
use strict;
use warnings;
use Compress::Raw::Zlib;

my ($part, $file) = @ARGV;
die "usage: long-picture.pl <x,y wxh> <file.png>\n" unless $file;
my $limit = 200_000_000;        # bytes, about 25000 rows of a wide screen
$| = 1;

my ($width, $high) = (0, 0);

# The rows of the part of the screen, each as a string with three bytes for a pixel
sub take {
    open(my $in, '-|', 'grim', '-t', 'ppm', '-g', $part, '-') or die "grim: $!\n";
    binmode $in;
    my $all = do { local $/; <$in> };
    close $in;
    defined $all && $all =~ /^P6\s(\d+)\s(\d+)\s\d+\s/ or return;
    ($width, my $rows) = ($1, $2);
    my $start = $+[0];
    return \$all, $start, $rows;
}

sub rows {
    my ($all, $start, $count) = @_;
    my $long = $width * 3;
    return [map { substr($$all, $start + $_ * $long, $long) } 0 .. $count - 1];
}

# How far the picture moved up from one to the next, in rows. Undefined if they do not fit.
# Each third of the width counts for itself, because a list at the side may stand still.
sub moved {
    my ($old, $new) = @_;
    my $third = int($width / 3) * 3;
    my ($best, $most) = (undef, 0);
    for my $strip (0 .. 2) {
        my (%at, %votes, $changed);
        my $plain = sub { $_[0] eq substr($_[0], 0, 3) x ($third / 3) };
        for my $i (0 .. $#$old) {
            my $row = substr($old->[$i], $strip * $third, $third);
            push @{$at{$row}}, $i;
        }
        for my $i (0 .. $#$new) {
            my $row = substr($new->[$i], $strip * $third, $third);
            next if $row eq substr($old->[$i], $strip * $third, $third) or $plain->($row);
            $changed++;
            my $places = $at{$row} or next;
            next if @$places > 40;      # a color that is everywhere tells nothing
            $votes{$_ - $i}++ for @$places;
        }
        next unless $changed;
        my ($shift) = sort { $votes{$b} <=> $votes{$a} || abs $a <=> abs $b } keys %votes;
        next unless defined $shift;
        # Rows that came from below cannot be in the old picture
        my $could = $changed - (abs $shift < $changed ? abs $shift : 0);
        next if $votes{$shift} < 5 or $votes{$shift} < 0.3 * $could;
        ($best, $most) = ($shift, $votes{$shift}) if $votes{$shift} > $most;
    }
    return $best;
}

sub save {
    my ($rows) = @_;
    open(my $out, '>', $file) or die "$file: $!\n";
    binmode $out;
    my $chunk = sub {
        my ($kind, $data) = @_;
        print $out pack('N', length $data), $kind, $data, pack('N', crc32($kind . $data));
    };
    print $out "\x89PNG\r\n\x1a\n";
    $chunk->('IHDR', pack('NNCCCCC', $width, scalar @$rows, 8, 2, 0, 0, 0));
    my ($deflate) = Compress::Raw::Zlib::Deflate->new(-Level => 6, -AppendOutput => 1);
    my $data = '';
    for my $row (@$rows) {
        $deflate->deflate("\0$row", $data);
        if (length $data > 1_000_000) {
            $chunk->('IDAT', $data);
            $data = '';
        }
    }
    $deflate->flush($data);
    $chunk->('IDAT', $data);
    $chunk->('IEND', '');
    close $out or die "$file: $!\n";
}

my ($all, $start, $count) = take() or die "There is no picture\n";
my $seen = $$all;
my $old = rows($all, $start, $count);
my @long = @$old;
my $top = 0;            # where the picture of now begins in the long one
my $lost = 0;
print "high ", scalar @long, "\n";

while (1) {
    # Waits a moment, or until somebody says something
    vec(my $ears = '', fileno(STDIN), 1) = 1;
    if (select($ears, undef, undef, 0.05)) {
        my $word;
        my $said = sysread(STDIN, $word, 100) ? $word : 'done';
        exit 3 if $said =~ /stop/;
        last;
    }
    ($all, $start, my $rows) = take() or next;
    next if $rows != $count;
    if ($$all eq $seen) {
        print "lost\n" if $lost && ++$lost == 4;
        next;
    }
    $seen = $$all;
    my $new = rows($all, $start, $count);
    my $shift = moved($old, $new);
    if (!defined $shift) {
        # Something else may have changed, such as a blinking cursor. Then nothing moved
        my $same = grep { $old->[$_] eq $new->[$_] } 0 .. $#$old;
        if ($same > 0.9 * $count) { $old = $new; $lost = 0; next }
        print "lost\n" if ++$lost == 4;
        next;
    }
    print "high ", scalar @long, "\n" if $lost >= 4;
    $lost = 0;
    # What stays at the bottom, such as a line with buttons, belongs below everything new
    my $foot = 0;
    $foot++ while $foot < $count && $old->[$count - 1 - $foot] eq $new->[$count - 1 - $foot];
    $top += $shift;
    my $more = $top + $count - @long;
    if ($more > 0 && $more + $foot <= $count) {
        splice(@long, @long - $foot) if $foot;
        push @long, @$new[$count - $foot - $more .. $count - 1];
        print "high ", scalar @long, "\n";
        last if @long * $width * 3 > $limit;
    }
    $old = $new;
}
save(\@long);
