#! /usr/bin/perl

#
# Quick and dirty rwdistnetscrsav example-client.
#
#                                 / louie
#
#use strict;
use IO::Socket;
use Term::Screen;
require ("ascii.dat");

## CONST ###############################
##

my $VERSION_MAJOR="00"; my $VERSION_MINOR="07";

my $_CHARWIDTH=8;my $_CHARHEIGHT=8;   # width of printeble char
my $_SCREENWIDTH=$ENV{'COLUMNS'};  # screen width (chars)
if ("$_SCREENWIDTH" eq "") { $_SCREENWIDTH=80; }

my $_PRINTCHAR="\333";             # build chars w/ this chars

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

########################################

## VAR ################################
##

my $clientnumber = $ARGV[0];
my $fieldsize = ();
my $data = ();
my $cmd = ();
my $status = "NULL";
my $textmode = ();
my $text = ();
my $length = ();
my $clockinterval = ();
my $pos = ();

#######################################

my $sock = new IO::Socket::INET (
	PeerAddr => 'station8.fd',
	PeerPort => '9000',
	Proto => 'tcp',
); die "Could not create socket: $!\n" unless $sock;

my $scr = new Term::Screen; die "Could not create Screen: $!\n" unless $scr;
$scr->clrscr();

print $sock "$PROT_ACCEPTCONNECT\n";
while (<$sock>) {
  chomp($_); $cmd=substr($_,0,2); $data=substr($_,2,length($_)-2);

  if ($scr->key_pressed()) { $scr->clrscr()->at(0,0)->puts("Toche´")->at(2,0); exit; }

  if (substr($data,0,2) eq $PROT_DISCONNECT) { die("Server closed connection."); }

  if ($status eq "NULL" && $cmd eq $PROT_ACCEPTVERSION && $data ne "${VERSION_MAJOR}${VERSION_MINOR}") { 
    die "\nWrong version!\nServer: $data\nClient: ${VERSION_MAJOR}${VERSION_MINOR}\n"; 
  } elsif ($cmd eq $PROT_ACCEPTVERSION) { 
    $status="$PROT_ACCEPTCLIENT"; 
    $scr->at(0,0)->puts("VERSION=$data"); 
  }

  if ("$status" eq "$PROT_ACCEPTCLIENT" && "$cmd" eq "$PROT_ACCEPTSIZE") { my $fieldsize=$data; $scr->at(0,0)->puts("FIELDSIZE=$fieldsize"); $status="$PROT_ACCEPTSIZE"; print $sock "$PROT_CLIENTNUMBER".$clientnumber."\n"; $status=$PROT_CLIENTNUMBER; }

  if ($status eq "$PROT_CLIENTNUMBER" && $cmd eq "$PROT_ACCEPTREADY") { if ("$data" ne "$clientnumber") { die("\nServer on drugs! $PROT_CLIENTNUMBER missmatch.\n(serv)$data != (local)$clientnumber\n\n"); } else { $scr->at(0,0)->puts("CLIENTNUMBER=$clientnumber"); } }
  
  if ($status eq "$PROT_CLIENTNUMBER" && $cmd eq "$PROT_TEXTMODE") { $textmode=$data; $scr->at(0,0)->puts("TEXTMODE=$textmode"); }
  if ($status eq "$PROT_CLIENTNUMBER" && $cmd eq "$PROT_TEXTTEXT") { $length=substr($data,0,3); $text=substr($data,3,$length);  $scr->at(0,0)->puts("TEXT=$text"); }
  if ($status eq "$PROT_CLIENTNUMBER" && $cmd eq "$PROT_CLOCKINTERVAL") { $clockinterval=$data; $scr->at(0,0)->puts("CLOCKINTERVAL=$clockinterval"); }
  if ($status eq "$PROT_CLIENTNUMBER" && $cmd eq "$PROT_MISCRESET") { $scr->clrscr()->at(0,0)->puts("CLEAR"); $status="OK"; } 

  if ($status eq "OK") {
    if ($cmd eq "$PROT_CLOCKPULSE") { 
      $pos=(($clientnumber * 4) + $data) % length($text);
      PUTSTRING(substr($text,$pos,4),1,1);	
      $scr->at(24,0)->puts(substr($text,$pos,4));
    } elsif ($cmd eq "$PROT_MISCRESET") { 
      $scr->clrscr();
    }
  }
}

sub PUTSTRING {
 $DISPLAYSTRING=@_[0];$POS_X=@_[1];$POS_Y=@_[2];
# my ($DISPLAYSTRING, $POS_X, $POS_Y)=shift(@_);
 for (my $OFFSET=0;$OFFSET<length($DISPLAYSTRING);$OFFSET++) {
   my $INCHAR=ord(substr($DISPLAYSTRING,$OFFSET,1))-1;
   my $CPOS_X=$POS_X+($OFFSET*($_CHARWIDTH+1));
   my $CPOS_Y=$POS_Y;
   if ($CPOS_X+$_CHARWIDTH<$_SCREENWIDTH) {
     foreach $LINE (@{$_ASCIITAB[$INCHAR]}) {
       $LINE=~s/1/$_PRINTCHAR$_PRINTCHAR/g;$scr->at($CPOS_Y*2,$CPOS_X*2)->puts($LINE."    ")->at($CPOS_Y*2+1,$CPOS_X*2)->puts($LINE."    ");
       $CPOS_Y++;
     }
   }
 }
}



close($sock);
