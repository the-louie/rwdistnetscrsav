#! /usr/bin/perl 

##
## Quick and Dirty server for rwdistnetscrsav.
## 
## Thx to Junyer for the big hints.
##
##                                    / Louie 
##

#use strict;
use IO::Socket;
use IO::Select;
use Time::HiRes qw(usleep ualarm);

## CONST #########################################
##

my $VERSION_MAJOR="00"; my $VERSION_MINOR="07";

my $FIELDSIZE=1;
my $TEXTMODE='003';
my $TEXT="Rabbit";
my $CLOCKINTERVAL=1;

my $TCP_PORT=9000;

my $CLIENTS_MAX=$FIELDSIZE*16-1;

my $PROT_CLOCKPULSE="CP";
my $PROT_CLOCKINTERVAL="CI";

my $PROT_ACCEPTCONNECT="AC";
my $PROT_ACCEPTVERSION="AV";
my $PROT_ACCEPTSIZE="AS";
my $PROT_ACCEPTREADY="AR";

my $PROT_TEXTTEXT="TT";
my $PROT_TEXTMODE="TM";

my $PROT_MISCRESET="MR";
my $PROT_MISCDISCONNECT="MD";

my $PROT_CLIENTNUMBER="CN";
my $PROT_DISCONNECT="DC";


##################################################

## VARIABLES #####################################
##

my $clock = 0;


my $main_sock = new IO::Socket::INET (
	LocalPort => $TCP_PORT,
	Proto => 'tcp',
	Listen => $CLIENTS_MAX,
	Reuse => 1
);
die "Could not create socket $!\n" unless $main_sock;

my $readable_handles = new IO::Select(); $readable_handles->add($main_sock);

my %avail_sockets = ();
my %stats_sockets = ();
my %place_sockets = ();
my %sockets_place = ();

####################################################

## SIGNALS #########################################
##

$SIG{ALRM} = sub { 
  foreach (keys %avail_sockets) {
    if ($stats_sockets{$_} eq "OK") { 
      $avail_sockets{$_}->print("$PROT_CLOCKPULSE".$clock."\n");
      print " ${PROT_CLOCKPULSE}${clock}->$_\n";
    }
  }
  $clock++;
  if ($clock > length($TEXT)+5) { $clock=0; }
  alarm $CLOCKINTERVAL; 
};

#####################################################

alarm $CLOCKINTERVAL;

while (1) {  #Infinite loop
    my ($new_readable) = IO::Select->select($readable_handles, undef, undef, 0);

    foreach (@$new_readable) {
	my $sock = $_;
        if ($sock == $main_sock) {
            my $new_sock = $sock->accept();
	    $avail_sockets{$new_sock->fileno()} = $new_sock;
            $readable_handles->add($new_sock);
        } else {  # Read this socket
            my $buf = <$sock>;
	    chomp($buf);
            if ($buf) { # Process $buf
		if (substr($buf,0,2) eq $PROT_ACCEPTCONNECT) {  # Init handshake
		  print "Client ".$sock->fileno()." shaked\n";
	  	  $stats_sockets{$sock->fileno()} = $PROT_ACCEPTCONNECT;
		  print $sock "${PROT_ACCEPTVERSION}${VERSION_MAJOR}${VERSION_MINOR}\n";
		  print $sock "${PROT_ACCEPTSIZE}${FIELDSIZE}\n";
		} elsif (substr($buf,0,2) eq $PROT_CLIENTNUMBER && $stats_sockets{$sock->fileno()} eq $PROT_ACCEPTCONNECT) {
		  print "$PROT_CLIENTNUMBER is ".substr($buf,2,$FIELDSIZE)," for client ".$sock->fileno()."\n";
		  if ($sockets_place{substr($buf,2,$FIELDSIZE)} ne '' || substr($buf,2,$FIELDSIZE) eq '') {
		    print "Place taken, go home!\n";
		    print $sock "${PROT_DISCONNECT}\n";
		    $sock->shutdown(0);
		  } 
		  $sockets_place{substr($buf,2,$FIELDSIZE)} = $sock->fileno();
	 	  $place_sockets{$sock->fileno()} = substr($buf,2,$FIELDSIZE);
		  print $sock "$PROT_ACCEPTREADY".$place_sockets{$sock->fileno()}."\n";
		  print $sock "$PROT_TEXTMODE".${TEXTMODE}."\n";
		  my $sendTEXT="    ".$TEXT." ";
		  my $textLength=length($sendTEXT); 
		  if ($textLength<10) { $textLength='00'.$textLength; } 
		    elsif ($textLength<100) { $textLength='0'.$textLength; }
		  print $sock "$PROT_TEXTTEXT".$textLength.$sendTEXT."\n";
		  print $sock "$PROT_CLOCKINTERVAL".$clock."\n";
		  print $sock "$PROT_MISCRESET\n";
		  $stats_sockets{$sock->fileno()} = "OK";
		} elsif (substr($buf,0,2) eq $PROT_DISCONNECT) { # Disconnect
	          print "$PROT_DISCONNECT from ".$sock->fileno()."\n";
		  $stats_sockets{$sock->fileno()}="";
		  $place_sockets{$sock->fileno()}=0;
		  $sock->shutdown(0);
		}
		
            } else { # Client escaped!
		print "Socket ".$sock->fileno()." disconnected.\n";
                $readable_handles->remove($sock);
		delete $sockets_place{$place_sockets{$sock->fileno()}};
		delete $place_sockets{$sock->fileno()};
		delete $avail_sockets{$sock->fileno()};
		delete $stats_sockets{$sock->fileno()};
                close($sock);
            }
        }
    }  


    usleep 500;
}

close($main_sock);
